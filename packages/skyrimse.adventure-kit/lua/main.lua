local hook = require("hook")
local specs = require("specs")
local handles = {}
local rt, defs
local gameSpeedActive = false

local function scanOptional(pattern)
  if not getAddressSafe("SkyrimSE.exe") then error("Load the game first", 0) end
  return AOBScanModuleUnique("SkyrimSE.exe", pattern)
end

local function scan(pattern)
  local at = scanOptional(pattern)
  if not at then error("This game code is unavailable", 0) end
  return at
end

local function install(id)
  if handles[id] then return handles[id] end
  local s = specs[id]
  local site = scan(s.pattern) + (s.offset or 0)
  local body = s.body
  if id ~= "identity" and specs.identity then
    local h = install("identity")
    body = body:gsub("{(%w+)}", function(cell) return string.format("0x%X", h.address(cell)) end)
  end
  body = body:gsub("{branch}", string.format("0x%X", site + 0x24))
  handles[id] = hook.install{ id = id, site = site, expect = s.original, cells = s.cells, body = body, skipOriginal = s.skip }
  return handles[id]
end

local function installAny(ids)
  local installedList = {}
  for _, id in ipairs(ids) do
    if handles[id] then
      installedList[#installedList + 1] = handles[id]
    else
      local s = specs[id]
      local site = scanOptional(s.pattern)
      if site then
        local h = hook.install{
          id = id,
          site = site + (s.offset or 0),
          expect = s.original,
          cells = s.cells,
          body = s.body,
          skipOriginal = s.skip,
        }
        handles[id] = h
        installedList[#installedList + 1] = h
      end
    end
  end
  if #installedList == 0 then error("This game code is unavailable", 0) end
  return installedList
end

local function off(id)
  if handles[id] then
    handles[id].remove()
    handles[id] = nil
  end
end

function enable()
  if specs.identity then
    local h = install("identity")
    defs = require("defs")
    rt = require("trainer_rt")
    rt.load(defs)
    for _, p in pairs(defs.pointers) do
      p.base = string.format("0x%X", h.address("actor"))
    end
  end
end

function disable()
  if gameSpeedActive and type(speed) == "table" and type(speed.set) == "function" then
    pcall(speed.set, 1.0)
    gameSpeedActive = false
  end
  if rt then rt.disable() end
  hook.removeAll()
  handles = {}
end

function unlimited_health_on() install("damage").setFlag("health", 1) end
function unlimited_health_off() if handles.damage then handles.damage.setFlag("health", 0) end end
function unlimited_stamina_on() install("damage").setFlag("stamina", 1) end
function unlimited_stamina_off() if handles.damage then handles.damage.setFlag("stamina", 0) end end
function unlimited_mana_on() install("damage").setFlag("mana", 1) end
function unlimited_mana_off() if handles.damage then handles.damage.setFlag("mana", 0) end end
function one_hit_kill_on() install("damage").setFlag("kill", 1) end
function one_hit_kill_off() if handles.damage then handles.damage.setFlag("kill", 0) end end

function no_fall_damage_on() installAny({ "fall_a", "fall_b" }) end
function no_fall_damage_off() off("fall_a"); off("fall_b") end

function unlimited_perks_on() install("perks") end
function unlimited_perks_off() off("perks") end
function add_perk() rt.pointer("15475") end
function remove_perk() rt.pointer("15476") end

function set_perk_points(p)
  local h = install("identity")
  local actor = h.getQword("actor")
  if not actor or actor < 0x10000 then error("Player pointer is not set yet. Load into the game world first.", 0) end
  local pts = math.floor(tonumber(p.points) or 0)
  if pts < 0 then pts = 0 elseif pts > 255 then pts = 255 end
  writeBytes(actor + 0xB11, pts)
end

local function setMaxStat(label, offset, value)
  local h = install("identity")
  local stats = h.getQword("stats")
  if not stats or stats < 0x10000 then
    error(label .. " is not available yet. Load into the game world, then try again.", 0)
  end
  writeFloat(stats + offset, tonumber(value))
end

function set_max_health(p) setMaxStat("Max Health", 0x50, p.value) end
function set_max_magicka(p) setMaxStat("Max Magicka", 0x54, p.value) end
function set_max_stamina(p) setMaxStat("Max Stamina", 0x58, p.value) end

function super_speed_on() install("speed").setFloat("mult", 4.0) end
function super_speed_off() off("speed") end

function set_movement_speed(p)
  local mult = tonumber(p.multiplier) or 1.0
  if mult <= 1.0 then
    off("speed")
    return
  end
  install("speed").setFloat("mult", mult)
end

function set_jump_height(p)
  local mult = tonumber(p.multiplier) or 1.0
  if math.abs(mult - 1.0) < 0.001 then
    off("jump_a")
    off("jump_b")
    return
  end
  local list = installAny({ "jump_a", "jump_b" })
  for _, h in ipairs(list) do
    h.setFloat("mult", mult)
  end
end

function set_game_speed(p)
  local factor = tonumber(p.factor) or 1.0
  if type(speed) ~= "table" or type(speed.set) ~= "function" then
    error("Game speed control requires engine speed support.", 0)
  end
  speed.set(factor)
  gameSpeedActive = math.abs(factor - 1.0) >= 0.001
end

function instant_shout_on() install("shout") end
function instant_shout_off() off("shout") end
function unlimited_dragon_souls_on() install("souls") end
function unlimited_dragon_souls_off() off("souls") end
function beast_perks(p) rt.choose("beast", p.value) end
