import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
import luac54dump as ld
game=Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_patched.bin_Main.lua.bin').read_bytes()
stock=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\stock_apocalypse.luac').read_bytes()
gp=list(ld.walk(ld.parse(game).main)); sp=list(ld.walk(ld.parse(stock).main))
print('game',len(gp),'stock',len(sp))
# index game by code length
from collections import defaultdict
by_len=defaultdict(list)
for g in gp: by_len[len(g.code)].append(g)
results=[]
for s in sp:
    best=[]
    for L in range(max(0,len(s.code)-2),len(s.code)+3):
        for g in by_len.get(L,[]):
            n=min(len(g.code),len(s.code))
            # count operand matches across aligned positions
            same=sum(1 for i in range(n) if (g.code[i]>>7)==(s.code[i]>>7))
            # also count same opcode (should be rare)
            if same>=max(3,n*0.6):
                best.append((same/n,same,n,g))
    best.sort(key=lambda x:(x[0],x[1]),reverse=True)
    if best:
        results.append((s,best[:3]))
results.sort(key=lambda t:(-max(b[0] for b in t[1]), -len(t[0].code)))
print('stock protos with candidates',len(results),'of',len(sp))
for s,best in results[:30]:
    print('STOCK len',len(s.code),'params',s.numparams,'max',s.maxstacksize,'up',len(s.upvalues),'strs',s.strings()[:3])
    for ratio,same,n,g in best[:3]:
        print('   GAME',n,'ratio',round(ratio,3),'sameOperand',same,'max',g.maxstacksize,'params',g.numparams,'up',len(g.upvalues),'strs',g.strings()[:2])
