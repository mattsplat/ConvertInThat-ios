import XCTest
@testable import InThat

@MainActor
final class InThatTests: XCTestCase {
    func testSameCurrencyUsesOneToOneRate() async throws {
        let viewModel = ConverterViewModel(exchangeRateService: MockExchangeRateService())
        viewModel.updateFromCurrency("USD")
        viewModel.updateToCurrency("USD")

        XCTAssertEqual(viewModel.state.rateAB, 1.0)
        XCTAssertEqual(viewModel.state.convertedAmount, 1.0)
        XCTAssertNil(viewModel.state.errorMessage)
    }

    func testSwapCurrenciesExchangesSelections() async throws {
        let viewModel = ConverterViewModel(exchangeRateService: MockExchangeRateService())
        let initialFrom = viewModel.state.fromCurrency
        let initialTo = viewModel.state.toCurrency

        viewModel.swapCurrencies()

        XCTAssertEqual(viewModel.state.fromCurrency, initialTo)
        XCTAssertEqual(viewModel.state.toCurrency, initialFrom)
    }

    func testConversionUsesCachedUsdRates() async throws {
        let service = MockExchangeRateService(response: ExchangeRateResponse(timeLastUpdateUtc: "now", rates: ["USD": 1.0, "EUR": 0.8, "GBP": 0.5]))
        let viewModel = ConverterViewModel(exchangeRateService: service)

        try await Task.sleep(for: .milliseconds(50))
        viewModel.updateFromCurrency("EUR")
        viewModel.updateToCurrency("GBP")
        viewModel.updateAmount("10")

        XCTAssertEqual(viewModel.state.rateAB!, 0.625, accuracy: 0.0001)
        XCTAssertEqual(viewModel.state.convertedAmount!, 6.25, accuracy: 0.0001)
    }

    func testPriceParserHandlesGroupedNumbers() {
        XCTAssertEqual(CameraPreviewView.parseDetectedPrice("1,234"), 1234)
        XCTAssertEqual(CameraPreviewView.parseDetectedPrice("1.234"), 1234)
        XCTAssertEqual(CameraPreviewView.parseDetectedPrice("$1,234.56")!, 1234.56, accuracy: 0.0001)
        XCTAssertEqual(CameraPreviewView.parseDetectedPrice("€1.234,56")!, 1234.56, accuracy: 0.0001)
    }
}

private struct MockExchangeRateService: ExchangeRateServing {
    var response = ExchangeRateResponse(timeLastUpdateUtc: nil, rates: ["USD": 1.0, "EUR": 0.9])

    func fetchLatestRates(base: String) async throws -> ExchangeRateResponse {
        response
    }
}
