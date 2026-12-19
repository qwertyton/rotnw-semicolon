import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
import luac54dump as ld
STD = ("MOVE","LOADI","LOADF","LOADK","LOADKX","LOADFALSE","LFALSESKIP","LOADTRUE","LOADNIL","GETUPVAL","SETUPVAL","GETTABUP","GETTABLE","GETI","GETFIELD","SETTABUP","SETTABLE","SETI","SETFIELD","NEWTABLE","SELF","ADDI","ADDK","SUBK","MULK","MODK","POWK","DIVK","IDIVK","BANDK","BORK","BXORK","SHRI","SHLI","ADD","SUB","MUL","MOD","POW","DIV","IDIV","BAND","BOR","BXOR","SHL","SHR","MMBIN","MMBINI","MMBINK","UNM","BNOT","NOT","LEN","CONCAT","CLOSE","TBC","JMP","EQ","LT","LE","EQK","EQI","LTI","LEI","GTI","GEI","TEST","TESTSET","CALL","TAILCALL","RETURN","RETURN0","RETURN1","FORLOOP","FORPREP","TFORPREP","TFORCALL","TFORLOOP","SETLIST","CLOSURE","VARARG","VARARGPREP","EXTRAARG")
used=set()
for p in ld.walk(ld.parse(Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\build\wrapper.stock.luac').read_bytes()).main):
    for w in p.code: used.add(w & 0x7f)
print('used stock opcodes',sorted(used), 'count',len(used))
print('used names',[(i,STD[i]) for i in sorted(used)])
known={1,2,4,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80}
# actual observed game opcodes from mapping partial; convert missing standard from earlier: 
observed_std=set(v for k,v in {} .items())
# hardcode from earlier missing stock targets list
missing_std={2,4,26,28,29,30,31,32,33,37,38,40,41,42,43,44,45,50,55,80,81}
print('opcodes used by wrapper that were not observed in matches:',[(i,STD[i]) for i in sorted(used & missing_std)])
