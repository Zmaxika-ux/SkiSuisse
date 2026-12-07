import SwiftUI
import UIKit

// MARK: - Langues
// Les traductions sont dans i18n.json (généré par i18n_strings.py, le même fichier que pour Android et Windows).
// La clé est le texte français ; {0}, {1}… sont remplacés par les valeurs.

enum Lang {
    static let key = "lang"
    static let all: [(code: String, name: String)] = [
        ("fr", "Français"), ("de", "Deutsch"), ("it", "Italiano"), ("rm", "Rumantsch"), ("en", "English")
    ]

    /// Langue de l'iPhone si l'app la connaît, sinon l'anglais
    static var systemDefault: String {
        for l in Locale.preferredLanguages {
            let c = String(l.prefix(2)).lowercased()
            if all.contains(where: { $0.code == c }) { return c }
        }
        return "en"
    }

    static var code: String { UserDefaults.standard.string(forKey: key) ?? systemDefault }

    static var locale: Locale {
        let ids = ["fr": "fr_CH", "de": "de_CH", "it": "it_CH", "rm": "rm_CH", "en": "en_GB"]
        return Locale(identifier: ids[code] ?? "fr_CH")
    }

    static let table: [String: [String: String]] = {
        guard let url = Bundle.main.url(forResource: "i18n", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let t = try? JSONDecoder().decode([String: [String: String]].self, from: data) else { return [:] }
        return t
    }()
}

/// Texte traduit dans la langue choisie. Exemple : L("Pistes ({0})", 12)
func L(_ fr: String, _ args: Any...) -> String {
    let c = Lang.code
    var s = c == "fr" ? fr : (Lang.table[fr]?[c] ?? fr)
    for (i, a) in args.enumerated() {
        s = s.replacingOccurrences(of: "{\(i)}", with: "\(a)")
    }
    return s
}

// MARK: - Liquid Glass (iOS 26), avec un repli « matériau » pour les iPhone plus anciens

extension View {
    @ViewBuilder
    func glassBackground<S: Shape>(_ shape: S) -> some View {
        if #available(iOS 26.0, *) {
            self.glassEffect(.regular.interactive(), in: shape)
        } else {
            self.background(.regularMaterial, in: shape)
                .shadow(color: .black.opacity(0.15), radius: 8, y: 3)
        }
    }

    @ViewBuilder
    func prominentButtonStyle() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    func secondaryButtonStyle() -> some View {
        if #available(iOS 26.0, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }
}

// MARK: - Réglages : langue, avis, à propos

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @AppStorage(Lang.key) private var langCode: String?
    @State private var message = ""
    @State private var noMailApp = false

    private var current: String { langCode ?? Lang.systemDefault }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    var body: some View {
        // La vue entière dépend de langCode : changer de langue la redessine aussitôt
        let _ = langCode
        NavigationStack {
            Form {
                Section(L("Langue")) {
                    ForEach(Lang.all, id: \.code) { l in
                        Button {
                            langCode = l.code
                        } label: {
                            HStack {
                                Text(l.name).foregroundStyle(.primary)
                                Spacer()
                                if l.code == current {
                                    Image(systemName: "checkmark").foregroundStyle(.red).fontWeight(.semibold)
                                }
                            }
                        }
                    }
                    if current == "rm" {
                        Text(L("Le romanche est traduit au mieux : signale-nous les erreurs !"))
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }

                if !Config.feedbackEmail.isEmpty {
                    Section {
                        Text(L("Une idée, un bug, une station qui manque ? Dis-le-nous !"))
                        ZStack(alignment: .topLeading) {
                            if message.isEmpty {
                                Text(L("Écris ton message ici…"))
                                    .foregroundStyle(.tertiary)
                                    .padding(.top, 8).padding(.leading, 5)
                            }
                            TextEditor(text: $message)
                                .frame(minHeight: 120)
                                .scrollContentBackground(.hidden)
                        }
                        Button {
                            sendFeedback()
                        } label: {
                            Label(L("Envoyer par e-mail"), systemImage: "envelope.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .prominentButtonStyle()
                        .tint(.red)
                        .controlSize(.large)
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                    } header: {
                        Text(L("Ton avis"))
                    } footer: {
                        Text(L("Ton app mail s'ouvre avec ton message : il ne reste qu'à l'envoyer."))
                    }
                }

                Section(L("À propos")) {
                    LabeledContent("Ski Suisse", value: L("Version {0}", version))
                    Text(L("Carte 3D des pistes de ski suisses. Données © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy."))
                        .font(.footnote).foregroundStyle(.secondary)
                }
            }
            .navigationTitle(L("Réglages"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L("OK")) { dismiss() }.bold()
                }
            }
            .alert(L("Aucune app mail n'est configurée. Écris-nous à {0}.", Config.feedbackEmail), isPresented: $noMailApp) {
                Button(L("OK"), role: .cancel) {}
            }
        }
    }

    private func sendFeedback() {
        let device = "\(UIDevice.current.model), iOS \(UIDevice.current.systemVersion)"
        let body = message.trimmingCharacters(in: .whitespacesAndNewlines)
            + "\n\n—\nSki Suisse \(version) · \(L("Appareil")) : \(device) · \(L("Langue")) : \(current)"
        var c = URLComponents()
        c.scheme = "mailto"
        c.path = Config.feedbackEmail
        c.queryItems = [URLQueryItem(name: "subject", value: L("Avis sur Ski Suisse")),
                        URLQueryItem(name: "body", value: body)]
        guard let url = c.url else { return }
        openURL(url) { accepted in
            if !accepted { noMailApp = true }
        }
    }
}
