import json, sys, math
src = sys.argv[1]
def isch(p): return any(pl.get('iso3166_1Alpha2')=='CH' for pl in (p.get('places') or []))
def lines(path):
    with open(path) as f:
        for ln in f:
            if '"iso3166_1Alpha2":"CH"' not in ln and "'CH'" not in ln: continue
            ln=ln.strip().rstrip(',')
            if not ln.startswith('{'): continue
            try: yield json.loads(ln)
            except Exception: pass
def hav(a,b):
    R=6371000; la1,lo1,la2,lo2=map(math.radians,(a[1],a[0],b[1],b[0]))
    h=math.sin((la2-la1)/2)**2+math.cos(la1)*math.cos(la2)*math.sin((lo2-lo1)/2)**2
    return 2*R*math.asin(math.sqrt(h))
def dp(pts,eps=0.00004):
    if len(pts)<3: return pts
    a,b=pts[0],pts[-1]; dmax=0; idx=0
    for i in range(1,len(pts)-1):
        p=pts[i]; dx,dy=b[0]-a[0],b[1]-a[1]
        if dx==dy==0: d=math.hypot(p[0]-a[0],p[1]-a[1])
        else:
            t=max(0,min(1,((p[0]-a[0])*dx+(p[1]-a[1])*dy)/(dx*dx+dy*dy)))
            d=math.hypot(p[0]-a[0]-t*dx,p[1]-a[1]-t*dy)
        if d>dmax: dmax,idx=d,i
    if dmax>eps: return dp(pts[:idx+1],eps)[:-1]+dp(pts[idx:],eps)
    return [a,b]
def geomlines(g):
    t=g['type']; c=g['coordinates']
    if t=='LineString': return [c]
    if t=='MultiLineString': return c
    if t=='Polygon': return [c[0]]
    if t=='MultiPolygon': return [p[0] for p in c]
    return []
def pack(line):
    pts=dp(line)
    return [[round(p[1],5),round(p[0],5),int(round(p[2])) if len(p)>2 and p[2] is not None else 0] for p in pts]
def length(line): return sum(hav(line[i],line[i+1]) for i in range(len(line)-1))
def elev(line):
    z=[p[2] for p in line if len(p)>2 and p[2] is not None]
    return (min(z),max(z)) if z else (None,None)
def sa(p): return [s['properties']['id'] if 'properties' in s else s.get('id') for s in (p.get('skiAreas') or [])]
def loc(p):
    for pl in p.get('places') or []:
        e=(pl.get('localized') or {}).get('en') or {}
        return e.get('region'), e.get('locality')
    return None,None

areas=[]
d=json.load(open(f'{src}/ski_areas.geojson'))
for f in d['features']:
    p=f['properties']
    if not isch(p): continue
    g=f['geometry']
    vh=p.get('viewportHint') or {}
    c=vh.get('center')
    if not c:
        pts=[q for l in geomlines(g) for q in l] or [g['coordinates']]
        c=[sum(q[0] for q in pts)/len(pts), sum(q[1] for q in pts)/len(pts)]
    st=p.get('statistics') or {}
    diff={}
    for act,v in ((st.get('runs') or {}).get('byActivity') or {}).items():
        for k,s in (v.get('byDifficulty') or {}).items():
            key=f'{act}:{k}'; diff[key]={'n':s['count'],'km':round(s['lengthInKm'],2)}
    lifts=(st.get('lifts') or {}).get('byType') or {}
    reg,locl=loc(p)
    areas.append({'id':p['id'],'name':p.get('name') or 'Sans nom','lat':round(c[1],5),'lon':round(c[0],5),
      'region':reg,'locality':locl,'status':p.get('status'),'activities':p.get('activities') or [],
      'web':(p.get('websites') or [None])[0],'minE':st.get('minElevation'),'maxE':st.get('maxElevation'),
      'runs':diff,'liftCount':sum(v['count'] for v in lifts.values()),
      'liftKm':round(sum(v['lengthInKm'] for v in lifts.values()),2),
      'span':max(vh.get('rotatedWidthMeters') or 0, vh.get('rotatedHeightMeters') or 0)})

runs=[]
for f in lines(f'{src}/runs.geojson'):
    p=f['properties']
    if not isch(p): continue
    uses=p.get('uses') or []
    if not ({'downhill','nordic','skitour','sled'} & set(uses)): continue
    for l in geomlines(f['geometry']):
        if len(l)<2: continue
        lo,hi=elev(l)
        runs.append({'id':p['id'],'name':p.get('name'),'ref':p.get('ref'),'use':uses[0],'diff':p.get('difficulty'),
          'groom':p.get('grooming'),'lit':p.get('lit'),'snow':p.get('snowmaking'),'status':p.get('status'),
          'areas':sa(p),'len':int(length(l)),'top':lo and int(hi),'bottom':lo and int(lo),'pts':pack(l)})
lifts=[]
for f in lines(f'{src}/lifts.geojson'):
    p=f['properties']
    if not isch(p): continue
    for l in geomlines(f['geometry']):
        if len(l)<2: continue
        lo,hi=elev(l)
        lifts.append({'id':p['id'],'name':p.get('name'),'ref':p.get('ref'),'type':p.get('liftType'),
          'cap':p.get('capacity'),'dur':p.get('duration'),'occ':p.get('occupancy'),'heat':p.get('heating'),
          'bubble':p.get('bubble'),'status':p.get('status'),'areas':sa(p),'len':int(length(l)),
          'top':lo and int(hi),'bottom':lo and int(lo),'pts':pack(l)})
print(len(areas),len(runs),len(lifts))
out={'generated':'OpenSkiMap / OpenStreetMap','areas':areas,'runs':runs,'lifts':lifts}
json.dump(out,open(sys.argv[2],'w'),separators=(',',':'),ensure_ascii=False)
