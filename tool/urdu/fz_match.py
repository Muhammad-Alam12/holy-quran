import json,glob,sys,collections
sys.path.insert(0,'/workspace/work'); from norm import norm,shingles
R='/workspace/work/holy-quran/assets/duas'
pages={}
for f in glob.glob('p/*.json'):
    d=json.load(open(f))
    rr=[r for r in d['rows'] if r.get('a') and r.get('u')]
    if rr: pages[f]=d
# inverted index of shingles -> pages
inv=collections.defaultdict(set)
psh={}
for f,d in pages.items():
    S=set()
    for r in d['rows']:
        if r.get('a') and r.get('u'): S|=shingles(norm(r['a']))
    psh[f]=S
    for s in S: inv[s].add(f)
idx=json.load(open(R+'/index.json'))['items']
res={}
for it in idx:
    t=json.load(open(f"{R}/texts/{it['id']}.json"))
    miss=[r for r in t['rows'] if r.get('a') and not r.get('u')]
    if not miss: continue
    S=set()
    for r in miss: S|=shingles(norm(r['a']))
    if not S: continue
    c=collections.Counter()
    for s in S:
        for f in inv.get(s,()): c[f]+=1
    best=[(f,round(n/len(S),3)) for f,n in c.most_common(3)]
    res[it['id']]=best
    print(it['id'],it['name'][:40],len(miss),best[:2])
json.dump(res,open('fz_match.json','w'))
