import json,random,os
exec(open('n4_lessons.py',encoding='utf-8').read())
exec(open('n4_grammar_q.py',encoding='utf-8').read())
exec(open('n4_reading_listening.py',encoding='utf-8').read())
random.seed(4004)
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','NihongoDojo','Resources')+'/'
V=json.load(open(OUT+'n4_vocab.json',encoding='utf-8'))
isk=lambda c:'一'<=c<='鿿'
iskana=lambda s:all('ぁ'<=ch<='ゖ' or ch=='ー' for ch in s)
ok=lambda v:'～' not in v['word'] and '～' not in v['reading']
def mc(correct,wrong):
    ch=[correct]+wrong;random.shuffle(ch);return ch,ch.index(correct)
kv=[v for v in V if ok(v) and any(isk(c) for c in v['word']) and len(v['word'])<=4 and iskana(v['reading'])]
random.shuffle(kv)
def distract_reading(v,n=3):
    L=len(v['reading'])
    for tol in (1,2,3):
        c=list({p['reading'] for p in V if p['reading']!=v['reading'] and abs(len(p['reading'])-L)<=tol and ok(p) and iskana(p['reading'])})
        if len(c)>=n: return random.sample(c,n)
first=lambda s:s.split(',')[0].split(';')[0].strip()
mv=[v for v in V if ok(v) and v['pos'] and len(first(v['meaning']))<40]
random.shuffle(mv)
used_meaning=set()
GQ=G4[:];random.shuffle(GQ)
Rs=R4[:];random.shuffle(Rs)
bykind={}
for it in LS4: bykind.setdefault(it[0],[]).append(it)
for k in bykind: random.shuffle(bykind[k])
tests=[]
for t in range(5):
    secA=[]
    for v in kv[t*10:(t+1)*10]:
        ch,a=mc(v['reading'],distract_reading(v))
        secA.append({'type':'kanji_reading','prompt':f"「{v['word']}」の 読み方は どれですか。",'choices':ch,'answer':a,'why':f"{v['word']} ({v['reading']}) = {v['meaning']}"})
    for v in kv[60+t*5:60+(t+1)*5]:
        pool=list({p['word'] for p in kv if p['word']!=v['word'] and p['reading']!=v['reading'] and len(p['word'])==len(v['word'])})
        if len(pool)<3: pool=list({p['word'] for p in kv if p['word']!=v['word'] and p['reading']!=v['reading']})
        ch,a=mc(v['word'],random.sample(pool,3))
        secA.append({'type':'orthography','prompt':f"「{v['reading']}」を 漢字で 書くと どれですか。",'choices':ch,'answer':a,'why':f"{v['reading']} = {v['word']} ({v['meaning']})"})
    got=0
    for v in mv:
        if got==5: break
        if v['word'] in used_meaning: continue
        pool=[p for p in mv if p['word']!=v['word'] and p['pos'].split(',')[0]==v['pos'].split(',')[0] and first(p['meaning'])!=first(v['meaning'])]
        if len(pool)<3: continue
        corr=first(v['meaning']);ws=[first(p['meaning']) for p in random.sample(pool,3)]
        if len(set(ws+[corr]))<4: continue
        ch,a=mc(corr,ws)
        used_meaning.add(v['word'])
        secA.append({'type':'meaning','prompt':f"What does 「{v['word']}」({v['reading']}) mean?",'choices':ch,'answer':a,'why':f"{v['word']} ({v['reading']}) = {v['meaning']}"});got+=1
    secB=[]
    for g in GQ[t*13:(t+1)*13]:
        ch,a=mc(g[1],list(g[2]));secB.append({'type':'grammar','prompt':g[0],'choices':ch,'answer':a,'why':g[3]})
    for pas,qs in Rs[t*2:(t+1)*2]:
        for q,chs,ai in qs:
            secB.append({'type':'reading','passage':pas,'prompt':q,'choices':chs,'answer':ai,'why':''})
    secC=[]
    for kind,n in [('point',3),('task',3),('say',2),('reply',2)]:
        for it in bykind[kind][t*n:(t+1)*n]:
            k,script,q,chs,ai=it
            ch=chs[:];ans=ch[ai];random.shuffle(ch)
            secC.append({'type':'listening_'+k,'script':[{'who':w,'text':x} for w,x in script],'prompt':q,'choices':ch,'answer':ch.index(ans),'why':''})
    tests.append({'id':t+1,'title':f"N4 Practice Exam {t+1}",'sections':[{'name':'Vocabulary','minutes':30,'questions':secA},{'name':'Grammar & Reading','minutes':60,'questions':secB},{'name':'Listening','minutes':35,'questions':secC}]})
    print(tests[-1]['title'],[len(s['questions']) for s in tests[-1]['sections']])
def dump(n,o): json.dump(o,open(OUT+n,'w',encoding='utf-8'),ensure_ascii=False,separators=(',',':'))
dump('n4_lessons.json',[{'title':a,'meaning':b,'formation':c,'examples':[{'ja':x,'reading':y,'en':z} for x,y,z in d],'note':e} for a,b,c,d,e in L4])
dump('n4_grammar_questions.json',[{'id':f"n4g{i+1:03d}",'prompt':p,'correct':c,'wrong':w,'why':e} for i,(p,c,w,e) in enumerate(G4)])
dump('n4_mock_tests.json',tests)
# validation
for t in tests:
    for s in t['sections']:
        for q in s['questions']:
            assert len(set(q['choices']))==len(q['choices'])==4,q
            assert 0<=q['answer']<4
assert len({l[0] for l in L4})==len(L4)
print('ok')
