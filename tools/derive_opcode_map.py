import sys, json
from pathlib import Path
from collections import defaultdict, Counter
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
import luac54dump as ld
STD = ("MOVE","LOADI","LOADF","LOADK","LOADKX","LOADFALSE","LFALSESKIP","LOADTRUE","LOADNIL","GETUPVAL","SETUPVAL","GETTABUP","GETTABLE","GETI","GETFIELD","SETTABUP","SETTABLE","SETI","SETFIELD","NEWTABLE","SELF","ADDI","ADDK","SUBK","MULK","MODK","POWK","DIVK","IDIVK","BANDK","BORK","BXORK","SHRI","SHLI","ADD","SUB","MUL","MOD","POW","DIV","IDIV","BAND","BOR","BXOR","SHL","SHR","MMBIN","MMBINI","MMBINK","UNM","BNOT","NOT","LEN","CONCAT","CLOSE","TBC","JMP","EQ","LT","LE","EQK","EQI","LTI","LEI","GTI","GEI","TEST","TESTSET","CALL","TAILCALL","RETURN","RETURN0","RETURN1","FORLOOP","FORPREP","TFORPREP","TFORCALL","TFORLOOP","SETLIST","CLOSURE","VARARG","VARARGPREP","EXTRAARG")
game=Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_patched.bin_Main.lua.bin').read_bytes()
stock=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\stock_apocalypse.luac').read_bytes()
gp=list(ld.walk(ld.parse(game).main)); sp=list(ld.walk(ld.parse(stock).main))
by_len=defaultdict(list)
for gi,g in enumerate(gp): by_len[len(g.code)].append((gi,g))
# high-confidence matches: exact same length, all operands equal
votes=Counter(); pair_maps=[]; matches=[]
for si,s in enumerate(sp):
    for gi,g in by_len.get(len(s.code),[]):
        if all((g.code[i]>>7)==(s.code[i]>>7) for i in range(len(s.code))):
            m={}
            for i in range(len(s.code)):
                go=g.code[i]&0x7f; so=s.code[i]&0x7f
                m[go]=so; votes[(go,so)]+=1
            matches.append((si,gi,len(s.code)))
            pair_maps.append(m)
# check conflicts per game opcode
by_game=defaultdict(Counter)
for (go,so),count in votes.items(): by_game[go][so]+=count
mapping={}
for go,c in sorted(by_game.items()):
    print('game',go,'stock',c.most_common(5))
    mapping[go]=c.most_common(1)[0][0]
print('matches',len(matches),'distinct game ops covered',len(mapping),'of',len(STD))
missing=[i for i in range(len(STD)) if i not in mapping]
print('missing game opcodes',missing)
used_std=set(mapping.values()); missing_std=[i for i in range(len(STD)) if i not in used_std]
print('missing stock targets',[(i,STD[i]) for i in missing_std])
# consistency warnings
for go,c in sorted(by_game.items()):
    if len(c)>1: print('CONFLICT',go,c)
Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\opcode_map_partial.json').write_text(json.dumps(mapping,indent=2),encoding='utf-8')
