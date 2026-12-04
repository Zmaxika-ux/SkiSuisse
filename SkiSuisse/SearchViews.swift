import SwiftUI

struct SearchView: View {
    @EnvironmentObject var store: SkiStore
    @Environment(\.dismiss) private var dismiss
    let onPick: (SkiArea) -> Void

    @State private var query = ""
    @State private var region: String?
    @State private var sort = 0

    private var results: [SkiArea] {
        var list = store.areas
        if let region { list = list.filter { $0.region == region } }
        if !query.isEmpty {
            list = list.filter {
                $0.name.localizedCaseInsensitiveContains(query)
                    || ($0.locality ?? "").localizedCaseInsensitiveContains(query)
                    || ($0.region ?? "").localizedCaseInsensitiveContains(query)
            }
        }
        switch sort {
        case 1: return list.sorted { ($0.maxE ?? 0) > ($1.maxE ?? 0) }
        case 2: return list.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        default: return list
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(results) { a in
                        Button { onPick(a) } label: { AreaRow(area: a) }
                            .buttonStyle(.plain)
                    }
                } header: {
                    Text("\(results.count) stations")
                }
            }
            .listStyle(.plain)
            .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Zermatt, Verbier, Laax…")
            .navigationTitle("Stations suisses")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Fermer") { dismiss() }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Picker("Trier", selection: $sort) {
                            Text("Plus de kilomètres").tag(0)
                            Text("Plus haute altitude").tag(1)
                            Text("Nom (A–Z)").tag(2)
                        }
                        Divider()
                        Picker("Canton", selection: $region) {
                            Text("Toute la Suisse").tag(String?.none)
                            ForEach(store.regions, id: \.self) { r in
                                Text(r).tag(String?.some(r))
                            }
                        }
                    } label: {
                        Image(systemName: region == nil ? "line.3.horizontal.decrease.circle"
                                                        : "line.3.horizontal.decrease.circle.fill")
                    }
                }
            }
        }
    }
}

struct AreaRow: View {
    let area: SkiArea
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 9)
                    .fill(area.downhillKm > 0 ? Color.red : LineCategory.nordic.color)
                Image(systemName: area.downhillKm > 0 ? "figure.skiing.downhill" : "figure.skiing.crosscountry")
                    .foregroundStyle(.white)
            }
            .frame(width: 40, height: 40)

            VStack(alignment: .leading, spacing: 3) {
                Text(area.name).font(.body.weight(.medium)).lineLimit(2)
                if !area.subtitle.isEmpty {
                    Text(area.subtitle).font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                HStack(spacing: 4) {
                    ForEach([Difficulty.easy, .intermediate, .advanced], id: \.self) { d in
                        if area.count(d) > 0 {
                            Circle().fill(LineCategory(difficulty: d).color).frame(width: 8, height: 8)
                            Text("\(area.count(d))").font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 3) {
                Text(area.downhillKm > 0 ? Fmt.km(area.downhillKm) : Fmt.km(area.nordicKm))
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                Text("\(area.liftCount) remontées").font(.caption).foregroundStyle(.secondary)
                if let m = area.maxE {
                    Text("↑ \(Int(m.rounded())) m").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}

struct FiltersView: View {
    @EnvironmentObject var store: SkiStore
    @Environment(\.dismiss) private var dismiss

    private let alpine: [LineCategory] = [.novice, .easy, .intermediate, .advanced, .expert, .freeride, .unknown]
    private let other: [LineCategory] = [.lift, .nordic, .sled, .tour]

    var body: some View {
        NavigationStack {
            List {
                Section("Ski alpin") { ForEach(alpine) { row($0) } }
                Section("Autres") { ForEach(other) { row($0) } }
                Section {
                    Button("Tout afficher") { store.visible = Set(LineCategory.allCases) }
                    Button("Par défaut") { store.visible = LineCategory.defaultVisible }
                }
                Section {
                    Text("Touche une piste ou une remontée sur la carte pour voir sa fiche. Incline la carte à deux doigts pour la vue 3D.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Affichage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("OK") { dismiss() }.bold() }
            }
        }
    }

    private func row(_ c: LineCategory) -> some View {
        Toggle(isOn: Binding(get: { store.visible.contains(c) }, set: { _ in store.toggle(c) })) {
            HStack(spacing: 12) {
                Capsule()
                    .fill(c.color)
                    .frame(width: 26, height: 6)
                    .overlay(Capsule().stroke(.secondary.opacity(0.4), lineWidth: 0.5))
                Text(c.label)
            }
        }
    }
}
