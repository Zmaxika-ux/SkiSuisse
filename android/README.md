# Ski Suisse — Android

The 3D map (MapLibre GL JS) runs inside a WebView. The files in `assets/` are served
by `MainActivity` from a local https address (`appassets.androidplatform.net`).

- `assets/index.html`, `assets/app.js`: interface, map, details pages, search, filters
- `assets/swiss_ski.json`: slope data (© OpenStreetMap / OpenSkiMap, ODbL)
- `assets/maplibre-gl.js`: MapLibre GL JS 5.24.0 (BSD-3 license)
- `assets/fonts/`: Open Sans glyphs (OFL license)
- Base maps: © swisstopo (satellite, winter and summer maps), Esri outside Switzerland
- Terrain: Mapzen / AWS Terrain Tiles

Test the interface in a browser: `cd assets && python3 -m http.server`, then open http://localhost:8000.

Build the APK: `ANDROID_HOME=~/Android/Sdk ./build.sh`
