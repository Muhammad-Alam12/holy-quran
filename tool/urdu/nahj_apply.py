import json,sys,collections
sys.path.insert(0,'/workspace/work'); from norm import norm,shingles; from align import align
P='holy-quran/assets/library/nahj.json'
j=json.load(open(P)); d=json.load(open('nba/db.json'))
cats={'Sermons':'sermon','Letters':'letter','Sayings':'saying'}
before=collections.Counter(); after=collections.Counter()
def tally(c):
    for part in j['parts']:
        for it in part['items']:
            for p in it['p']:
                c['e_'+('h' if p.get('es')=='h' else 'ai' if p.get('e') else 'missing')]+=1
                c['u_'+(('h' if p.get('us')=='h' else 'ai') if p.get('u') else 'missing')]+=1
tally(before)
for part in j['parts']:
    B=d[cats[part['title']]]
    inv=collections.defaultdict(set); bs={}
    for k,b in enumerate(B):
        S=shingles(norm(''.join(b['paraAlign']['ar'])),8); bs[k]=S
        for x in S: inv[x].add(k)
    for it in part['items']:
        S=shingles(norm(''.join(p['a'] for p in it['p'])),8)
        c=collections.Counter()
        for x in S:
            for k in inv.get(x,()): c[k]+=1
        if not c: continue
        k,v=c.most_common(1)[0]
        if v/len(S)<0.6: continue
        pa=B[k]['paraAlign']; n=len(pa['ar'])
        def rows(key): return [{'a':pa['ar'][i],'u':(pa.get(key) or ['']*n)[i] if i<len(pa.get(key) or []) else ''} for i in range(n)]
        our=[{'a':p['a']} for p in it['p']]
        res={}
        for key,name in (('l2','Sayed Ali Reza'),('l30','Mufti Jafar Husain'),('l15','Allama Syed Zeeshan Haider Jawadi')):
            groups,cov=align(our,rows(key),tol=12,min_sim=0.85)
            for g in groups:
                if len(g[0])!=1: continue
                i=g[0][0]
                # require every contributing balagha para to have this translation: align() joins only non-empty, so check emptiness
                res.setdefault(i,{})[key]=(g[1],name)
        for i,p in enumerate(it['p']):
            r=res.get(i,{})
            if 'l2' in r and p.get('es')!='h':
                p['e']=r['l2'][0]; p['es']='h'; p['et']=r['l2'][1]
            elif p.get('es')=='h' and 'et' not in p: p['et']='Sayed Ali Raza (via ThaqalaynData)'
            for key in ('l30','l15'):
                if key in r:
                    p['u']=r[key][0]; p['us']='h'; p['ut']=r[key][1]; break
            else:
                if p.get('u') and p.get('us')!='h': p['us']='ai'
        it['bsrc']='https://nahjulbalagha.app/ ('+cats[part['title']]+' '+str(B[k]['num'])+')'
tally(after)
j['source']=('ThaqalaynData (CC0-1.0), from thaqalayn.net: Arabic text and part of the English (Sayed Ali Raza). '
 'Human translations matched paragraph-by-paragraph from nahjulbalagha.app (balagha.app data): English - Sayed Ali Reza; '
 'Urdu - Mufti Jafar Husain, else Allama Syed Zeeshan Haider Jawadi. Per paragraph: es/us = "h" (human, translator in et/ut) or "ai" (machine translation, unreviewed); no u = no Urdu.')
json.dump(j,open(P,'w'),ensure_ascii=False,separators=(',',':'))
print('before',dict(before)); print('after',dict(after))
ut=collections.Counter(p.get('ut') for part in j['parts'] for it in part['items'] for p in it['p'] if p.get('us')=='h'); print(ut)
# post-fix: label untouched paragraphs too
for part in j['parts']:
    for it in part['items']:
        for p in it['p']:
            if p.get('es')=='h' and not p.get('et'): p['et']='Sayed Ali Raza (via ThaqalaynData)'
            if p.get('u') and p.get('us') not in ('h','ai'): p['us']='ai'
json.dump(j,open(P,'w'),ensure_ascii=False,separators=(',',':'))
