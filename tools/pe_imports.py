import pefile, json
from pathlib import Path
p=r'D:\BetterRTNW-win-x64\tools\lua544\lua54-38396a7.exe'
pe=pefile.PE(p)
for e in pe.DIRECTORY_ENTRY_IMPORT:
    print(e.dll.decode(), [i.name.decode() if i.name else str(i.ordinal) for i in e.imports][:10])
