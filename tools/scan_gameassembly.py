from pathlib import Path
import re
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\GameAssembly.dll')
b=p.read_bytes()
print('size',len(b))
for term in [b'SkyStarView', b'OpenSkyStar', b'OpenView', b'OpenWindow', b'OpenUI', b'OpenPanel', b'ShowPanel', b'ShowView']:
    pos=[]; i=0
    while True:
        i=b.find(term,i)
        if i<0: break
        pos.append(i); i+=1
    print(term, len(pos), pos[:15])
# print nearby ascii strings around first SkyStarView occurrences
for m in list(re.finditer(b'SkyStarView',b))[:10]:
    i=m.start(); seg=b[max(0,i-200):i+200]
    print('---',i, ''.join(chr(x) if 32<=x<127 else '.' for x in seg))
