import XCTest
import PDFKit
@testable import TarkastusPro

final class PDFStabilityTests: XCTestCase {
    @MainActor func testActualDraftPaginationAndEmptyFields() throws {
        var draft=ProDraft(kind:.freeform)
        draft.pdfLanguage="ru"
        draft.site="OBJECTZEBRA Кирпич Проверка Ελληνικά Šķūnis"
        draft.customer="  "
        draft.inspector=""
        draft.notes=""
        let alphabet = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZ")
        var tokens: [String] = []
        for index in 0..<180 {
            let first = String(alphabet[index / 26])
            let second = String(alphabet[index % 26])
            let token = "OBSERVATION" + first + second + "ZEBRA"
            tokens.append(token)
        }
        let observations = tokens.map { $0 + " checked observation" }.joined(separator: "\n") + "\nENDZEBRA"
        draft.projectFields = ["Title":"TITLEZEBRA","Content":observations,"EMPTYKEYZEBRA":" ","ZEROZEBRA":"0"]
        var profile = ProProfile()
        profile.header = "FIRSTHEADERZEBRA"
        profile.footer = "LASTFOOTERZEBRA"
        profile.phone = "HIDDENPHONEZEBRA"
        draft.profileSnapshot = profile
        var options = ProPDFOptions()
        options.showHeader = true
        options.showFooter = true
        options.setPlacement(ProPDFPlacement(right: true, bottom: false, pages: .first), for: "header")
        options.setPlacement(ProPDFPlacement(right: false, bottom: true, pages: .last), for: "footer")
        draft.pdfOptions = options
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
        for index in 0..<pdf.pageCount {
            let pageText = try XCTUnwrap(pdf.page(at: index)?.string).filter { !$0.isWhitespace }
            XCTAssertEqual(pageText.contains("FIRSTHEADERZEBRA"), index == 0)
            XCTAssertEqual(pageText.contains("LASTFOOTERZEBRA"), index == pdf.pageCount - 1)
            XCTAssertFalse(pageText.contains("HIDDENPHONEZEBRA"))
        }
        let compact = String(text.filter { !$0.isWhitespace })
        for word in ["Кирпич", "Проверка", "Ελληνικά", "Šķūnis"] {
            XCTAssertTrue(compact.precomposedStringWithCanonicalMapping.contains(word), "Multilingual PDF text lost: " + word)
        }
        XCTAssertTrue(compact.contains("OBJECTZEBRA"), "Object is absent")
        XCTAssertTrue(compact.contains("ENDZEBRA"), "Last observation is absent")
        XCTAssertTrue(compact.contains("TITLEZEBRA"), "Title is absent")
        XCTAssertTrue(compact.contains("ZEROZEBRA:0"), "Zero field or value is absent")
        XCTAssertFalse(compact.contains("EMPTYKEYZEBRA"))
        let missing = tokens.filter { !compact.contains($0) }
        XCTAssertTrue(missing.isEmpty, "Lost observation lines: " + missing.joined(separator: ", "))
        XCTAssertFalse(text.contains(ProL10n.text("Customer",language:"ru")+":"))
        XCTAssertFalse(text.contains(ProL10n.text("Notes",language:"ru")+":"))
        XCTAssertTrue(text.contains("ЧЕРНОВИК"))
        let bounds=try XCTUnwrap(pdf.page(at:0)).bounds(for:.mediaBox)
        XCTAssertEqual(bounds.width,595,accuracy:2)
        XCTAssertEqual(bounds.height,842,accuracy:2)
    }
}
