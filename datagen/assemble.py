import json,random,re,os
exec(open('content_lessons.py',encoding='utf-8').read())
exec(open('content_reading_listening.py',encoding='utf-8').read())
random.seed(2026)
V=json.load(open('n5_vocab.json',encoding='utf-8'));K=json.load(open('n5_kanji.json',encoding='utf-8'));GQ=json.load(open('n5_grammar_questions.json',encoding='utf-8'))
clean=lambda s:s.split(';')[0].strip()
for v in V: v['word']=clean(v['word']);v['reading']=clean(v['reading'])
isk=lambda c:'一'<=c<='鿿'
# ---- kana
H="あいうえお かきくけこ さしすせそ たちつてと なにぬねの はひふへほ まみむめも やゆよ らりるれろ わをん".split()
Hs={'あ':'a','い':'i','う':'u','え':'e','お':'o','か':'ka','き':'ki','く':'ku','け':'ke','こ':'ko','さ':'sa','し':'shi','す':'su','せ':'se','そ':'so','た':'ta','ち':'chi','つ':'tsu','て':'te','と':'to','な':'na','に':'ni','ぬ':'nu','ね':'ne','の':'no','は':'ha','ひ':'hi','ふ':'fu','へ':'he','ほ':'ho','ま':'ma','み':'mi','む':'mu','め':'me','も':'mo','や':'ya','ゆ':'yu','よ':'yo','ら':'ra','り':'ri','る':'ru','れ':'re','ろ':'ro','わ':'wa','を':'wo','ん':'n',
'が':'ga','ぎ':'gi','ぐ':'gu','げ':'ge','ご':'go','ざ':'za','じ':'ji','ず':'zu','ぜ':'ze','ぞ':'zo','だ':'da','ぢ':'ji','づ':'zu','で':'de','ど':'do','ば':'ba','び':'bi','ぶ':'bu','べ':'be','ぼ':'bo','ぱ':'pa','ぴ':'pi','ぷ':'pu','ぺ':'pe','ぽ':'po',
'きゃ':'kya','きゅ':'kyu','きょ':'kyo','しゃ':'sha','しゅ':'shu','しょ':'sho','ちゃ':'cha','ちゅ':'chu','ちょ':'cho','にゃ':'nya','にゅ':'nyu','にょ':'nyo','ひゃ':'hya','ひゅ':'hyu','ひょ':'hyo','みゃ':'mya','みゅ':'myu','みょ':'myo','りゃ':'rya','りゅ':'ryu','りょ':'ryo','ぎゃ':'gya','ぎゅ':'gyu','ぎょ':'gyo','じゃ':'ja','じゅ':'ju','じょ':'jo','びゃ':'bya','びゅ':'byu','びょ':'byo','ぴゃ':'pya','ぴゅ':'pyu','ぴょ':'pyo'}
def kata(s): return ''.join(chr(ord(c)+0x60) if 'ぁ'<=c<='ゖ' else c for c in s)
groups=[('Basic',[c for row in H for c in row]),('Dakuten',list('がぎぐげござじずぜぞだぢづでどばびぶべぼぱぴぷぺぽ')),('Combinations',[k for k in Hs if len(k)==2])]
kana=[]
for g,chars in groups:
    for c in chars: kana.append({'group':g,'hira':c,'kata':kata(c),'romaji':Hs[c]})
# ---- mock tests
random.shuffle(K)
def distract_reading(v,pool,n=3):
    L=len(v['reading']);c=[p['reading'] for p in pool if p['reading']!=v['reading'] and abs(len(p['reading'])-L)<=1 and '～' not in p['reading'] and all('ぁ'<=ch<='ゖ' or ch=='ー' for ch in p['reading'])]
    return random.sample(c,n)
kv=[v for v in V if any(isk(c) for c in v['word']) and '～' not in v['word'] and '～' not in v['reading'] and len(v['word'])<=4 and all(not isk(c) or True for c in v['word'])]
random.shuffle(kv)
hasex=[v for v in V if v['examples'] and '～' not in v['word'] and len(v['word'])>=2 and v['pos'] and not v['word'].startswith('お')]
random.shuffle(hasex)
gq=GQ[:];random.shuffle(gq)
Rs=R[:];random.shuffle(Rs)
LSs=LS[:]
# keep listening mix across tests: split by kind
bykind={}
for it in LSs: bykind.setdefault(it[0],[]).append(it)
for k in bykind: random.shuffle(bykind[k])
def mc(correct,wrong):
    ch=[correct]+wrong;random.shuffle(ch);return ch,ch.index(correct)
tests=[]
for t in range(5):
    secA=[]
    for v in kv[t*10:(t+1)*10]:
        ch,a=mc(v['reading'],distract_reading(v,V));secA.append({'type':'kanji_reading','prompt':f"「{v['word']}」の よみかたは どれですか。",'choices':ch,'answer':a,'why':f"{v['word']} ({v['reading']}) = {v['meaning']}"})
    for v in kv[50+t*5:50+(t+1)*5]:
        pool=[p['word'] for p in kv if p['word']!=v['word'] and len(p['word'])==len(v['word'])]
        ch,a=mc(v['word'],random.sample(pool,3));secA.append({'type':'orthography','prompt':f"「{v['reading']}」を かんじで かくと どれですか。",'choices':ch,'answer':a,'why':f"{v['reading']} = {v['word']} ({v['meaning']})"})
    mv=[v for v in V if '～' not in v['word'] and '～' not in v['reading'] and v['pos'] and len(v['meaning'])<40 and ',' not in v['meaning'].split(';')[0][:0]]
    random.Random(t).shuffle(mv)
    got=0
    for v in mv:
        if got==5: break
        pool=[p for p in mv if p['word']!=v['word'] and p['pos'].split(',')[0]==v['pos'].split(',')[0] and p['meaning'].split(',')[0]!=v['meaning'].split(',')[0]]
        if len(pool)<3: continue
        ws=random.sample(pool,3); corr=v['meaning'].split(',')[0].strip()
        ch,a_=mc(corr,[p['meaning'].split(',')[0].strip() for p in ws])
        if len(set(ch))<4 or v['word'] in [x['prompt'] for x in secA]: continue
        secA.append({'type':'meaning','prompt':f"What does 「{v['word']}」({v['reading']}) mean?",'choices':ch,'answer':a_,'why':f"{v['word']} ({v['reading']}) = {v['meaning']}"});got+=1
    secB=[]
    for g in gq[t*15:(t+1)*15]:
        ch,a=mc(g['correct'],g['wrong']);secB.append({'type':'grammar','prompt':g['prompt'],'choices':ch,'answer':a,'why':g['why']})
    for pas,qs in Rs[t*2:(t+1)*2]:
        for q,chs,ai in qs:
            secB.append({'type':'reading','passage':pas,'prompt':q,'choices':chs,'answer':ai,'why':''})
    secC=[]
    for kind,n in [('point',3),('task',3),('say',2),('reply',2)]:
        for it in bykind[kind][t*n:(t+1)*n]:
            k,script,q,chs,ai=it
            ch=chs[:];ans=ch[ai];random.shuffle(ch)
            secC.append({'type':'listening_'+k,'script':[{'who':w,'text':x} for w,x in script],'prompt':q,'choices':ch,'answer':ch.index(ans),'why':''})
    tests.append({'id':t+1,'title':f"Practice Exam {t+1}",'sections':[{'name':'Vocabulary','minutes':25,'questions':secA},{'name':'Grammar & Reading','minutes':50,'questions':secB},{'name':'Listening','minutes':30,'questions':secC}]})
for t in tests: print(t['title'],[len(s['questions']) for s in t['sections']])
out='/run/media/green-wind/PROJECT/jlpt-app/NihongoDojo/Resources/'
os.makedirs(out,exist_ok=True)
def dump(n,o): json.dump(o,open(out+n,'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
dump('n5_vocab.json',V);dump('n5_kanji.json',K);dump('n5_strokes.json',json.load(open('n5_strokes.json')))
dump('n5_sentences.json',json.load(open('n5_sentences.json',encoding='utf-8')))
dump('n5_kana.json',kana)
dump('n5_lessons.json',[{'title':a,'meaning':b,'formation':c,'examples':[{'ja':x,'reading':y,'en':z} for x,y,z in d],'note':e} for a,b,c,d,e in L])
dump('n5_mock_tests.json',tests)
dump('n5_grammar_questions.json',GQ)
print(os.popen('du -sh '+out).read())
