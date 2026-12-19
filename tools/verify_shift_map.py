import sys
from pathlib import Path
from collections import defaultdict, Counter
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
import luac54dump as ld
STD = ("MOVE","LOADI","LOADF","LOADK","LOADKX","LOADFALSE","LFALSESKIP","LOADTRUE","LOADNIL","GETUPVAL","SETUPVAL","GETTABUP","GETTABLE","GETI","GETFIELD","SETTABUP","SETTABLE","SETI","SETFIELD","NEWTABLE","SELF","ADDI","ADDK","SUBK","MULK","MODK","POWK","DIVK","IDIVK","BANDK","BORK","BXORK","SHRI","SHLI","ADD","SUB","MUL","MOD","POW","DIV","IDIV","BAND","BOR","BXOR","SHL","SHR","MMBIN","MMBINI","MMBINK","UNM","BNOT","NOT","LEN","CONCAT","CLOSE","TBC","JMP","EQ","LT","LE","EQK","EQI","LTI","LEI","GTI","GEI","TEST","TESTSET","CALL","TAILCALL","RETURN","RETURN0","RETURN1","FORLOOP","FORPREP","TFORPREP","TFORCALL","TFORLOOP","SETLIST","CLOSURE","VARARG","VARARGPREP","EXTRAARG")
def to_game(std):
    if std == 82: return 82
    return (std + 1) % 82
def to_std(game):
    if game == 82: return 82
    return (game - 1) % 82
game=Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_patched.bin_Main.lua.bin').read_bytes()
stock=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\stock_apocalypse.luac').read_bytes()
gc=ld.parse(game); sc=ld.parse(stock)
gp=list(ld.walk(gc.main)); sp=list(ld.walk(sc.main))
print('game main first opcode',gc.main.code[0]&0x7f,'expected',to_game(81))
print('stock main first opcode',sc.main.code[0]&0x7f)
by_len=defaultdict(list)
for gi,g in enumerate(gp): by_len[len(g.code)].append((gi,g))
exact=0; near=0; total=0; used=Counter(); mismatch_examples=[]
for s in sp:
    for gi,g in by_len.get(len(s.code),[]):
        if all((g.code[i]>>7)==(s.code[i]>>7) for i in range(len(s.code))):
            total+=1
            transf=[(w & ~0x7f) | to_game(w & 0x7f) for w in s.code]
            if transf==g.code:
                exact+=1
                for w in s.code: used[to_game(w&0x7f)]+=1
            else:
                near+=1
                for i,(a,b) in enumerate(zip(transf,g.code)):
                    if a!=b and len(mismatch_examples)<10: mismatch_examples.append((i,a,b,s.code[i],g.code[i]))
print('candidate pairs',total,'exact after shift',exact,'not exact',near)
print('distinct game opcodes verified',len(used),'missing',[i for i in range(83) if i not in used])
print('mismatch examples',mismatch_examples[:5])
