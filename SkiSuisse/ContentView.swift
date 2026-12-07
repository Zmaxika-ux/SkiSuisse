import SwiftUI

@main
struct SkiSuisseApp: App {
    @StateObject private var store = SkiStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(store)
                .task { await store.load() }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject var store: SkiStore
    @State private var showSearch = false
    @State private var showFilters = false
    @State private var showSettings = false
    @AppStorage(Lang.key) private var langCode: String?
    @State private var showLocationAlert = false
    @Environment(\.openURL) private var openURL
    @State private var pendingArea: SkiArea?

    var body: some View {
        ZStack(alignment: .top) {
            SkiMapView(store: store)
                .ignoresSafeArea()

            VStack(spacing: 10) {
                searchBar
                HStack {
                    Spacer()
                    controls
                }
            }
            .padding(.horizontal, 12)
            .padding(.top, 4)
            .id(langCode) // nouvelle langue : les boutons sont redessinés

            if !store.loaded {
                loadingCard
                    .frame(maxHeight: .infinity, alignment: .center)
            }
        }
        .sheet(isPresented: $showSearch, onDismiss: {
            if let a = pendingArea {
                pendingArea = nil
                store.select(.area(a))
            }
        }) {
            SearchView { area in
                pendingArea = area
                showSearch = false
            }
            .environmentObject(store)
        }
        .sheet(isPresented: $showFilters) {
            FiltersView()
                .environmentObject(store)
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showSettings) {
            SettingsView()
        }
        .alert(L("Position désactivée"), isPresented: $showLocationAlert) {
            Button(L("Ouvrir les réglages")) {
                if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
            }
            Button(L("Annuler"), role: .cancel) {}
        } message: {
            Text(L("Pour te voir sur la carte, autorise Ski Suisse à utiliser ta position dans les réglages de l'iPhone."))
        }
        .onChange(of: store.selection?.id) { _, new in
            if new == nil { store.highlight(nil, nil) }
        }
        .sheet(item: $store.selection) { sel in
            SelectionSheet(selection: sel)
                .environmentObject(store)
                .presentationDetents([.fraction(0.38), .large])
                .presentationBackgroundInteraction(.enabled(upThrough: .fraction(0.38)))
                .presentationContentInteraction(.scrolls)
        }
    }

    private var searchBar: some View {
        Button { present { showSearch = true } } label: {
            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                Text(L("Rechercher une station"))
                    .foregroundStyle(.secondary)
                Spacer()
                Image(systemName: "figure.skiing.downhill")
                    .foregroundStyle(.red)
            }
            .font(.body)
            .padding(.horizontal, 16)
            .frame(height: 48)
            .contentShape(Capsule())
            .glassBackground(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!store.loaded)
    }

    private var controls: some View {
        VStack(spacing: 0) {
            Menu {
                Picker(L("Fond de carte"), selection: $store.mapStyle) {
                    ForEach(MapStyleChoice.allCases) { s in
                        Label(s.label, systemImage: s.symbol).tag(s)
                    }
                }
            } label: {
                controlIcon(store.mapStyle.symbol)
            }
            Divider().frame(width: 30)
            Button { present { showFilters = true } } label: { controlIcon("line.3.horizontal.decrease.circle") }
            Divider().frame(width: 30)
            Button {
                if store.locationRefused { present { showLocationAlert = true } } else { store.locateMe() }
            } label: { controlIcon("location.fill") }
            Divider().frame(width: 30)
            Button { store.resetView() } label: { controlIcon("arrow.down.right.and.arrow.up.left") }
            Divider().frame(width: 30)
            Button { present { showSettings = true } } label: { controlIcon("gearshape") }
        }
        .glassBackground(RoundedRectangle(cornerRadius: 23, style: .continuous))
    }

    /// Une seule feuille à la fois : on ferme la fiche ouverte avant d'en présenter une autre.
    private func present(_ action: @escaping () -> Void) {
        if store.selection != nil {
            store.selection = nil
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { action() }
        } else {
            action()
        }
    }

    private func controlIcon(_ name: String) -> some View {
        Image(systemName: name)
            .font(.system(size: 18, weight: .medium))
            .frame(width: 46, height: 46)
            .contentShape(Rectangle())
    }

    private var loadingCard: some View {
        VStack(spacing: 12) {
            if let err = store.loadError {
                Image(systemName: "exclamationmark.triangle.fill").font(.largeTitle).foregroundStyle(.orange)
                Text(err).multilineTextAlignment(.center)
            } else {
                ProgressView()
                Text(L("Chargement des pistes suisses…"))
                    .font(.subheadline)
            }
        }
        .padding(24)
        .glassBackground(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }
}

struct SelectionSheet: View {
    let selection: SkiSelection

    var body: some View {
        NavigationStack {
            switch selection {
            case .area(let a): AreaDetailView(area: a)
            case .run(let r): RunDetailView(run: r)
            case .lift(let l): LiftDetailView(lift: l)
            }
        }
    }
}
