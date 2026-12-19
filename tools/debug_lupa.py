from lupa import lua54
L=lua54.LuaRuntime(encoding=None)
g=L.globals(); g['x']=b'abc'
print(L.execute('return type(x)'))
print(g['x'])
