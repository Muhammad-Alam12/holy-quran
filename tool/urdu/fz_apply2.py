import json,sys,collections,difflib,glob
sys.path.insert(0,'/workspace/work'); import align as A; from norm import norm
R='/workspace/work/holy-quran/assets/duas'
idx=json.load(open(R+'/index.json')); M=json.load(open('fz_match.json'))
TOL=int(sys.argv[1]) if len(sys.argv)>1 else 10
def block_ar(pr,u):
    us=[r.get('u','') for r in pr]
    for i in range(len(pr)):
        s=''
        for j in range(i,len(pr)):
            if pr[j].get('u'): s=(s+' '+pr[j]['u']).strip()
            if s==u: return ''.join(norm(pr[k]['a']) for k in range(i,j+1))
            if len(s)>len(u): break
    return None
def merge(rows,groups):
    gmap={g[0]:g for g in groups}; skip=set()
    for g in groups: skip|=set(range(g[0]+1,g[1]+1))
    out=[]
    for i,r in enumerate(rows):
        if i in skip: continue
        if i in gmap:
            a,b,u=gmap[i]
            if b>a:
                nr={'n':rows[a].get('n')} if rows[a].get('n') else {}
                for k in ('a','t','e'):
                    v=' '.join(rows[j][k] for j in range(a,b+1) if rows[j].get(k))
                    if v: nr[k]=v
                r=nr
            else: r=dict(r)
            r['u']=u; r['us']='fzic'
        out.append(r)
    return out
log=[];tb=ta=0
for it in idx['items']:
    key=str(it['id']); p=f"{R}/texts/{it['id']}.json"; t=json.load(open(p)); rows=t['rows']
    miss0=sum(1 for r in rows if r.get('a') and not r.get('u'))
    if not miss0: continue
    pages=list(it.get('src_ur_fzic',[]))
    for f,sc in M.get(key,[]):
        if sc<0.75: continue
        d=json.load(open(f)); pr=[r for r in d['rows'] if r.get('a')]
        groups,cov=A.align(rows,pr,tol=TOL,min_sim=0.8)
        acc=[]
        for idxs,u,sim in groups:
            if idxs!=list(range(idxs[0],idxs[-1]+1)) or not all(rows[i].get('a') for i in idxs): continue
            a,b=idxs[0],idxs[-1]
            while a<=b and rows[a].get('u'): a+=1
            while b>=a and rows[b].get('u'): b-=1
            if a>b: continue
            if any(rows[i].get('u') for i in range(a,b+1)): continue
            ba=block_ar(pr,u)
            if not ba: continue
            oa=''.join(norm(rows[i]['a']) for i in range(a,b+1))
            s=difflib.SequenceMatcher(None,oa,ba,autojunk=False).ratio()
            if s>=0.88: acc.append((a,b,u))
        if acc:
            rows=merge(rows,acc)
            if d['url'] not in pages: pages.append(d['url'])
    miss1=sum(1 for r in rows if r.get('a') and not r.get('u'))
    if miss1<miss0:
        t['rows']=rows; json.dump(t,open(p,'w'),ensure_ascii=False,separators=(',',':'))
        it['lines']=len(rows); it['src_ur_fzic']=pages; log.append((it['id'],it['name'][:35],miss0,miss1))
    tb+=miss0; ta+=miss1
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
print('before',tb,'after',ta); [print(*l) for l in log]
