import pefile
p=r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll'
pe=pefile.PE(p)
names=[s.name.decode(errors='replace') for s in pe.DIRECTORY_ENTRY_EXPORT.symbols]
for key in ['lua_dump','luaL_loadbufferx','luaL_loadstring','lua_pcall','lua_tolstring','luaL_newstate','lua_settop','lua_pushlstring','lua_close']:
    print(key, key in names)
