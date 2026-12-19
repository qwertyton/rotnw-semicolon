import ctypes, os, sys
from pathlib import Path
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
path=sys.argv[1]
data=Path(path).read_bytes()
state=lib.luaL_newstate(); lib.luaL_openlibs(state)
st=lib.luaL_loadbufferx(state,data,len(data),b'@test',b'b')
print('load status',st,flush=True)
if st==0:
    st=lib.lua_pcall(state,0,1,0)
    print('call status',st,flush=True)
    if st==0:
        n=ctypes.c_size_t(); res=lib.lua_tolstring(state,-1,ctypes.byref(n)); print('result',res[:n.value],flush=True)
    else:
        n=ctypes.c_size_t(); res=lib.lua_tolstring(state,-1,ctypes.byref(n)); print('error',res[:n.value],flush=True)
lib.lua_close(state)
