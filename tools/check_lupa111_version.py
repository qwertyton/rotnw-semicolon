from pathlib import Path
import re
p=Path(r'D:\BetterRTNW-win-x64\tools\py310\python\site-packages\lupa\_lupa.cp310-win_amd64.pyd')
b=p.read_bytes(); print(re.findall(rb'Lua 5\.4\.[0-9]',b)[:10])
