from lupa import lua54
L=lua54.LuaRuntime(encoding=None)
source = b'local s = "' + b'A'*19000 + b'"\nreturn function() return s end\n'
set_source = L.eval('function(s) _src = s end'); set_source(source)
code = L.execute('local f = assert(load(_src, "@big")); return string.dump(f)')
i = code.find(b'A'*19000)
print('i',i)
for j in range(max(0,i-40), i+20):
    print(j, f'{code[j]:02x}')
