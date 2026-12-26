import CoreGraphics
import Foundation
import Vision

/// On-device text recognition.
public enum TextRecognizer {
    public static func recognize(_ url: URL) throws -> String {
        try recognize(VNImageRequestHandler(url: url))
    }

    static func recognize(_ image: CGImage) throws -> String {
        try recognize(VNImageRequestHandler(cgImage: image))
    }

    private static func recognize(_ handler: VNImageRequestHandler) throws -> String {
        let request = VNRecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        let supported = try request.supportedRecognitionLanguages()
        request.recognitionLanguages = ["ru-RU", "en-US", "uk-UA"].filter(supported.contains)
        try handler.perform([request])
        return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }.joined(separator: "\n")
    }
}
