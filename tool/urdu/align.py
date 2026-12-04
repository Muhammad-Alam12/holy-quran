import json,sys,difflib,bisect
sys.path.insert(0,'/workspace/work'); from norm import norm,shingles

def concat(texts):
    s='';b=[]
    for t in texts:
        s+=norm(t); b.append(len(s))
    return s,b   # b[i] = end offset of row i

def window(our_s, prow_norm):
    """pick contiguous page-row window covering our text"""
    S=shingles(our_s)
    hits=[len(shingles(x)&S) for x in prow_norm]
    tot=sum(hits)
    if tot==0: return None
    # find densest window: start from rows with hits, cut leading/trailing zero rows using cumulative 2%..98%
    cum=0; lo=None; hi=None
    for i,h in enumerate(hits):
        cum+=h
        if lo is None and cum>=0.01*tot: lo=i
        if hi is None and cum>=0.99*tot: hi=i
    lo=max(0,lo-2); hi=min(len(hits)-1,hi+2)
    return lo,hi

def align(our_rows, page_rows, tol=4, min_sim=0.75):
    """our_rows: list of dicts (full rows list incl h/i). page_rows: list of {'a','u'}.
    returns list of (our_idx_list, urdu_text, sim) assignments"""
    rec=[i for i,r in enumerate(our_rows) if r.get('a')]
    os_,ob=concat([our_rows[i]['a'] for i in rec])
    pr=[r for r in page_rows if 'a' in r]
    pn=[norm(r['a']) for r in pr]
    w=window(os_,pn)
    if not w: return [],0
    lo,hi=w; pr=pr[lo:hi+1]
    ps,pb=concat([r['a'] for r in pr])
    sm=difflib.SequenceMatcher(None,os_,ps,autojunk=False)
    blocks=sm.get_matching_blocks()
    matched=sum(b.size for b in blocks)
    cov=matched/max(1,len(os_))
    # map our position -> page position (position just after char)
    starts=[b.a for b in blocks]
    def mp(pos):
        k=bisect.bisect_right(starts,pos-1)-1
        if k<0: return None
        b=blocks[k]
        if b.a<pos<=b.a+b.size: return b.b+(pos-b.a)
        return None
    anchors=[(-1,-1)]  # (our row idx in rec, page row idx)
    for i,e in enumerate(ob):
        p=mp(e)
        if p is None: continue
        j=min(range(len(pb)),key=lambda j:abs(pb[j]-p))
        if abs(pb[j]-p)<=tol and j>anchors[-1][1]: anchors.append((i,j))
    out=[]
    for (i0,j0),(i1,j1) in zip(anchors,anchors[1:]):
        oi=list(range(i0+1,i1+1)); pj=list(range(j0+1,j1+1))
        if not oi or not pj: continue
        a=''.join(norm(our_rows[rec[i]]['a']) for i in oi); b=''.join(pn[lo+j] for j in pj)
        sim=difflib.SequenceMatcher(None,a,b,autojunk=False).ratio() if len(a)+len(b)<6000 else 0.9
        if sim<min_sim: continue
        u=' '.join(pr[j]['u'] for j in pj if pr[j].get('u'))
        if not u: continue
        out.append(([rec[i] for i in oi],u,round(sim,3)))
    return out,cov
