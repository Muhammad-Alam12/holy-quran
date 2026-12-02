import re,html,glob,json,os
def clean(x):
    x=re.sub(r'<div class="count-box.*?</div>','',x,flags=re.S)
    x=re.sub(r'<br\s*/?>',' ',x); x=re.sub(r'<[^>]+>','',x)
    return html.unescape(re.sub(r'\s+',' ',x)).strip()
out={}
for f in sorted(glob.glob('pages/*.html')):
    slug=os.path.basename(f)[:-5]; s=open(f).read()
    title=re.search(r'<title>(.*?)</title>',s,re.S); title=html.unescape(title.group(1)).replace(' - مفاتیح الجنان','').strip() if title else slug
    a=s.find('<main'); b=s.find('</main>'); m=s[a:b]
    # tokens: ar-box, ur-box, p
    toks=[]
    for mm in re.finditer(r'<div class="[^"]*\b(ar-box|ur-box)\b[^"]*"[^>]*>(.*?)<div class="count-box[^>]*>\s*(\d+)\s*</div>\s*</div>|<(p|h\d)[^>]*>(.*?)</\4>',m,re.S):
        if mm.group(1): toks.append((mm.group(1),clean(mm.group(2)),mm.group(3)))
        else: toks.append(('p',clean(mm.group(5)),None))
    rows=[];i=0
    while i<len(toks):
        k,t,n=toks[i]
        if k=='ar-box':
            r={'a':t,'n':n}
            if i+1<len(toks) and toks[i+1][0]=='ur-box' and toks[i+1][2]==n: r['u']=toks[i+1][1]; i+=1
            rows.append(r)
        elif k=='ur-box': rows.append({'u_only':t,'n':n})
        elif t: rows.append({'i':t})
        i+=1
    out[slug]={'title':title,'rows':rows}
json.dump(out,open('mdc.json','w'),ensure_ascii=False)
n=sum(1 for v in out.values() if any('a' in r for r in v['rows']))
print(len(out),'pages with arabic',n, 'total ar rows',sum(sum(1 for r in v['rows'] if 'a' in r) for v in out.values()), 'ar w/o u', sum(sum(1 for r in v['rows'] if 'a' in r and not r.get('u')) for v in out.values()), 'u_only',sum(sum(1 for r in v['rows'] if 'u_only' in r) for v in out.values()))
print(out['dua-kumail']['rows'][:3])
