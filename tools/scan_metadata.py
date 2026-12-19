from pathlib import Path
root=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data')
for name in ['il2cpp_data\\Metadata\\global-metadata.dat','globalgamemanagers.assets','resources.assets']:
    p=root/name
    if not p.exists():
        # find
        matches=list(root.rglob(Path(name).name))
        p=matches[0] if matches else None
    if p:
        b=p.read_bytes(); print('---',p,len(b))
        for term in [b'SkyStarView',b'OpenView',b'OpenWindow',b'OpenUI',b'OpenPanel',b'ShowView',b'UIManager_New']:
            print(term, b.count(term))
