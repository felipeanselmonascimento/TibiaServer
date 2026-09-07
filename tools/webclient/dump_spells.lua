local f = io.open(arg[1], "rb"); local src = f:read("*a"); f:close()
if src:sub(1,3) == "\239\187\191" then src = src:sub(4) end
tr = function(s) return s end
assert(loadstring(src))()
local function enc(v, ind)
  local t = type(v)
  if t == "table" then
    local isArr = #v > 0 or next(v) == nil
    local parts = {}
    if isArr then for _, x in ipairs(v) do parts[#parts+1] = enc(x) end return "[" .. table.concat(parts, ",") .. "]" end
    local keys = {} for k in pairs(v) do keys[#keys+1] = k end
    table.sort(keys, function(a,b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do parts[#parts+1] = string.format("%q", tostring(k)) .. ":" .. enc(v[k]) end
    return "{" .. table.concat(parts, ",") .. "}"
  elseif t == "string" then return string.format("%q", v):gsub("\\n", "\n")
  elseif t == "number" or t == "boolean" then return tostring(v)
  else return "null" end
end
local out = { spells = SpellInfo.Default, areas = SpellAreas, groups = SpellGroups, runes = SpellRunesData, vocations = VocationNames, icons = SpellIcons }
io.write(enc(out))
