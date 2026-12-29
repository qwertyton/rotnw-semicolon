"""Run several already-compiled game-opcode chunks in one game Lua state."""

import ctypes
import os
import sys
from pathlib import Path

def _dll_dir() -> Path:
    override = os.environ.get("RTNW_TOLUA_DIR")
    if override:
        return Path(override)
    relative = Path(r"roworld\game_Data\Plugins\x86_64")
    appdata = Path(os.environ.get("APPDATA", ""))
    candidates = [
        appdata / "gnjoy" / "roworldsea" / "v6" / relative,
        appdata / "gnjoy" / "roworldsea" / "Ragnarok The New World" / "v6" / relative,
        appdata / "gnjoy" / "roworldsea" / "Ragnarok The New World" / "v7" / relative,
        Path(r"C:\Users\thana\AppData\Roaming\gnjoy\roworldsea") / "Ragnarok The New World" / "v6" / relative,
    ]
    for candidate in candidates:
        if (candidate / "tolua.dll").is_file():
            return candidate
    return candidates[0]


DLL_DIR = _dll_dir()
os.add_dll_directory(str(DLL_DIR))
lib = ctypes.CDLL(str(DLL_DIR / "tolua.dll"))
lib.luaL_newstate.restype = ctypes.c_void_p
lib.luaL_openlibs.argtypes = [ctypes.c_void_p]
lib.luaL_loadbufferx.argtypes = [
    ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t, ctypes.c_char_p, ctypes.c_char_p
]
lib.luaL_loadbufferx.restype = ctypes.c_int
lib.lua_pcall.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.c_int, ctypes.c_int]
lib.lua_pcall.restype = ctypes.c_int
lib.lua_tolstring.argtypes = [ctypes.c_void_p, ctypes.c_int, ctypes.POINTER(ctypes.c_size_t)]
lib.lua_tolstring.restype = ctypes.c_char_p
lib.lua_settop.argtypes = [ctypes.c_void_p, ctypes.c_int]
lib.lua_close.argtypes = [ctypes.c_void_p]

state = lib.luaL_newstate()
lib.luaL_openlibs(state)

for path in sys.argv[1:]:
    data = Path(path).read_bytes()
    label = Path(path).name
    status = lib.luaL_loadbufferx(state, data, len(data), b"@test", b"b")
    if status != 0:
        n = ctypes.c_size_t()
        msg = lib.lua_tolstring(state, -1, ctypes.byref(n))
        print("LOAD_FAIL", label, msg[:n.value] if msg else None, flush=True)
        sys.exit(1)
    status = lib.lua_pcall(state, 0, 1, 0)
    if status != 0:
        n = ctypes.c_size_t()
        msg = lib.lua_tolstring(state, -1, ctypes.byref(n))
        print("RUN_FAIL", label, msg[:n.value] if msg else None, flush=True)
        sys.exit(1)
    n = ctypes.c_size_t()
    result = lib.lua_tolstring(state, -1, ctypes.byref(n))
    print("OK", label, result[:n.value] if result is not None else b"", flush=True)
    lib.lua_settop(state, 0)

lib.lua_close(state)
