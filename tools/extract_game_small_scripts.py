from pathlib import Path
import sys
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
from odin_bundle import read_bundle
from UnityPy.streams import EndianBinaryReader
from UnityPy.files.SerializedFile import SerializedFile
base=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\game_small_scripts'); base.mkdir(exist_ok=True)
p=Path(r'C:\Users\thana\AppData\Local\BetterRTNW\absorb-after-boss-preset\base-BRTNW_Main.bundle')
b=read_bundle(p); sf=SerializedFile(EndianBinaryReader(b.data))
wanted={'XHMoveConsts.lua','XHBigWorldNavigateTargetType.lua','FriendlyDegreeConfig.lua','LegendCupServerTextTable.lua'}
for oid,obj in sf.objects.items():
    if obj.type.name!='TextAsset': continue
    raw=obj.get_raw_data(); nl=int.from_bytes(raw[:4],'little'); pos=4+nl; sl=int.from_bytes(raw[pos:pos+4],'little')
    name=raw[4:pos].decode(); data=raw[pos+4:pos+4+sl]
    if name in wanted:
        (base/(name+'.bin')).write_bytes(data); print('saved',name,len(data))
