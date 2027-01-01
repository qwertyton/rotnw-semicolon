from pathlib import Path
from lupa import LuaRuntime
L=LuaRuntime(encoding=None)
set_src=L.eval('function(s) _src=s end')
for name,src in [('lu544_return1','return 1'),('lu544_return_ok','return "ok"'),('lu544_loop','local t=0 for i=1,100000 do t=t+i end return t')]:
    set_src(src.encode())
    data=L.execute("local f,e=load(_src,'@test'); if not f then error(e) end; return string.dump(f)")
    (Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')/(name+'.luac')).write_bytes(data)
    print(name,len(data))
