import csv,json,collections
rows=list(csv.DictReader(open('all.csv',encoding='utf-8')))
n5=[r for r in rows if 'JLPT_5' in r['tags']]
print(len(n5), n5[:3])
kd=json.load(open('kanjidic2-en-3.6.2.json',encoding='utf-8'))
print(kd.keys(), len(kd['characters']))
c=kd['characters'][0];print(json.dumps(c,ensure_ascii=False)[:600])
kan={x['literal']:x for x in kd['characters']}
import re
used=collections.Counter(ch for r in n5 for ch in r['expression'] if '一'<=ch<='鿿')
print(len(used))
j4=[k for k in used if kan.get(k,{}).get('misc',{}).get('jlptLevel')==4]
print(len(j4), len([k for k,x in kan.items() if x['misc'].get('jlptLevel')==4]))
