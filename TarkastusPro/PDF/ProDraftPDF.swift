import Foundation
import UIKit
import CoreText
import PDFKit

// Review-only output. Official report rendering, independent PDF locale,
// technical approval and shared Drive publication are separate milestones.
enum ProDraftPDF {
    private struct EvidenceGroup {
        let title: String
        let files: [ProAttachment]
    }
    static func render(_ draft: ProDraft, sources: [ProDraft]) throws -> Data {
        let page = CGRect(x: 0, y: 0, width: 595, height: 842)
        let content = CGRect(x: 36, y: 58, width: 523, height: 730)
        var reports = [draft]
        if draft.kind == .finalReport {
            for id in draft.sourceReportIDs {
                guard let source = sources.first(where: { $0.id == id && $0.kind != .finalReport }) else {
                    throw CocoaError(.fileReadNoSuchFile)
                }
                reports.append(source)
            }
        }
        var groups: [EvidenceGroup] = []
        let text = NSMutableAttributedString(string: "")
        let body = UIFont.systemFont(ofSize: 11)
        let heading = UIFont.boldSystemFont(ofSize: 14)
        func add(_ value: String, bold: Bool = false) {
            text.append(NSAttributedString(string: value + "\n", attributes: [
                .font: bold ? heading : body, .foregroundColor: UIColor.black
            ]))
        }
        func fields(_ values: [String: String], kind: ProReportKind) {
            for key in values.keys.sorted() {
                guard let value = values[key], !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                if key == "result" && kind == .firestop { add("Inspection status: not approved (draft)"); continue }
                add(ProSchema.label(key, kind: kind) + ": " + value)
            }
        }
        func evidence(_ files: [ProAttachment]?, title: String) {
            guard let files, !files.isEmpty else { return }
            groups.append(EvidenceGroup(title: title, files: files))
            add("Evidence pages follow: " + title + " (" + String(files.count) + " files)")
        }
        for r in reports {
            add(r.kind.title, bold: true)
            add("Customer: " + r.customer)
            add("Site: " + r.site)
            add("Inspector: " + r.inspector)
            add("Notes: " + r.notes)
            fields(r.projectFields, kind: r.kind)
            for m in r.materials ?? [] {
                add("Material: " + (ProCatalog.categories.first(where: { $0.0 == m.category })?.1 ?? m.category), bold: true)
                add([m.surface, m.manufacturer, m.product, m.batch, m.notes].filter { !$0.isEmpty }.joined(separator: " · "))
            }
            evidence(r.evidenceFiles, title: r.kind.title + " · " + r.site)
            for entry in r.fireEntries {
                add("Firestop " + String(entry.number), bold: true)
                fields(entry.values, kind: .firestop)
                let issues = ProFireEvidence.issues(entry, site: r.site, inspector: r.inspector)
                for issue in issues { add("Check: " + ProSchema.label(issue, kind: .firestop)) }
                evidence(entry.evidenceFiles, title: r.site + " · Firestop " + String(entry.number))
            }
            for point in r.moisturePoints {
                let name = "Point " + String(point.number)
                add(name, bold: true)
                fields(point.values, kind: .moisture)
                evidence(point.evidenceFiles, title: r.site + " · " + name)
                for reading in point.readings {
                    let title = name + " · Reading " + String(reading.number)
                    add(title, bold: true)
                    fields(reading.values, kind: .moisture)
                    evidence(reading.evidenceFiles, title: r.site + " · " + title)
                }
            }
            add(" ")
        }
        let framesetter = CTFramesetterCreateWithAttributedString(text as CFAttributedString)
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        var failure: Error?
        var number = 0
        let data = renderer.pdfData { context in
            func begin() -> Bool {
                guard number < 200 else { failure = CocoaError(.fileWriteOutOfSpace); return false }
                context.beginPage()
                number += 1
                let style: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: 12), .foregroundColor: UIColor.darkGray]
                ("DRAFT — NOT AN APPROVED REPORT" as NSString).draw(at: CGPoint(x: 36, y: 25), withAttributes: style)
                (("Tarkastus Pro · " + String(number)) as NSString).draw(at: CGPoint(x: 36, y: 810), withAttributes: style)
                return true
            }
            var offset = 0
            while offset < text.length && failure == nil {
                guard begin() else { return }
                let cg = context.cgContext
                cg.saveGState()
                cg.translateBy(x: 0, y: page.height)
                cg.scaleBy(x: 1, y: -1)
                let rect = CGRect(x: content.minX, y: page.height - content.maxY, width: content.width, height: content.height)
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: offset, length: 0), CGPath(rect: rect, transform: nil), nil)
                CTFrameDraw(frame, cg)
                let count = CTFrameGetVisibleStringRange(frame).length
                cg.restoreGState()
                guard count > 0 else { failure = CocoaError(.fileWriteUnknown); return }
                offset += count
            }
            func imagePage(_ image: UIImage, caption: String) {
                guard failure == nil, begin() else { return }
                (caption as NSString).draw(in: CGRect(x: 36, y: 58, width: 523, height: 65), withAttributes: [.font: body])
                let target = CGRect(x: 36, y: 130, width: 523, height: 650)
                guard image.size.width > 0, image.size.height > 0 else { failure = CocoaError(.fileReadCorruptFile); return }
                let scale = min(target.width / image.size.width, target.height / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: CGRect(x: target.midX - size.width / 2, y: target.midY - size.height / 2, width: size.width, height: size.height))
            }
            for group in groups {
                for item in group.files {
                    guard failure == nil else { return }
                    do {
                        let bytes = try ProAttachmentStore.read(item)
                        let caption = [group.title, item.kind.title, item.caption].filter { !$0.isEmpty }.joined(separator: " · ")
                        if item.kind == .plan {
                            guard let plan = PDFDocument(data: bytes), !plan.isLocked, plan.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
                            for index in 0..<plan.pageCount {
                                guard failure == nil else { return }
                                guard let planPage = plan.page(at: index) else { throw CocoaError(.fileReadCorruptFile) }
                                imagePage(planPage.thumbnail(of: CGSize(width: 1500, height: 1800), for: .mediaBox), caption: caption + " · " + String(index + 1))
                            }
                        } else {
                            guard let image = UIImage(data: bytes) else { throw CocoaError(.fileReadCorruptFile) }
                            imagePage(image, caption: caption)
                        }
                    } catch { failure = error; return }
                }
            }
        }
        if let failure { throw failure }
        guard !data.isEmpty, data.count <= 64 * 1024 * 1024 else { throw CocoaError(.fileWriteOutOfSpace) }
        return data
    }
}
