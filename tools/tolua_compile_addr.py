import pefile
p=r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll'
pe=pefile.PE(p)
for s in pe.DIRECTORY_ENTRY_EXPORT.symbols:
    n=s.name.decode(errors='replace')
    if n in ('compile','luaU_dump','luaU_undump','lua_load','luaL_loadstring','luaL_loadbufferx','lua_dump'):
        print(n, hex(s.address), 'rva',hex(s.address), 'ord',s.ordinal)
