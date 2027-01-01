import subprocess, sys
from pathlib import Path
runner=r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_run_one.py'
for f in Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\game_small_scripts').glob('*.bin'):
    print('===',f.name,flush=True)
    try:
        r=subprocess.run([sys.executable,runner,str(f)],capture_output=True,timeout=10,text=True)
        print('rc',r.returncode,'out',r.stdout.strip(),'err',r.stderr.strip(),flush=True)
    except subprocess.TimeoutExpired:
        print('TIMEOUT',flush=True)
