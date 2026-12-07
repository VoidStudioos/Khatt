import Foundation
@preconcurrency import PencilKit
@preconcurrency import Vision

/// Background actor performing non-blocking on-device handwriting OCR recognition via Apple Vision framework.
public actor HandwritingRecognizer {
    public static let shared = HandwritingRecognizer()

    public init() {}

    /// Extracts handwriting text from serialized PencilKit drawing data.
    public func recognizeText(fromDrawingData data: Data) async -> String {
        guard let drawing = try? PKDrawing(data: data) else { return "" }
        return await recognizeText(from: drawing, in: drawing.bounds)
    }

    /// Extracts handwriting text from a PencilKit drawing.
    public func recognizeText(from drawing: PKDrawing, in bounds: CGRect) async -> String {
        guard !drawing.bounds.isEmpty else { return "" }

        // Render drawing to a background image scale
        let renderBounds = drawing.bounds.insetBy(dx: -20, dy: -20)
        let image = drawing.image(from: renderBounds, scale: 2.0)
        guard let cgImage = image.cgImage else { return "" }

        return await withCheckedContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                guard error == nil, let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }

                let recognizedStrings = observations.compactMap { observation in
                    observation.topCandidates(1).first?.string
                }
                let fullText = recognizedStrings.joined(separator: " ")
                continuation.resume(returning: fullText)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US", "fa-IR"]

            let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: "")
            }
        }
    }
}
