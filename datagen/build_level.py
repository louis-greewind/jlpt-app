"""Usage: python3 build_level.py N4  -> n4_vocab.json n4_kanji.json n4_sentences.json (from raw/ datasets)
Kanji of a level = kanji in that level's vocab, not in lower levels, with KANJIDIC2 old-jlpt level in allowed set, ranked by vocab frequency."""
import csv,json,collections,re,sys,random
LV=sys.argv[1]; n=int(LV[1]); raw='raw/'
TAGS={5:['JLPT_N5','JLPT_5'],4:['JLPT_N4','JLPT_4'],3:['JLPT_3'],2:['JLPT_2'],1:['JLPT_1']}
OLD={4:{3},3:{3,2},2:{2},1:{1,2}}   # KANJIDIC old level -> allowed
CAP={4:185,3:365,2:420,1:1250}
isk=lambda c:'一'<=c<='鿿'
rows=[];seen=set()
lower=set()
for r in csv.DictReader(open(raw+'all.csv',encoding='utf-8')):
    t=set(r['tags'].split())
    if t&set(TAGS[n]):
        if (r['expression'],r['reading']) in seen: continue
        seen.add((r['expression'],r['reading'])); rows.append(r)
# words already in a lower level are not repeated
for lv in range(n+1,6):
    for r in csv.DictReader(open(raw+'all.csv',encoding='utf-8')):
        if set(r['tags'].split())&set(TAGS[lv]): lower.add((r['expression'],r['reading']))
rows=[r for r in rows if (r['expression'],r['reading']) not in lower]
jm=json.load(open(raw+'jmdict-examples-eng-3.6.2.json',encoding='utf-8'))['words']
idx=collections.defaultdict(list)
for w in jm:
    for k in w['kanji']+w['kana']: idx[k['text']].append(w)
def find(e,rd):
    c=idx.get(e,[]); b=[w for w in c if any(k['text']==rd for k in w['kana'])] or c
    return b[0] if b else None
exec(open('build_n5.py').read().split('def pos(w):')[0].split("POS=")[1].join(['POS=','']) if False else '')
POS={'n':'noun','v1':'ichidan verb','v5':'godan verb','adj-i':'i-adjective','adj-na':'na-adjective','adv':'adverb','prt':'particle','conj':'conjunction','int':'interjection','pn':'pronoun','ctr':'counter','exp':'expression','vs':'suru verb','vk':'kuru verb','n-adv':'adverb','n-t':'noun','num':'numeral','pref':'prefix','suf':'suffix','adj-no':'no-adjective','aux-v':'auxiliary verb','cop':'copula','adj-pn':'pre-noun adjective'}
def pos(w):
    if not w: return ''
    out=[]
    for s in w['sense']:
        for p in s['partOfSpeech']:
            k=next((k for k in POS if p==k or p.startswith(k)),None)
            if k and POS[k] not in out: out.append(POS[k])
        if out: break
    return ', '.join(out)
clean=lambda s:s.split(';')[0].strip()
vocab=[{'id':f"{LV.lower()}v{i+1:04d}",'word':clean(r['expression']),'reading':clean(r['reading']),'meaning':r['meaning'],'pos':pos(find(r['expression'],r['reading'])),'examples':[]} for i,r in enumerate(rows)]
# kanji
prevk=set()
for lv in range(5,n,-1):
    prevk|={k['kanji'] for k in json.load(open(f'n{lv}_kanji.json',encoding='utf-8'))}
freq=collections.Counter(c for v in vocab for c in v['word'] if isk(c) and c not in prevk)
kd=json.load(open(raw+'kanjidic2-en-3.6.2.json',encoding='utf-8'))['characters']
kmap={x['literal']:x for x in kd}
cand=[]
for c,f in freq.items():
    x=kmap.get(c)
    if not x: continue
    lvl=x['misc'].get('jlptLevel')
    if lvl in OLD[n] or (lvl is None and n==1): cand.append((f,c))
cand.sort(reverse=True)
have={c for f,c in cand}
if n==4:  # top up with remaining old-level-3 kanji, lowest school grade first
    extra=sorted([x for x in kd if x['misc'].get('jlptLevel')==3 and x['literal'] not in have and x['literal'] not in prevk],key=lambda x:(x['misc'].get('grade') or 99,x['misc']['strokeCounts'][0]))
    cand+=[(0,x['literal']) for x in extra]
cand=cand[:CAP[n]]
kan=[]
for f,ch in cand:
    x=kmap[ch]; rg=x['readingMeaning']['groups'][0] if x.get('readingMeaning') and x['readingMeaning']['groups'] else None
    rd=lambda t:[r['value'] for r in rg['readings'] if r['type']==t] if rg else []
    ex=[v for v in vocab if ch in v['word']][:4]
    kan.append({'kanji':ch,'strokes':x['misc']['strokeCounts'][0],'grade':x['misc'].get('grade'),'on':rd('ja_on'),'kun':rd('ja_kun'),'meanings':[m['value'] for m in rg['meanings'] if m['lang']=='en'] if rg else [],'words':[{'word':v['word'],'reading':v['reading'],'meaning':v['meaning']} for v in ex],'codepoint':'%05x'%ord(ch)})
kan.sort(key=lambda k:(k['strokes'],k['kanji']))
allowed=prevk|{k['kanji'] for k in kan}
# sentences (Tatoeba, kanji limited to allowed set)
allS=[]
for line in open(raw+'jpn.txt',encoding='utf-8'):
    p=line.rstrip('\n').split('\t')
    if len(p)<3 or not 4<=len(p[1])<=(24 if n>=4 else 40) or len(p[0])>80: continue
    if any(isk(c) and c not in allowed for c in p[1]): continue
    m=re.search(r'#(\d+) \(([^)]*)\) & #(\d+) \(([^)]*)\)',p[2])
    allS.append({'ja':p[1],'en':p[0],'tatoeba_en':m.group(1) if m else '','tatoeba_ja':m.group(3) if m else '','author':m.group(4) if m else ''})
def keys(v):
    w=v['word'];ks={w}
    if ('verb' in v['pos'] or 'i-adjective' in v['pos']) and len(w)>1: ks.add(w[:-1])
    if v['reading']!=w and len(v['reading'])>=3: ks.add(v['reading'])
    return {k for k in ks if len(k)>=(2 if all(not isk(c) for c in k) else 1)}
for v in vocab:
    ks=keys(v); h=sorted([s for s in allS if any(k in s['ja'] for k in ks)],key=lambda s:len(s['ja']))[:2]
    v['examples']=[{'ja':s['ja'],'en':s['en']} for s in h]
# second pass: relax kanji limit to allowed + the word's own kanji
raw_s=[]
for line in open(raw+'jpn.txt',encoding='utf-8'):
    p=line.rstrip('\n').split('\t')
    if len(p)>=3 and 4<=len(p[1])<=24 and len(p[0])<=80: raw_s.append((p[0],p[1]))
for v in vocab:
    if v['examples']: continue
    ks=keys(v); ok=allowed|{c for c in v['word'] if isk(c)}
    h=sorted([(e,j) for e,j in raw_s if any(k in j for k in ks) and all(c in ok for c in j if isk(c))],key=lambda x:len(x[1]))[:2]
    v['examples']=[{'ja':j,'en':e} for e,j in h]
random.seed(n); random.shuffle(allS)
json.dump(vocab,open(f'n{n}_vocab.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
json.dump(kan,open(f'n{n}_kanji.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
json.dump(allS[:1500],open(f'n{n}_sentences.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
print(LV,'vocab',len(vocab),'with ex',sum(1 for v in vocab if v['examples']),'kanji',len(kan),'sentences pool',len(allS))
