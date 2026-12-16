import SwiftUI
import PhotosUI
import UIKit
import PDFKit
import UniformTypeIdentifiers
import ImageIO

struct ProEvidenceEditor: View {
    @Binding var files: [ProAttachment]?
    let kinds: [ProAttachmentKind]
    @State private var selection: [PhotosPickerItem] = []
    @State private var photoKind: ProAttachmentKind = .photo
    @State private var camera = false
    @State private var plans = false
    @State private var importingSignature = false
    @State private var signing = false
    @State private var busy = false
    @State private var error: String?
    @State private var preview: ProAttachment?
    @State private var removing: ProAttachment?

    var body: some View {
        Group {
            if kinds.contains(.before) || kinds.contains(.after) {
                Picker("Photo group", selection: $photoKind) {
                    Text("Before installation").tag(ProAttachmentKind.before)
                    Text("After installation").tag(ProAttachmentKind.after)
                }
                .onAppear { if photoKind == .photo { photoKind = .before } }
                .disabled(busy)
            }
            if kinds.contains(.photo) || kinds.contains(.before) || kinds.contains(.after) {
                PhotosPicker(selection: $selection, maxSelectionCount: 20, matching: .images) {
                    Label("Choose photos", systemImage: "photo.on.rectangle")
                }.disabled(busy)
                Button { camera = true } label: { Label("Take photo", systemImage: "camera") }
                    .disabled(busy || !UIImagePickerController.isSourceTypeAvailable(.camera))
            }
            if kinds.contains(.plan) {
                Button { importingSignature = false; plans = true } label: { Label("Import PDF plan", systemImage: "doc.badge.plus") }.disabled(busy)
            }
            if kinds.contains(.signature) {
                Button { signing = true } label: { Label("Draw signature", systemImage: "signature") }.disabled(busy)
                Button { importingSignature = true; plans = true } label: { Label("PNG", systemImage: "doc.badge.plus") }.disabled(busy)
                Text("Signature is stored as a draft image, not a certified digital signature.").font(.caption)
            }
            ForEach(files ?? []) { item in
                VStack(alignment: .leading) {
                    Button { preview = item } label: {
                        Label(item.kind.title, systemImage: item.kind == .plan ? "doc.richtext" : "photo")
                    }
                    TextField("Caption", text: Binding(get: {
                        files?.first(where: { $0.id == item.id })?.caption ?? ""
                    }, set: { value in
                        var next = files ?? []
                        if let index = next.firstIndex(where: { $0.id == item.id }) { next[index].caption = value; files = next }
                    }))
                    Button("Remove attachment", role: .destructive) { removing = item }.buttonStyle(.borderless)
                }
            }
            if busy { ProgressView("Importing…") }
            if let error { Text(error).font(.footnote).foregroundStyle(.red) }
        }
        .task(id: selection) {
            let items = selection
            guard !items.isEmpty, !busy else { return }
            let kind = effectivePhotoKind
            busy = true
            defer { selection = []; busy = false }
                for item in items {
                    do {
                        guard let data = try await item.loadTransferable(type: Data.self) else { throw CocoaError(.fileReadCorruptFile) }
                        try Task.checkCancellation()
                        try addPhoto(data, kind: kind)
                    } catch { if Task.isCancelled { return }; self.error = "One or more photos could not be imported: " + error.localizedDescription }
                }
        }
        .sheet(isPresented: $camera) {
            ProCameraCapture { image in
                camera = false
                guard let image, let data = image.jpegData(compressionQuality: 0.9) else { return }
                do { try addPhoto(data, kind: effectivePhotoKind) }
                catch { self.error = error.localizedDescription }
            }.ignoresSafeArea()
        }
        .sheet(isPresented: $signing) {
            ProSignatureDrawingView { data in
                do { try append(SignatureRaster.normalizedPNG(data), kind: .signature) }
                catch { self.error = error.localizedDescription }
            }
        }
        .fileImporter(isPresented: $plans, allowedContentTypes: importingSignature ? [.png] : [.pdf]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? -1
                guard size > 0, size <= ProAttachmentStore.maxBytes else { throw CocoaError(.fileReadTooLarge) }
                let data = try Data(contentsOf: url, options: .mappedIfSafe)
                guard data.count == size else { throw CocoaError(.fileReadCorruptFile) }
                if importingSignature {
                    try append(SignatureRaster.normalizedPNG(data), kind: .signature)
                    return
                }
                guard data.count <= ProAttachmentStore.maxBytes, let doc = PDFDocument(data: data), !doc.isLocked, doc.pageCount > 0 else { throw CocoaError(.fileReadCorruptFile) }
                try append(data, kind: .plan)
            } catch { self.error = error.localizedDescription }
        }
        .sheet(item: $preview) { item in ProAttachmentPreview(item: item) }
        .confirmationDialog("Remove attachment from this draft?", isPresented: Binding(get: { removing != nil }, set: { if !$0 { removing = nil } }), titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                if let item = removing { files = (files ?? []).filter { $0.id != item.id } }
                removing = nil
            }
        }
    }

    private var effectivePhotoKind: ProAttachmentKind {
        kinds.contains(photoKind) ? photoKind : (kinds.contains(.before) ? .before : .photo)
    }
    private func append(_ data: Data, kind: ProAttachmentKind) throws {
        guard (files ?? []).count < 100 || kind == .signature else { throw CocoaError(.fileWriteOutOfSpace) }
        let item = try ProAttachmentStore.write(data, kind: kind)
        var next = files ?? []
        if kind == .signature { next.removeAll { $0.kind == .signature } }
        next.append(item)
        files = next
    }
    private func addPhoto(_ data: Data, kind: ProAttachmentKind) throws {
        guard !data.isEmpty, data.count <= 100 * 1024 * 1024 else { throw CocoaError(.fileReadTooLarge) }
        guard let source = CGImageSourceCreateWithData(data as CFData, [kCGImageSourceShouldCache: false] as CFDictionary),
              let image = CGImageSourceCreateThumbnailAtIndex(source, 0, [
                kCGImageSourceCreateThumbnailFromImageAlways: true,
                kCGImageSourceCreateThumbnailWithTransform: true,
                kCGImageSourceThumbnailMaxPixelSize: 2400
              ] as CFDictionary),
              let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.85) else {
            throw CocoaError(.fileReadCorruptFile)
        }
        try append(jpeg, kind: kind)
    }
}

struct ProAttachmentPreview: View {
    let item: ProAttachment
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Group {
                if let data = try? ProAttachmentStore.read(item) {
                    if item.kind == .plan, let doc = PDFDocument(data: data) {
                        ProPDFView(document: doc)
                    } else if let image = UIImage(data: data) {
                        Image(uiImage: image).resizable().scaledToFit()
                    } else { Text("Unreadable attachment") }
                } else { Text("Attachment missing or damaged") }
            }
            .navigationTitle(item.kind.title)
            .toolbar { Button("Close") { dismiss() } }
        }
    }
}

struct ProPDFView: UIViewRepresentable {
    let document: PDFDocument
    func makeUIView(context: Context) -> PDFView {
        let view = PDFView()
        view.autoScales = true
        view.document = document
        return view
    }
    func updateUIView(_ uiView: PDFView, context: Context) {
        if uiView.document !== document { uiView.document = document }
    }
}
