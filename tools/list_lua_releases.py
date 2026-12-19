import json
from pathlib import Path
p=Path(r'C:\Users\thana\AppData\Local\Temp\luabin_releases.json')
if not p.exists():
    # find temp env path passed? use user temp
    p=Path.home()/'AppData/Local/Temp/luabin_releases.json'
print(p, p.exists())
rels=json.loads(p.read_text(encoding='utf-8'))
for r in rels:
    names=[a['name'] for a in r.get('assets',[])]
    if any(n in ('lua54.exe','luac54.exe') for n in names) or '5.4.4' in (r.get('body') or '') or '5.4.4' in (r.get('name') or ''):
        print('TAG',r['tag_name'],'NAME',r.get('name'),'DATE',r.get('published_at'))
        for a in r.get('assets',[]):
            if a['name'] in ('lua54.exe','luac54.exe','lua54','luac54'):
                print(' ',a['name'],a['browser_download_url'])
        print('BODY', (r.get('body') or '')[:200].replace('\n',' '))
