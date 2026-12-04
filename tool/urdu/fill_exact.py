import json,sys,re,collections
sys.path.insert(0,'/workspace/work'); from norm import norm
R='holy-quran/assets'; idx=json.load(open(R+'/duas/index.json')); mdc=json.load(open('mdc/mdc.json'))
D=collections.defaultdict(collections.Counter)
for v in mdc.values():
    for r in v['rows']:
        if 'a' in r and r.get('u'): D[norm(r['a'])][r['u']]+=1
# quran ayahs
Q={}
for s in range(1,115):
    c=json.load(open(f'{R}/quran/chapters/ur/{s}.json'))
    for v in c['verses']: Q[(s,v['id'])]=(norm(v['text']),v['translation'])
nx=nq=0
for it in idx['items']:
    p=f"{R}/duas/texts/{it['id']}.json"; t=json.load(open(p)); ch=False
    m=re.search(r'\[(\d+):(\d+)(?:-(\d+))?\]',it['name'])
    ay=[]
    if m:
        s,a,b=int(m[1]),int(m[2]),int(m[3] or m[2]); ay=[Q[(s,k)] for k in range(a,b+1) if (s,k) in Q]
    for r in t['rows']:
        if 'a' not in r or (r.get('u') and r.get('us') in ('mdc','quran')): continue
        n=norm(r['a']); had=bool(r.get('u'))
        if n in D and len(n)>=8:
            u,c=D[n].most_common(1)[0]
            r['u']=u; r['us']='mdc'; nx+=1; ch=True; continue
        if had: continue
        for qn,qu in ay:
            if n and n==qn:
                r['u']=qu; r['us']='quran'; nq+=1; ch=True; break
    if ch: json.dump(t,open(p,'w'),ensure_ascii=False,separators=(',',':'))
print('exact-row fills',nx,'quran fills',nq)
