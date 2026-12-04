# 🏔️ Ski Suisse : carte 3D des pistes de ski suisses

**Toutes les pistes et remontées mécaniques de Suisse sur une carte 3D en relief, pour iPhone et Android.**

487 stations, environ 12 000 pistes et 2 800 remontées : Zermatt, Verbier, Laax, Davos, Saas-Fee, St. Moritz, les 4 Vallées… Touche une piste pour voir sa longueur, son dénivelé, sa pente et son profil.

![Aperçu de l'app Ski Suisse](docs/apercu.png)

## 📲 Télécharger

| Plateforme | Fichier | Installation |
|---|---|---|
| **Android** (8 et plus) | [SkiSuisse.apk](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.apk) | Ouvre le fichier sur ton téléphone, autorise « applis inconnues », puis « Installer quand même » |
| **iPhone** (iOS 17 et plus) | [SkiSuisse.ipa](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.ipa) | Avec [AltStore](https://altstore.io) : My Apps → **+** → choisis le fichier |

Toutes les versions sont dans les [Releases](https://github.com/Zmaxika-ux/SkiSuisse/releases).

## ✨ Fonctionnalités

- **Carte 3D en relief** de toute la Suisse : incline et tourne la carte à deux doigts
- **Pistes colorées selon le balisage suisse** : bleue, rouge, noire, itinéraire (orange) ; remontées en jaune pointillé
- **Fiche piste** : longueur, dénivelé, pente moyenne et maximale, altitudes de départ et d'arrivée, profil, damage, éclairage de nuit, enneigement artificiel
- **Fiche remontée** : type (télésiège, télécabine, téléphérique…), débit, durée, vitesse, places, gares aval et amont
- **Fiche station** : kilomètres par couleur, nombre de remontées, altitudes, liste de toutes les pistes et remontées
- **Recherche** par nom ou par canton, tri par kilomètres ou par altitude
- **Filtres** : pistes alpines par couleur, ski de fond, luge, randonnée
- **Fonds de carte** : satellite (iPhone et Android) ; carte d'hiver et carte d'été swisstopo (Android)
- **Données des pistes intégrées** : pas besoin de réseau pour les fiches (le fond de carte, lui, se charge par internet)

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

### Publier une nouvelle version

1. **Releases** → **Draft a new release** → **Choose a tag** → tape par exemple `v0.2.0` → **Create new tag**.
2. Écris les notes de version, puis **Publish release**.
3. GitHub Actions compile l'iPhone et l'Android (environ 6 min) et ajoute tout seul `SkiSuisse.ipa` et `SkiSuisse.apk` à la release.

La signature Android utilise les secrets `ANDROID_KEYSTORE_BASE64` et `ANDROID_KEYSTORE_PASSWORD` du dépôt (Settings → Secrets and variables → Actions). Sans eux, l'APK est signé avec une clé temporaire et ne peut pas remplacer une version déjà installée.

### Mettre à jour les données des pistes

```bash
mkdir data && cd data
for f in ski_areas runs lifts; do curl -O https://tiles.openskimap.org/geojson/$f.geojson; done
cd ..
python3 update_data.py data SkiSuisse/swiss_ski.json
cp SkiSuisse/swiss_ski.json android/assets/
```

Le fichier mondial `runs.geojson` pèse environ 850 Mo. Les données actuelles datent du 4 décembre 2026.

## 📁 Structure

| Chemin | Rôle |
|---|---|
| `SkiSuisse/SkiMapView.swift` | Carte MapKit 3D, dessin des pistes, détection du toucher |
| `SkiSuisse/SkiStore.swift` | Chargement des données, sélection, mouvements de caméra |
| `SkiSuisse/DetailViews.swift` | Fiches station, piste (avec profil) et remontée |
| `SkiSuisse/SearchViews.swift` | Recherche et filtres |
| `SkiSuisse/Models.swift` | Modèles, couleurs, calculs de pente |
| `android/src/…/MainActivity.java` | Activité Android, WebView, position |
| `android/assets/app.js` | Carte MapLibre 3D, fiches, recherche (Android) |
| `update_data.py` | Extraction des données suisses depuis OpenSkiMap |
| `.github/workflows/main.yml` | Build automatique iPhone et Android, publication des releases |

## 📜 Crédits et licences

- Pistes et remontées : © contributeurs [OpenStreetMap](https://www.openstreetmap.org/copyright) (ODbL), via [OpenSkiMap](https://openskimap.org)
- Fonds de carte Android : © [swisstopo](https://www.swisstopo.admin.ch) ; imagerie hors de Suisse : Esri, Maxar, Earthstar Geographics
- Relief Android : Mapzen / AWS Terrain Tiles ; carte iPhone : Apple Plans
- [MapLibre GL JS](https://maplibre.org) (BSD-3) ; police Open Sans (OFL)

## ⚖️ Licence

Le code est sous [licence MIT](LICENSE). Les données des pistes (`swiss_ski.json`) restent sous licence [ODbL](https://opendatacommons.org/licenses/odbl/) © contributeurs OpenStreetMap.
