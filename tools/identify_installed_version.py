import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
from odin_bundle import read_bundle
from UnityPy.streams import EndianBinaryReader
from UnityPy.files.SerializedFile import SerializedFile
for label,path in [('installed',r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\PersistentData\Remote\0b\e1889e3acd4a418f30206474ca439a19_5759d19a3a25ac896661af595122da0b.bundle'),('dist',r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\dist\BRTNW_Main.bundle'),('standalone',r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\standalone\data\BRTNW_Main.bundle')]:
    p=Path(path); b=read_bundle(p); sf=SerializedFile(EndianBinaryReader(b.data)); main=None
    for oid,obj in sf.objects.items():
        if obj.type.name=='TextAsset':
            raw=obj.get_raw_data(); nl=int.from_bytes(raw[:4],'little'); pos=4+nl; sl=int.from_bytes(raw[pos:pos+4],'little')
            if raw[4:pos].decode()=='Main.lua': main=raw[pos+4:pos+4+sl]
    print('===',label,p.stat().st_size)
    for term in [b'Absorb Scheme',b'configured=1',b'__BRTNW_ABSORB_AFTER_BOSS_V3',b'__BRTNW_ABSORB_AFTER_BOSS_V2',b'BOSS_PRESETS_ABSORB switch scheme=']:
        print(term, main.count(term))
