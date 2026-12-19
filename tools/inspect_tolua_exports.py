import pefile
p=r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll'
pe=pefile.PE(p)
print('exports',len(getattr(pe,'DIRECTORY_ENTRY_EXPORT',[]).symbols) if hasattr(pe,'DIRECTORY_ENTRY_EXPORT') else 0)
names=[s.name.decode(errors='replace') for s in pe.DIRECTORY_ENTRY_EXPORT.symbols] if hasattr(pe,'DIRECTORY_ENTRY_EXPORT') else []
for n in names:
    if n.startswith('luaL_newstate') or n.startswith('luaL_openlibs') or n.startswith('luaL_loadbuffer') or n.startswith('lua_pcall') or n.startswith('lua_close') or n.startswith('lua_gettop') or n.startswith('lua_tolstring'):
        print(n)
print('total',len(names))
print(names[:30])
