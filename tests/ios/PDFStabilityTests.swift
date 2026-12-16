import XCTest
import PDFKit
@testable import TarkastusPro

final class PDFStabilityTests: XCTestCase {
    @MainActor func testActualDraftPaginationAndEmptyFields() throws {
        var draft=ProDraft(kind:.freeform)
        draft.pdfLanguage="ru"
        draft.site="FIXTURE_OBJECT_83"
        draft.customer="  "
        draft.inspector=""
        draft.notes=""
        draft.projectFields=["Title":"FIXTURE_TITLE_83","Content":(0..<180).map{"FIXTURE_LINE_"+String($0)+" checked observation"}.joined(separator:"\n")+"\nFIXTURE_END_83","EMPTY_KEY_83":" ","ZERO_83":"0"]
        let data=try ProDraftPDF.render(draft,sources:[],finalizedRecord:false)
        let pdf=try XCTUnwrap(PDFDocument(data:data))
        let text=try XCTUnwrap(pdf.string)
        let generated=XCTAttachment(data:data,uniformTypeIdentifier:"com.adobe.pdf")
        generated.name="Pro-generated-regression.pdf";generated.lifetime = .keepAlways;add(generated)
        let extracted=XCTAttachment(string:text)
        extracted.name="Extracted PDF text";extracted.lifetime = .keepAlways;add(extracted)
        print("Pro PDF pages: \(pdf.pageCount), extracted text length: \(text.count), sample: \(text.prefix(300))")
        XCTAssertGreaterThan(text.trimmingCharacters(in:.whitespacesAndNewlines).count,100)
        XCTAssertGreaterThan(pdf.pageCount,1)
        XCTAssertTrue(text.contains("FIXTURE_OBJECT_83"))
        XCTAssertTrue(text.contains("FIXTURE_END_83"))
        XCTAssertTrue(text.contains("ZERO_83"))
        XCTAssertFalse(text.contains("EMPTY_KEY_83"))
        XCTAssertFalse(text.contains(ProL10n.text("Customer",language:"ru")+":"))
        XCTAssertFalse(text.contains(ProL10n.text("Notes",language:"ru")+":"))
        XCTAssertTrue(text.contains("ЧЕРНОВИК"))
        let bounds=try XCTUnwrap(pdf.page(at:0)).bounds(for:.mediaBox)
        XCTAssertEqual(bounds.width,595,accuracy:2)
        XCTAssertEqual(bounds.height,842,accuracy:2)
    }
}
