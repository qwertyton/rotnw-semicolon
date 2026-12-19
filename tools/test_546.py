import subprocess, sys
runner=r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_run_one.py'
f=r'D:\BetterRTNW-win-x64\tools\lua544\treturn546.luac'
try:
    r=subprocess.run([sys.executable,runner,f],capture_output=True,timeout=10,text=True)
    print('rc',r.returncode,'out',r.stdout.strip(),'err',r.stderr.strip())
except subprocess.TimeoutExpired:
    print('TIMEOUT')
