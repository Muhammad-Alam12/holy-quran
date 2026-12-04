import json,collections
R='holy-quran/assets/duas'
idx=json.load(open(R+'/index.json'))
HUMAN={'mdc','quran'}
LABEL={'mdc':'mafatih-najafi','duas.pro':'duas.pro','quran':'quran-maududi'}
for it in idx['items']:
    p=f"{R}/texts/{it['id']}.json"; t=json.load(open(p))
    for r in t['rows']:
        if r.get('u') and 'us' not in r: r['us']='duas.pro'
    json.dump(t,open(p,'w'),ensure_ascii=False,separators=(',',':'))
    rec=[r for r in t['rows'] if 'a' in r]
    srcs=collections.Counter(r['us'] for r in rec if r.get('u'))
    nu=sum(srcs.values()); nh=sum(v for k,v in srcs.items() if k in HUMAN)
    if nu==0: st='needs_review'
    elif nh==len(rec): st='verified'
    elif nu==len(rec) and nh>0: st='mixed'
    elif nu==len(rec): st='unverified'
    else: st='partial'
    it['ur_status']=st
    it['src_ur']=[LABEL[k] for k in ('mdc','quran','duas.pro') if srcs.get(k)]
    it['ur_rows']=f"{nu}/{len(rec)}"
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
print(collections.Counter(i['ur_status'] for i in idx['items']))
