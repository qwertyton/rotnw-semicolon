from lupa import lua54
L=lua54.LuaRuntime(encoding=None)
source = b'local s = "' + b'A'*19000 + b'"\nreturn function() return s end\n'
set_source = L.eval('function(s) _src = s end')
set_source(source)
code = L.execute('local f = assert(load(_src, "@big")); return string.dump(f)')
print('len', len(code))
i = code.find(b'A'*19000)
print('A run at', i, 'prefix', code[max(0,i-12):i].hex(' '))
# find size 19001 or 19000 encodings
for n in [19000,19001]:
    print(n, hex(n), (n & 0xff).to_bytes(1,'little').hex(), ((n>>8)&0xff|0x80).to_bytes(1,'little').hex())
