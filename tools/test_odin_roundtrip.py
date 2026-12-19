import sys
from pathlib import Path
sys.path.insert(0, r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools')
from odin_bundle import read_bundle, write_bundle
src=Path(r'C:\Users\thana\AppData\Local\BetterRTNW\backups\20261218-141708-b55ecaba\000-e1889e3acd4a418f30206474ca439a19_5759d19a3a25ac896661af595122da0b.bundle')
b=read_bundle(src)
print('prefix',b.prefix.hex(),'version',b.version,'flags',hex(b.flags),'odin',b.odin_offset,'blocks',len(b.block_infos),'nodes',b.nodes,'data',len(b.data))
out=Path(r'D:\BetterRTNW-win-x64\absorb-after-boss-preset\tools\roundtrip.bundle')
write_bundle(b,b.data,out)
b2=read_bundle(out)
print('new size',out.stat().st_size,'same data',b2.data==b.data,'prefix same',b2.prefix==b.prefix,'nodes',b2.nodes)
