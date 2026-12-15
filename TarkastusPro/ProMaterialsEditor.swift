import SwiftUI

struct ProMaterialsEditor: View {
    @Binding var materials: [ProMaterialEntry]
    var body: some View {
        ForEach($materials) { $material in
            NavigationLink {
                ProMaterialEditor(material: $material)
            } label: {
                VStack(alignment: .leading) {
                    Text(ProCatalog.categories.first(where: { $0.0 == material.category })?.1 ?? material.category)
                    Text([material.manufacturer, material.product].filter { !$0.isEmpty }.joined(separator: " ")).font(.caption)
                }
            }
        }
        Button("Add material") { materials.append(ProMaterialEntry()) }
    }
}

struct ProMaterialEditor: View {
    @Binding var material: ProMaterialEntry
    var body: some View {
        Form {
            Picker("Category", selection: Binding(get: { material.category }, set: { category in
                material.category = category
                material.manufacturer = ""
                material.product = ""
                material.batch = ""
            })) {
                ForEach(ProCatalog.categories.indices, id: \.self) { i in
                    Text(ProCatalog.categories[i].1).tag(ProCatalog.categories[i].0)
                }
            }
            TextField("Surface / location", text: $material.surface)
            TextField("Manufacturer", text: Binding(get: { material.manufacturer }, set: { name in
                if material.manufacturer != name { material.manufacturer = name; material.product = ""; material.batch = "" }
            }))
            Menu("Choose manufacturer") {
                ForEach(ProCatalog.manufacturers(for: material.category), id: \.self) { name in
                    Button(name) { material.manufacturer = name; material.product = ""; material.batch = "" }
                }
            }.disabled(ProCatalog.manufacturers(for: material.category).isEmpty)
            TextField("Product", text: Binding(get: { material.product }, set: { name in
                if material.product != name { material.product = name; material.batch = "" }
            }))
            Menu("Choose product") {
                ForEach(ProCatalog.products(for: material.category, manufacturer: material.manufacturer), id: \.self) { name in
                    Button(name) { material.product = name; material.batch = "" }
                }
            }.disabled(ProCatalog.products(for: material.category, manufacturer: material.manufacturer).isEmpty)
            TextField("Batch", text: $material.batch)
            TextField("Notes", text: $material.notes, axis: .vertical)
            Text("Catalogue entries are reference names only. Check current manufacturer instructions and system suitability.").font(.footnote)
        }.navigationTitle("Material")
    }
}
