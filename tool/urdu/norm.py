import re
TR=str.maketrans({'ی':'ي','ى':'ي','ئ':'ي','ک':'ك','ہ':'ه','ھ':'ه','ۃ':'ه','ة':'ه','ۂ':'ه','ٲ':'ا','أ':'ا','إ':'ا','آ':'ا','ٱ':'ا','ٳ':'ا','ؤ':'و','ۓ':'ي','ے':'ي','ٴ':''})
def norm(s):
    s=(s or '').replace('ﷲ','الله').replace('ﷺ','')
    s=re.sub(r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06ED\u0640\u08D3-\u08FF]','',s)
    s=s.translate(TR)
    return re.sub(r'[^\u0621-\u064A]','',s)
def shingles(s,k=6): return {s[i:i+k] for i in range(max(0,len(s)-k+1))}
