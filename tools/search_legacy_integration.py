from pathlib import Path
import re
for f in [Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_legacy.bin_Main.lua.bin'), Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_patched.bin_Main.lua.bin')]:
    b=f.read_bytes(); s=b.decode('latin1')
    print('===',f.name,len(b))
    for pat in ['BOSS_PRESET','APOCALYPSE','ABSORB','absorb','BossPreset','Apocalypse']:
        matches=[m.start() for m in re.finditer(pat,s)]
        print(pat,len(matches),matches[:10])
        for pos in matches[:4]:
            print('  ',repr(s[max(0,pos-80):pos+160]))
