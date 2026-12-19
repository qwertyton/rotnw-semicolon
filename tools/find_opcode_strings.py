from pathlib import Path
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll')
b=p.read_bytes()
names=['MOVE','LOADI','LOADF','LOADK','LOADKX','LOADFALSE','LFALSESKIP','LOADTRUE','LOADNIL','GETUPVAL','SETUPVAL','GETTABUP','GETTABLE','GETI','GETFIELD','SETTABUP','SETTABLE','SETI','SETFIELD','NEWTABLE','SELF','ADDI','ADDK','SUBK','MULK','MODK','POWK','DIVK','IDIVK','BANDK','BORK','BXORK','SHRI','SHLI','ADD','SUB','MUL','MOD','POW','DIV','IDIV','BAND','BOR','BXOR','SHL','SHR','MMBIN','MMBINI','MMBINK','UNM','BNOT','NOT','LEN','CONCAT','CLOSE','TBC','JMP','EQ','LT','LE','EQK','EQI','LTI','LEI','GTI','GEI','TEST','TESTSET','CALL','TAILCALL','RETURN','RETURN0','RETURN1','FORLOOP','FORPREP','TFORPREP','TFORCALL','TFORLOOP','SETLIST','CLOSURE','VARARG','VARARGPREP','EXTRAARG']
for n in names:
    needle=b'\0'+n.encode()+b'\0'
    pos=[]; i=0
    while True:
        i=b.find(needle,i)
        if i<0: break
        pos.append(i+1); i+=1
    print(f'{n:12} {len(pos):3} {pos[:5]}')
