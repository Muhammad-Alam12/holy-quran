import json,sys
sys.path.insert(0,'/workspace/work'); from norm import norm
R='holy-quran/assets/duas'; idx=json.load(open(R+'/index.json')); mdc=json.load(open('mdc/mdc.json'))
mv=0
for it in idx['items']:
    if it.get('src')=='duas.pro' or not it.get('src_ur_page') or it.get('src')=='duas.org': continue
    pg=it['src_ur_page'].rsplit('/',1)[1]
    t=json.load(open(f"{R}/texts/{it['id']}.json"))
    ours=len(norm(''.join(r['a'] for r in t['rows'] if 'a' in r))); page=len(norm(''.join(r['a'] for r in mdc[pg]['rows'] if 'a' in r)))
    if ours/page<0.5:
        it['section_ur']=it.pop('name_ur'); mv+=1
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
print('moved to section_ur',mv, 'name_ur now', sum(1 for i in idx['items'] if i.get('name_ur')))
