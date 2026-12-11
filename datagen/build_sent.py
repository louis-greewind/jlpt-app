import json,re,collections
vocab=json.load(open('n5_vocab.json',encoding='utf-8'));kan=json.load(open('n5_kanji.json',encoding='utf-8'))
n5k={k['kanji'] for k in kan}
isk=lambda c:'一'<=c<='鿿'
sents=[]
for line in open('raw/jpn.txt',encoding='utf-8'):
    p=line.rstrip('\n').split('\t')
    if len(p)<3: continue
    en,ja,att=p[0],p[1],p[2]
    if not (4<=len(ja)<=24) or len(en)>70: continue
    ks=[c for c in ja if isk(c)]
    if any(c not in n5k for c in ks): continue
    m=re.search(r'#(\d+) \(([^)]*)\) & #(\d+) \(([^)]*)\)',att)
    sents.append({'ja':ja,'en':en,'tatoeba_en':m.group(1) if m else '', 'tatoeba_ja':m.group(3) if m else '','author':m.group(4) if m else ''})
print('n5-kanji-only sentences',len(sents))
def keys(v):
    w,r,pos=v['word'],v['reading'],v['pos']
    ks={w}
    if ('verb' in pos or 'i-adjective' in pos) and len(w)>1: ks.add(w[:-1] if not isk(w[-1]) or True else w)
    if r!=w and len(r)>=3: ks.add(r)
    return {k for k in ks if len(k)>=(2 if all(not isk(c) for c in k) else 1)}
bysent=collections.defaultdict(list)
for v in vocab:
    ks=keys(v)
    hits=[s for s in sents if any(k in s['ja'] for k in ks)]
    hits.sort(key=lambda s:len(s['ja']))
    v['examples']=[{'ja':h['ja'],'en':h['en']} for h in hits[:2]]
    v.pop('example',None)
print('vocab with >=1 example',sum(1 for v in vocab if v['examples']),'/',len(vocab))
json.dump(vocab,open('n5_vocab.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
# sentence bank for listening/reading: prefer ones with hiragana-heavy short, cap 1200 shortest-diverse
import random;random.seed(5);random.shuffle(sents)
bank=sents[:1500]
json.dump(bank,open('n5_sentences.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
print('bank',len(bank))
