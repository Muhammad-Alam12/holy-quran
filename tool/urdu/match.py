import json,sys,collections
sys.path.insert(0,'.'); from norm import norm,shingles
R='holy-quran/assets/duas'
idx=json.load(open(R+'/index.json'))
mdc=json.load(open('mdc/mdc.json'))
pg={k:norm(''.join(r['a'] for r in v['rows'] if 'a' in r)) for k,v in mdc.items()}
pgsh={k:shingles(v) for k,v in pg.items() if v}
inv=collections.defaultdict(set)
for k,S in pgsh.items():
    for x in S: inv[x].add(k)
res={}
for it in idx['items']:
    t=json.load(open(f"{R}/texts/{it['id']}.json"))
    rec=[r for r in t['rows'] if 'a' in r]
    s=norm(''.join(r['a'] for r in rec)); S=shingles(s)
    if not S: continue
    c=collections.Counter()
    for x in S:
        for k in inv.get(x,()): c[k]+=1
    best=[(k,round(v/len(S),3)) for k,v in c.most_common(3)]
    u=sum(1 for r in rec if r.get('u'))
    res[it['id']]={'name':it['name'],'cat':it['category'],'len':len(s),'best':best,'u':'full' if u==len(rec) else 'none' if u==0 else 'partial'}
json.dump(res,open('match.json','w'),ensure_ascii=False,indent=0)
for th in (0.9,0.8,0.7,0.5):
    c=collections.Counter(v['u'] for v in res.values() if v['best'] and v['best'][0][1]>=th); print(th,dict(c))
