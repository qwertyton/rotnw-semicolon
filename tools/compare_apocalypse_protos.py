import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
import luac54dump as ld
game=Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_patched.bin_Main.lua.bin').read_bytes()
stock=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\stock_apocalypse.luac').read_bytes()
gc=ld.parse(game); sc=ld.parse(stock)
print('game protos',sum(1 for _ in ld.walk(gc.main)),'stock protos',sum(1 for _ in ld.walk(sc.main)))
# find protos containing APOCALYPSE_AUTO in constants
for label,chunk in [('game',gc),('stock',sc)]:
    for p in ld.walk(chunk.main):
        if any(isinstance(v,bytes) and b'APOCALYPSE_AUTO' in v for tag,v in p.constants):
            print(label,'proto len code',len(p.code),'maxstack',p.maxstacksize,'params',p.numparams,'upvals',len(p.upvalues),'nested',len(p.protos),'strings',len(p.strings()))
