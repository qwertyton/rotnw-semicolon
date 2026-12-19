from lupa import lua54
L=lua54.LuaRuntime(encoding=None)
set_src=L.eval('function(s) big = s end')
data=bytes(range(256))*100  # 25600 bytes
set_src(data)
code=L.execute('return string.dump(function() return big end)')
print(type(code), len(code), code[-60:].hex(' '))
i=code.find(data)
print('data at',i,'len',len(data),'before',code[max(0,i-10):i].hex(' '))
