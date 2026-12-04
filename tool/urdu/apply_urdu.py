import json,sys,collections,difflib
sys.path.insert(0,'/workspace/work'); from align import align; from norm import norm,shingles
R='holy-quran/assets/duas'
MDC_TR='Mafatih al-Jinan (Shaykh Abbas Qummi), Urdu tr. Allama Riaz Hussain Najafi, Allama Syed Niaz Hussain Naqvi, Maulana Muhammad Ali Fazil (via mafatih.duas.co, text from shiaonlinelibrary/alhassanain network)'
idx=json.load(open(R+'/index.json')); mdc=json.load(open('mdc/mdc.json')); M=json.load(open('match.json'))
log=[]
def merge_rows(rows, groups):
    """groups: list of (idxs,u). returns new rows list"""
    gmap={g[0][0]:g for g in groups}; skip=set()
    for g in groups: skip|=set(g[0][1:])
    out=[]
    for i,r in enumerate(rows):
        if i in skip: continue
        if i in gmap:
            idxs,u,_=gmap[i]
            if len(idxs)>1:
                # only merge if contiguous (no h/i rows between)
                nr={'n':rows[idxs[0]].get('n')}
                for k in ('a','t','e'):
                    v=' '.join(rows[j][k] for j in idxs if rows[j].get(k))
                    if v: nr[k]=v
                nr['u']=u; nr['us']='mdc'
                out.append(nr); continue
            r=dict(r); r['u']=u; r['us']='mdc'
        out.append(r)
    return out
stats=collections.Counter()
for it in idx['items']:
    key=str(it['id']); m=M.get(key)
    p=f"{R}/texts/{it['id']}.json"; t=json.load(open(p)); rows=t['rows']
    rec=[r for r in rows if 'a' in r]; nu=sum(1 for r in rec if r.get('u'))
    before='full' if nu==len(rec) else 'none' if nu==0 else 'partial'
    it['ur_before']=before
    if not m or not m['best'] or m['best'][0][1]<0.6: continue
    pg,score=m['best'][0]
    groups,cov=align(rows,mdc[pg]['rows'],min_sim=0.85)
    # reject groups spanning non-recited rows
    groups=[g for g in groups if g[0]==list(range(g[0][0],g[0][-1]+1))]
    covered=sum(len(g[0]) for g in groups)
    frac=covered/len(rec)
    if before=='none' and frac<0.3: continue
    if before in('full','partial') and frac<0.5:
        # fill only missing rows where group is single-row
        fill=[g for g in groups if len(g[0])==1 and not rows[g[0][0]].get('u')]
        if not fill: continue
        groups=fill
    elif before in('full','partial'):  # replace aligned rows
        # replace: clear duas.pro urdu on rows we cover; keep duas.pro on others, tagged
        for r in rows:
            if r.get('u'): r['us']='duas.pro'
    new=merge_rows(rows,groups)
    if before in('full','partial') and frac>=0.9:
        pass
    t['rows']=new; json.dump(t,open(p,'w'),ensure_ascii=False,separators=(',',':'))
    it['lines']=len(new)
    it['src_ur_page']='https://mafatih.duas.co/'+pg
    it['ar_check']={'source':'Mafatih al-Jinan (mafatih.duas.co/'+pg+')','match':score}
    if not it.get('name_ur'): it['name_ur']=mdc[pg]['title']
    stats[(before,'applied')]+=1
    log.append((it['id'],it['name'],before,pg,round(frac,2),len(groups)))
json.dump(log,open('apply_log.json','w'),ensure_ascii=False,indent=0)
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
print(stats)
