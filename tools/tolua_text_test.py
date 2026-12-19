import ctypes, os
from pathlib import Path
dll_dir=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64')
os.add_dll_directory(str(dll_dir))
lib=ctypes.CDLL(str(dll_dir/'tolua.dll'))
lib.luaL_newstate.restype=ctypes.c_void_p
lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
lib.luaL_loadbufferx.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_size_t,ctypes.c_char_p,ctypes.c_char_p]
lib.luaL_loadbufferx.restype=ctypes.c_int
lib.luaL_loadstring.argtypes=[ctypes.c_void_p,ctypes.c_char_p]
lib.luaL_loadstring.restype=ctypes.c_int
lib.lua_pcall.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.c_int,ctypes.c_int]
lib.lua_pcall.restype=ctypes.c_int
lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.POINTER(ctypes.c_size_t)]
lib.lua_tolstring.restype=ctypes.c_char_p
lib.lua_close.argtypes=[ctypes.c_void_p]
src=b'return 1'
for mode in [b't', b'bt', None]:
    L=lib.luaL_newstate(); lib.luaL_openlibs(L)
    st=lib.luaL_loadbufferx(L,src,len(src),b'@src',mode)
    print('mode',mode,'load',st,flush=True)
    if st==0:
        st=lib.lua_pcall(L,0,1,0); print(' pcall',st,flush=True)
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print(' result/error',r[:n.value] if r else None,flush=True)
    else:
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print(' load err',r[:n.value],flush=True)
    lib.lua_close(L)
# luaL_loadstring
L=lib.luaL_newstate(); lib.luaL_openlibs(L)
st=lib.luaL_loadstring(L,src); print('loadstring load',st,flush=True)
if st==0:
    st=lib.lua_pcall(L,0,1,0); print('loadstring pcall',st,flush=True)
    n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('loadstring result',r[:n.value] if r else None,flush=True)
lib.lua_close(L)
