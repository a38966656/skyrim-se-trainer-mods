local hook=require("hook")
local specs=require("specs")
local handles={}
local rt,defs
local function scan(pattern)
 if not getAddressSafe("SkyrimSE.exe") then error("Load the game first",0) end
 local at=AOBScanModuleUnique("SkyrimSE.exe",pattern)
 if not at then error("This game code is unavailable",0) end
 return at
end
local function install(id)
 if handles[id] then return handles[id] end
 local s=specs[id]
 local site=scan(s.pattern)+(s.offset or 0)
 local body=s.body
 if id~="identity" and specs.identity then
  local h=install("identity")
  body=body:gsub("{(%w+)}",function(cell) return string.format("0x%X",h.address(cell)) end)
 end
 body=body:gsub("{branch}",string.format("0x%X",site+0x24))
 handles[id]=hook.install{id=id,site=site,expect=s.original,cells=s.cells,body=body,skipOriginal=s.skip}
 return handles[id]
end
function enable()
 if specs.identity then
  local h=install("identity")
  defs=require("defs"); rt=require("trainer_rt"); rt.load(defs)
  for _,p in pairs(defs.pointers) do p.base=string.format("0x%X",h.address("actor")) end
 end
end
function disable()
 if rt then rt.disable() end
 hook.removeAll(); handles={}
end
local function off(id) if handles[id] then handles[id].remove(); handles[id]=nil end end
function unlimited_items_on() handles.items=hook.patch("items",scan("41 29 50 10 44 8B E2"),"41 29 50 10","90 90 90 90") end
function unlimited_items_off() off("items") end
function set_gold(p)
 local ptr=install("gold").getQword("ptr")
 if ptr<0x10000 then error("Open the inventory first",0) end
 writeInteger(ptr+0x10,p.amount)
end
function unlimited_weight_on() handles.weight=hook.patch("weight",scan("F3 0F 59 C1 F3 0F 58 F8 49 8B"),"F3 0F 59 C1 F3 0F 58 F8","0F 57 F6 0F 57 FF 66 90") end
function unlimited_weight_off() off("weight") end
function easy_crafting_on() install("craft") end
function easy_crafting_off() off("craft") end
