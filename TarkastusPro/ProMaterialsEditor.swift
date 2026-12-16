import SwiftUI

struct ProMaterialsEditor: View {
    @Binding var materials: [ProMaterialEntry]
    var body: some View {
        ForEach($materials) { $material in
            let id = material.id
            let title = [ProL10n.category(material.category), material.manufacturer, material.product].filter { !$0.isEmpty }.joined(separator: " · ")
            NavigationLink {
                ProMaterialEditor(material: $material, allMaterials: $materials)
            } label: {
                VStack(alignment: .leading) {
                    Text(ProL10n.category(material.category))
                    Text([material.manufacturer, material.product].filter { !$0.isEmpty }.joined(separator: " ")).font(.caption)
                }
            }
            .modifier(ProConfirmedRemoval(title: title) { materials.removeAll { $0.id == id } })
        }
        Button("Add material") { materials.append(ProMaterialEntry()) }
    }
}

struct ProMaterialEditor: View {
    @Binding var material: ProMaterialEntry
    @Binding var allMaterials: [ProMaterialEntry]
    @EnvironmentObject private var premium: ProPremium
    private var allowedManufacturers: [String] {
        ProCatalog.manufacturers(for: material.category).filter {
            ProMaterialFamily.allowed($0, category: material.category, items: allMaterials, excluding: material.id)
        }
    }
    private var familyAllowed: Bool {
        ProMaterialFamily.allowed(material.manufacturer, category: material.category, items: allMaterials, excluding: material.id)
    }
    var body: some View {
        Form {
            Picker("Category", selection: Binding(get: { material.category }, set: { category in
                material.category = category
                material.manufacturer = ""
                material.product = ""
                material.batch = ""
            })) {
                ForEach(ProCatalog.categories.indices, id: \.self) { i in
                    Text(ProL10n.category(ProCatalog.categories[i].0)).tag(ProCatalog.categories[i].0)
                }
            }
            TextField("Surface / location", text: $material.surface)
            TextField("Manufacturer", text: Binding(get: { material.manufacturer }, set: { name in
                if material.manufacturer != name { material.manufacturer = name; material.product = ""; material.batch = "" }
            }))
            if premium.hasPremium {
                Menu("Choose manufacturer") {
                    ForEach(allowedManufacturers, id: \.self) { name in
                        Button(name) {
                            guard premium.hasPremium, allowedManufacturers.contains(name) else { return }
                            material.manufacturer = name; material.product = ""; material.batch = ""
                        }
                    }
                }.disabled(!premium.hasPremium || allowedManufacturers.isEmpty)
            }
            TextField("Product", text: Binding(get: { material.product }, set: { name in
                if material.product != name { material.product = name; material.batch = "" }
            }))
            if premium.hasPremium {
                Menu("Choose product") {
                    ForEach(ProCatalog.products(for: material.category, manufacturer: material.manufacturer), id: \.self) { name in
                        Button(name) {
                            guard premium.hasPremium, familyAllowed,
                                  ProCatalog.products(for: material.category, manufacturer: material.manufacturer).contains(name) else { return }
                            material.product = name; material.batch = ""
                        }
                    }
                }.disabled(!premium.hasPremium || !familyAllowed || ProCatalog.products(for: material.category, manufacturer: material.manufacturer).isEmpty)
            }
            if !premium.hasPremium { Label("Premium", systemImage: "crown") }
            if !familyAllowed && ProMaterialFamily.categories.contains(material.category) {
                Label("Verify waterproofing system compatibility", systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange).font(.footnote)
            }
            TextField("Batch", text: $material.batch)
            TextField("Notes", text: $material.notes, axis: .vertical)
            Text("Catalogue entries are reference names only. Check current manufacturer instructions and system suitability.").font(.footnote)
        }.navigationTitle("Material")
    }
}
