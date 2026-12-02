import json
R='holy-quran/assets/duas'; idx=json.load(open(R+'/index.json')); dups=json.load(open('dups.json'))
for it in idx['items']:
    s=it.setdefault('src','abt')
    if s=='abt': it['src_ref']='Ahlul Bayt Treasures v1.0.1 (MIT) - https://github.com/KazTronics/AhlulBayt_Treasures'
    elif s=='duas.pro': it['src_ref']='duas.pro Shia Duas API - https://duas.pro/en/duas/'+it.get('slug','')
    elif s=='duas.org': it['src_ref']='duas.org ("No Copyright - extend credit") - '+it['src_url']
    it.pop('ur_before',None)
same={}
for _,a,_,b,_ in dups: same.setdefault(a,[]).append(b); same.setdefault(b,[]).append(a)
for it in idx['items']:
    if it['id'] in same: it['same_as']=sorted(same[it['id']])
idx['source']={'primary':'Ahlul Bayt Treasures v1.0.1 (MIT) - github.com/KazTronics/AhlulBayt_Treasures',
 'duas_pro':'duas.pro Shia Duas API (github.com/duas-pro/shia-duas-api) - Arabic, English, transliteration, Urdu (unattributed)',
 'duas_org':'duas.org - Arabic, transliteration, English ("No Copyright - Extend credit if using the content")',
 'urdu':'Mafatih al-Jinan Urdu tr. Allama Riaz Hussain Najafi, Allama Syed Niaz Hussain Naqvi, Maulana Muhammad Ali Fazil, line-by-line via mafatih.duas.co (no explicit licence; attributed). Quran verses: Maududi via Tanzil.',
 'fields':'ur_status: verified|mixed|partial|unverified|needs_review; src_ur: list of Urdu sources; ur_rows: lines with Urdu/recited lines; row us: mdc|quran|duas.pro; same_as: ids with (near-)identical Arabic; ar_check: Arabic cross-check against Mafatih'}
json.dump(idx,open(R+'/index.json','w'),ensure_ascii=False,separators=(',',':'))
