"""Links each resort in swiss_ski.json to LiftRadar resorts (live slope status).

LiftRadar (https://liftradar.eu, CC BY 4.0 data) has no OpenSkiMap identifier, so resorts are matched by name
and position. The result is added to each resort in the "lr" field (list of LiftRadar identifiers).

Usage:  python3 liftradar_ids.py SkiSuisse/swiss_ski.json android/assets/swiss_ski.json
"""
import json, math, re, sys, unicodedata, urllib.request

INDEX = 'https://liftradar.eu/json/index.json'
STOP = {'ski', 'skigebiet', 'bergbahnen', 'bergbahn', 'arena', 'region', 'les', 'le', 'la', 'de', 'des', 'du', 'et',
        'am', 'im', 'an', 'der', 'die', 'und', 'sur', 'paradise', 'resort', 'area', 'station', 'domaine', 'skiable'}


def norm(s):
    s = unicodedata.normalize('NFD', s or '').encode('ascii', 'ignore').decode().lower()
    return re.sub(r'[^a-z0-9]+', ' ', s).strip()


def words(s):
    return {w for w in norm(s).split() if len(w) > 2 and w not in STOP}


def km(a, b):
    la1, lo1, la2, lo2 = map(math.radians, (a[0], a[1], b[0], b[1]))
    h = math.sin((la2 - la1) / 2) ** 2 + math.cos(la1) * math.cos(la2) * math.sin((lo2 - lo1) / 2) ** 2
    return 12742 * math.asin(math.sqrt(h))


def downhill_km(a):
    return sum(v['km'] for k, v in a['runs'].items() if k.startswith('downhill:'))


def match(areas, resorts):
    """For each LiftRadar resort, the map resort that matches it best."""
    live = [a for a in areas if a.get('status') != 'abandoned' and (downhill_km(a) > 0 or a['liftCount'] > 0)]
    links = {}
    for r in resorts:
        pos = (r['location']['lat'], r['location']['lon'])
        rw = words(r['name']) | {w for al in r.get('aliases') or [] for w in words(al)}
        best = None
        for a in live:
            d = km(pos, (a['lat'], a['lon']))
            if d > 25:
                continue
            common = rw & (words(a['name']) | words(a.get('locality')))
            # the name counts most; with equal names, the closest and largest resort wins
            score = len(common) * 10 - d + min(downhill_km(a), 300) / 100
            if not common and (d > 4 or downhill_km(a) < 1):
                continue
            if best is None or score > best[0]:
                best = (score, a, d, sorted(common))
        if not best:
            continue
        links.setdefault(best[1]['id'], []).append((r['id'], best[2], best[3]))
        # Ski areas overlap ("Adelboden" is also part of "Adelboden - Lenk"), so nearby resorts with the same
        # name are linked too. Slopes and lifts are then checked one by one by altitude.
        for a in live:
            if a is best[1] or km(pos, (a['lat'], a['lon'])) > 15:
                continue
            common = words(r['name']) & words(a['name'])
            if common:
                links.setdefault(a['id'], []).append((r['id'], km(pos, (a['lat'], a['lon'])), sorted(common)))
    return links


def main(paths):
    with urllib.request.urlopen(urllib.request.Request(INDEX, headers={'User-Agent': 'SkiSuisse-data-update'})) as f:
        resorts = [r for r in json.load(f)['resorts'] if r['country'] == 'ch']
    data = json.load(open(paths[0], encoding='utf-8'))
    links = match(data['areas'], resorts)
    for a in data['areas']:
        ids = [x[0] for x in links.get(a['id'], [])]
        if ids:
            a['lr'] = ids
        else:
            a.pop('lr', None)
    for aid, xs in sorted(links.items(), key=lambda kv: kv[1][0][0]):
        name = next(a['name'] for a in data['areas'] if a['id'] == aid)
        print(f"{name[:45]:45} <- " + ', '.join(f"{i} ({d:.1f} km{', ' + '/'.join(c) if c else ''})" for i, d, c in xs))
    print(f"{sum(len(v) for v in links.values())} / {len(resorts)} LiftRadar resorts linked to {len(links)} map resorts")
    out = json.dumps(data, ensure_ascii=False, separators=(',', ':'))
    for p in paths:
        open(p, 'w', encoding='utf-8').write(out)


if __name__ == '__main__':
    main(sys.argv[1:])
