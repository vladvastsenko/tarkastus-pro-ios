import Foundation
import XCTest
@testable import TarkastusPro

final class ProFinishedPDFShareTests: XCTestCase {
    func testShareStagingIsTransientAndLeavesExistingPDFUntouched() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: false)
        defer { try? FileManager.default.removeItem(at: root) }
        let old = root.appendingPathComponent("Report_Unit A.pdf")
        let oldBytes = Data("%PDF-old".utf8)
        try oldBytes.write(to: old)
        let bytes = Data("%PDF-review".utf8)
        let item = try ProFinishedPDFShare.stage(bytes, name: "Report_Unit A", root: root)
        defer { item.cleanUp() }
        XCTAssertEqual(item.url.lastPathComponent, old.lastPathComponent)
        XCTAssertNotEqual(item.url, old)
        XCTAssertEqual(try Data(contentsOf: item.url), bytes)
        XCTAssertEqual(try Data(contentsOf: old), oldBytes)
        item.cleanUp()
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), [old.lastPathComponent])
        XCTAssertThrowsError(try ProFinishedPDFShare.stage(Data(), name: "No PDF", root: root))
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: root.path), [old.lastPathComponent])
    }
}
