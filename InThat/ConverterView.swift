import SwiftUI

struct ConverterView: View {
    @ObservedObject var viewModel: ConverterViewModel
    let onOpenScanner: () -> Void

    private var state: ConverterState { viewModel.state }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("InThat")
                        .font(.largeTitle)
                        .fontWeight(.semibold)

                    HStack(alignment: .bottom, spacing: 12) {
                        VStack(spacing: 12) {
                            CurrencyPickerView(
                                label: "From",
                                selection: Binding(
                                    get: { state.fromCurrency },
                                    set: viewModel.updateFromCurrency
                                )
                            )

                            CurrencyPickerView(
                                label: "To",
                                selection: Binding(
                                    get: { state.toCurrency },
                                    set: viewModel.updateToCurrency
                                )
                            )
                        }

                        Button(action: viewModel.swapCurrencies) {
                            Image(systemName: "arrow.up.arrow.down")
                                .font(.title2)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.borderedProminent)
                        .accessibilityLabel("Swap currencies")
                    }

                    TextField(
                        "Amount",
                        text: Binding(
                            get: { state.amountInput },
                            set: viewModel.updateAmount
                        ),
                        prompt: Text("Amount")
                    )
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)

                    Button(action: onOpenScanner) {
                        Label("Scan Price Tag", systemImage: "camera")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    VStack(alignment: .leading, spacing: 8) {
                        if state.isLoading {
                            Text("Loading latest exchange rate…")
                        }

                        if let errorMessage = state.errorMessage {
                            Text(errorMessage)
                                .foregroundStyle(.red)
                        }

                        if let rateAB = state.rateAB {
                            Text("\(symbol(for: state.fromCurrency))1 \(state.fromCurrency) = \(symbol(for: state.toCurrency))\(formatRate(rateAB, decimals: 4)) \(state.toCurrency)")
                        }

                        if let rateBA = state.rateBA {
                            Text("\(symbol(for: state.toCurrency))1 \(state.toCurrency) = \(symbol(for: state.fromCurrency))\(formatRate(rateBA, decimals: 4)) \(state.fromCurrency)")
                        }

                        if let convertedAmount = state.convertedAmount {
                            Text("\(symbol(for: state.toCurrency))\(formatRate(convertedAmount, decimals: 2)) \(state.toCurrency)")
                                .font(.largeTitle)
                                .fontWeight(.semibold)
                        }

                        if let updatedAt = state.updatedAt {
                            Text("Updated: \(updatedAt)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 16))

                    Text("Choose two currencies and enter an amount to compare them. Use the camera to scan prices directly from labels.")
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
        }
    }

    private func symbol(for code: String) -> String {
        CurrencyCatalog.supported.first(where: { $0.code == code })?.symbol ?? ""
    }

    private func formatRate(_ value: Double, decimals: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.locale = .current
        formatter.usesGroupingSeparator = true
        formatter.minimumFractionDigits = decimals
        formatter.maximumFractionDigits = decimals
        if let formatted = formatter.string(from: NSNumber(value: value)) {
            return formatted
        }
        // Fallback in case NumberFormatter fails
        return String(format: "%0.*f", decimals, value)
    }
}

private struct CurrencyPickerView: View {
    let label: String
    @Binding var selection: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label)
                .font(.headline)
            Picker(label, selection: $selection) {
                Section("Favorites") {
                    ForEach(CurrencyCatalog.favorites) { currency in
                        Text("\(currency.symbol) \(currency.code) - \(currency.name)")
                            .tag(currency.code)
                    }
                }
                Section("All Currencies") {
                    ForEach(CurrencyCatalog.all) { currency in
                        Text("\(currency.symbol) \(currency.code) - \(currency.name)")
                            .tag(currency.code)
                    }
                }
            }
            .pickerStyle(.menu)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
