import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\tools\RTNWDecrypt-main')
from rtnw.lua import bytecode
def stock_to_game(data):
    chunk=bytecode.parse(data)
    out=bytearray(data)
    for start,count in chunk.code_spans():
        for i in range(start, start+4*count, 4):
            b=out[i]; op=b&0x7f
            if op < 82: game=(op+1)%82
            else: game=82
            out[i]=game | (b&0x80)
    return bytes(out)
for name in ['lu544_return1.luac','lu544_return_ok.luac','lu544_loop.luac']:
    p=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')/name
    data=p.read_bytes(); remap=stock_to_game(data)
    out=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')/('game_'+name)
    out.write_bytes(remap)
    print(name,len(data),'->',len(remap))
