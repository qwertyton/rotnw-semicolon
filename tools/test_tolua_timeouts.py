import subprocess, sys
from pathlib import Path
runner=r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_run_one.py'
files=[
 r'D:\BetterRTNW-win-x64\tools\lua54\t.luac',
 r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\return1.luac',
 r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\return_ok.luac',
 r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\loop.luac',
 r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\build\wrapper.luac',
]
for f in files:
    print('===',f,flush=True)
    try:
        r=subprocess.run([sys.executable,runner,f],capture_output=True,timeout=10,text=True)
        print('rc',r.returncode,'out',r.stdout.strip(),'err',r.stderr.strip(),flush=True)
    except subprocess.TimeoutExpired as e:
        print('TIMEOUT',flush=True)
