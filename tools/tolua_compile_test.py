import ctypes, os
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
lib.lua_dump.argtypes=[ctypes.c_void_p,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_int]
lib.lua_dump.restype=ctypes.c_int
WRITER=ctypes.CFUNCTYPE(ctypes.c_int,ctypes.c_void_p,ctypes.c_void_p,ctypes.c_size_t,ctypes.c_void_p)
def run_source(src, dump=False):
    L=lib.luaL_newstate(); lib.luaL_openlibs(L)
    st=lib.luaL_loadbufferx(L,src,len(src),b'@src',None)  # text mode
    print('source load',st,flush=True)
    if st!=0:
        n=ctypes.c_size_t(); e=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('load err',e[:n.value]); lib.lua_close(L); return
    if dump:
        out=bytearray()
        @WRITER
        def writer(Lp, p, sz, ud):
            out.extend(ctypes.string_at(p,sz)); return 0
        dr=lib.lua_dump(L,writer,None,0)
        print('dump status',dr,'len',len(out),flush=True)
        Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_dumped_return1.luac').write_bytes(bytes(out))
    st=lib.lua_pcall(L,0,1,0)
    print('source pcall',st,flush=True)
    if st==0:
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('source result',r[:n.value])
    else:
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('source error',r[:n.value])
    lib.lua_close(L)
run_source(b'return 1', dump=True)
# now reload dumped bytecode and execute
p=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\tolua_dumped_return1.luac')
data=p.read_bytes(); print('dumped header',data[:32].hex())
L=lib.luaL_newstate(); lib.luaL_openlibs(L)
st=lib.luaL_loadbufferx(L,data,len(data),b'@dump',b'b'); print('dumped load',st)
if st==0:
    st=lib.lua_pcall(L,0,1,0); print('dumped pcall',st)
    if st==0:
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('dumped result',r[:n.value])
    else:
        n=ctypes.c_size_t(); r=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('dumped error',r[:n.value])
lib.lua_close(L)
