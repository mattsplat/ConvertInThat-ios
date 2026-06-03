import SwiftUI
import UIKit
import AVFoundation
import Vision

struct CameraPreviewView: UIViewControllerRepresentable {
    static func parseDetectedPrice(_ text: String) -> Double? {
        CameraPreviewController.extractPrice(from: text)
    }

    let onPricesDetected: ([DetectedPrice]) -> Void

    func makeUIViewController(context: Context) -> CameraPreviewController {
        let controller = CameraPreviewController()
        controller.onPricesDetected = onPricesDetected
        return controller
    }

    func updateUIViewController(_ uiViewController: CameraPreviewController, context: Context) {
        uiViewController.onPricesDetected = onPricesDetected
    }
}

final class CameraPreviewController: UIViewController, AVCaptureVideoDataOutputSampleBufferDelegate {
    var onPricesDetected: (([DetectedPrice]) -> Void)?

    private let session = AVCaptureSession()
    private let sessionQueue = DispatchQueue(label: "camera-preview-session")
    private let videoOutput = AVCaptureVideoDataOutput()
    private var previewLayer: AVCaptureVideoPreviewLayer?
    private var permissionRequested = false
    private var isProcessingFrame = false

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
    }

    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)
        requestCameraAccessIfNeeded()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        previewLayer?.frame = view.bounds
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        sessionQueue.async { [session] in
            if session.isRunning {
                session.stopRunning()
            }
        }
    }

    private func requestCameraAccessIfNeeded() {
        guard !permissionRequested else { return }
        permissionRequested = true

        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            configureSessionIfNeeded()
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] granted in
                guard granted else { return }
                DispatchQueue.main.async {
                    self?.configureSessionIfNeeded()
                }
            }
        default:
            break
        }
    }

    private func configureSessionIfNeeded() {
        sessionQueue.async {
            guard self.previewLayer == nil else {
                if !self.session.isRunning {
                    self.session.startRunning()
                }
                return
            }

            self.session.beginConfiguration()
            self.session.sessionPreset = .high

            guard
                let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .back),
                let input = try? AVCaptureDeviceInput(device: device),
                self.session.canAddInput(input)
            else {
                self.session.commitConfiguration()
                return
            }
            self.session.addInput(input)

            self.videoOutput.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
            self.videoOutput.alwaysDiscardsLateVideoFrames = true
            self.videoOutput.setSampleBufferDelegate(self, queue: DispatchQueue(label: "camera-preview-output"))

            guard self.session.canAddOutput(self.videoOutput) else {
                self.session.commitConfiguration()
                return
            }
            self.session.addOutput(self.videoOutput)
            self.videoOutput.connection(with: .video)?.videoRotationAngle = 90
            self.session.commitConfiguration()

            DispatchQueue.main.async {
                let previewLayer = AVCaptureVideoPreviewLayer(session: self.session)
                previewLayer.videoGravity = .resizeAspectFill
                previewLayer.frame = self.view.bounds
                self.view.layer.insertSublayer(previewLayer, at: 0)
                self.previewLayer = previewLayer
            }

            self.session.startRunning()
        }
    }

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard !isProcessingFrame else { return }
        isProcessingFrame = true

        defer { isProcessingFrame = false }

        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }

        let request = VNRecognizeTextRequest { [weak self] request, _ in
            guard let observations = request.results as? [VNRecognizedTextObservation] else { return }
            let prices = observations.compactMap { observation -> DetectedPrice? in
                guard let topCandidate = observation.topCandidates(1).first,
                      let value = Self.extractPrice(from: topCandidate.string) else {
                    return nil
                }

                let rect = CGRect(
                    x: observation.boundingBox.minX,
                    y: 1 - observation.boundingBox.maxY,
                    width: observation.boundingBox.width,
                    height: observation.boundingBox.height
                )
                return DetectedPrice(value: value, normalizedBounds: rect)
            }

            DispatchQueue.main.async {
                self?.onPricesDetected?(prices)
            }
        }

        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = false

        let handler = VNImageRequestHandler(cvPixelBuffer: pixelBuffer, orientation: .right)
        try? handler.perform([request])
    }

    static func extractPrice(from text: String) -> Double? {
        let normalized = text
            .replacingOccurrences(of: "−", with: "-")
            .replacingOccurrences(of: "–", with: "-")
            .replacingOccurrences(of: "—", with: "-")
        let pattern = #"""
            [-+]?[$€£¥₹₩₽₪₫₴₱₦₭₡₲₵₸₮₺₼₾₣₤₥₧₨₳₯₠₢₰₶₷]?\s*\d{1,3}(?:[.,\s]\d{3})*(?:[.,]\d{1,2})?
            |
            [-+]?[$€£¥₹₩₽₪₫₴₱₦₭₡₲₵₸₮₺₼₾₣₤₥₧₨₳₯₠₢₰₶₷]?\s*\d+(?:[.,]\d{1,2})?
            """#
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.allowCommentsAndWhitespace]) else {
            return nil
        }

        let range = NSRange(normalized.startIndex..<normalized.endIndex, in: normalized)
        guard let match = regex.firstMatch(in: normalized, range: range),
              let tokenRange = Range(match.range, in: normalized) else {
            return nil
        }

        let token = normalized[tokenRange]
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .filter { $0.isNumber || $0 == "." || $0 == "," || $0 == "-" || $0 == "+" }

        return parseNumericToken(String(token))
    }

    private static func parseNumericToken(_ token: String) -> Double? {
        guard !token.isEmpty else { return nil }

        let separators = token.filter { $0 == "." || $0 == "," }
        let lastDot = token.lastIndex(of: ".")
        let lastComma = token.lastIndex(of: ",")
        let digitsAfterLastSeparator: Int?
        // Determine the later of the two optional indices (dot vs comma)
        let laterIndex: String.Index?
        switch (lastDot, lastComma) {
        case let (d?, c?):
            laterIndex = d > c ? d : c
        case let (d?, nil):
            laterIndex = d
        case let (nil, c?):
            laterIndex = c
        default:
            laterIndex = nil
        }

        if let separatorIndex = laterIndex {
            digitsAfterLastSeparator = token[token.index(after: separatorIndex)...].filter(\.isNumber).count
        } else {
            digitsAfterLastSeparator = nil
        }

        let decimalSeparator: Character?
        if separators.count > 1 {
            if let digitsAfterLastSeparator, digitsAfterLastSeparator <= 2 {
                decimalSeparator = lastDot != nil && (lastComma == nil || lastDot! > lastComma!) ? "." : ","
            } else {
                decimalSeparator = nil
            }
        } else if let onlySeparator = separators.first {
            if let digitsAfterLastSeparator, digitsAfterLastSeparator == 3 {
                decimalSeparator = nil
            } else {
                decimalSeparator = onlySeparator
            }
        } else {
            decimalSeparator = nil
        }

        var normalized = ""
        for character in token {
            if character.isNumber || character == "-" || character == "+" {
                normalized.append(character)
            } else if (character == "." || character == ","), character == decimalSeparator {
                normalized.append(".")
            }
        }

        if normalized == "-" || normalized == "+" || normalized.isEmpty {
            return nil
        }

        return Double(normalized)
    }
}

