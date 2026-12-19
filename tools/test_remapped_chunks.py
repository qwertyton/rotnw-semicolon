import subprocess, sys
from pathlib import Path
runner=r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_run_one.py'
for name in ['game_lu544_return1.luac','game_lu544_return_ok.luac','game_lu544_loop.luac']:
    f=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')/name
    print('===',name,flush=True)
    try:
        r=subprocess.run([sys.executable,runner,str(f)],capture_output=True,timeout=10,text=True)
        print('rc',r.returncode,'out',r.stdout.strip(),'err',r.stderr.strip(),flush=True)
    except subprocess.TimeoutExpired:
        print('TIMEOUT',flush=True)
