{
'use strict';
const $ = s => document.querySelector(s);
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;',"'":'&#39;'}[c]));
// Pour la recherche : sans accents, majuscules ni ponctuation (« Crans-Montana » → « crans montana »).
const norm = s => String(s ?? '').normalize('NFD').replace(/\p{M}/gu, '').toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
const store = {
  get(k, d) { try { const v = localStorage.getItem(k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } },
  set(k, v) { try { localStorage.setItem(k, JSON.stringify(v)); } catch (e) {} }
};

// ---------- Langues ----------
// Les traductions sont dans i18n.json (généré par i18n_strings.py) ; la clé est le texte français.
const LANGS = [['fr', 'Français'], ['de', 'Deutsch'], ['it', 'Italiano'], ['rm', 'Rumantsch'], ['en', 'English']];
const pickLang = () => {
  for (const l of navigator.languages || [navigator.language || '']) {
    const c = String(l).slice(0, 2).toLowerCase();
    if (LANGS.some(x => x[0] === c)) return c;
  }
  return 'en';
};
let lang = store.get('lang', null) || pickLang();
let I18N = {};
const T = (s, ...a) => String((lang !== 'fr' && I18N[s] && I18N[s][lang]) || s).replace(/\{(\d)\}/g, (_, i) => a[i]);
const LOCALE = () => ({ fr: 'fr-CH', de: 'de-CH', it: 'it-CH', en: 'en-GB',
  rm: Intl.DateTimeFormat.supportedLocalesOf('rm').length ? 'rm-CH' : 'de-CH' })[lang];
const dec = s => lang === 'en' ? s : s.replace('.', ',');
const nm = a => a.name === 'Sans nom' ? T('Sans nom') : a.name;
const APP_VERSION = window.APP_VERSION || 'dev';
const FEEDBACK_TO = window.FEEDBACK_EMAIL || ''; // écrit dans config.js à la compilation (secret FEEDBACK_EMAIL)

// ---------- Catégories ----------
const CATS = {
  novice:      { label: 'Pistes débutant',        color: '#26b84d' },
  easy:        { label: 'Pistes bleues',          color: '#1a73f2' },
  intermediate:{ label: 'Pistes rouges',          color: '#e8231f' },
  advanced:    { label: 'Pistes noires',          color: '#121212' },
  expert:      { label: 'Pistes expertes',        color: '#5a0073' },
  freeride:    { label: 'Itinéraires / freeride', color: '#ff9400', dash: true },
  unknown:     { label: 'Pistes non classées',    color: '#9a9a9a' },
  nordic:      { label: 'Ski de fond',            color: '#00bfc7' },
  sled:        { label: 'Luge',                   color: '#9e6130' },
  tour:        { label: 'Randonnée / raquettes',  color: '#d959d9', dash: true },
  lift:        { label: 'Remontées mécaniques',   color: '#ffe11a', dash: true }
};
const ALPINE = ['novice', 'easy', 'intermediate', 'advanced', 'expert', 'freeride', 'unknown'];
const OTHER = ['lift', 'nordic', 'sled', 'tour'];
const DEFAULT_VISIBLE = [...ALPINE, 'lift'];
const DIFF_ROWS = [['novice', 'Débutant'], ['easy', 'Bleue'], ['intermediate', 'Rouge'], ['advanced', 'Noire'], ['expert', 'Experte'], ['freeride', 'Itinéraire / freeride']];
const LIFTS = {
  cable_car: 'Téléphérique', gondola: 'Télécabine', mixed_lift: 'Télémix', chair_lift: 'Télésiège',
  't-bar': 'Téléski (archet)', 'j-bar': 'Téléski (ancre)', platter: 'Téléski (assiette)', drag_lift: 'Téléski',
  rope_tow: 'Fil-neige', magic_carpet: 'Tapis roulant', funicular: 'Funiculaire', railway: 'Train de montagne'
};
const GROOM = { classic: 'Classique', skating: 'Skating', 'classic+skating': 'Classique + skating', backcountry: 'Non damée (hors-piste)', mogul: 'Bosses', scooter: 'Tracée en motoneige' };

function catOf(r) {
  if (r.use === 'downhill' || r.use === 'snow_park') {
    const d = r.diff;
    if (d === 'expert' || d === 'extreme') return 'expert';
    return ['novice', 'easy', 'intermediate', 'advanced', 'freeride'].includes(d) ? d : 'unknown';
  }
  if (r.use === 'nordic') return 'nordic';
  if (r.use === 'sled') return 'sled';
  return 'tour';
}

// ---------- Formatage et géométrie ----------
const fkm = v => v >= 10 ? Math.round(v) + ' km' : dec(v.toFixed(1)) + ' km';
const fm = v => v >= 1000 ? dec((v / 1000).toFixed(2)) + ' km' : v + ' m';
const falt = v => v == null ? '—' : Math.round(v) + ' m';
const fdur = s => { const m = Math.floor(s / 60), r = s % 60; return m === 0 ? s + ' s' : r ? `${m} min ${r} s` : `${m} min`; };
const yesno = b => b == null ? null : T(b ? 'Oui' : 'Non');
function hav(a, b) {
  const R = 6371000, r = Math.PI / 180;
  const dl = (b[0] - a[0]) * r, dn = (b[1] - a[1]) * r;
  const h = Math.sin(dl / 2) ** 2 + Math.cos(a[0] * r) * Math.cos(b[0] * r) * Math.sin(dn / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}
function profile(pts) {
  let p = pts.slice();
  if (p.length > 1 && p[0][2] < p[p.length - 1][2]) p.reverse();
  let d = 0; const out = [];
  p.forEach((q, i) => { if (i) d += hav(p[i - 1], q); out.push([d, q[2]]); });
  return out;
}
function maxSlope(prof) {
  let best = 0, i = 0;
  for (let j = 1; j < prof.length; j++) {
    while (i < j - 1 && prof[j][0] - prof[i + 1][0] >= 40) i++;
    const dd = prof[j][0] - prof[i][0];
    if (dd >= 40) best = Math.max(best, Math.abs(prof[j][1] - prof[i][1]) / dd * 100);
  }
  return best;
}
function bearing(a, b) {
  const r = Math.PI / 180, l1 = a[0] * r, l2 = b[0] * r, dl = (b[1] - a[1]) * r;
  const y = Math.sin(dl) * Math.cos(l2), x = Math.cos(l1) * Math.sin(l2) - Math.sin(l1) * Math.cos(l2) * Math.cos(dl);
  return (Math.atan2(y, x) / r + 360) % 360;
}
function boundsOf(pts) {
  let a = 90, b = -90, c = 180, d = -180;
  for (const p of pts) { a = Math.min(a, p[0]); b = Math.max(b, p[0]); c = Math.min(c, p[1]); d = Math.max(d, p[1]); }
  return [[c, a], [d, b]];
}

// ---------- État ----------
let D = null, areas = [], areaById = {}, runsByArea = {}, liftsByArea = {};
let visible = new Set(store.get('visible', DEFAULT_VISIBLE));
let baseStyle = store.get('base', 'sat');
let is3d = true;

// ---------- Carte ----------
const ORIGIN = location.href.replace(/[^/]*$/, '');
const SWISS = { center: [8.23, 46.8], zoom: 6.9, pitch: 0, bearing: 0 };
const wmts = l => [`https://wmts.geo.admin.ch/1.0.0/${l}/default/current/3857/{z}/{x}/{y}.jpeg`];
const map = new maplibregl.Map({
  container: 'map',
  attributionControl: { compact: true },
  // Fluidité : au-delà de 2, l'écran ne paraît pas plus net mais la carte coûte beaucoup plus cher à dessiner.
  pixelRatio: Math.min(window.devicePixelRatio || 1, 2),
  maxPitch: 75,
  center: SWISS.center, zoom: SWISS.zoom,
  style: {
    version: 8,
    glyphs: ORIGIN + 'fonts/{fontstack}/{range}.pbf',
    sources: {
      world: { type: 'raster', tileSize: 256, maxzoom: 14, attribution: 'Esri, Maxar, Earthstar Geographics',
        tiles: ['https://server.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'] },
      sat: { type: 'raster', tiles: wmts('ch.swisstopo.swissimage'), tileSize: 256, maxzoom: 19, bounds: [5.7, 45.7, 10.6, 47.9], attribution: '© swisstopo' },
      winter: { type: 'raster', tiles: wmts('ch.swisstopo.pixelkarte-farbe-winter'), tileSize: 256, maxzoom: 18, bounds: [5.7, 45.7, 10.6, 47.9], attribution: '© swisstopo' },
      summer: { type: 'raster', tiles: wmts('ch.swisstopo.pixelkarte-farbe'), tileSize: 256, maxzoom: 18, bounds: [5.7, 45.7, 10.6, 47.9], attribution: '© swisstopo' },
      dem: { type: 'raster-dem', encoding: 'terrarium', tileSize: 256, maxzoom: 14, attribution: 'Relief : Mapzen / AWS Terrain Tiles',
        tiles: ['https://s3.amazonaws.com/elevation-tiles-prod/terrarium/{z}/{x}/{y}.png'] }
    },
    layers: [
      { id: 'bg', type: 'background', paint: { 'background-color': '#dfe7ef' } },
      { id: 'world', type: 'raster', source: 'world' },
      { id: 'sat', type: 'raster', source: 'sat' },
      { id: 'winter', type: 'raster', source: 'winter', layout: { visibility: 'none' } },
      { id: 'summer', type: 'raster', source: 'summer', layout: { visibility: 'none' } }
    ],
    terrain: { source: 'dem', exaggeration: 1.3 },
    sky: { 'sky-color': '#79aee6', 'horizon-color': '#dcecf9', 'fog-color': '#eef4fa', 'sky-horizon-blend': 0.6, 'horizon-fog-blend': 0.6, 'fog-ground-blend': 0.25 }
  }
});
// Pas d'échelle de distance : en 3D elle n'a pas de sens, et la recalculer à chaque mouvement faisait saccader la carte.

function applyBase() {
  for (const id of ['sat', 'winter', 'summer']) map.setLayoutProperty(id, 'visibility', id === baseStyle ? 'visible' : 'none');
  map.setLayoutProperty('world', 'visibility', baseStyle === 'sat' ? 'visible' : 'none');
}
function set3d(on) {
  is3d = on;
  $('#btn3d').classList.toggle('on', on);
  map.setTerrain(on ? { source: 'dem', exaggeration: 1.3 } : null);
  map.easeTo({ pitch: on ? Math.max(map.getPitch(), 55) : 0, duration: 800 });
}

// ---------- Données ----------
async function loadData() {
  const res = await fetch('swiss_ski.json');
  const total = +res.headers.get('Content-Length') || 8.3e6;
  const reader = res.body.getReader();
  const chunks = []; let got = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    chunks.push(value); got += value.length;
    $('#prog').style.width = Math.min(100, got / total * 100) + '%';
    $('#progTxt').textContent = T('{0} Mo', dec((got / 1e6).toFixed(1)));
  }
  const buf = new Uint8Array(got); let o = 0;
  for (const c of chunks) { buf.set(c, o); o += c.length; }
  D = JSON.parse(new TextDecoder().decode(buf));

  D.runs.forEach((r, i) => { r.i = i; r.cat = catOf(r); r.areas.forEach(a => (runsByArea[a] = runsByArea[a] || []).push(i)); });
  D.lifts.forEach((l, i) => { l.i = i; l.areas.forEach(a => (liftsByArea[a] = liftsByArea[a] || []).push(i)); });
  D.areas.forEach(a => {
    let dk = 0, nk = 0;
    for (const [k, v] of Object.entries(a.runs)) { if (k.startsWith('downhill:')) dk += v.km; if (k.startsWith('nordic:')) nk += v.km; }
    a.dk = dk; a.nk = nk;
    a.sub = [a.locality, a.region].filter(Boolean).join(', ');
    areaById[a.id] = a;
  });
  areas = D.areas.filter(a => a.status !== 'abandoned' && (a.dk > 0 || a.nk > 0 || a.liftCount > 0))
    .sort((x, y) => (y.dk - x.dk) || (y.nk - x.nk));
}

const catLabel = k => T(CATS[k].label);
const runTitle = r => r.name ? (r.ref && r.ref !== r.name ? `${r.ref} · ${r.name}` : r.name) : (r.ref ? T('Piste {0}', r.ref) : catLabel(r.cat));
const liftKind = l => T(LIFTS[l.type] || 'Remontée');
const liftTitle = l => l.name || (l.ref ? liftKind(l) + ' ' + l.ref : liftKind(l));
const liftOk = l => !l.status || l.status === 'operating';
const drop = x => Math.max(0, (x.top || 0) - (x.bottom || 0));
const line = pts => pts.map(p => [p[1], p[0]]);

function addDataLayers() {
  map.addSource('runs', { type: 'geojson', maxzoom: 14, data: { type: 'FeatureCollection', features: D.runs.map(r => ({
    type: 'Feature', properties: { i: r.i, c: r.cat, t: r.ref || r.name || '' }, geometry: { type: 'LineString', coordinates: line(r.pts) } })) } });
  map.addSource('lifts', { type: 'geojson', maxzoom: 14, data: { type: 'FeatureCollection', features: D.lifts.filter(liftOk).map(l => ({
    type: 'Feature', properties: { i: l.i, t: l.name || l.ref || '' }, geometry: { type: 'LineString', coordinates: line(l.pts) } })) } });
  map.addSource('hl', { type: 'geojson', data: { type: 'FeatureCollection', features: [] } });
  map.addSource('me', { type: 'geojson', data: { type: 'FeatureCollection', features: [] } });
  map.addSource('areas', { type: 'geojson', cluster: true, clusterMaxZoom: 8, clusterRadius: 50, data: { type: 'FeatureCollection', features: areas.map(a => ({
    type: 'Feature', properties: { id: a.id, name: a.name, km: Math.round(a.dk), alp: a.dk > 0 ? 1 : 0 }, geometry: { type: 'Point', coordinates: [a.lon, a.lat] } })) } });

  const color = ['match', ['get', 'c'], ...Object.entries(CATS).flatMap(([k, v]) => [k, v.color]), '#999'];
  const width = ['interpolate', ['linear'], ['zoom'], 9, 1, 12, 2.2, 15, 4.5];
  map.addLayer({ id: 'hl', type: 'line', source: 'hl', layout: { 'line-cap': 'round', 'line-join': 'round' },
    paint: { 'line-color': '#ffffff', 'line-width': ['interpolate', ['linear'], ['zoom'], 9, 5, 15, 12], 'line-opacity': 0.95 } });
  map.addLayer({ id: 'runs-solid', type: 'line', source: 'runs', minzoom: 8.5, layout: { 'line-cap': 'round', 'line-join': 'round' },
    paint: { 'line-color': color, 'line-width': width } });
  map.addLayer({ id: 'runs-dash', type: 'line', source: 'runs', minzoom: 8.5, layout: { 'line-join': 'round' },
    paint: { 'line-color': color, 'line-width': width, 'line-dasharray': [2, 1.4] } });
  map.addLayer({ id: 'lifts-case', type: 'line', source: 'lifts', minzoom: 8.5,
    paint: { 'line-color': '#1b1b1b', 'line-width': ['interpolate', ['linear'], ['zoom'], 9, 1.6, 15, 4.5] } });
  map.addLayer({ id: 'lifts', type: 'line', source: 'lifts', minzoom: 8.5,
    paint: { 'line-color': CATS.lift.color, 'line-width': ['interpolate', ['linear'], ['zoom'], 9, 1, 15, 2.6], 'line-dasharray': [3, 2] } });
  map.addLayer({ id: 'run-labels', type: 'symbol', source: 'runs', minzoom: 13.5,
    layout: { 'symbol-placement': 'line', 'text-field': ['get', 't'], 'text-font': ['Open Sans Semibold'], 'text-size': 12, 'symbol-spacing': 250 },
    paint: { 'text-color': '#fff', 'text-halo-color': color, 'text-halo-width': 2 } });
  map.addLayer({ id: 'lift-labels', type: 'symbol', source: 'lifts', minzoom: 13,
    layout: { 'symbol-placement': 'line', 'text-field': ['get', 't'], 'text-font': ['Open Sans Semibold'], 'text-size': 12 },
    paint: { 'text-color': '#1b1b1b', 'text-halo-color': CATS.lift.color, 'text-halo-width': 2 } });
  map.addLayer({ id: 'me', type: 'circle', source: 'me', paint: { 'circle-radius': 8, 'circle-color': '#1a73f2', 'circle-stroke-width': 3, 'circle-stroke-color': '#fff',
    'circle-pitch-alignment': 'map' } });
  map.addLayer({ id: 'clusters', type: 'circle', source: 'areas', filter: ['has', 'point_count'],
    paint: { 'circle-color': '#d71920', 'circle-radius': ['step', ['get', 'point_count'], 15, 10, 19, 30, 24], 'circle-stroke-width': 3, 'circle-stroke-color': '#fff' } });
  map.addLayer({ id: 'cluster-n', type: 'symbol', source: 'areas', filter: ['has', 'point_count'],
    layout: { 'text-field': ['get', 'point_count_abbreviated'], 'text-font': ['Open Sans Semibold'], 'text-size': 13, 'text-allow-overlap': true },
    paint: { 'text-color': '#fff' } });
  map.addLayer({ id: 'areas-pt', type: 'circle', source: 'areas', maxzoom: 11.5, filter: ['!', ['has', 'point_count']],
    paint: { 'circle-color': ['case', ['==', ['get', 'alp'], 1], '#d71920', '#00a9b0'], 'circle-radius': ['interpolate', ['linear'], ['get', 'km'], 0, 6, 100, 10, 300, 13],
      'circle-stroke-width': 2.5, 'circle-stroke-color': '#fff' } });
  map.addLayer({ id: 'areas-label', type: 'symbol', source: 'areas', maxzoom: 11.5, filter: ['all', ['!', ['has', 'point_count']], ['!=', ['get', 'name'], 'Sans nom']],
    layout: { 'text-field': ['get', 'name'], 'text-font': ['Open Sans Semibold'], 'text-size': 13, 'text-offset': [0, 1.3], 'text-anchor': 'top',
      'text-max-width': 10, 'symbol-sort-key': ['-', 0, ['get', 'km']] },
    paint: { 'text-color': '#111', 'text-halo-color': '#fff', 'text-halo-width': 1.8 } });
  applyFilters();
}

function applyFilters() {
  const solid = [...visible].filter(c => c !== 'lift' && !CATS[c].dash);
  const dash = [...visible].filter(c => c !== 'lift' && CATS[c].dash);
  map.setFilter('runs-solid', ['in', ['get', 'c'], ['literal', solid]]);
  map.setFilter('runs-dash', ['in', ['get', 'c'], ['literal', dash]]);
  map.setFilter('run-labels', ['in', ['get', 'c'], ['literal', [...visible]]]);
  const lv = visible.has('lift') ? 'visible' : 'none';
  ['lifts', 'lifts-case', 'lift-labels'].forEach(id => map.setLayoutProperty(id, 'visibility', lv));
  $('#legend').innerHTML = DIFF_ROWS.slice(1, 4).concat([['freeride', 'Itinéraire'], ['lift', 'Remontée']])
    .filter(([k]) => visible.has(k))
    .map(([k, l]) => `<span><i style="background:${CATS[k].color}"></i>${T(l)}</span>`).join('');
  store.set('visible', [...visible]);
}

function highlight(pts) {
  map.getSource('hl')?.setData({ type: 'FeatureCollection', features: pts ? [{ type: 'Feature', properties: {}, geometry: { type: 'LineString', coordinates: line(pts) } }] : [] });
}

// ---------- Caméra ----------
const wide = () => innerWidth >= 760; // écran large (PC) : la fiche est à gauche, pas en bas
const sheetPad = () => wide() ? { top: 80, left: 450, right: 80, bottom: 60 } : { top: 80, left: 40, right: 70, bottom: Math.round(innerHeight * 0.46) };
function flyToPts(pts) {
  if (!pts || pts.length < 2) return;
  const a = pts[0], b = pts[pts.length - 1];
  const low = a[2] <= b[2] ? a : b, high = a[2] <= b[2] ? b : a;
  const br = bearing(low, high);
  const cam = map.cameraForBounds(boundsOf(pts), { padding: sheetPad(), bearing: br });
  if (!cam) return;
  map.flyTo({ center: cam.center, zoom: Math.min(cam.zoom - 0.4, 15), bearing: br, pitch: is3d ? 62 : 0, duration: 1800, essential: true });
}
function flyToArea(a) {
  const s = Math.min(Math.max(a.span || 3000, 2500), 30000) / 2;
  const dLat = s / 111320, dLon = s / (111320 * Math.cos(a.lat * Math.PI / 180));
  const cam = map.cameraForBounds([[a.lon - dLon, a.lat - dLat], [a.lon + dLon, a.lat + dLat]], { padding: sheetPad() });
  map.flyTo({ center: cam ? cam.center : [a.lon, a.lat], zoom: cam ? Math.min(Math.max(cam.zoom + 0.4, 11.6), 14) : 12.5, pitch: is3d ? 50 : 0, bearing: 0, duration: 1900, essential: true });
}

// ---------- En direct : pistes ouvertes/fermées (LiftRadar) et webcams (Windy) ----------
// LiftRadar (https://liftradar.eu) : données CC BY 4.0, mises à jour quelques fois par jour, pas une source officielle.
// Windy Webcams : nécessite une clé (window.WINDY_KEY, écrite dans config.js au moment de la compilation).

const LR_URL = 'https://liftradar.eu/';
const LIVE_TTL = 30 * 60e3, CAM_TTL = 8 * 60e3; // les liens d'images Windy expirent après 10 min
const liveCache = new Map();
const STATUS = {
  open: { color: '#2dff6e', label: 'Ouverte' },
  closed: { color: '#ff3b30', label: 'Fermée' },
  preparation: { color: '#ffb020', label: 'En préparation' }
};

function getJSON(url, ttl, opts) {
  const c = liveCache.get(url);
  if (c && Date.now() - c.t < ttl) return c.p;
  const p = fetch(url, opts).then(r => { if (!r.ok) throw new Error('HTTP ' + r.status); return r.json(); });
  liveCache.set(url, { t: Date.now(), p });
  p.catch(() => liveCache.delete(url));
  return p;
}

// Station LiftRadar : bulletin + liste des remontées et pistes une à une (quand la source la donne)
async function loadResort(id) {
  const report = await getJSON(`${LR_URL}json/ch/${encodeURIComponent(id)}.json`, LIVE_TTL);
  let details = null;
  if (report.details) details = await getJSON(LR_URL + report.details, LIVE_TTL).catch(() => null);
  return { id, report, details };
}

// « 51 • Weisse Perle » → ['51', 'weisse perle']
function splitLR(name) {
  const m = /^(.+?) • (.+)$/.exec(name || '');
  if (!m) return ['', norm(name)];
  const ref = norm(m[1]);
  let n = norm(m[2]);
  if (ref && n.startsWith(ref + ' ')) n = n.slice(ref.length + 1); // « 4.1 • 4.1 Spalegna »
  return [ref, n];
}

// Relie une piste ou remontée de la carte à celle de LiftRadar : même numéro ou même nom, et altitudes proches.
function matchStatus(ours, theirs, isLift) {
  const prepared = theirs.map(x => {
    const [ref, name] = splitLR(x.name);
    return { x, ref: norm(x.ref) || ref, name,
      top: x.map_top_m ?? x.top_m, bottom: x.map_bottom_m ?? x.bottom_m };
  });
  const out = new Map();
  for (const e of ours) {
    const eref = norm(e.ref), ename = norm(e.name);
    let best = null, bestPen = Infinity;
    for (const t of prepared) {
      const byRef = !!eref && eref === t.ref;
      const byName = !!ename && ename.length > 2 && (ename === t.name
        || (isLift && ename.length >= 6 && t.name.length >= 6 && (t.name.includes(ename) || ename.includes(t.name))));
      if (!byRef && !byName) continue;
      let pen = 200;
      if (t.top != null && t.bottom != null && e.top != null && e.bottom != null) {
        pen = Math.abs(e.top - t.top) + Math.abs(e.bottom - t.bottom);
        if (pen > 400) continue; // même numéro, mais pas au même endroit
      }
      if (byName) pen -= 300;
      if (byRef) pen -= 100;
      if (!isLift && t.x.difficulty && e.diff && t.x.difficulty !== e.diff) pen += 150;
      if (pen < bestPen) { bestPen = pen; best = t.x; }
    }
    if (best && STATUS[best.status]) out.set(e.i, { st: best.status, x: best });
  }
  return out;
}

const fdate = s => new Date(s + 'T12:00:00').toLocaleDateString(LOCALE(), { day: 'numeric', month: 'long', year: 'numeric' });
const ftime = s => { const d = new Date(s); return isNaN(d) ? '' : d.toLocaleString(LOCALE(), { weekday: 'short', hour: '2-digit', minute: '2-digit' }); };
const ledDot = st => `<span class="led" style="--c:${STATUS[st] ? STATUS[st].color : '#6b7380'}"></span>`;

// Le panneau lumineux : plan des pistes, vallée en bas, un point vert ou rouge par piste et remontée.
function boardSVG(a, runSt, liftSt) {
  const runs = (runsByArea[a.id] || []).map(i => D.runs[i]).filter(r => (r.use === 'downhill' || r.use === 'snow_park') && r.pts.length > 1);
  const lifts = (liftsByArea[a.id] || []).map(i => D.lifts[i]).filter(l => liftOk(l) && l.pts.length > 1);
  if (runs.length + lifts.length < 2) return '';
  const k = Math.cos(a.lat * Math.PI / 180);
  // Sens de la pente : du haut vers le bas des pistes, tourné pour pointer vers le bas de l'image
  let vx = 0, vy = 0;
  for (const r of runs) {
    const s = r.pts[0], e = r.pts[r.pts.length - 1], hi = s[2] >= e[2] ? s : e, lo = hi === s ? e : s;
    vx += (lo[1] - hi[1]) * k; vy += hi[0] - lo[0];
  }
  const ang = Math.hypot(vx, vy) > 1e-6 ? Math.PI / 2 - Math.atan2(vy, vx) : 0, cs = Math.cos(ang), sn = Math.sin(ang);
  const P = p => { const x = p[1] * k, y = -p[0]; return [x * cs - y * sn, x * sn + y * cs]; };
  const all = [...runs, ...lifts].map(o => ({ o, q: o.pts.map(P) }));
  let x0 = Infinity, y0 = Infinity, x1 = -Infinity, y1 = -Infinity;
  for (const { q } of all) for (const [x, y] of q) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
  const W = 400, M = 16, bw = Math.max(x1 - x0, 1e-6), bh = Math.max(y1 - y0, 1e-6);
  const H = Math.round(Math.min(440, Math.max(220, (W - 2 * M) * bh / bw + 2 * M)));
  const s = Math.min((W - 2 * M) / bw, (H - 2 * M) / bh), ox = (W - bw * s) / 2, oy = (H - bh * s) / 2;
  const X = ([x, y]) => [(ox + (x - x0) * s).toFixed(1), (oy + (y - y0) * s).toFixed(1)];
  const d = q => q.map((p, i) => (i ? 'L' : 'M') + X(p).join(' ')).join('');
  const halo = [], lines = [], dots = [], lit = new Set();
  // Une piste coupée en plusieurs tronçons n'a qu'un point, sur son plus long tronçon
  all.sort((p, q) => q.o.len - p.o.len);
  for (const { o, q } of all) {
    const lift = !!o.type || !o.use;
    const path = d(q);
    if (lift) lines.push(`<path d="${path}" stroke="#eef2f7" stroke-width="1.3" stroke-dasharray="5 3" opacity=".8"/>`);
    else {
      const c = CATS[o.cat] || CATS.unknown;
      halo.push(`<path d="${path}"/>`);
      lines.push(`<path d="${path}" stroke="${c.color}" stroke-width="2.6"${c.dash ? ' stroke-dasharray="6 4"' : ''} data-run="${o.i}"/>`);
    }
    const m = (lift ? liftSt : runSt).get(o.i);
    if (!m || lit.has(m.x)) continue;
    lit.add(m.x);
    const st = m.st;
    // Point : au milieu d'une piste, à la gare du bas d'une remontée
    const p = lift ? (o.pts[0][2] <= o.pts[o.pts.length - 1][2] ? q[0] : q[q.length - 1]) : q[Math.floor(q.length / 2)];
    const [cx, cy] = X(p), col = STATUS[st].color;
    dots.push(`<g ${lift ? 'data-lift' : 'data-run'}="${o.i}"><circle cx="${cx}" cy="${cy}" r="11" fill="transparent"/><circle cx="${cx}" cy="${cy}" r="7" fill="${col}" opacity=".28"/><circle cx="${cx}" cy="${cy}" r="3.6" fill="${col}" stroke="#fff" stroke-opacity=".55" stroke-width=".8"/></g>`);
  }
  return `<svg class="board-svg" viewBox="0 0 ${W} ${H}" fill="none" stroke-linecap="round" stroke-linejoin="round">
    <g stroke="#ffffff" stroke-opacity=".16" stroke-width="5.5">${halo.join('')}</g>${lines.join('')}${dots.join('')}</svg>`;
}

// Bloc « En direct » de la fiche d'une station
function liveHtml(a) {
  if (!a.lr && !window.WINDY_KEY) return '';
  return `<section class="live" id="live">${a.lr ? `<div class="board"><p class="board-wait">${T("Chargement de l'état des pistes…")}</p></div>` : ''}</section>
    ${window.WINDY_KEY ? '<section id="cams"></section>' : ''}`;
}

function liveAfter(a, v) {
  if (a.lr) {
    const draw = res => { if ($('#live') && stack[stack.length - 1] === v) $('#live').innerHTML = res; };
    if (v.liveHtml) draw(v.liveHtml);
    else Promise.allSettled(a.lr.map(loadResort)).then(rs => {
      const ok = rs.filter(r => r.status === 'fulfilled').map(r => r.value);
      v.liveHtml = ok.length ? liveBlock(a, ok)
        : `<div class="board"><p class="board-wait">${T('État des pistes indisponible pour le moment (pas de connexion ?).')}</p></div>`;
      draw(v.liveHtml);
    });
  }
  if (window.WINDY_KEY) camsAfter(a, v);
}

function liveBlock(a, resorts) {
  const slopes = resorts.flatMap(r => r.details?.slopes || []), lifts = resorts.flatMap(r => r.details?.lifts || []);
  const runSt = matchStatus((runsByArea[a.id] || []).map(i => D.runs[i]), slopes, false);
  const liftSt = matchStatus((liftsByArea[a.id] || []).map(i => D.lifts[i]).filter(liftOk), lifts, true);
  const many = resorts.length > 1;
  const reports = resorts.map(({ report: r }) => {
    const st = r.status === 'open' ? 'open' : r.status === 'closed' ? 'closed' : null;
    const o = r.season?.opens?.date, c = r.season?.closes?.date;
    const season = o && c ? T('Saison : du {0} au {1}', fdate(o), fdate(c)) : o ? T('Saison : dès le {0}', fdate(o)) : c ? T("Saison : jusqu'au {0}", fdate(c)) : '';
    // Certains bulletins ne donnent pas les km ouverts (0 alors que des pistes sont ouvertes) : on n'affiche alors que le total
    const km = !r.slopes?.total_km ? '' : !r.slopes.open_km && r.slopes.open ? ` · ${fkm(r.slopes.total_km)}` : ` · ${fkm(r.slopes.open_km || 0)} / ${fkm(r.slopes.total_km)}`;
    return `<div class="lr-row">
      <div class="lr-h">${ledDot(st)}<b>${esc(many ? r.name : T(st === 'open' ? 'Station ouverte' : st === 'closed' ? 'Station fermée' : 'Pas de bulletin'))}</b>
        ${many ? `<small>${T(st === 'open' ? 'ouverte' : st === 'closed' ? 'fermée' : 'pas de bulletin')}</small>` : ''}</div>
      <div class="lr-n"><span>${T('Remontées')} <b>${r.lifts?.open ?? '—'}/${r.lifts?.total ?? '—'}</b></span><span>${T('Pistes')} <b>${r.slopes?.open ?? '—'}/${r.slopes?.total ?? '—'}</b>${km}</span></div>
      ${season ? `<small class="lr-s">${esc(season)}</small>` : ''}
    </div>`;
  }).join('');
  const updated = resorts.map(r => r.report.lifts_updated_at).filter(Boolean).sort().pop();
  const counts = { open: 0, closed: 0, preparation: 0 };
  for (const x of new Set([...runSt.values(), ...liftSt.values()].map(m => m.x))) counts[x.status]++;
  const board = runSt.size + liftSt.size ? boardSVG(a, runSt, liftSt) : '';
  const list = (title, items) => items.length ? `<h4>${title}</h4>${items.map(x => `<div class="lr-it">${ledDot(x.status)}<span>${esc(x.name)}</span></div>`).join('')}` : '';
  const credits = new Map([[LR_URL, 'LiftRadar (CC BY 4.0)']]);
  for (const { report: r } of resorts) for (const s of r.source_details?.conditions || []) {
    if (s.attribution_required !== false && s.url) credits.set(s.url, new URL(s.url).hostname.replace(/^www\./, ''));
  }
  const web = a.web || resorts.map(r => r.report.website).find(Boolean);
  return `<div class="board">
      <div class="board-top"><b>${T('État des pistes')}</b><small>${updated ? esc(T('Bulletin {0}', ftime(updated))) : ''}</small></div>
      ${reports}
      ${board || (slopes.length + lifts.length ? '' : `<p class="board-wait">${T("Le détail piste par piste n'est pas publié pour cette station.")}</p>`)}
      ${board ? `<div class="lr-legend">${ledDot('open')}${T('{0} ouvertes', counts.open)} ${ledDot('closed')}${T('{0} fermées', counts.closed)}${counts.preparation ? ` ${ledDot('preparation')}${T('{0} en préparation', counts.preparation)}` : ''}</div>` : ''}
    </div>
    <div class="info"><div><span>${T('Horaires des remontées')}</span><b>${web ? `<a href="${esc(web)}" target="_blank" rel="noopener">${T('Site de la station ›')}</a>` : T('Non publiés')}</b></div></div>
    ${slopes.length + lifts.length ? `<details class="lr-all"><summary>${T('Toutes les remontées et pistes du bulletin')}</summary>${list(T('Remontées'), lifts)}${list(T('Pistes'), slopes)}</details>` : ''}
    <p class="note">${T('État en direct : {0}. Source non officielle, mise à jour quelques fois par jour : vérifie auprès de la station avant de partir. Les points sur le plan sont placés en reliant les pistes par leur numéro, certaines restent sans point.',
      [...credits].map(([u, n]) => `<a href="${esc(u)}" target="_blank" rel="noopener">${esc(n)}</a>`).join(', '))}</p>`;
}

// ---------- Webcams (Windy) ----------
function areaRadiusKm(a) {
  let r = 0;
  for (const i of runsByArea[a.id] || []) for (const p of D.runs[i].pts) r = Math.max(r, hav([a.lat, a.lon], p));
  return Math.min(20, Math.max(4, Math.round(r / 1000 + 1.5)));
}

function camsAfter(a, v) {
  const draw = () => { if ($('#cams') && stack[stack.length - 1] === v) $('#cams').innerHTML = v.camsHtml; };
  if (v.camsHtml && Date.now() - v.camsAt < CAM_TTL) return draw();
  const url = `https://api.windy.com/webcams/api/v3/webcams?nearby=${a.lat.toFixed(4)},${a.lon.toFixed(4)},${areaRadiusKm(a)}`
    + '&limit=12&include=images,urls&sortKey=popularity&sortDirection=desc';
  getJSON(url, CAM_TTL, { headers: { 'x-windy-api-key': window.WINDY_KEY } }).then(j => {
    const cams = (j.webcams || []).filter(w => w.status === 'active' && w.images?.current?.preview);
    v.camsAt = Date.now();
    v.camsHtml = cams.length ? `<h3 class="cams-h">${T('Webcams')}</h3>
      <div class="cams">${cams.map(w => `<a class="cam" href="${esc(w.urls?.detail || 'https://www.windy.com/webcams/' + w.webcamId)}" target="_blank" rel="noopener">
        <img src="${esc(w.images.current.preview)}" alt="" loading="lazy" decoding="async"><span>${esc(w.title)}</span>
        ${w.lastUpdatedOn ? `<small>${esc(ftime(w.lastUpdatedOn))}</small>` : ''}</a>`).join('')}</div>
      <p class="note">${T('Webcams fournies par {0} — {1}. Touche une image pour la voir en grand et en accéléré.',
        '<a href="https://www.windy.com/" target="_blank" rel="noopener">windy.com</a>',
        `<a href="https://www.windy.com/webcams/add" target="_blank" rel="noopener">${T('ajouter une webcam')}</a>`)}</p>` : '';
    draw();
  }).catch(() => { v.camsHtml = ''; v.camsAt = Date.now() - CAM_TTL + 60e3; });
}

// ---------- Fiche (feuille du bas) ----------
const sheet = $('#sheet'), body = $('#shBody');
let stack = [];
function setSheet(s) { sheet.dataset.s = s; }
function show(view, replace) {
  if (replace) stack = [];
  else if (stack.length) stack[stack.length - 1].scroll = body.scrollTop;
  stack.push(view);
  render();
  if (sheet.dataset.s === 'closed') setSheet('peek');
}
function render(scroll = 0) {
  const v = stack[stack.length - 1];
  if (!v) return;
  $('#shBack').hidden = stack.length < 2;
  body.innerHTML = v.html();
  v.after && v.after();
  body.scrollTop = scroll;
  highlight(v.pts || null);
}
function back() { if (stack.length > 1) { stack.pop(); render(stack[stack.length - 1].scroll); return true; } return false; }
function closeSheet() { stack = []; setSheet('closed'); highlight(null); }
$('#shBack').onclick = back;
$('#shClose').onclick = closeSheet;
{ // glisser la poignée
  let y0 = null, t0 = 0, base = 0;
  const g = $('#grab');
  g.addEventListener('pointerdown', e => { y0 = e.clientY; t0 = Date.now(); base = sheet.getBoundingClientRect().top; sheet.classList.add('drag'); g.setPointerCapture(e.pointerId); });
  g.addEventListener('pointermove', e => { if (y0 == null) return; const top = Math.max(innerHeight * 0.08, base + e.clientY - y0); sheet.style.transform = `translateY(${top - innerHeight * 0.08}px)`; });
  const end = e => {
    if (y0 == null) return;
    const dy = e.clientY - y0, quick = Date.now() - t0 < 250;
    sheet.classList.remove('drag'); sheet.style.transform = ''; y0 = null;
    const s = sheet.dataset.s;
    if (Math.abs(dy) < 6) setSheet(s === 'full' ? 'peek' : 'full');
    else if (dy < 0) setSheet('full');
    else if (s === 'full' && !(quick && dy > 200) && dy < innerHeight * 0.4) setSheet('peek');
    else closeSheet();
  };
  g.addEventListener('pointerup', end); g.addEventListener('pointercancel', end);
}

const tile = (l, v) => `<div class="tile"><small>${esc(l)}</small><b>${esc(v)}</b></div>`;
const infoRows = rows => rows.filter(r => r[1] != null).length
  ? `<div class="info">${rows.filter(r => r[1] != null).map(([k, v]) => `<div><span>${esc(k)}</span><b>${esc(v)}</b></div>`).join('')}</div>` : '';
const badge = (cat, txt, big) => `<span class="badge" style="background:${cat === 'lift' ? CATS.lift.color : CATS[cat].color}${big ? ';width:44px;height:44px;font-size:14px' : ''}">${esc((txt || '').slice(0, 4))}</span>`;

function areaView(a, tab = 0) {
  const runs = (runsByArea[a.id] || []).map(i => D.runs[i]);
  const lifts = (liftsByArea[a.id] || []).map(i => D.lifts[i]).filter(liftOk);
  const order = Object.keys(CATS);
  runs.sort((x, y) => (order.indexOf(x.cat) - order.indexOf(y.cat)) || runTitle(x).localeCompare(runTitle(y), 'fr', { numeric: true }));
  lifts.sort((x, y) => liftTitle(x).localeCompare(liftTitle(y), 'fr', { numeric: true }));
  const rows = DIFF_ROWS.map(([k, l]) => [k, l, a.runs['downhill:' + k] || (k === 'expert' ? a.runs['downhill:extreme'] : null)]).filter(r => r[2]);
  const maxKm = Math.max(0.01, ...rows.map(r => r[2].km));
  let q = '';
  const v = {
    html: () => `
      <h2>${esc(nm(a))}</h2><p class="sub">${esc(a.sub)}</p>
      <div class="btns"><button class="btn" data-act="fly">${T('Vue 3D')}</button>${a.web ? `<a class="btn alt" href="${esc(a.web)}" target="_blank" rel="noopener">${T('Site web')}</a>` : ''}</div>
      ${liveHtml(a)}
      <div class="grid">${tile(T('Pistes alpines'), fkm(a.dk))}${tile(T('Remontées'), a.liftCount)}${tile(T('Altitude'), `${falt(a.minE)} – ${falt(a.maxE)}`)}${a.nk > 0 ? tile(T('Ski de fond'), fkm(a.nk)) : tile(T('Dénivelé'), falt((a.maxE || 0) - (a.minE || 0)))}</div>
      ${rows.map(([k, l, s]) => `<div class="dbar"><span class="dot" style="background:${CATS[k].color}"></span><span>${T(l)}</span><span class="tr"><i style="width:${Math.max(3, s.km / maxKm * 100)}%;background:${CATS[k].color}"></i></span><small>${s.n} · ${fkm(s.km)}</small></div>`).join('')}
      <div class="seg"><button data-tab="0" class="${tab === 0 ? 'on' : ''}">${T('Pistes ({0})', runs.length)}</button><button data-tab="1" class="${tab === 1 ? 'on' : ''}">${T('Remontées ({0})', lifts.length)}</button></div>
      <input class="field" id="aq" type="search" placeholder="${esc(T('Filtrer par nom ou numéro'))}" value="${esc(q)}">
      <div id="alist"></div>
      <p class="note">${T('Données : © contributeurs OpenStreetMap, via OpenSkiMap.')}</p>`,
    after: () => {
      const list = () => {
        const f = norm(q);
        const html = tab === 0
          ? runs.filter(r => !f || norm(runTitle(r)).includes(f)).map(r => `<button class="row" data-run="${r.i}">${badge(r.cat, r.ref)}<span class="t"><b>${esc(runTitle(r))}</b><small>${fm(r.len)} · ${T('{0} m de dénivelé', drop(r))}</small></span>›</button>`).join('')
          : lifts.filter(l => !f || norm(liftTitle(l)).includes(f)).map(l => `<button class="row" data-lift="${l.i}"><span class="badge" style="background:${CATS.lift.color};color:#111">▲</span><span class="t"><b>${esc(liftTitle(l))}</b><small>${esc(liftKind(l))} · ${fm(l.len)} · +${drop(l)} m</small></span>›</button>`).join('');
        $('#alist').innerHTML = html || `<p class="empty">${T('Rien à afficher')}</p>`;
      };
      list();
      $('#aq').oninput = e => { q = e.target.value; list(); };
      liveAfter(a, v);
    },
    fly: () => flyToArea(a),
    tab: t => { tab = t; }
  };
  return v;
}

function runView(r) {
  const prof = profile(r.pts);
  const total = prof.length ? prof[prof.length - 1][0] : r.len;
  const area = r.areas.map(id => areaById[id]).find(Boolean);
  const col = CATS[r.cat].color;
  return {
    pts: r.pts,
    html: () => `
      <div style="display:flex;gap:12px;align-items:center;margin-bottom:12px">${badge(r.cat, r.ref, true)}
        <div><h2>${esc(runTitle(r))}</h2><p class="sub" style="margin:0">${esc([catLabel(r.cat), area && nm(area)].filter(Boolean).join(' · '))}</p></div></div>
      <div class="btns"><button class="btn" data-act="fly" style="background:${r.cat === 'advanced' ? '#444' : col}">${T('Voir la piste en 3D')}</button></div>
      <div class="grid">${tile(T('Longueur'), fm(r.len))}${tile(T('Dénivelé'), drop(r) + ' m')}${tile(T('Pente moyenne'), Math.round(total > 0 ? drop(r) / total * 100 : 0) + ' %')}${tile(T('Pente max'), Math.round(maxSlope(prof)) + ' %')}${tile(T('Départ'), falt(r.top))}${tile(T('Arrivée'), falt(r.bottom))}</div>
      ${prof.length > 1 ? `<strong>${T('Profil')}</strong><div class="prof" id="prof"></div>` : ''}
      ${infoRows([[T('Type'), catLabel(r.cat)], [T('Préparation'), GROOM[r.groom] ? T(GROOM[r.groom]) : r.groom], [T('Éclairée la nuit'), yesno(r.lit)], [T('Enneigement artificiel'), yesno(r.snow)]])}
      <p class="note">${T("Altitudes issues d'un modèle de terrain : elles peuvent différer de quelques mètres du balisage officiel. Données © OpenStreetMap / OpenSkiMap.")}</p>`,
    after: () => { if (prof.length > 1) drawProfile($('#prof'), prof, r.cat === 'advanced' ? '#666' : col); },
    fly: () => flyToPts(r.pts)
  };
}

function drawProfile(el, prof, col) {
  const W = el.clientWidth || 320, H = el.clientHeight || 180, L = 44, B = 22, T = 8, R = 8;
  const zs = prof.map(p => p[1]), lo = Math.min(...zs) - 20, hi = Math.max(Math.max(...zs) + 20, lo + 60), dx = prof[prof.length - 1][0] || 1;
  const X = d => L + d / dx * (W - L - R), Y = z => T + (1 - (z - lo) / (hi - lo)) * (H - T - B);
  const path = prof.map((p, i) => (i ? 'L' : 'M') + X(p[0]).toFixed(1) + ' ' + Y(p[1]).toFixed(1)).join('');
  const ticks = [lo + 20, (lo + hi) / 2, hi - 20].map(Math.round);
  const xt = [0, dx / 2, dx];
  el.innerHTML = `<svg viewBox="0 0 ${W} ${H}"><defs><linearGradient id="pg" x1="0" x2="0" y1="0" y2="1"><stop offset="0" stop-color="${col}" stop-opacity=".5"/><stop offset="1" stop-color="${col}" stop-opacity=".04"/></linearGradient></defs>
    ${ticks.map(t => `<line x1="${L}" x2="${W - R}" y1="${Y(t)}" y2="${Y(t)}" stroke="currentColor" stroke-opacity=".12"/><text x="${L - 6}" y="${Y(t) + 4}" text-anchor="end" font-size="11" fill="currentColor" opacity=".6">${t}</text>`).join('')}
    ${xt.map(d => `<text x="${X(d)}" y="${H - 6}" text-anchor="${d === 0 ? 'start' : d === dx ? 'end' : 'middle'}" font-size="11" fill="currentColor" opacity=".6">${dec((d / 1000).toFixed(1))} km</text>`).join('')}
    <path d="${path}L${X(dx)} ${H - B}L${L} ${H - B}Z" fill="url(#pg)"/><path d="${path}" fill="none" stroke="${col}" stroke-width="2.5" stroke-linejoin="round"/></svg>`;
}

function liftView(l) {
  const area = l.areas.map(id => areaById[id]).find(Boolean);
  const tiles = () => {
    const t = [tile(T('Longueur'), fm(l.len)), tile(T('Dénivelé'), '+' + drop(l) + ' m'), tile(T('Gare aval'), falt(l.bottom)), tile(T('Gare amont'), falt(l.top))];
    if (l.dur > 0) t.push(tile(T('Durée du trajet'), fdur(l.dur)), tile(T('Vitesse moyenne'), dec((l.len / l.dur).toFixed(1)) + ' m/s'));
    if (l.cap) t.push(tile(T('Débit'), T('{0} pers./h', l.cap)));
    if (l.occ) t.push(tile(T('Places'), l.occ));
    return t;
  };
  return {
    pts: l.pts,
    html: () => `
      <div style="display:flex;gap:12px;align-items:center;margin-bottom:12px"><span class="badge" style="width:44px;height:44px;background:${CATS.lift.color};color:#111;font-size:18px">▲</span>
        <div><h2>${esc(liftTitle(l))}</h2><p class="sub" style="margin:0">${esc([liftKind(l), area && nm(area)].filter(Boolean).join(' · '))}</p></div></div>
      <div class="btns"><button class="btn" data-act="fly" style="background:#e08a00">${T('Voir en 3D')}</button></div>
      <div class="grid">${tiles().join('')}</div>
      ${infoRows([[T('Chauffé'), yesno(l.heat)], [T('Bulle de protection'), yesno(l.bubble)]])}
      <p class="note">${T('Débit, durée et places sont saisis par la communauté OpenStreetMap et peuvent manquer.')}</p>`,
    fly: () => flyToPts(l.pts)
  };
}

body.addEventListener('click', e => {
  const t = e.target.closest('[data-act],[data-run],[data-lift],[data-tab]');
  if (!t) return;
  const v = stack[stack.length - 1];
  if (t.dataset.act === 'fly') { v.fly(); setSheet('peek'); }
  else if (t.dataset.tab) { v.tab(+t.dataset.tab); render(); }
  else if (t.dataset.run) { const r = D.runs[+t.dataset.run]; show(runView(r)); flyToPts(r.pts); setSheet('peek'); }
  else if (t.dataset.lift) { const l = D.lifts[+t.dataset.lift]; show(liftView(l)); flyToPts(l.pts); setSheet('peek'); }
});

function openArea(a) { show(areaView(a), true); setSheet('peek'); flyToArea(a); }

// ---------- Toucher la carte ----------
function segDist(p, a, b) {
  const dx = b.x - a.x, dy = b.y - a.y, l2 = dx * dx + dy * dy;
  const t = l2 ? Math.max(0, Math.min(1, ((p.x - a.x) * dx + (p.y - a.y) * dy) / l2)) : 0;
  return Math.hypot(p.x - a.x - t * dx, p.y - a.y - t * dy);
}
map.on('click', e => {
  if (!D) return;
  const p = e.point, bb = [[p.x - 18, p.y - 18], [p.x + 18, p.y + 18]];
  const pin = map.queryRenderedFeatures(bb, { layers: ['clusters', 'areas-pt', 'areas-label'] });
  if (pin.length) {
    const f = pin[0];
    if (f.properties.cluster) {
      map.getSource('areas').getClusterExpansionZoom(f.properties.cluster_id)
        .then(z => map.easeTo({ center: f.geometry.coordinates, zoom: z + 0.6 }));
    } else if (areaById[f.properties.id]) openArea(areaById[f.properties.id]);
    return;
  }
  const hits = map.queryRenderedFeatures(bb, { layers: ['runs-solid', 'runs-dash', 'lifts'] });
  let best = null;
  for (const f of hits) {
    const isLift = f.layer.id === 'lifts';
    const obj = isLift ? D.lifts[f.properties.i] : D.runs[f.properties.i];
    const sp = obj.pts.map(q => map.project([q[1], q[0]]));
    let d = Infinity;
    for (let i = 0; i < sp.length - 1; i++) d = Math.min(d, segDist(p, sp[i], sp[i + 1]));
    if (!best || d < best.d) best = { d, isLift, obj };
  }
  if (best) show(best.isLift ? liftView(best.obj) : runView(best.obj), true);
});
for (const id of ['clusters', 'areas-pt', 'runs-solid', 'runs-dash', 'lifts']) {
  map.on('mouseenter', id, () => (map.getCanvas().style.cursor = 'pointer'));
  map.on('mouseleave', id, () => (map.getCanvas().style.cursor = ''));
}

// ---------- Recherche ----------
const openPanel = id => { $('#' + id).classList.add('open'); };
const closePanel = id => { $('#' + id).classList.remove('open'); };
document.querySelectorAll('[data-close]').forEach(b => (b.onclick = () => closePanel(b.dataset.close)));
function renderResults() {
  const q = norm($('#q').value), reg = $('#region').value, s = $('#sort').value;
  let list = areas.filter(a => (!reg || a.region === reg) && (!q || norm(a.name + ' ' + a.sub).includes(q)));
  if (s === 'alt') list = list.slice().sort((x, y) => (y.maxE || 0) - (x.maxE || 0));
  if (s === 'az') list = list.slice().sort((x, y) => x.name.localeCompare(y.name, 'fr'));
  const dots = a => ['easy', 'intermediate', 'advanced'].map(k => a.runs['downhill:' + k] ? `<span><i style="background:${CATS[k].color}"></i>${a.runs['downhill:' + k].n}</span>` : '').join('');
  $('#results').innerHTML = `<div class="count">${T('{0} stations', list.length)}</div>` + list.map(a => `
    <button class="row" data-area="${esc(a.id)}">
      <span class="ar-ic" style="background:${a.dk > 0 ? '#d71920' : '#00a9b0'}"><svg class="ic" viewBox="0 0 24 24"><path d="M3 20 10 8l4 6 3-4 4 10z"/></svg></span>
      <span class="t"><b>${esc(nm(a))}</b><small>${esc(a.sub)}</small><span class="mini">${dots(a)}</span></span>
      <span class="ar-r"><b>${a.dk > 0 ? fkm(a.dk) : fkm(a.nk)}</b>${T('{0} remontées', a.liftCount)}<br>↑ ${falt(a.maxE)}</span>
    </button>`).join('');
}
$('#results').addEventListener('click', e => {
  const b = e.target.closest('[data-area]');
  if (!b) return;
  closePanel('searchPanel');
  openArea(areaById[b.dataset.area]);
});
['q', 'region', 'sort'].forEach(id => $('#' + id).addEventListener('input', renderResults));
$('#openSearch').onclick = () => { renderResults(); openPanel('searchPanel'); };

// ---------- Filtres et fonds ----------
function renderFilters() {
  const tog = c => `<div class="tog"><span class="sw" style="background:${CATS[c].color}"></span><label for="f-${c}">${catLabel(c)}</label><input type="checkbox" id="f-${c}" data-cat="${c}" ${visible.has(c) ? 'checked' : ''}></div>`;
  const bases = [['sat', 'Satellite'], ['winter', 'Carte d’hiver'], ['summer', 'Carte']];
  $('#filters').innerHTML = `
    <p class="sec">${T('Fond de carte')}</p><div class="choice">${bases.map(([k, l]) => `<button data-base="${k}" class="${baseStyle === k ? 'on' : ''}">${T(l)}</button>`).join('')}</div>
    <p class="sec">${T('Ski alpin')}</p>${ALPINE.map(tog).join('')}
    <p class="sec">${T('Autres')}</p>${OTHER.map(tog).join('')}
    <div class="btns" style="margin-top:16px"><button class="btn alt" data-all="1">${T('Tout afficher')}</button><button class="btn alt" data-all="0">${T('Par défaut')}</button></div>
    <p class="note">${T(matchMedia('(pointer: fine)').matches
      ? 'Clique sur une piste ou une remontée pour voir sa fiche. Clic droit et glisser : incliner et tourner la carte.'
      : 'Touche une piste ou une remontée pour voir sa fiche. À deux doigts : glisse vers le haut pour incliner la carte, tourne pour pivoter.')}</p>`;
}
$('#filters').addEventListener('change', e => {
  const c = e.target.dataset.cat; if (!c) return;
  e.target.checked ? visible.add(c) : visible.delete(c);
  applyFilters();
});
$('#filters').addEventListener('click', e => {
  const b = e.target.closest('[data-base],[data-all]'); if (!b) return;
  if (b.dataset.base) { baseStyle = b.dataset.base; store.set('base', baseStyle); applyBase(); }
  else { visible = new Set(b.dataset.all === '1' ? Object.keys(CATS) : DEFAULT_VISIBLE); applyFilters(); }
  renderFilters();
});
$('#btnFilters').onclick = () => { renderFilters(); openPanel('filterPanel'); };
$('#btnStyle').onclick = () => {
  const order = ['sat', 'winter', 'summer'];
  baseStyle = order[(order.indexOf(baseStyle) + 1) % order.length];
  store.set('base', baseStyle); applyBase();
  toast(T({ sat: 'Satellite', winter: 'Carte d’hiver', summer: 'Carte' }[baseStyle]));
};
$('#btn3d').onclick = () => set3d(!is3d);
$('#btnHome').onclick = () => map.flyTo({ ...SWISS, duration: 1500 });

$('#btnLocate').onclick = () => {
  if (!navigator.geolocation) return toast(T('Position indisponible'));
  toast(T('Recherche de ta position…'));
  navigator.geolocation.getCurrentPosition(pos => {
    const ll = [pos.coords.longitude, pos.coords.latitude];
    map.getSource('me')?.setData({ type: 'Feature', properties: {}, geometry: { type: 'Point', coordinates: ll } });
    map.flyTo({ center: ll, zoom: 14, pitch: is3d ? 55 : 0, duration: 1600 });
  }, () => toast(T('Position refusée ou introuvable')), { enableHighAccuracy: true, timeout: 15000 });
};

let toastEl = null, toastT = 0;
function toast(msg) {
  if (!toastEl) { toastEl = document.createElement('div'); toastEl.style.cssText = 'position:fixed;left:50%;top:72px;transform:translateX(-50%);z-index:30;background:rgba(20,22,26,.88);color:#fff;padding:8px 14px;border-radius:16px;font-size:14px;transition:opacity .3s;pointer-events:none'; document.body.appendChild(toastEl); }
  toastEl.textContent = msg; toastEl.style.opacity = 1;
  clearTimeout(toastT); toastT = setTimeout(() => (toastEl.style.opacity = 0), 1800);
}

// ---------- Réglages : langue et avis ----------
let fbDraft = '';
function applyStatic() {
  document.documentElement.lang = lang;
  document.querySelectorAll('[data-t]').forEach(e => (e.textContent = T(e.dataset.t)));
  document.querySelectorAll('[data-ta]').forEach(e => e.setAttribute('aria-label', T(e.dataset.ta)));
}
function renderSettings() {
  $('#settings').innerHTML = `
    <p class="sec">${T('Langue')}</p>
    <div class="choice langs">${LANGS.map(([c, n]) => `<button data-lang="${c}" class="${c === lang ? 'on' : ''}" lang="${c}">${n}</button>`).join('')}</div>
    ${lang === 'rm' ? `<p class="note">${T('Le romanche est traduit au mieux : signale-nous les erreurs !')}</p>` : ''}
    ${FEEDBACK_TO ? `<p class="sec">${T('Ton avis')}</p>
    <p style="margin:8px 0 10px">${T('Une idée, un bug, une station qui manque ? Dis-le-nous !')}</p>
    <textarea class="field area" id="fbText" rows="5" placeholder="${esc(T('Écris ton message ici…'))}">${esc(fbDraft)}</textarea>
    <div class="btns" style="margin-top:10px"><button class="btn" id="fbSend">${T('Envoyer par e-mail')}</button></div>
    <p class="note">${T("Ton app mail s'ouvre avec ton message : il ne reste qu'à l'envoyer.")}</p>` : ''}
    <p class="sec">${T('À propos')}</p>
    <p class="note">Ski Suisse · ${T('Version {0}', esc(APP_VERSION))}<br>${T('Carte 3D des pistes de ski suisses. Données © OpenStreetMap / OpenSkiMap, swisstopo, LiftRadar, Windy.')}</p>`;
}
function setLang(l) {
  lang = l; store.set('lang', l);
  applyStatic(); renderSettings();
  if (D) { applyFilters(); if ($('#searchPanel').classList.contains('open')) renderResults(); }
  for (const v of stack) { delete v.liveHtml; delete v.camsHtml; }
  if (stack.length) render(body.scrollTop);
}
function sendFeedback() {
  const ua = navigator.userAgent, android = /Android ([\d.]+)/.exec(ua);
  const device = android ? 'Android ' + android[1] : /Windows/.test(ua) ? 'Windows' : navigator.platform;
  const text = `${$('#fbText').value.trim()}\n\n—\nSki Suisse ${APP_VERSION} · ${T('Appareil')} : ${device} · ${T('Langue')} : ${lang}`;
  location.href = `mailto:${FEEDBACK_TO}?subject=${encodeURIComponent(T('Avis sur Ski Suisse'))}&body=${encodeURIComponent(text)}`;
}
$('#settings').addEventListener('click', e => {
  const b = e.target.closest('[data-lang]');
  if (b) { if ($('#fbText')) fbDraft = $('#fbText').value; setLang(b.dataset.lang); }
  else if (e.target.closest('#fbSend')) sendFeedback();
});
$('#settings').addEventListener('input', e => { if (e.target.id === 'fbText') fbDraft = e.target.value; });
$('#btnSettings').onclick = () => { renderSettings(); openPanel('settingsPanel'); };

// ---------- Bouton retour Android ----------
window.appBack = () => {
  for (const id of ['searchPanel', 'filterPanel', 'settingsPanel']) if ($('#' + id).classList.contains('open')) { closePanel(id); return true; }
  if (back()) return true;
  if (sheet.dataset.s !== 'closed') { closeSheet(); return true; }
  return false;
};

// ---------- Touche Échap (PC) : même rôle que le bouton retour Android ----------
document.addEventListener('keydown', e => {
  if (e.key === 'Escape' && !(e.target instanceof HTMLInputElement && e.target.value)) window.appBack();
});

// ---------- Démarrage ----------
const mapReady = new Promise(r => map.on('load', r));
const i18nReady = fetch('i18n.json').then(r => r.json()).then(j => { I18N = j; }).catch(() => {}).then(applyStatic);
Promise.all([loadData(), mapReady, i18nReady]).then(() => {
  applyBase();
  addDataLayers();
  $('#loading').remove();
  $('#openSearch').disabled = false;
  const regions = [...new Set(areas.map(a => a.region).filter(Boolean))].sort((x, y) => x.localeCompare(y, 'fr'));
  $('#region').insertAdjacentHTML('beforeend', regions.map(r => `<option>${esc(r)}</option>`).join(''));
  map.easeTo({ pitch: 45, duration: 1200 });
}).catch(err => {
  $('#loading').innerHTML = `<div><strong>${T('Erreur de chargement')}</strong><p>${esc(err && err.message)}</p></div>`;
});
}
