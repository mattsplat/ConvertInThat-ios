import SwiftUI

struct ScannerOverlayView: View {
    let detectedPrices: [DetectedPrice]

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .topLeading) {
                ForEach(detectedPrices) { price in
                    let rect = CGRect(
                        x: price.normalizedBounds.minX * geometry.size.width,
                        y: price.normalizedBounds.minY * geometry.size.height,
                        width: price.normalizedBounds.width * geometry.size.width,
                        height: price.normalizedBounds.height * geometry.size.height
                    )

                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.green, lineWidth: 2)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)

                    Text(formatPrice(price.value))
                        .font(.caption.weight(.bold))
                        .padding(6)
                        .background(Color.black.opacity(0.7))
                        .foregroundStyle(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .position(x: rect.midX, y: max(rect.minY - 14, 20))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private func formatPrice(_ value: Double) -> String {
        String(format: "%.2f", value)
    }
}
