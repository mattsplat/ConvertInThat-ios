import Foundation
import Combine

@MainActor
final class ConverterViewModel: ObservableObject {
    @Published private(set) var state: ConverterState

    private let exchangeRateService: ExchangeRateServing
    private var cleanupTask: Task<Void, Never>?

    init(
        exchangeRateService: ExchangeRateServing = ExchangeRateService(),
        initialState: ConverterState = ConverterState()
    ) {
        self.exchangeRateService = exchangeRateService
        self.state = initialState
        startCleanupTimer()
        refreshRate()
    }

    deinit {
        cleanupTask?.cancel()
    }

    func updateAmount(_ value: String) {
        state.amountInput = value
    }

    func updateFromCurrency(_ value: String) {
        state.fromCurrency = value
        refreshRate()
    }

    func updateToCurrency(_ value: String) {
        state.toCurrency = value
        refreshRate()
    }

    func swapCurrencies() {
        let from = state.fromCurrency
        state.fromCurrency = state.toCurrency
        state.toCurrency = from
        refreshRate()
    }

    func updateDetectedPrices(_ newPrices: [DetectedPrice]) {
        let now = Date()
        var updatedMap = state.detectedPrices

        for price in newPrices {
            updatedMap[price.id] = DetectedPrice(
                value: price.value,
                normalizedBounds: price.normalizedBounds,
                timestamp: now,
                id: price.id
            )
        }

        state.detectedPrices = updatedMap
    }

    func refreshRate() {
        let from = state.fromCurrency
        let to = state.toCurrency

        if from == to {
            state.rateAB = 1.0
            state.isLoading = false
            state.errorMessage = nil
            state.updatedAt = nil
            return
        }

        if let cachedRate = calculateInferredRate(from: from, to: to, rates: state.ratesMap) {
            state.rateAB = cachedRate
            state.isLoading = false
            state.errorMessage = nil
        } else {
            state.isLoading = true
            state.errorMessage = nil
        }

        Task {
            do {
                let response = try await exchangeRateService.fetchLatestRates(base: "USD")
                var finalRates = response.rates
                if finalRates["USD"] == nil {
                    finalRates["USD"] = 1.0
                }
                let inferredRate = calculateInferredRate(from: from, to: to, rates: finalRates)
                state.ratesMap = finalRates
                state.rateAB = inferredRate ?? state.rateAB
                state.isLoading = false
                state.errorMessage = nil
                state.updatedAt = response.timeLastUpdateUtc
            } catch {
                state.isLoading = false
                if state.ratesMap.isEmpty {
                    state.errorMessage = error.localizedDescription
                } else {
                    state.errorMessage = nil
                }
            }
        }
    }

    private func startCleanupTimer() {
        cleanupTask = Task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .milliseconds(500))
                let expiryThreshold = Date().addingTimeInterval(-1)
                state.detectedPrices = state.detectedPrices.filter { $0.value.timestamp > expiryThreshold }
            }
        }
    }

    private func calculateInferredRate(from: String, to: String, rates: [String: Double]) -> Double? {
        guard let rateToBaseA = rates[from], let rateToBaseB = rates[to], rateToBaseA != 0 else {
            return nil
        }
        return rateToBaseB / rateToBaseA
    }
}
