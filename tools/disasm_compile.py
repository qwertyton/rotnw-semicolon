import pefile
from capstone import Cs, CS_ARCH_X86, CS_MODE_64
p=r'C:\Users\thana\AppData\Roaming\gnjoy\roworldsea\Ragnarok The New World\v6\roworld\game_Data\Plugins\x86_64\tolua.dll'
pe=pefile.PE(p)
base=pe.OPTIONAL_HEADER.ImageBase
code=pe.get_data(0x13c40,0x160)
md=Cs(CS_ARCH_X86,CS_MODE_64)
for ins in md.disasm(code, base+0x13c40):
    print(f'{ins.address-base:08x}: {ins.mnemonic:8} {ins.op_str}')
