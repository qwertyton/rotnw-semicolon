-- Compile one Lua source file with the bundled Lua 5.4.4 interpreter.
-- Mirrors the old Lupa 1.11 helper: load(source, "@wrapper") then string.dump().
local source_path, output_path = arg[1], arg[2]
if not source_path or not output_path then
  io.stderr:write("usage: lua54 lua544_compile.lua source.lua output.luac\n")
  os.exit(2)
end
local handle, err = io.open(source_path, "rb")
if not handle then
  io.stderr:write(tostring(err) .. "\n")
  os.exit(1)
end
local source = handle:read("a")
handle:close()
if source:sub(1, 3) == "\239\187\191" then
  source = source:sub(4)
end
local chunk, load_err = load(source, "@wrapper")
if not chunk then
  io.stderr:write(tostring(load_err) .. "\n")
  os.exit(1)
end
local out, out_err = io.open(output_path, "wb")
if not out then
  io.stderr:write(tostring(out_err) .. "\n")
  os.exit(1)
end
out:write(string.dump(chunk))
out:close()
