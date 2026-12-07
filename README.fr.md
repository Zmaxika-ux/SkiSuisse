# 🏔️ Ski Suisse : carte 3D des pistes de ski suisses

**Toutes les pistes et remontées mécaniques de Suisse sur une carte 3D en relief, pour iPhone, Android et Windows.**

🌐 **Site web : [zmaxika-ux.github.io/SkiSuisse](https://zmaxika-ux.github.io/SkiSuisse/)** · 🇬🇧 [English version](README.md)

487 stations, environ 12 000 pistes et 2 800 remontées : Zermatt, Verbier, Laax, Davos, Saas-Fee, St. Moritz, les 4 Vallées… Touche une piste pour voir sa longueur, son dénivelé, sa pente et son profil.

![Aperçu de l'app Ski Suisse](docs/apercu.png)

## 📲 Télécharger

| Plateforme | Fichier | Installation |
|---|---|---|
| **Android** (8 et plus) | [SkiSuisse.apk](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.apk) | Ouvre le fichier sur ton téléphone, autorise « applis inconnues », puis « Installer quand même » |
| **iPhone** (iOS 17 et plus) | [SkiSuisse.ipa](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.ipa) | Avec [AltStore](https://altstore.io) : My Apps → **+** → choisis le fichier |
| **Windows** (10 et 11, 64 bits) | [SkiSuisse.exe](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.exe) | Double-clique sur le fichier. Si Windows affiche « Windows a protégé votre ordinateur » : **Informations complémentaires** → **Exécuter quand même** |

Toutes les versions sont dans les [Releases](https://github.com/Zmaxika-ux/SkiSuisse/releases).

## ✨ Fonctionnalités

- **Carte 3D en relief** de toute la Suisse : incline et tourne la carte à deux doigts
- **Pistes colorées selon le balisage suisse** : bleue, rouge, noire, itinéraire (orange) ; remontées en jaune pointillé
- **Fiche piste** : longueur, dénivelé, pente moyenne et maximale, altitudes de départ et d'arrivée, profil, damage, éclairage de nuit, enneigement artificiel
- **Fiche remontée** : type (télésiège, télécabine, téléphérique…), débit, durée, vitesse, places, gares aval et amont
- **Fiche station** : kilomètres par couleur, nombre de remontées, altitudes, liste de toutes les pistes et remontées
- **État des pistes en direct** : panneau lumineux comme au pied des pistes, avec un point vert (ouverte) ou rouge (fermée) sur chaque piste et remontée, dates de la saison et lien vers les horaires de la station (89 stations suisses)
- **Webcams** de la station dans sa fiche (si la clé Windy est configurée)
- **Recherche** par nom ou par canton, tri par kilomètres ou par altitude
- **Filtres** : pistes alpines par couleur, ski de fond, luge, randonnée
- **Fonds de carte** : satellite (iPhone, Android et Windows) ; carte d'hiver et carte d'été swisstopo (Android et Windows)
- **5 langues** : français, allemand, italien, romanche et anglais, au choix dans les réglages (⚙️)
- **Donner son avis** : un bouton dans les réglages ouvre l'app mail avec un message prêt à envoyer
- **Liquid Glass** sur iPhone (iOS 26) : barre de recherche, boutons et cartes en verre, avec un repli flouté sur les iOS plus anciens
- **Données des pistes intégrées** : pas besoin de réseau pour les fiches (le fond de carte, l'état en direct et les webcams, eux, se chargent par internet)

## 🛠️ Compiler soi-même

### iPhone (SwiftUI + MapKit) : dossier racine

- **Sans Mac** : chaque modification du dépôt lance automatiquement le build GitHub Actions (onglet **Actions**), qui compile l'`.ipa` et l'`.apk`. Quand il est vert ✅, télécharge-les dans **Artifacts**.
- **Avec un Mac** (Xcode 16 ou plus) : ouvre `SkiSuisse.xcodeproj`, choisis ton Team et un Bundle Identifier unique dans *Signing & Capabilities*, branche l'iPhone et clique sur ▶︎. Ou lance `./make_ipa.sh` pour obtenir un `.ipa` non signé, à installer avec AltStore.

### Android (WebView + MapLibre GL JS) : dossier `android/`

```bash
cd android
ANDROID_HOME=~/Android/Sdk ./build.sh
```

Il faut un JDK 17 ou plus récent, plus les build-tools 35 et la plateforme android-35 du SDK Android. Pour tester l'interface dans un navigateur : `cd android/assets && python3 -m http.server`.

### Windows (WebView2) : dossier `windows/`

```bash
dotnet publish windows/SkiSuisse.Windows.csproj -c Release -o dist
```

Il faut le SDK .NET 10. Le résultat est un seul fichier, `dist/SkiSuisse.exe`, qui contient l'app web d'Android (`android/assets`) et s'affiche dans WebView2, le moteur d'Edge présent sur Windows 10 et 11.

### Publier une nouvelle version

1. **Releases** → **Draft a new release** → **Choose a tag** → tape par exemple `v0.2.0` → **Create new tag**.
2. Écris les notes de version, puis **Publish release**.
3. GitHub Actions compile l'iPhone, l'Android et Windows (environ 6 min) et ajoute tout seul `SkiSuisse.ipa`, `SkiSuisse.apk` et `SkiSuisse.exe` à la release. Si une plateforme échoue, la release reçoit quand même les autres : relance le job raté dans **Actions** pour la compléter.

La signature Android utilise les secrets `ANDROID_KEYSTORE_BASE64` et `ANDROID_KEYSTORE_PASSWORD` du dépôt (Settings → Secrets and variables → Actions). Sans eux, l'APK est signé avec une clé temporaire et ne peut pas remplacer une version déjà installée.

Les webcams utilisent l'API [Windy Webcams](https://api.windy.com/webcams) : crée une clé gratuite sur [api.windy.com/keys](https://api.windy.com/keys) et ajoute-la dans le secret `WINDY_API_KEY`. Sans ce secret, l'app fonctionne normalement mais n'affiche pas de webcams.

Le bouton « Donner mon avis » envoie les messages à l'adresse du secret `FEEDBACK_EMAIL`. Sans ce secret, le bouton n'apparaît pas.

L'app iPhone se compile avec Xcode 26 (runner `macos-26`) pour le Liquid Glass ; elle tourne toujours dès iOS 17.

### Mettre à jour les données des pistes

```bash
mkdir data && cd data
for f in ski_areas runs lifts; do curl -O https://tiles.openskimap.org/geojson/$f.geojson; done
cd ..
python3 update_data.py data SkiSuisse/swiss_ski.json
cp SkiSuisse/swiss_ski.json android/assets/
python3 liftradar_ids.py SkiSuisse/swiss_ski.json android/assets/swiss_ski.json
```

`liftradar_ids.py` relie chaque station à sa fiche [LiftRadar](https://liftradar.eu) (par le nom et la position), pour l'état des pistes en direct.

Le fichier mondial `runs.geojson` pèse environ 850 Mo. Les données actuelles datent du 4 décembre 2026.

## 📁 Structure

| Chemin | Rôle |
|---|---|
| `SkiSuisse/SkiMapView.swift` | Carte MapKit 3D, dessin des pistes, détection du toucher |
| `SkiSuisse/SkiStore.swift` | Chargement des données, sélection, mouvements de caméra |
| `SkiSuisse/DetailViews.swift` | Fiches station, piste (avec profil) et remontée |
| `SkiSuisse/LiveViews.swift` | État des pistes en direct (panneau lumineux) et webcams |
| `SkiSuisse/SearchViews.swift` | Recherche et filtres |
| `SkiSuisse/SettingsViews.swift` | Réglages (langue, avis), traductions `L()`, styles Liquid Glass |
| `SkiSuisse/Models.swift` | Modèles, couleurs, calculs de pente |
| `android/src/…/MainActivity.java` | Activité Android, WebView, position |
| `android/assets/app.js` | Carte MapLibre 3D, fiches, recherche (Android et Windows) |
| `windows/Program.cs` | Fenêtre Windows qui affiche l'app web |
| `update_data.py` | Extraction des données suisses depuis OpenSkiMap |
| `liftradar_ids.py` | Lien entre les stations et LiftRadar (état en direct) |
| `i18n_strings.py` | Toutes les traductions ; génère `i18n.json` pour l'iPhone et pour Android/Windows |
| `.github/workflows/main.yml` | Build automatique iPhone, Android et Windows, publication des releases |

## 📜 Crédits et licences

- Pistes et remontées : © contributeurs [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), via [OpenSkiMap](https://openskimap.org)
- Fonds de carte Android et Windows : © [swisstopo](https://www.swisstopo.admin.ch) ; imagerie hors de Suisse : Esri, Maxar, Earthstar Geographics
- Relief Android et Windows : Mapzen / AWS Terrain Tiles ; carte iPhone : Apple Plans
- [MapLibre GL JS](https://maplibre.org) (BSD-3) ; police Open Sans (OFL)
- État des pistes en direct : [LiftRadar](https://liftradar.eu) (CC BY 4.0), d'après [infosnow.ch](https://infosnow.ch/) et les stations. Source non officielle : vérifie toujours auprès de la station
- Webcams : fournies par [windy.com](https://www.windy.com/)

## ⚖️ Licence

Le code est sous [licence MIT](LICENSE). Les données des pistes (`swiss_ski.json`) restent sous licence [ODbL](https://opendatacommons.org/licenses/odbl/) © contributeurs OpenStreetMap.
