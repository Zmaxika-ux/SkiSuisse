# 🏔️ Ski Suisse: 3D map of Swiss ski slopes

**Every ski slope and lift in Switzerland on a 3D relief map, for iPhone, Android and Windows.**

🌐 **Website: [zmaxika-ux.github.io/SkiSuisse](https://zmaxika-ux.github.io/SkiSuisse/)** · 🇫🇷 [Version française](README.fr.md)

487 resorts, around 12,000 slopes and 2,800 lifts: Zermatt, Verbier, Laax, Davos, Saas-Fee, St. Moritz, the 4 Vallées… Tap a slope to see its length, vertical drop, gradient and profile.

![Ski Suisse app preview](docs/apercu.png)

## 📲 Download

| Platform | File | Installation |
|---|---|---|
| **Android** (8 and later) | [SkiSuisse.apk](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.apk) | Open the file on your phone, allow "unknown apps", then tap "Install anyway" |
| **iPhone** (iOS 17 and later) | [SkiSuisse.ipa](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.ipa) | With [AltStore](https://altstore.io): My Apps → **+** → pick the file |
| **Windows** (10 and 11, 64-bit) | [SkiSuisse.exe](https://github.com/Zmaxika-ux/SkiSuisse/releases/latest/download/SkiSuisse.exe) | Double-click the file. If Windows shows "Windows protected your PC": **More info** → **Run anyway** |

All versions are available under [Releases](https://github.com/Zmaxika-ux/SkiSuisse/releases).

## ✨ Features

- **3D relief map** of all of Switzerland: tilt and rotate the map with two fingers
- **Slopes colored according to Swiss markings**: blue, red, black, ski route (orange); lifts as dotted yellow lines
- **Slope details**: length, vertical drop, average and maximum gradient, start and end altitudes, profile, grooming, night lighting, artificial snow
- **Lift details**: type (chairlift, gondola, cable car…), capacity, ride time, speed, seats, bottom and top stations
- **Resort details**: kilometers per color, number of lifts, altitudes, list of every slope and lift
- **Live slope status**: an illuminated board like the ones at the bottom of the slopes, with a green (open) or red (closed) dot on every slope and lift, season dates and a link to the resort's opening hours (89 Swiss resorts)
- **Webcams** of the resort on its details page (if the Windy key is configured)
- **Search** by name or canton, sort by kilometers or altitude
- **Filters**: alpine slopes by color, cross-country skiing, sledging, ski touring
- **Base maps**: satellite (iPhone, Android and Windows); swisstopo winter and summer maps (Android and Windows)
- **5 languages**: French, German, Italian, Romansh and English, chosen in the settings (⚙️)
- **Send feedback**: a button in the settings opens your mail app with a ready-to-send message
- **Liquid Glass** on iPhone (iOS 26): glass search bar, buttons and cards, with a blurred fallback on older iOS
- **Built-in slope data**: no network needed for the details pages (the base map, live status and webcams are loaded over the internet)

## 🛠️ Build it yourself

### iPhone (SwiftUI + MapKit): root folder

- **Without a Mac**: every change to the repository automatically starts the GitHub Actions build (**Actions** tab), which compiles the `.ipa` and the `.apk`. Once it's green ✅, download them under **Artifacts**.
- **With a Mac** (Xcode 16 or later): open `SkiSuisse.xcodeproj`, choose your Team and a unique Bundle Identifier under *Signing & Capabilities*, plug in your iPhone and click ▶︎. Or run `./make_ipa.sh` to get an unsigned `.ipa` to install with AltStore.

### Android (WebView + MapLibre GL JS): `android/` folder

```bash
cd android
ANDROID_HOME=~/Android/Sdk ./build.sh
```

You need JDK 17 or newer, plus build-tools 35 and the android-35 platform from the Android SDK. To test the interface in a browser: `cd android/assets && python3 -m http.server`.

### Windows (WebView2): `windows/` folder

```bash
dotnet publish windows/SkiSuisse.Windows.csproj -c Release -o dist
```

You need the .NET 10 SDK. The result is a single file, `dist/SkiSuisse.exe`, which bundles the Android web app (`android/assets`) and displays it in WebView2, the Edge engine included with Windows 10 and 11.

### Publish a new version

1. **Releases** → **Draft a new release** → **Choose a tag** → type for example `v0.2.0` → **Create new tag**.
2. Write the release notes, then **Publish release**.
3. GitHub Actions builds iPhone, Android and Windows (about 6 min) and automatically attaches `SkiSuisse.ipa`, `SkiSuisse.apk` and `SkiSuisse.exe` to the release. If one platform fails, the release still gets the others: re-run the failed job under **Actions** to complete it.

Android signing uses the repository secrets `ANDROID_KEYSTORE_BASE64` and `ANDROID_KEYSTORE_PASSWORD` (Settings → Secrets and variables → Actions). Without them, the APK is signed with a temporary key and cannot replace a version that is already installed.

Webcams use the [Windy Webcams](https://api.windy.com/webcams) API: create a free key at [api.windy.com/keys](https://api.windy.com/keys) and add it as the `WINDY_API_KEY` secret. Without this secret, the app works normally but shows no webcams.

The feedback button sends messages to the address in the `FEEDBACK_EMAIL` secret. Without this secret, the button is hidden.

The iPhone app is built with Xcode 26 (`macos-26` runner) for Liquid Glass; it still runs on iOS 17 and later.

### Update the slope data

```bash
mkdir data && cd data
for f in ski_areas runs lifts; do curl -O https://tiles.openskimap.org/geojson/$f.geojson; done
cd ..
python3 update_data.py data SkiSuisse/swiss_ski.json
cp SkiSuisse/swiss_ski.json android/assets/
python3 liftradar_ids.py SkiSuisse/swiss_ski.json android/assets/swiss_ski.json
```

`liftradar_ids.py` links each resort to its [LiftRadar](https://liftradar.eu) page (by name and position), for the live slope status.

The worldwide `runs.geojson` file is about 850 MB. The current data is from December 4, 2026.

## 📁 Structure

| Path | Role |
|---|---|
| `SkiSuisse/SkiMapView.swift` | 3D MapKit map, slope drawing, touch detection |
| `SkiSuisse/SkiStore.swift` | Data loading, selection, camera movements |
| `SkiSuisse/DetailViews.swift` | Resort, slope (with profile) and lift details |
| `SkiSuisse/LiveViews.swift` | Live slope status (illuminated board) and webcams |
| `SkiSuisse/SearchViews.swift` | Search and filters |
| `SkiSuisse/SettingsViews.swift` | Settings (language, feedback), `L()` translations, Liquid Glass styles |
| `SkiSuisse/Models.swift` | Models, colors, gradient calculations |
| `android/src/…/MainActivity.java` | Android activity, WebView, location |
| `android/assets/app.js` | 3D MapLibre map, details, search (Android and Windows) |
| `windows/Program.cs` | Windows window that displays the web app |
| `update_data.py` | Extracts Swiss data from OpenSkiMap |
| `liftradar_ids.py` | Links resorts to LiftRadar (live status) |
| `i18n_strings.py` | All translations; generates `i18n.json` for iPhone and for Android/Windows |
| `.github/workflows/main.yml` | Automatic iPhone, Android and Windows builds, release publishing |

## 📜 Credits and licenses

- Slopes and lifts: © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors (ODbL), via [OpenSkiMap](https://openskimap.org)
- Android and Windows base maps: © [swisstopo](https://www.swisstopo.admin.ch); imagery outside Switzerland: Esri, Maxar, Earthstar Geographics
- Android and Windows terrain: Mapzen / AWS Terrain Tiles; iPhone map: Apple Maps
- [MapLibre GL JS](https://maplibre.org) (BSD-3); Open Sans font (OFL)
- Live slope status: [LiftRadar](https://liftradar.eu) (CC BY 4.0), based on [infosnow.ch](https://infosnow.ch/) and the resorts. Unofficial source: always check with the resort
- Webcams: provided by [windy.com](https://www.windy.com/)

## ⚖️ License

The code is under the [MIT license](LICENSE). The slope data (`swiss_ski.json`) remains under the [ODbL](https://opendatacommons.org/licenses/odbl/) license © OpenStreetMap contributors.
