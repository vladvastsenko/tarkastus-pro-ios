import Foundation
import UIKit
import CoreText
import PDFKit

// Review-only output. Official report rendering, independent PDF locale,
// technical approval and shared Drive publication are separate milestones.
enum ProDraftPDF {
    // Match the verified Cloud PDF font for Latin, Cyrillic and Greek text.
    // Use identical fonts for layout measurement and drawing.
    private static func pdfFont(_ size: CGFloat, bold: Bool = false) -> UIFont {
        UIFont(name: bold ? "Arial-BoldMT" : "ArialMT", size: size)
            ?? (bold ? UIFont.boldSystemFont(ofSize: size) : UIFont.systemFont(ofSize: size))
    }
    private struct EvidenceGroup {
        let title: String
        let files: [ProAttachment]
        let pins: [ProPlanPin]
        let targets: [ProPlanTarget]
    }
    static func render(_ draft: ProDraft, sources: [ProDraft], finalizedRecord: Bool = false) throws -> Data {
        if finalizedRecord { try ProFinalExport.validate(draft, sources: sources) }
        let language = draft.pdfLanguage
        func words(_ key: Int) -> String { ProPDFWords.text(key,language) }
        func label(_ key: String, kind: ProReportKind) -> String { ProTechnicalLanguage.label(key, kind: kind, language: language) }
        func reportTitle(_ kind: ProReportKind) -> String {
            if kind == .firestop || kind == .moisture { return label("title", kind: kind) }
            return ProL10n.title(kind, language: language)
        }
        let options = draft.pdfOptions ?? ProPDFOptions()
        let profile = draft.profileSnapshot ?? ProProfile()
        let page = CGRect(x: 0, y: 0, width: options.isA3 ? 842 : 595, height: options.isA3 ? 1191 : 842)
        let baseContent = CGRect(x: 36, y: 100, width: page.width - 72, height: page.height - 172)
        let columnWidth = (baseContent.width - 16) / 2
        let bandFont = pdfFont(10)
        struct BandItem {
            let placement: ProPDFPlacement
            let text: String
            let image: UIImage?
            let height: CGFloat
        }
        var bands: [BandItem] = []
        func addBand(_ key: String, _ text: String = "", _ attachment: ProAttachment? = nil, signature: Bool = false) throws {
            guard let placement = options.placements?[key] else { return }
            var image: UIImage?
            if let attachment {
                guard let original = UIImage(data: try ProAttachmentStore.read(attachment)), original.size.width > 0, original.size.height > 0 else {
                    throw CocoaError(.fileReadCorruptFile)
                }
                if signature {
                    guard let cg = original.cgImage else { throw CocoaError(.fileReadCorruptFile) }
                    image = UIImage(cgImage:try SignatureRaster.whiteBackground(cg),scale:original.scale,orientation:original.imageOrientation)
                } else { image = original }
            }
            guard image != nil || !text.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty else { return }
            let textHeight = text.isEmpty ? 0 : ceil((text as NSString).boundingRect(with:CGSize(width:columnWidth,height:10000),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:bandFont],context:nil).height)
            bands.append(BandItem(placement:placement,text:text,image:image,height:(image == nil ? 0 : 52)+textHeight+6))
        }
        for key in ProProfile.fields where options.visibleFields.contains(key) {
            let value = profile.value(key)
            if ProPDFContent.filled(value) { try addBand(key,ProL10n.text(ProProfile.label(key),language:language)+": "+value) }
        }
        if options.showHeader { try addBand("header",profile.header) }
        if options.showFooter { try addBand("footer",profile.footer) }
        if options.showLogo, let logo=profile.logo { try addBand("logo","",logo) }
        // Never insert a profile signature automatically. Only an explicitly
        // attached signature covered by the current review may be positioned.
        let positionedSignature = finalizedRecord && draft.kind != .finalReport && options.placements?["signature"] != nil && ProReviewPolicy.current(draft)
            ? (draft.evidenceFiles ?? []).first(where:{$0.kind == .signature}) : nil
        if let signature=positionedSignature {
            try addBand("signature",ProL10n.text("Signature",language:language)+" · "+draft.inspector+" · "+words(8),signature,signature:true)
        }
        func bandHeight(_ bottom:Bool)->CGFloat {
            [false,true].map { right in
                bands.filter{$0.placement.bottom==bottom && $0.placement.right==right}.reduce(CGFloat.zero){$0+$1.height}
            }.max() ?? 0
        }
        let topBand=bandHeight(false), bottomBand=bandHeight(true)
        let content=CGRect(x:baseContent.minX,y:baseContent.minY+topBand,width:baseContent.width,height:baseContent.height-topBand-bottomBand)
        guard content.height >= 320 else { throw CocoaError(.fileWriteOutOfSpace) }
        var reports = [draft]
        if draft.kind == .finalReport && finalizedRecord {
            reports += try ProCollection.resolve(draft, sources: sources)
        } else if draft.kind == .finalReport {
            for id in draft.sourceReportIDs {
                guard let source = sources.first(where: { $0.id == id && $0.kind != .finalReport }) else {
                    throw CocoaError(.fileReadNoSuchFile)
                }
                reports.append(source)
            }
        }
        var groups: [EvidenceGroup] = []
        let text = NSMutableAttributedString(string: "")
        let body = pdfFont(11)
        let heading = pdfFont(14, bold: true)
        func add(_ value: String, bold: Bool = false) {
            guard ProPDFContent.filled(value) else { return }
            text.append(NSAttributedString(string: value + "\n", attributes: [
                .font: bold ? heading : body, .foregroundColor: UIColor.black
            ]))
        }
        func fields(_ values: [String: String], kind: ProReportKind) {
            for key in values.keys.sorted() {
                guard let value = values[key], !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { continue }
                if key == "result" && kind == .firestop { add(words(finalizedRecord ? 0 : 1)); continue }
                let displayed = kind == .moisture && ["method", "unit", "purpose", "scope"].contains(key) ? label(value, kind: kind) : value
                add(label(key, kind: kind) + ": " + displayed)
            }
        }
        func evidence(_ files: [ProAttachment]?, title: String, pins: [ProPlanPin] = [], targets: [ProPlanTarget] = []) {
            let files = (files ?? []).filter { $0.kind != .signature }
            guard !files.isEmpty else { return }
            let groupNumber = groups.count + 1
            groups.append(EvidenceGroup(title: "#"+String(groupNumber)+" · "+title, files: files, pins: pins, targets: targets))
            add(words(2) + " #" + String(groupNumber) + ": " + title + " (" + String(files.count) + ")")
            // Full captions belong to the flowing text; compact image labels may not fit them.
            for (index, item) in files.enumerated() {
                let caption = [ProL10n.text(item.kind.title,language:language),item.caption].filter{!$0.isEmpty}.joined(separator:" · ")
                add(String(groupNumber)+"."+String(index+1)+" · "+caption)
            }
        }
        for r in reports {
            add(reportTitle(r.kind), bold: true)
            let reportProfile = r.profileSnapshot ?? ProProfile()
            let reportOptions = r.pdfOptions ?? ProPDFOptions()
            for key in ProProfile.fields where reportOptions.visibleFields.contains(key) && (r.id != draft.id || options.placements?[key] == nil) {
                let value = reportProfile.value(key)
                if let line=ProPDFContent.field(ProL10n.text(ProProfile.label(key),language:language),value) { add(line) }
            }
            // A current review binds the rendered record to its documented evidence.
            if finalizedRecord, let review = r.review, ProReviewPolicy.current(r) {
                add(words(3) + ": " + review.inspector)
                if draft.kind == .finalReport { add(words(4) + ": " + r.id.uuidString + " · SHA-256: " + review.fingerprint) }
                let format = DateFormatter()
                format.locale = Locale(identifier: language)
                format.dateStyle = .medium
                format.timeStyle = .short
                add(format.string(from: review.date))
            }
            for (key,value) in [("Customer",r.customer),("Site",r.site),("Inspector",r.inspector),("Notes",r.notes)] {
                if let line=ProPDFContent.field(ProL10n.text(key,language:language),value) { add(line) }
            }
            if finalizedRecord && r.kind == .freeform {
                add(r.projectFields["Title"] ?? "", bold: true)
                add(r.projectFields["Content"] ?? "")
            } else {
                fields(r.projectFields, kind: r.kind)
            }
            for m in r.materials ?? [] where ProPDFContent.material(m) {
                add(ProL10n.text("Material", language: language) + ": " + ProL10n.category(m.category, language: language), bold: true)
                add([m.surface, m.manufacturer, m.product, m.batch, m.notes].filter(ProPDFContent.filled).joined(separator: " · "))
            }
            evidence(r.evidenceFiles, title: reportTitle(r.kind) + " · " + r.site, pins: r.validPlanPins, targets: r.planTargets)
            for entry in r.fireEntries where finalizedRecord || ProPDFContent.evidence(entry,ignoringDefaults:["result":"pending"]) {
                add(label("entry", kind: .firestop) + " F" + String(entry.number), bold: true)
                fields(entry.values, kind: .firestop)
                let issues = ProFireEvidence.issues(entry, site: r.site, inspector: r.inspector)
                for issue in issues { add(words(5) + ": " + label(issue, kind: .firestop)) }
                evidence(entry.evidenceFiles, title: r.site + " · " + label("entry", kind: .firestop) + " F" + String(entry.number))
            }
            for point in r.moisturePoints where finalizedRecord || ProPDFContent.point(point) {
                let name = label("point", kind: .moisture) + " M" + String(point.number)
                add(name, bold: true)
                fields(point.values, kind: .moisture)
                evidence(point.evidenceFiles, title: r.site + " · " + name)
                for reading in point.readings where finalizedRecord || ProPDFContent.evidence(reading,ignoringDefaults:["method":"surface","unit":"index"]) {
                    let title = name + " · " + label("reading", kind: .moisture) + " " + String(reading.number)
                    add(title, bold: true)
                    fields(ProMoistureMath.projected(reading.values), kind: .moisture)
                    for issue in ProMoistureEvidence.issues(reading.values) { add(words(5) + ": " + label(issue, kind: .moisture)) }
                    if ProMoistureMath.isCalculated(reading.values["method"] ?? "") { add(words(6)) }
                    evidence(reading.evidenceFiles, title: r.site + " · " + title)
                }
            }
            add(" ")
        }
        let framesetter = CTFramesetterCreateWithAttributedString(text as CFAttributedString)
        func countPages() throws -> Int {
            let framePath = CGPath(rect: CGRect(x: content.minX, y: page.height - content.maxY,
                                               width: content.width, height: content.height), transform: nil)
            var offset = 0
            var total = 0
            while offset < text.length {
                let frame = CTFramesetterCreateFrame(framesetter, CFRange(location: offset, length: 0), framePath, nil)
                let length = CTFrameGetVisibleStringRange(frame).length
                guard length > 0 else { throw CocoaError(.fileWriteUnknown) }
                offset += length
                total += 1
                guard total <= 200 else { throw CocoaError(.fileWriteOutOfSpace) }
            }
            for group in groups {
                var photos = 0
                func flush() {
                    total += ProPDFOptions.pageCount(forPhotos: photos, capacity: options.capacity)
                    photos = 0
                }
                for item in group.files {
                    switch item.kind {
                    case .plan:
                        flush()
                        let bytes = try ProAttachmentStore.read(item)
                        guard let plan = PDFDocument(data: bytes), !plan.isLocked, plan.pageCount > 0 else {
                            throw CocoaError(.fileReadCorruptFile)
                        }
                        total += plan.pageCount
                    case .signature:
                        flush()
                        total += 1
                    default:
                        photos += 1
                    }
                    guard total <= 200 else { throw CocoaError(.fileWriteOutOfSpace) }
                }
                flush()
                guard total <= 200 else { throw CocoaError(.fileWriteOutOfSpace) }
            }
            if finalizedRecord {
                for record in reports where ProReviewPolicy.current(record) {
                    if record.id == draft.id && positionedSignature != nil { continue }
                    if (record.evidenceFiles ?? []).contains(where: { $0.kind == .signature }) { total += 1 }
                }
            }
            guard (1...200).contains(total) else { throw CocoaError(.fileWriteOutOfSpace) }
            return total
        }
        let totalPages = try countPages()
        let renderer = UIGraphicsPDFRenderer(bounds: page)
        var failure: Error?
        var number = 0
        let data = renderer.pdfData { context in
            func begin() -> Bool {
                guard number < 200 else { failure = CocoaError(.fileWriteOutOfSpace); return false }
                context.beginPage()
                UIColor.white.setFill(); UIRectFill(page)
                UIColor.black.setFill()
                number += 1
                let style: [NSAttributedString.Key: Any] = [.font: pdfFont(12, bold: true), .foregroundColor: UIColor.darkGray]
                let pageLabel = finalizedRecord ? reportTitle(draft.kind) : ProDraftMark.text(language)
                (pageLabel as NSString).draw(in: CGRect(x: 36, y: 25, width: page.width - 155, height: 36), withAttributes: style)
                if finalizedRecord && draft.kind != .freeform {
                    (words(7) as NSString).draw(in: CGRect(x: 36, y: 83, width: page.width - 72, height: 15), withAttributes: [.font: pdfFont(9), .foregroundColor: UIColor.darkGray])
                }
                if options.showHeader && options.placements?["header"] == nil { (profile.header as NSString).draw(in: CGRect(x: 36, y: 51, width: page.width - 160, height: 32), withAttributes: [.font: body, .foregroundColor: UIColor.black]) }
                if options.showLogo && options.placements?["logo"] == nil, let logo = profile.logo {
                    do {
                        guard let image = UIImage(data: try ProAttachmentStore.read(logo)), image.size.width > 0, image.size.height > 0 else { throw CocoaError(.fileReadCorruptFile) }
                        let factor = min(80 / image.size.width, 48 / image.size.height)
                        image.draw(in: CGRect(x: page.width - 116, y: 28, width: image.size.width * factor, height: image.size.height * factor))
                    } catch { failure = error; return false }
                }
                if options.showFooter && options.placements?["footer"] == nil { (profile.footer as NSString).draw(in: CGRect(x: 36, y: page.height - 65, width: page.width - 72, height: 30), withAttributes: [.font: body, .foregroundColor: UIColor.black]) }
                if options.showPageNumbers { ((ProPDFOptions.pageLabel(number, total: totalPages)) as NSString).draw(at: CGPoint(x: 36, y: page.height - 30), withAttributes: style) }
                for bottom in [false,true] {
                    for right in [false,true] {
                        let x=right ? baseContent.maxX-columnWidth : baseContent.minX
                        var y=bottom ? content.maxY : baseContent.minY
                        for item in bands where item.placement.bottom==bottom && item.placement.right==right && item.placement.pages.visible(number,totalPages) {
                            if let image=item.image {
                                let factor=min(columnWidth/image.size.width,48/image.size.height)
                                let w=image.size.width*factor,h=image.size.height*factor
                                image.draw(in:CGRect(x:right ? x+columnWidth-w : x,y:y,width:w,height:h))
                            }
                            if !item.text.isEmpty {
                                let style=NSMutableParagraphStyle();style.alignment=right ? .right : .left
                                let shift:CGFloat=item.image == nil ? 0 : 52
                                (item.text as NSString).draw(with:CGRect(x:x,y:y+shift,width:columnWidth,height:item.height-shift),options:[.usesLineFragmentOrigin,.usesFontLeading],attributes:[.font:bandFont,.foregroundColor:UIColor.black,.paragraphStyle:style],context:nil)
                            }
                            y+=item.height
                        }
                    }
                }
                return true
            }
            var offset = 0
            while offset < text.length && failure == nil {
                guard begin() else { return }
                let cg = context.cgContext
                cg.saveGState()
                cg.textMatrix = .identity
                cg.setFillColor(UIColor.black.cgColor)
                cg.setTextDrawingMode(.fill)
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
                (caption as NSString).draw(in: CGRect(x:content.minX,y:content.minY,width:content.width,height:65), withAttributes: [.font: body, .foregroundColor: UIColor.black])
                let target = CGRect(x:content.minX,y:content.minY+70,width:content.width,height:content.height-78)
                guard image.size.width > 0, image.size.height > 0 else { failure = CocoaError(.fileReadCorruptFile); return }
                let scale = min(target.width / image.size.width, target.height / image.size.height)
                let size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                image.draw(in: CGRect(x: target.midX - size.width / 2, y: target.midY - size.height / 2, width: size.width, height: size.height))
            }
            for group in groups {
                var photos: [(UIImage, String)] = []
                func flushPhotos() {
                    guard !photos.isEmpty, failure == nil, begin() else { return }
                    let n = options.columns
                    let gap: CGFloat = 9
                    let width = (content.width - CGFloat(n - 1) * gap) / CGFloat(n)
                    let rows = options.rows
                    let height = (content.height - CGFloat(rows - 1) * gap) / CGFloat(rows)
                    for (index, photo) in photos.enumerated() {
                        let x = content.minX + CGFloat(index % n) * (width + gap)
                        let y = content.minY + CGFloat(index / n) * (height + gap)
                        let area = CGRect(x: x, y: y, width: width, height: height - 46)
                        let image = photo.0
                        guard image.size.width > 0, image.size.height > 0 else { failure = CocoaError(.fileReadCorruptFile); return }
                        let factor = min(area.width / image.size.width, area.height / image.size.height)
                        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
                        image.draw(in: CGRect(x: area.midX - size.width / 2, y: area.midY - size.height / 2, width: size.width, height: size.height))
                        (photo.1 as NSString).draw(in: CGRect(x: x, y: area.maxY + 2, width: width, height: 44), withAttributes: [.font: pdfFont(9), .foregroundColor: UIColor.black])
                    }
                    photos.removeAll()
                }
                for (fileIndex,item) in group.files.enumerated() {
                    guard failure == nil else { return }
                    do {
                        let bytes = try ProAttachmentStore.read(item)
                        let groupNumber = group.title.split(separator:" ").first.map(String.init) ?? "#"
                        let caption = [groupNumber+"."+String(fileIndex+1), ProL10n.text(item.kind.title, language: language), item.caption].filter { !$0.isEmpty }.joined(separator: " · ")
                        if item.kind == .plan {
                            flushPhotos()
                            guard let plan = PDFDocument(data: bytes), !plan.isLocked, plan.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
                            for index in 0..<plan.pageCount {
                                guard failure == nil else { return }
                                guard let planPage = plan.page(at: index) else { throw CocoaError(.fileReadCorruptFile) }
                                let original = ProPlanImage.image(planPage)
                                let marks = group.pins.filter { $0.planID == item.id && $0.page == index }
                                let image = marks.isEmpty ? original : ProPlanImage.marked(original, pins: marks, targets: group.targets)
                                imagePage(image, caption: caption + " · " + String(index + 1))
                            }
                        } else {
                            guard let image = UIImage(data: bytes) else { throw CocoaError(.fileReadCorruptFile) }
                            if item.kind == .signature {
                                flushPhotos()
                                guard let cg = image.cgImage else { throw CocoaError(.fileReadCorruptFile) }
                                imagePage(UIImage(cgImage: try SignatureRaster.whiteBackground(cg), scale: image.scale, orientation: image.imageOrientation), caption: caption)
                            } else {
                                let output: UIImage
                                if options.resolvedPhotoQuality < 100 {
                                    guard let compressed = image.jpegData(compressionQuality: CGFloat(options.resolvedPhotoQuality) / 100),
                                          let decoded = UIImage(data: compressed) else { throw CocoaError(.fileReadCorruptFile) }
                                    output = decoded
                                } else { output = image }
                                photos.append((output, caption))
                                if photos.count == options.capacity { flushPhotos() }
                            }
                        }
                    } catch { failure = error; return }
                }
                flushPhotos()
            }
            // Only a signature explicitly attached to the reviewed record is included.
            // Profile signatures are never inserted automatically.
            if finalizedRecord {
                for record in reports where ProReviewPolicy.current(record) {
                    if record.id == draft.id && positionedSignature != nil { continue }
                    guard let signature = (record.evidenceFiles ?? []).first(where: { $0.kind == .signature }) else { continue }
                    do {
                        guard let image = UIImage(data: try ProAttachmentStore.read(signature)) else { throw CocoaError(.fileReadCorruptFile) }
                        guard let cg = image.cgImage else { throw CocoaError(.fileReadCorruptFile) }
                        imagePage(UIImage(cgImage: try SignatureRaster.whiteBackground(cg), scale: image.scale, orientation: image.imageOrientation), caption: reportTitle(record.kind) + " · " + ProL10n.text("Signature", language: language) + " · " + record.inspector + " · " + words(8))
                    } catch { failure = error; return }
                }
            }
        }
        if let failure { throw failure }
        guard !data.isEmpty, data.count <= 64 * 1024 * 1024 else { throw CocoaError(.fileWriteOutOfSpace) }
        guard number == totalPages, let pdf = PDFDocument(data: data), pdf.pageCount == totalPages else {
            throw CocoaError(.fileWriteUnknown)
        }
        return data
    }
}
