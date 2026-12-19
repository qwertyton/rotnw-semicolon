from pathlib import Path
b=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll').read_bytes()
for term in [b'VARARGPREP',b'EXTRAARG',b'TFORPREP',b'LFALSESKIP',b'LOADK',b'GETTABUP',b'RETURN0',b'SETLIST',b'opnames',b'opcode']:
    pos=[]; i=0
    while True:
        i=b.find(term,i)
        if i<0: break
        pos.append(i); i+=1
    print(term, len(pos), pos[:10])
    for p in pos[:4]:
        seg=b[max(0,p-40):p+80]
        print(' ', ''.join(chr(x) if 32<=x<127 else '.' for x in seg))
