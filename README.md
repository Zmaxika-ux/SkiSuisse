# Ski Suisse — carte 3D des pistes

App iPhone (SwiftUI + MapKit) : relief 3D satellite de toute la Suisse, avec les pistes et les remontées de toutes les stations.

- 487 stations, ~12 000 pistes (alpin, fond, luge, rando) et ~2 800 remontées, **intégrées dans l'app : ça marche sans réseau pour les données** (la carte satellite, elle, a besoin d'internet)
- Pistes colorées selon le balisage suisse (bleue / rouge / noire / itinéraire), remontées en jaune pointillé
- Touche une piste → fiche : longueur, dénivelé, pente moyenne et max, altitude de départ et d'arrivée, profil, damage, éclairage, enneigement artificiel
- Touche une remontée → type, débit, durée, vitesse, places, gares aval et amont
- Fiche station : km par couleur, nombre de remontées, altitudes, liste de toutes les pistes et remontées
- Recherche par nom ou par canton, tri par km ou altitude, filtres par couleur
- Fonds : satellite 3D, satellite + noms, plan 3D

Demande **iOS 17 minimum** et **Xcode 16 minimum** (sur un Mac).

## Option 0 : sans Mac, avec GitHub (gratuit)

Un Mac dans le cloud de GitHub compile l'app pour toi.

1. Crée un compte sur github.com, puis un **nouveau dépôt public** (les Mac de GitHub sont gratuits sur les dépôts publics).
2. « uploading an existing file » → glisse **tout le contenu** de ce dossier (y compris le dossier `.github`) → Commit.
3. Onglet **Actions** : le build « Construire l'IPA » démarre tout seul (environ 5 min).
4. Quand il est vert ✅, clique dessus → en bas, **Artifacts** → télécharge `SkiSuisse-ipa` (un zip qui contient `SkiSuisse.ipa`).
5. Installe l'ipa avec AltServer pour Windows et AltStore (voir l'option B, étapes 2 à 4).

Si le build est rouge ❌, ouvre-le et copie le message d'erreur.

## Option A : installer directement depuis Xcode (le plus simple)

1. Ouvre `SkiSuisse.xcodeproj` dans Xcode.
2. Clique sur le projet **SkiSuisse**, puis sur la cible **SkiSuisse**, puis sur l'onglet **Signing & Capabilities** :
   - **Team** : choisis ton identifiant Apple (« Personal Team »). Ajoute-le d'abord dans Xcode → Settings → Accounts si besoin.
   - **Bundle Identifier** : mets un nom unique à toi, par ex. `ch.tonprenom.skisuisse`.
3. Branche l'iPhone 16 en USB et choisis-le en haut de la fenêtre Xcode.
4. Clique sur ▶︎ (Cmd + R).
5. Sur l'iPhone, la première fois :
   - Réglages → Confidentialité et sécurité → **Mode développeur** → activer, puis redémarrer.
   - Réglages → Général → **VPN et gestion de l'appareil** → faire confiance à ton profil développeur.

L'app « Ski Suisse » apparaît sur l'écran d'accueil. Avec un compte Apple gratuit, elle expire au bout de 7 jours : il suffit de relancer ▶︎.

## Option B : avec AltServer / AltStore

1. Dans le Terminal, depuis ce dossier : `./make_ipa.sh`. Ça compile l'app sans signature et crée **SkiSuisse.ipa**.
2. Envoie `SkiSuisse.ipa` sur l'iPhone (AirDrop ou app Fichiers).
3. AltServer doit tourner sur l'ordinateur, avec l'iPhone sur le même Wi-Fi ou branché en USB.
4. Ouvre **AltStore** → onglet **My Apps** → **+** → choisis `SkiSuisse.ipa`.

AltStore signe l'app avec ton identifiant Apple et la rafraîchit tous les 7 jours.

## Mettre à jour les données

Les données proviennent d'OpenSkiMap (© contributeurs OpenStreetMap, licence ODbL) et datent du 4 décembre 2026. Pour les rafraîchir :

```bash
mkdir data && cd data
for f in ski_areas runs lifts; do curl -O https://tiles.openskimap.org/geojson/$f.geojson; done
cd .. && python3 update_data.py data SkiSuisse/swiss_ski.json
```

Ensuite recompile l'app. Attention : le fichier `runs.geojson` mondial pèse environ 850 Mo.

## Fichiers

| Fichier | Rôle |
|---|---|
| `SkiMapView.swift` | Carte MKMapView 3D, dessin des pistes (un overlay par couleur, donc fluide), détection du toucher |
| `SkiStore.swift` | Chargement des données, sélection, mouvements de caméra |
| `DetailViews.swift` | Fiches station, piste (avec profil) et remontée |
| `SearchViews.swift` | Recherche et filtres |
| `Models.swift` | Modèles, couleurs, calculs de pente |
| `swiss_ski.json` | Données suisses (8 Mo) |
