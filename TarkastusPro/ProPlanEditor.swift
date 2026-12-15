import SwiftUI
import PDFKit
import UIKit

enum ProPlanImage {
    static func image(_ page: PDFPage) -> UIImage {
        page.thumbnail(of: CGSize(width: 1500, height: 1800), for: .mediaBox)
    }
    static func marked(_ image: UIImage, pins: [ProPlanPin], targets: [ProPlanTarget]) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: image.size, format: format).image { context in
            image.draw(at: .zero)
            let radius = max(13, min(image.size.width, image.size.height) * 0.023)
            for pin in pins where pin.valid {
                guard let target = targets.first(where: { $0.id == pin.id }) else { continue }
                let center = CGPoint(x: pin.x * image.size.width, y: pin.y * image.size.height)
                let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                UIColor.systemOrange.setFill()
                context.cgContext.fillEllipse(in: rect)
                UIColor.white.setStroke()
                context.cgContext.setLineWidth(2)
                context.cgContext.strokeEllipse(in: rect)
                let label = target.label as NSString
                let attrs: [NSAttributedString.Key: Any] = [.font: UIFont.boldSystemFont(ofSize: radius * 0.76), .foregroundColor: UIColor.black]
                let size = label.size(withAttributes: attrs)
                label.draw(at: CGPoint(x: center.x - size.width / 2, y: center.y - size.height / 2), withAttributes: attrs)
            }
        }
    }
}

struct ProPlanEditor: View {
    @Binding var draft: ProDraft
    @State private var selectedPlan: UUID?
    @State private var selectedTarget: UUID?
    @State private var pageIndex = 0
    @State private var zoom: CGFloat = 1
    @State private var document: PDFDocument?
    @State private var error: String?
    private var plans: [ProAttachment] { (draft.evidenceFiles ?? []).filter { $0.kind == .plan } }
    var body: some View {
        VStack(spacing: 10) {
            Picker("Plan", selection: $selectedPlan) {
                Text("Choose plan").tag(UUID?.none)
                ForEach(plans) { plan in Text(plan.caption.isEmpty ? "Plan " + String((plans.firstIndex(where: { $0.id == plan.id }) ?? 0) + 1) : plan.caption).tag(Optional(plan.id)) }
            }
            Picker("Mark", selection: $selectedTarget) {
                Text("Choose entry").tag(UUID?.none)
                ForEach(draft.planTargets) { item in Text(item.label).tag(Optional(item.id)) }
            }
            if let doc = document, let page = doc.page(at: pageIndex) {
                HStack {
                    Button { pageIndex -= 1 } label: { Image(systemName: "chevron.left") }.disabled(pageIndex == 0)
                    Spacer()
                    Text("\(pageIndex + 1) / \(doc.pageCount)")
                    Spacer()
                    Button { pageIndex += 1 } label: { Image(systemName: "chevron.right") }.disabled(pageIndex + 1 >= doc.pageCount)
                }.padding(.horizontal)
                Text("Choose an entry, then tap its location on the plan.").font(.footnote)
                let image = ProPlanImage.image(page)
                HStack {
                    Button { zoom = max(1, zoom - 0.5) } label: { Image(systemName: "minus.magnifyingglass") }.disabled(zoom <= 1)
                    Slider(value: $zoom, in: 1...4, step: 0.25)
                    Button { zoom = min(4, zoom + 0.5) } label: { Image(systemName: "plus.magnifyingglass") }.disabled(zoom >= 4)
                }.buttonStyle(.borderless)
                GeometryReader { geo in
                    let scale = min(geo.size.width / max(image.size.width, 1), geo.size.height / max(image.size.height, 1)) * zoom
                    let width = image.size.width * scale
                    let height = image.size.height * scale
                    ScrollView([.horizontal, .vertical]) {
                        ZStack {
                            Image(uiImage: image).resizable().frame(width: width, height: height)
                            ForEach(draft.validPlanPins.filter { $0.planID == selectedPlan && $0.page == pageIndex }) { pin in
                                Text(draft.planTargets.first(where: { $0.id == pin.id })?.label ?? "")
                                    .font(.caption.bold()).padding(6).background(.orange, in: Circle())
                                    .position(x: pin.x * width, y: pin.y * height)
                                    .allowsHitTesting(false)
                            }
                        }
                        .frame(width: width, height: height)
                        .clipped()
                        .contentShape(Rectangle())
                        .gesture(SpatialTapGesture().onEnded { value in
                            guard let target = selectedTarget, let plan = selectedPlan, width > 0, height > 0,
                                  CGRect(x: 0, y: 0, width: width, height: height).contains(value.location) else { return }
                            draft.setPlanPin(target: target, plan: plan, page: pageIndex,
                                             x: value.location.x / width, y: value.location.y / height)
                        })
                        .frame(minWidth: geo.size.width, minHeight: geo.size.height)
                    }
                }
                Button("Remove selected mark", role: .destructive) {
                    if let target = selectedTarget { draft.removePlanPin(target: target) }
                }.disabled(selectedTarget == nil)
            } else {
                Spacer()
                Text(error ?? "Import a PDF plan and add a firestop or measurement point first.").font(.footnote)
                Spacer()
            }
        }
        .padding()
        .navigationTitle("Plan marks")
        .onAppear {
            if selectedPlan == nil { selectedPlan = plans.first?.id }
            if selectedTarget == nil { selectedTarget = draft.planTargets.first?.id }
            load()
        }
        .onChange(of: selectedPlan) { _ in load() }
        .onChange(of: pageIndex) { _ in zoom = 1 }
    }
    private func load() {
        document = nil
        pageIndex = 0
        zoom = 1
        error = nil
        guard let plan = plans.first(where: { $0.id == selectedPlan }) else { return }
        do {
            guard let doc = PDFDocument(data: try ProAttachmentStore.read(plan)), !doc.isLocked, doc.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
            document = doc
        } catch { self.error = error.localizedDescription }
    }
}
