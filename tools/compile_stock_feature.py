from pathlib import Path
from lupa import LuaRuntime
src=Path(r'D:\BetterRTNW-win-x64\mod-src\apocalypse-auto.lua').read_bytes()
if src.startswith(b'\xef\xbb\xbf'): src=src[3:]
L=LuaRuntime(encoding=None)
set_src=L.eval('function(s) _src=s end'); set_src(src)
data=L.execute("local f,e=load(_src,'@apocalypse-auto.lua'); if not f then error(e) end; return string.dump(f)")
Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\stock_apocalypse.luac').write_bytes(data)
print('compiled',len(data))
