# Ski Suisse — Android

La carte 3D (MapLibre GL JS) tourne dans une WebView. Les fichiers de `assets/` sont servis
par `MainActivity` sur une adresse https locale (`appassets.androidplatform.net`).

- `assets/index.html`, `assets/app.js` : interface, carte, fiches, recherche, filtres
- `assets/swiss_ski.json` : données des pistes (© OpenStreetMap / OpenSkiMap, ODbL)
- `assets/maplibre-gl.js` : MapLibre GL JS 5.24.0 (licence BSD-3)
- `assets/fonts/` : glyphes Open Sans (licence OFL)
- Fonds de carte : © swisstopo (satellite, cartes d'hiver et d'été), Esri hors de Suisse
- Relief : Mapzen / AWS Terrain Tiles

Tester l'interface dans un navigateur : `cd assets && python3 -m http.server`, puis ouvrir http://localhost:8000.

Compiler l'APK : `ANDROID_HOME=~/Android/Sdk ./build.sh`
