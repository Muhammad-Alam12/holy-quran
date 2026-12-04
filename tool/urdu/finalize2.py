import json,collections
R='/workspace/work/holy-quran/assets/duas'
idx=json.load(open(R+'/index.json'))
HUMAN={'mdc','quran','fzic'}
LABEL={'mdc':'mafatih-najafi','duas.pro':'duas.pro','quran':'quran-maududi','fzic':'fzic'}
for it in idx['items']:
    t=json.load(open(f"{R}/texts/{it['id']}.json"))
    rec=[r for r in t['rows'] if 'a' in r]
    srcs=collections.Counter(r['us'] for r in rec if r.get('u'))
    nu=sum(srcs.values()); nh=sum(v for k,v in srcs.items() if k in HUMAN)
    st='needs_review' if nu==0 else 'verified' if nh==len(rec) else 'mixed' if nu==len(rec) and nh>0 else 'unverified' if nu==len(rec) else 'partial'
    it['ur_status']=st
    it['src_ur']=[LABEL[k] for k in ('mdc','fzic','quran','duas.pro') if srcs.get(k)]
    it['ur_rows']=f"{nu}/{len(rec)}"
    it['lines']=len(t['rows'])
    if srcs.get('fzic') and not it.get('src_ur_fzic'): it['src_ur_fzic']=['(see fz_log)']
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
c=collections.Counter(i['ur_status'] for i in idx['items']); print(c)
miss=0;dp=0
for it in idx['items']:
    for r in json.load(open(f"{R}/texts/{it['id']}.json"))['rows']:
        if r.get('a') and not r.get('u'): miss+=1
        if r.get('us')=='duas.pro': dp+=1
print('lines without Urdu',miss,'duas.pro lines',dp)
print([ (i['id'],i['name']) for i in idx['items'] if i.get('src_ur_fzic')==['(see fz_log)']])
