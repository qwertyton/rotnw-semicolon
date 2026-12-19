import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
from odin_bundle import read_bundle
from UnityPy.streams import EndianBinaryReader
from UnityPy.files.SerializedFile import SerializedFile
from lupa import lua54
p=Path(r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\0b\e1889e3acd4a418f30206474ca439a19_5759d19a3a25ac896661af595122da0b.bundle')
b=read_bundle(p)
print('bundle bytes',p.stat().st_size,'node',b.nodes,'prefix',b.prefix.hex())
sf=SerializedFile(EndianBinaryReader(b.data))
main=None
for oid,obj in sf.objects.items():
    if obj.type.name=='TextAsset':
        raw=obj.get_raw_data(); nl=int.from_bytes(raw[:4],'little'); pos=4+nl; sl=int.from_bytes(raw[pos:pos+4],'little')
        if raw[4:pos].decode()=='Main.lua': main=raw[pos+4:pos+4+sl]
print('objects',len(sf.objects),'Main.lua bytes',len(main))
L=lua54.LuaRuntime(encoding=None); setter=L.eval('function(s) _c=s end'); setter(main)
print('outer load',L.execute("local f,e=load(_c,'@x','b'); if not f then error(e) end; return debug.getinfo(f,'S').what"))
wrapper=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\build\wrapper.luac').read_bytes()
print('wrapper present',wrapper in main)
