import sys,re,html,json,urllib.request,os
url=sys.argv[1]; slug=url.split('/library/')[1].replace('/','__')
out=f'p/{slug}.json'
if os.path.exists(out): sys.exit()
try:
    s=urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'}),timeout=40).read().decode('utf8','replace')
except Exception as e:
    sys.exit()
def tx(x): return html.unescape(re.sub(r'<[^>]+>',' ',x)).strip()
title=re.search(r'<h1[^>]*>(.*?)</h1>',s,re.S)
src=re.search(r'Source:?\s*(?:</[^>]+>\s*)?([^<]{0,300})',s)
rows=[]
for m in re.finditer(r'<(div|h2|h3|p) class="lib-line[^"]*"[^>]*>(.*?)(?=<(?:div|h2|h3|p) class="lib-line|<div class="mt-1[0-9]|Share this)',s,re.S):
    b=m.group(2); r={}
    a=re.search(r'class="lib-arabic"[^>]*>(.*?)</div>',b,re.S)
    if a: r['a']=' '.join(tx(x) for x in re.findall(r'<p[^>]*>(.*?)</p>',a.group(1),re.S)) or tx(a.group(1))
    for k,c in (('t','lib-translit'),('e','lib-english'),('u','lib-urdu')):
        v=[tx(x) for x in re.findall(r'class="'+c+r'[^"]*"[^>]*>(.*?)</(?:p|div)>',b,re.S)]
        v=[x for x in v if x]
        if v: r[k]=' '.join(v)
    if not r: r['h']=tx(b)[:300]
    rows.append(r)
json.dump({'url':url,'title':tx(title.group(1)) if title else '','source':tx(src.group(1)) if src else '','rows':rows},open(out,'w'),ensure_ascii=False)
