from pathlib import Path
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\il2cpp_data\Metadata\global-metadata.dat')
b=p.read_bytes(); i=b.find(b'OpenUI'); print(i)
seg=b[max(0,i-300):i+300]
print(''.join(chr(x) if 32<=x<127 else '.' for x in seg))
for term in [b'OpenUI', b'OpenUIView', b'OpenView', b'UIManager_New', b'SkyStar']:
    print(term, b.count(term))
