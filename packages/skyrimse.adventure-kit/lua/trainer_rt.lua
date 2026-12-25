-- Shared runtime for generated trainer packages: prerequisite chain in enable, script toggles,
-- exclusive selects, pointer writes (set/add/subtract/stateful/freeze) and full cleanup in disable.
-- Definitions come from lua/defs.lua (generated); this file is identical in every package.
local M = {}

local defs
local prepared = {}        -- prerequisite ids that are installed, in install order
local active = {}          -- feature id -> true
local order = {}           -- activation order of features
local freezes = {}         -- pointer id -> timer
local saved = {}           -- stateful pointer id -> original value

-- Unity Mono/IL2CPP method names (MSYM_<n> placeholders) resolve through the engine's managed lookups
-- just before a script is assembled; addresses are cached until the package is disabled.
local managedRt

-- First overload in the runtime's declaration order, requested by its exact parameter types. CE takes
-- "the first match" too; that both orders agree is an assumption, so the converter reports these cases.
local function firstOverload(cls, name)
  local sigs = managedRt:methods(cls, name)
  local params = {}
  local inner = (sigs[1] or ""):match("%((.*)%)") or ""
  for t in inner:gmatch("[^,]+") do params[#params + 1] = t:match("^%s*(.-)%s*$") end
  return managedRt:method(cls, name, params)
end

local function lookupMethod(cls, name)
  local ok, m = pcall(managedRt.method, managedRt, cls, name)
  if not ok and tostring(m):find("ambiguous_overload", 1, true) then
    ok, m = pcall(firstOverload, cls, name)
  end
  return ok, m
end

local function managedAddress(n)
  local s = defs.managed[n + 1]
  if not s then error("unknown managed symbol " .. n, 0) end
  if s.address then return s.address end
  managedRt = managedRt or managed.attach()
  local lastError
  -- Dotted CE names do not say where the namespace ends; try each class reading until one exists.
  for _, cls in ipairs(s.classes or { s.class }) do
    local ok, m = lookupMethod(cls, s.method)
    if ok then
      s.address = m.address + (s.offset or 0)
      return s.address
    end
    lastError = m
    if not tostring(m):find("class_not_found", 1, true) then break end
  end
  error(tostring(lastError), 0)
end

local function resolveManaged(text)
  if not text:find("MSYM_", 1, true) then return text end
  return (text:gsub("MSYM_(%d+)", function(n) return string.format("0x%X", managedAddress(tonumber(n))) end))
end

-- Lowest/highest address a pointer can name in a user-mode process; anything else is an unset pointer plus
-- an offset ([pPlayer] = 0 -> 0x18C). The engine's memory calls abort the whole action on such an address
-- (pcall cannot catch it), so the runtime checks first.
local function plausible(a)
  return type(a) == "number" and a >= 0x10000 and a <= 0x7FFFFFFFFFFF
end

local function notReady(err)
  error("The game is not ready yet or this game version is not supported (" .. tostring(err) .. ")", 0)
end

-- CE address strings may dereference: "[[pBase]+328]+10". Resolve them one level at a time so an unset
-- pointer gives nil instead of a read at address 0x328.
local function derefAddress(e)
  local inner, guard = e, 0
  while inner:find("%[") and guard < 32 do
    guard = guard + 1
    local s, f, body = inner:find("%[([^%[%]]*)%]")
    if not s then return nil end
    local a = getAddressSafe(body)
    if not plausible(a) then return nil end
    local p = readPointer(a)
    if not plausible(p) then return nil end
    inner = inner:sub(1, s - 1) .. string.format("0x%X", p) .. inner:sub(f + 1)
  end
  return getAddressSafe(inner)
end

-- `[pCheatBase]+0x3:` targets: CE resolves the pointer when assembling; the engine needs a plain address.
local function resolveTargets(text)
  if not text:find("\n%[") and not text:find("^%[") then return text end
  local out = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local expr = line:match("^(%[.*%][^:]*):%s*$")
    if expr then
      local a = derefAddress(expr)
      if not plausible(a) then notReady("address " .. expr .. " is not available") end
      line = string.format("0x%X:", a)
    end
    out[#out + 1] = line
  end
  return table.concat(out, "\n")
end

local function aa(text, label)
  local ok, err
  local resolved, failure = pcall(resolveManaged, text)
  if not resolved then error((label or "script") .. ": " .. tostring(failure), 0) end
  text = failure
  resolved, failure = pcall(resolveTargets, text)
  if not resolved then error(tostring(failure), 0) end
  text = failure
  for attempt = 1, 8 do  -- near allocation randomly fails under load (engine quirk); retry after a pause
    ok, err = autoAssemble(text)
    if ok or not tostring(err):find("reserve memory near", 1, true) then break end
    if sleep then sleep(20 * attempt) end
  end
  if not ok then error((label or "script") .. ": " .. tostring(err), 0) end
end

-- CE Lua ({$lua}-only entries and pointer scripts) runs unchanged in this package's own environment:
-- the engine's CE-named functions behave like Cheat Engine's (address strings, nil/false on failure,
-- timers, bAnd/byte tables, speedhack_*), and globals are shared between entries as CE shares them.
local CE_ENV = _ENV

-- Features that drive the game speed need an app whose engine has the game speed API.
local function speedAvailable() return type(speed) == "table" and type(speed.set) == "function" end

local function luaRun(text, label)
  local chunk, err = load(text, "=" .. (label or "script"), "t", CE_ENV)
  if not chunk then error((label or "script") .. ": " .. tostring(err), 0) end
  local ok, e = pcall(chunk)
  if not ok then error((label or "script") .. ": " .. tostring(e), 0) end
end

-- One step of a script entry: auto assembler text, or CE Lua for {$lua}-only entries.
local function run(s, section)
  if s.lua then
    -- CE turns an entry off even when its Lua [DISABLE] part errors (e.g. the player object is gone)
    if section == "disable" then pcall(luaRun, s[section], s.name); return end
    return luaRun(s[section], s.name)
  end
  return aa(s[section], s.name)
end

function M.load(d) defs = d end

function M.enable()
  if #prepared > 0 then return end
  for _, id in ipairs(defs.prepare) do
    local s = defs.scripts[id]
    local ok, err = pcall(run, s, "enable")
    if not ok then
      for i = #prepared, 1, -1 do pcall(run, defs.scripts[prepared[i]], "disable") end
      prepared = {}
      notReady(err)
    end
    prepared[#prepared + 1] = id
  end
end

-- Entries that drive the game speed need an app with the engine's speed API.
local function needSpeed(e)
  if e.speed and not speedAvailable() then error("Game speed needs a newer app version", 0) end
end

function M.on(id)
  if active[id] then return end
  local s = defs.scripts[id]
  needSpeed(s)
  for _, dep in ipairs(s.deps or {}) do M.on(dep) end
  run(s, "enable")
  active[id] = true
  order[#order + 1] = id
end

function M.off(id)
  if not active[id] then return end
  run(defs.scripts[id], "disable")
  active[id] = nil
  for i = #order, 1, -1 do if order[i] == id then table.remove(order, i) end end
end

-- Exclusive set rendered as one select: "off" or a feature id.
function M.choose(groupId, value)
  for _, id in ipairs(defs.exclusive[groupId]) do
    if id ~= value then M.off(id) end
  end
  if value ~= "off" then M.on(value) end
end

-- Pointers ------------------------------------------------------------------
local function address(p)
  for _, dep in ipairs(p.deps or {}) do M.on(dep) end  -- the parent entry registers the base symbol
  local a = derefAddress(p.base)
  if not plausible(a) then notReady("address " .. p.base .. " is not available") end
  for _, off in ipairs(p.offsets) do
    local ptr = readPointer(a)
    if not plausible(ptr) then notReady("pointer " .. p.base .. " is not set") end
    a = ptr + off
  end
  return a
end

-- Memory calls return nil (read) or false (write) on failure, as in CE; for a value entry that means the
-- game object is not there yet.
local function readValue(p, a)
  local t = p.dataType
  if t == 1 then return readBytes(a, 1) end
  if t == 2 then return readSmallInteger(a, p.signed) end
  if t == 3 then return readInteger(a, p.signed) end
  if t == 4 then return readQword(a) end
  if t == 5 then return readFloat(a) end
  if t == 6 then return readDouble(a) end
  if t == 8 then return readInteger(a) end
  error("unsupported value type " .. tostring(t), 0)
end

local function read(p, a)
  local v = readValue(p, a)
  if v == nil then notReady(string.format("address %X is not readable", a)) end
  return v
end

local function writeValue(p, a, v)
  local t = p.dataType
  if t == 1 then return writeBytes(a, v) > 0 end
  if t == 2 then return writeSmallInteger(a, v) end
  if t == 3 then return writeInteger(a, v) end
  if t == 4 then return writeQword(a, v) end
  if t == 5 then return writeFloat(a, v) end
  if t == 6 then return writeDouble(a, v) end
  if t == 7 then return writeBytes(a, v) > 0 end
  if t == 8 then  -- bit field inside a dword
    local mask = ((1 << p.bitLength) - 1) << p.bitStart
    local cur = read(p, a)
    return writeInteger(a, (cur & ~mask) | ((math.floor(v) << p.bitStart) & mask))
  end
  error("unsupported value type " .. tostring(t), 0)
end

local function write(p, a, v)
  if not writeValue(p, a, v) then notReady(string.format("address %X is not writable", a)) end
end

local function apply(p, value)
  local a = address(p)
  local v = value
  if p.op == "add" then v = read(p, a) + value elseif p.op == "subtract" then v = read(p, a) - value end
  if p.min and v < p.min then v = p.min end
  if p.max and v > p.max then v = p.max end
  write(p, a, v)
end

-- Pointer scripts: the entry's pointer is resolved first (`_data.address`, and `_data.copyAddress` for the
-- entry it copies from), then its CE Lua runs once in the package environment with `_data.customValue` = the
-- chosen value (or the entry's fixed value). The script does the write itself.
local function pointerScript(p, value)
  local data = { address = address(p), customValue = value }
  if p.copyFrom then data.copyAddress = address(defs.pointers[p.copyFrom]) end
  if p.dataType ~= 5 and p.dataType ~= 6 and math.type(value) == "float" and value == math.floor(value) then
    data.customValue = math.tointeger(value)
  end
  local chunk, err = load(p.script, "=" .. p.name, "t", CE_ENV)
  if not chunk then error(p.name .. ": " .. tostring(err), 0) end
  local before = CE_ENV._data
  CE_ENV._data = data
  local ok, e = pcall(chunk)
  CE_ENV._data = before
  if not ok then notReady(e) end
end

function M.pointer(id, value)
  local p = defs.pointers[id]
  needSpeed(p)
  if p.script then return pointerScript(p, value == nil and p.value or value) end
  if p.copyFrom then  -- e.g. Refill Health = current Max Health
    local src = defs.pointers[p.copyFrom]
    value = read(src, address(src))
  end
  apply(p, value == nil and p.value or value)
end

-- `value` is the player's held value of a toggle with a value (nil from apps without that control, or for
-- entries without a range: the entry's own value). Turning on again while on re-applies a new value and
-- keeps the original that was saved by the first turn-on.
function M.stateful(id, on, value)
  local p = defs.pointers[id]
  if on then
    needSpeed(p)
    local a = address(p)
    if saved[id] == nil then saved[id] = read(p, a) end
    write(p, a, value == nil and p.value or value)
  else
    if saved[id] == nil then return end
    local restore = p.default ~= nil and p.default or saved[id]
    local ok = pcall(function() write(p, address(p), restore) end)
    saved[id] = nil
    if not ok then return end
  end
end

function M.freeze(id, on, value)
  local p = defs.pointers[id]
  if freezes[id] then freezes[id]:destroy(); freezes[id] = nil end
  if not on then return end
  needSpeed(p)
  apply(p, value == nil and p.value or value)  -- fails loudly when the address is not ready
  local t = createTimer(false)
  t.Interval = p.interval or 100
  t.OnTimer = function() pcall(apply, p, value == nil and p.value or value) end
  t.Enabled = true
  freezes[id] = t
end

function M.disable()
  for id, t in pairs(freezes) do pcall(t.destroy, t); freezes[id] = nil end
  for id in pairs(saved) do pcall(M.stateful, id, false) end
  for i = #order, 1, -1 do pcall(run, defs.scripts[order[i]], "disable") end
  active, order = {}, {}
  for i = #prepared, 1, -1 do pcall(run, defs.scripts[prepared[i]], "disable") end
  prepared = {}
  for _, s in ipairs(defs.managed or {}) do s.address = nil end  -- re-resolve after a game restart
end

return M
