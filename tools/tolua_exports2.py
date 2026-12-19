import pefile, re
p=r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll'
pe=pefile.PE(p)
names=[s.name.decode(errors='replace') for s in pe.DIRECTORY_ENTRY_EXPORT.symbols]
for pat in ['compil','load','dump','byte','luaL_','lua_']:
    print('---',pat)
    print([n for n in names if pat.lower() in n.lower()][:80])
