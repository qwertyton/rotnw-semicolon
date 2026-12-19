import ctypes, os, sys
from pathlib import Path
dll_dir=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64')
os.add_dll_directory(str(dll_dir))
lib=ctypes.CDLL(str(dll_dir/'tolua.dll'))
lib.luaL_newstate.restype=ctypes.c_void_p
lib.luaL_openlibs.argtypes=[ctypes.c_void_p]
lib.luaL_loadbufferx.argtypes=[ctypes.c_void_p,ctypes.c_char_p,ctypes.c_size_t,ctypes.c_char_p,ctypes.c_char_p]
lib.luaL_loadbufferx.restype=ctypes.c_int
lib.lua_tolstring.argtypes=[ctypes.c_void_p,ctypes.c_int,ctypes.POINTER(ctypes.c_size_t)]
lib.lua_tolstring.restype=ctypes.c_char_p
lib.lua_close.argtypes=[ctypes.c_void_p]
files={
 'orig_main': Path(r'D:\BetterRTNW-win-x64\reverse-quickchat\data_orig.bin_Main.lua.bin').read_bytes(),
 'wrapper': Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\build\wrapper.luac').read_bytes(),
 'patched_outer': Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\build\outer-main.luac').read_bytes(),
 'game_installed_main': None,
}
# get installed outer
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
from odin_bundle import read_bundle
from UnityPy.streams import EndianBinaryReader
from UnityPy.files.SerializedFile import SerializedFile
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\0b\e1889e3acd4a418f30206474ca439a19_5759d19a3a25ac896661af595122da0b.bundle')
b=read_bundle(p); sf=SerializedFile(EndianBinaryReader(b.data))
for oid,obj in sf.objects.items():
    if obj.type.name=='TextAsset':
        raw=obj.get_raw_data(); nl=int.from_bytes(raw[:4],'little'); pos=4+nl; sl=int.from_bytes(raw[pos:pos+4],'little')
        if raw[4:pos].decode()=='Main.lua': files['game_installed_main']=raw[pos+4:pos+4+sl]
for name,data in files.items():
    L=lib.luaL_newstate(); lib.luaL_openlibs(L)
    status=lib.luaL_loadbufferx(L,data,len(data),b'@check',b'b')
    print(name,'status',status)
    if status!=0:
        n=ctypes.c_size_t(); msg=lib.lua_tolstring(L,-1,ctypes.byref(n)); print('  error',msg[:n.value])
    lib.lua_close(L)
