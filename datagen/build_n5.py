import csv,json,collections,re
raw='raw/'
rows=[r for r in csv.DictReader(open(raw+'all.csv',encoding='utf-8')) if 'JLPT_N5' in r['tags'].split()]
jm=json.load(open(raw+'jmdict-examples-eng-3.6.2.json',encoding='utf-8'))['words']
idx=collections.defaultdict(list)
for w in jm:
    for k in w['kanji']: idx[(k['text'])].append(w)
    for k in w['kana']: idx[(k['text'])].append(w)
def find(expr,read):
    c=idx.get(expr,[])
    best=[w for w in c if any(k['text']==read for k in w['kana'])] or c
    return best[0] if best else None
POS={'n':'noun','v1':'ichidan verb','v5':'godan verb','adj-i':'i-adjective','adj-na':'na-adjective','adv':'adverb','prt':'particle','conj':'conjunction','int':'interjection','pn':'pronoun','ctr':'counter','exp':'expression','vs':'suru verb','vk':'kuru verb','n-adv':'adverb','n-t':'noun','num':'numeral','pref':'prefix','suf':'suffix','adj-no':'no-adjective','aux-v':'auxiliary verb','cop':'copula','adj-pn':'pre-noun adjective'}
def pos(w):
    if not w: return ''
    out=[]
    for s in w['sense']:
        for p in s['partOfSpeech']:
            key=next((k for k in POS if p==k or p.startswith(k)),None)
            if key and POS[key] not in out: out.append(POS[key])
        if out: break
    return ', '.join(out)
def example(w,expr):
    if not w: return None
    cands=[]
    for s in w['sense']:
        for e in s.get('examples',[]):
            en=next((x['text'] for x in e['sentences'] if x.get('lang',x.get('land'))=='eng'),None)
            if en and 4<=len(e['text'])<=28: cands.append((len(e['text']),e['text'],en))
    cands.sort()
    return {'ja':cands[0][1],'en':cands[0][2]} if cands else None
vocab=[];noex=0
for i,r in enumerate(rows):
    w=find(r['expression'],r['reading'])
    ex=example(w,r['expression']); noex+= ex is None
    vocab.append({'id':f"v{i+1:04d}",'word':r['expression'],'reading':r['reading'],'meaning':r['meaning'],'pos':pos(w),'example':ex})
json.dump(vocab,open('n5_vocab.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
print('vocab',len(vocab),'without example',noex)
kd=json.load(open(raw+'kanjidic2-en-3.6.2.json',encoding='utf-8'))['characters']
kan=[]
for x in kd:
    if x['misc'].get('jlptLevel')!=4: continue
    rg=x['readingMeaning']['groups'][0] if x.get('readingMeaning') and x['readingMeaning']['groups'] else None
    on=[r['value'] for r in rg['readings'] if r['type']=='ja_on'] if rg else []
    kun=[r['value'] for r in rg['readings'] if r['type']=='ja_kun'] if rg else []
    mean=[m['value'] for m in rg['meanings'] if m['lang']=='en'] if rg else []
    ch=x['literal']
    ex=[v for v in vocab if ch in v['word']][:4]
    kan.append({'kanji':ch,'strokes':x['misc']['strokeCounts'][0],'grade':x['misc'].get('grade'),'on':on,'kun':kun,'meanings':mean,'words':[{'word':v['word'],'reading':v['reading'],'meaning':v['meaning']} for v in ex],'codepoint':'%05x'%ord(ch)})
kan.sort(key=lambda k:(k['strokes'],k['kanji']))
json.dump(kan,open('n5_kanji.json','w',encoding='utf-8'),ensure_ascii=False,indent=0)
print('kanji',len(kan),sum(1 for k in kan if k['words']))
