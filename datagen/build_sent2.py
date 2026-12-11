import json,re
vocab=json.load(open('n5_vocab.json',encoding='utf-8'));kan=json.load(open('n5_kanji.json',encoding='utf-8'))
n5k={k['kanji'] for k in kan};isk=lambda c:'一'<=c<='鿿'
allS=[]
for line in open('raw/jpn.txt',encoding='utf-8'):
    p=line.rstrip('\n').split('\t')
    if len(p)<3 or not 4<=len(p[1])<=24 or len(p[0])>70: continue
    allS.append((p[0],p[1]))
fixed=0
for v in vocab:
    if v['examples']: continue
    w,r,pos=v['word'],v['reading'],v['pos']
    ks={w}
    if ('verb' in pos or 'i-adjective' in pos) and len(w)>1: ks.add(w[:-1])
    ks={k for k in ks if len(k)>=2 or isk(k)}
    ok=n5k|{c for c in w if isk(c)}
    hits=[(e,j) for e,j in allS if any(k in j for k in ks) and all((c in ok) for c in j if isk(c))]
    hits.sort(key=lambda x:len(x[1]))
    if hits: v['examples']=[{'ja':j,'en':e} for e,j in hits[:2]];fixed+=1
print('fixed',fixed,'total with ex',sum(1 for v in vocab if v['examples']),'/',len(vocab))
json.dump(vocab,open('n5_vocab.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
print([v['word'] for v in vocab if not v['examples']][:60])
