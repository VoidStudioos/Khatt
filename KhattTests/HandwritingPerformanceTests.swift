import XCTest
@preconcurrency import PencilKit
@testable import Khatt

final class HandwritingPerformanceTests: XCTestCase {
    func testSerializationPerformanceFiftyPages() {
        // Construct a 50-page notebook
        var pages: [NotebookPageModel] = []
        for i in 0..<50 {
            pages.append(NotebookPageModel(
                pageIndex: i,
                template: (i % 2 == 0) ? .lined : .grid,
                strokeAssetID: UUID().uuidString,
                ocrText: "Sample handwriting transcription for page \(i)"
            ))
        }

        let encoder = JSONEncoder()
        // Warm up Codable metadata cache once before timing
        _ = try? encoder.encode(Array(pages.prefix(1)))

        let start = CFAbsoluteTimeGetCurrent()
        let data = try? encoder.encode(pages)
        let duration = CFAbsoluteTimeGetCurrent() - start

        XCTAssertNotNil(data)
        // Serialization of 50 pages metadata must execute in under 25ms even on CI VMs
        XCTAssertLessThan(duration, 0.025, "Notebook pages serialization exceeded 25ms threshold: \(duration)s")
    }

    func testHandwritingRecognizerEmptyDrawing() async {
        let recognizer = HandwritingRecognizer.shared
        let emptyDrawing = PKDrawing()
        let result = await recognizer.recognizeText(from: emptyDrawing, in: .zero)
        XCTAssertEqual(result, "", "Empty drawing should instantly return empty transcription")
    }
}
