from pathlib import Path
import re
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll')
b=p.read_bytes()
for pat in [rb'Lua 5\.4[^\x00]{0,20}', rb'LuaT[^\x00]{0,50}', rb'\$Lua[^\x00]{0,40}', rb'5\.4\.[0-9]']:
    print('PAT',pat)
    for m in list(re.finditer(pat,b))[:20]:
        print(m.start(), m.group().decode('latin1'))
