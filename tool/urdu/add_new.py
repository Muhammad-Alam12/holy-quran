import json,sys,re,html,collections
sys.path.insert(0,'/workspace/work'); from norm import norm,shingles; from align import window
R='holy-quran/assets/duas'
idx=json.load(open(R+'/index.json')); mdc=json.load(open('mdc/mdc.json'))
def parse_dorg(f):
    s=open(f,encoding='utf-8',errors='replace').read()
    rows=[]
    for m in re.finditer(r'<div class="(Ara|Trl|Tra)">(.*?)</div>',s,re.S):
        k=m.group(1); v=html.unescape(re.sub(r'<[^>]+>','',m.group(2))); v=re.sub(r'\s+',' ',v).strip()
        if k=='Ara': rows.append({'a':v})
        elif rows and k=='Trl' and 't' not in rows[-1]: rows[-1]['t']=v
        elif rows and k=='Tra' and 'e' not in rows[-1]: rows[-1]['e']=v
    return [r for r in rows if r.get('a')]
NEW=[ # (mafatih slug, duas.org file, name, category, duas.org url)
 ('ziarat-imams-baqee','dorg/x_ziaratbaqi.htm','Ziarat of the Imams of Baqi','ziyarat','https://www.duas.org/ziaratbaqi.htm'),
 ('salawat-isfahani','dorg/salwat-zarrab-isfahani.html','Salawat Zarrab Isfahani','famous','https://www.duas.org/mobile/salwat-zarrab-isfahani.html'),
 ('ziarat-rajabiya','dorg/x_ziyarat-imam-ali-rajabiyah.html','Ziarat Rajabiyya','rajab','https://www.duas.org/mobile/ziyarat-imam-ali-rajabiyah.html'),
 ('dua-in-ghaibat-hujjat','dorg/dua-marefat-allahummaarrifni.html','Dua in the Occultation of Imam al-Asr (Allahumma Arrifni Nafsak)','famous','https://duas.org/mobile/dua-marefat-allahummaarrifni.html'),
 ('ziarat-hujjat-2','dorg/ziyarat-imam-mahdi-sirdab.html','12th Imam Ziarat in the Sardab','ziyarat','https://www.duas.org/mobile/ziyarat-imam-mahdi-sirdab.html'),
]
next_id=max(i['id'] for i in idx['items'])+1
for slug,f,name,cat,url in NEW:
    D=parse_dorg(f); P=[r for r in mdc[slug]['rows'] if 'a' in r]
    ps=norm(''.join(r['a'] for r in P))
    w=window(ps,[norm(r['a']) for r in D])
    if not w: print('nomatch',slug); continue
    PS=shingles(ps,8)
    def sc(r):
        S=shingles(norm(r['a']),8)
        if not S: return 0
        f=len(S&PS)/len(S); L=len(norm(r['a']))
        return L if f>0.6 else -1.5*L
    best=(0,0,-1);cur=0;st=0
    for i,r in enumerate(D):
        v=sc(r)
        if cur<=0: cur=0; st=i
        cur+=v
        if cur>best[0]: best=(cur,st,i)
    _,lo,hi=best
    rows=D[lo:hi+1]
    ds=norm(''.join(r['a'] for r in rows))
    cov=len(shingles(ds,8)&PS)/max(1,len(shingles(ps,8)))
    for n,r in enumerate(rows,1): r['n']=str(n)
    print(slug,len(D),'->',lo,hi,len(rows),'P rows',len(P),'coverage of mafatih',round(cov,2))
    it={'id':next_id,'name':name,'category':cat,'lines':len(rows),'opening':rows[0]['a'],
        'name_ur':mdc[slug]['title'],'src':'duas.org','src_url':url,'added':'2026-12'}
    json.dump({'id':next_id,'name':name,'src':'duas.org','rows':rows},open(f'{R}/texts/{next_id}.json','w'),ensure_ascii=False,separators=(',',':'))
    idx['items'].append(it); next_id+=1
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
