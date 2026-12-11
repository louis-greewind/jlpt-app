import json,re,sys,os
n=sys.argv[1]; src='raw/kvg_all/x/kanji/'
kan=json.load(open(f'n{n}_kanji.json',encoding='utf-8'))
out={};miss=[]
for k in kan:
    f=src+k['codepoint'].rjust(5,'0')+'.svg'
    if not os.path.exists(f): miss.append(k['kanji']); continue
    ds=re.findall(r'<path[^>]*kvg:[0-9a-f]+-s\d+"[^>]*\sd="([^"]+)"',open(f,encoding='utf-8').read())
    if not ds: ds=re.findall(r'<path[^>]*\sd="([^"]+)"',open(f,encoding='utf-8').read())
    out[k['codepoint'].rjust(5,'0')]=ds
json.dump(out,open(f'n{n}_strokes.json','w'),separators=(',',':'))
print(n,len(out),'missing',miss)
