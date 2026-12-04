import json,sys,collections
sys.path.insert(0,'/workspace/work'); from align import align; from norm import norm
R='/workspace/work/holy-quran/assets/duas'
idx=json.load(open(R+'/index.json')); M=json.load(open('fz_match.json'))
log=[]; tot_before=tot_after=0
def merge(rows,groups):
    gmap={g[0][0]:g for g in groups}; skip=set()
    for g in groups: skip|=set(g[0][1:])
    out=[]
    for i,r in enumerate(rows):
        if i in skip: continue
        if i in gmap:
            idxs,u,_=gmap[i]
            if len(idxs)>1:
                nr={'n':rows[idxs[0]].get('n')} if rows[idxs[0]].get('n') else {}
                for k in ('a','t','e'):
                    v=' '.join(rows[j][k] for j in idxs if rows[j].get(k))
                    if v: nr[k]=v
                r=nr
            else: r=dict(r)
            r['u']=u; r['us']='fzic'
        out.append(r)
    return out
# exact index
EX=collections.defaultdict(collections.Counter)
import glob
for f in glob.glob('p/*.json'):
    for r in json.load(open(f))['rows']:
        if r.get('a') and r.get('u'): EX[norm(r['a'])][(r['u'],json.load(open(f))['url'] if False else f)]+=1
for it in idx['items']:
    key=str(it['id'])
    p=f"{R}/texts/{it['id']}.json"; t=json.load(open(p)); rows=t['rows']
    miss0=sum(1 for r in rows if r.get('a') and not r.get('u'))
    if not miss0: continue
    pages=[]
    for f,sc in M.get(key,[]):
        if sc<0.75: continue
        pr=[r for r in json.load(open(f))['rows'] if r.get('a')]
        groups,cov=align(rows,pr,min_sim=0.85)
        groups=[g for g in groups if g[0]==list(range(g[0][0],g[0][-1]+1)) and all(not rows[i].get('u') for i in g[0]) and all(rows[i].get('a') for i in g[0])]
        if groups:
            rows=merge(rows,groups); pages.append(json.load(open(f))['url'])
    # exact fills
    for r in rows:
        if r.get('a') and not r.get('u'):
            n=norm(r['a'])
            if len(n)>=8 and n in EX:
                (u,f),_=EX[n].most_common(1)[0]
                r['u']=u; r['us']='fzic'; pg=json.load(open(f))['url']
                if pg not in pages: pages.append(pg)
    miss1=sum(1 for r in rows if r.get('a') and not r.get('u'))
    if miss1<miss0:
        t['rows']=rows; json.dump(t,open(p,'w'),ensure_ascii=False,separators=(',',':'))
        it['lines']=len(rows); it['src_ur_fzic']=pages
        log.append((it['id'],it['name'],miss0,miss1,pages))
    tot_before+=miss0; tot_after+=miss1
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
json.dump(log,open('fz_log.json','w'),ensure_ascii=False,indent=0)
print('missing lines before',tot_before,'after',tot_after,'items changed',len(log))
for l in log: print(l[0],l[1][:35],l[2],'->',l[3])
