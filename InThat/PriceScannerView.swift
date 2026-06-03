import SwiftUI

struct PriceScannerView: View {
    @ObservedObject var viewModel: ConverterViewModel
    let onClose: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            CameraPreviewView(onPricesDetected: viewModel.updateDetectedPrices)
                .ignoresSafeArea()

            ScannerOverlayView(detectedPrices: Array(viewModel.state.detectedPrices.values))
                .ignoresSafeArea()

            Button(action: onClose) {
                Text("Back to Converter")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .padding()
        }
        .background(.black)
    }
}
