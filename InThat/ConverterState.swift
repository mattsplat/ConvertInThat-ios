import Foundation
import CoreGraphics

struct DetectedPrice: Identifiable, Equatable {
    let value: Double
    let normalizedBounds: CGRect
    let timestamp: Date
    let id: String

    init(value: Double, normalizedBounds: CGRect, timestamp: Date = Date()) {
        self.value = value
        self.normalizedBounds = normalizedBounds
        self.timestamp = timestamp
        let centerXBucket = Int(normalizedBounds.midX * 20)
        let centerYBucket = Int(normalizedBounds.midY * 20)
        self.id = "\(value)_\(centerXBucket)_\(centerYBucket)"
    }

    init(value: Double, normalizedBounds: CGRect, timestamp: Date, id: String) {
        self.value = value
        self.normalizedBounds = normalizedBounds
        self.timestamp = timestamp
        self.id = id
    }
}

struct ConverterState {
    var fromCurrency: String = "USD"
    var toCurrency: String = "EUR"
    var amountInput: String = "1"
    var rateAB: Double?
    var ratesMap: [String: Double] = [:]
    var isLoading = false
    var errorMessage: String?
    var updatedAt: String?
    var detectedPrices: [String: DetectedPrice] = [:]

    var amount: Double? {
        Double(amountInput)
    }

    var rateBA: Double? {
        guard let rateAB, abs(rateAB) > 0 else { return nil }
        return 1 / rateAB
    }

    var convertedAmount: Double? {
        guard let amount, let rateAB else { return nil }
        return amount * rateAB
    }
}
