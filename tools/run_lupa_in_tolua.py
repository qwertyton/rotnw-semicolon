import ctypes, os
from pathlib import Path
from lupa import lua54
# compile a few chunks with Lupa
L=lua54.LuaRuntime(encoding=None)
set_src=L.eval('function(s) _src=s end')
def compile_lupa(src):
    set_src(src.encode())
    return L.execute("local f,e=load(_src,'@test'); if not f then error(e) end; return string.dump(f)")
chunks={
 'return_ok': compile_lupa('return "ok"'),
 'loop': compile_lupa('local t=0 for i=1,100000 do t=t+i end return t'),
 'funcs': compile_lupa('local function a(x) return x+1 end local t={} for i=1,10 do t[i]=a(i) end return t[10]'),
}
dll_dir=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64')
os.add_dll_directory(str(dll_dir))
lib=ctypes.CDLL(str(dll_dir/'tolua.dll'))
lib.luaL_newstate.restype=ctypes.c_void_p
lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
lib.luaL_loadbufferx.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_size_t,ctypes.c_char_p,ctypes.c_char_p]
lib.luaL_loadbufferx.restype=ctypes.c_int
lib.lua_pcall.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int]
lib.lua_pcall.restype=ctypes.c_int
lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.POINTER(ctypes.c_size_t)]
lib.lua_tolstring.restype=ctypes.c_char_p
lib.lua_close.argtypes=[ctypes.c_void_p]
for name,data in chunks.items():
    state=lib.luaL_newstate(); lib.luaL_openlibs(state)
    st=lib.luaL_loadbufferx(state,data,len(data),b'@test',b'b')
    if st!=0:
        n=ctypes.c_size_t(); err=lib.lua_tolstring(state,-1,ctypes.byref(n)); print(name,'load error',err[:n.value]); lib.lua_close(state); continue
    st=lib.lua_pcall(state,0,1,0)
    if st!=0:
        n=ctypes.c_size_t(); err=lib.lua_tolstring(state,-1,ctypes.byref(n)); print(name,'run error',err[:n.value])
    else:
        n=ctypes.c_size_t(); res=lib.lua_tolstring(state,-1,ctypes.byref(n)); print(name,'ok',res[:n.value])
    lib.lua_close(state)
