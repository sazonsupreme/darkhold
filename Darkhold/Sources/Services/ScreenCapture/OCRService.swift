import Foundation
import Vision
import CoreGraphics

/// Performs on-device OCR using Apple's Vision framework.
/// All text recognition runs locally — no network calls.
actor OCRService {

    enum OCRError: Error, LocalizedError {
        case recognitionFailed
        case noTextFound

        var errorDescription: String? {
            switch self {
            case .recognitionFailed: return "Text recognition failed."
            case .noTextFound: return "No text was found in the image."
            }
        }
    }

    /// Recognized text block with position info for structured parsing.
    struct TextBlock: Sendable {
        let text: String
        let confidence: Float
        let boundingBox: CGRect  // Normalized coordinates (0...1)
    }

    // MARK: - Full Text Extraction

    /// Extract all text from an image as a single string.
    func recognizeText(in image: CGImage) async throws -> String {
        let blocks = try await recognizeTextBlocks(in: image)
        guard !blocks.isEmpty else { throw OCRError.noTextFound }
        return blocks.map(\.text).joined(separator: "\n")
    }

    // MARK: - Structured Text Extraction

    /// Extract text blocks with position and confidence data.
    /// Useful for parsing structured UI layouts (calendars, email lists, etc.)
    func recognizeTextBlocks(in image: CGImage) async throws -> [TextBlock] {
        try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(throwing: OCRError.recognitionFailed)
                    return
                }

                let blocks = observations.compactMap { observation -> TextBlock? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return TextBlock(
                        text: candidate.string,
                        confidence: candidate.confidence,
                        boundingBox: observation.boundingBox
                    )
                }

                continuation.resume(returning: blocks)
            }

            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            request.recognitionLanguages = ["en-US"]

            let handler = VNImageRequestHandler(cgImage: image, options: [:])
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: error)
            }
        }
    }

    // MARK: - Region-Based Extraction

    /// Extract text from a specific region of an image.
    /// Region is specified in normalized coordinates (0...1).
    func recognizeText(in image: CGImage, region: CGRect) async throws -> String {
        let blocks = try await recognizeTextBlocks(in: image)
        let filtered = blocks.filter { block in
            block.boundingBox.intersects(region)
        }
        guard !filtered.isEmpty else { throw OCRError.noTextFound }
        return filtered.map(\.text).joined(separator: "\n")
    }

    // MARK: - Sorted by Position

    /// Get text blocks sorted top-to-bottom, left-to-right (reading order).
    /// Vision framework uses bottom-left origin, so we flip Y for reading order.
    func recognizeTextInReadingOrder(in image: CGImage) async throws -> [TextBlock] {
        let blocks = try await recognizeTextBlocks(in: image)
        return blocks.sorted { a, b in
            // Vision uses bottom-left origin; higher Y = higher on screen
            let aY = 1.0 - a.boundingBox.origin.y - a.boundingBox.height
            let bY = 1.0 - b.boundingBox.origin.y - b.boundingBox.height
            if abs(aY - bY) < 0.01 {  // Same line threshold
                return a.boundingBox.origin.x < b.boundingBox.origin.x
            }
            return aY < bY
        }
    }
}
