-- Code-cave hooks with flag/data cells, byte patches and pattern search, for JIT-compiled
-- (Mono) methods and ordinary native code. Copy into a package as lua/hook.lua (plus
-- lua/x64len.lua when hooking non-Mono code without an explicit length) and list them in
-- runtime.files; then `local hook = require("hook")`.
--
-- A hook overwrites `length` bytes at `site` with `jmp cave` (+ nops). The cave runs the
-- feature's assembly, re-executes the displaced bytes and jumps back behind them. Feature
-- switches and values live in named 8-byte data cells in their own chunk at cave+0x800, so a
-- toggle flips a flag with a plain memory write and never touches game code again.
--
-- Safety rules this module enforces:
--   * displaced bytes must be position independent: a recognised Mono prologue, bytes the
--     caller asserts (spec.expect), or instructions x64len.lua decodes as non-relative;
--   * install refuses a site whose bytes differ from what it expects (already hooked, other
--     build) and removal restores only while our own jump is still present;
--   * removal restores the original bytes first, waits briefly so a thread already inside the
--     cave can leave, then frees the cave (spec.keepCave keeps it for the process lifetime).
-- Ownership: the package that installs a hook removes it from its feature "off" action and
-- from `disable` (hook.removeAll()).
local hook = {}

local CAVE_SIZE = 0x1000
hook.DATA_AT = 0x800
local CELL = 8
local installed = {}

local function fail(message) error(message, 0) end

local function assemble(text)
  local ok, message = autoAssemble(text)
  if not ok then fail("Assembly failed: " .. tostring(message)) end
end

local function sameBytes(address, expected)
  local actual = readBytes(address, #expected, true)
  for i, b in ipairs(expected) do
    if actual[i] ~= b then return false end
  end
  return true
end
hook.sameBytes = sameBytes

local function hexList(bytes)
  local parts = {}
  for i, b in ipairs(bytes) do parts[i] = string.format("0x%02X", b) end
  return table.concat(parts, ", ")
end

--- Parses "48 8B ?? 05" (or a byte table with false wildcards) into a byte table.
function hook.pattern(value)
  if type(value) == "table" then return value end
  local bytes = {}
  for token in value:gmatch("%S+") do
    if token == "??" or token == "?" then
      bytes[#bytes + 1] = false
    else
      bytes[#bytes + 1] = tonumber(token, 16) or fail("Bad pattern byte " .. token)
    end
  end
  return bytes
end

--- First match of `pattern` in [start, start+size) and the number of matches.
--- Bound `size` by a known region (e.g. mono.methodRegion): unreadable memory raises.
function hook.find(start, size, pattern)
  local want = hook.pattern(pattern)
  local data = readBytes(start, size, true)
  local first, count, n = nil, 0, #want
  for i = 1, #data - n + 1 do
    local hit = true
    for j = 1, n do
      local b = want[j]
      if b ~= false and data[i + j - 1] ~= b then hit = false; break end
    end
    if hit then
      count = count + 1
      first = first or (start + i - 1)
    end
  end
  return first, count
end

--- The match of `pattern` in a region, raising unless it occurs exactly once.
function hook.findUnique(start, size, pattern, label)
  local at, count = hook.find(start, size, pattern)
  if count ~= 1 then
    fail(string.format("%s: expected one code pattern match, found %d", label or "Hook site", count))
  end
  return at
end

function hook.le32(value)
  return { value & 0xFF, (value >> 8) & 0xFF, (value >> 16) & 0xFF, (value >> 24) & 0xFF }
end

function hook.floatBits(value)
  return (string.unpack("<I4", string.pack("<f", value)))
end

-- Mono JIT prologues whose bytes can be copied verbatim:
--   55 48 8B EC 48 83 EC xx            push rbp; mov rbp,rsp; sub rsp,imm8
--   55 48 8B EC 48 81 EC xx xx xx xx   push rbp; mov rbp,rsp; sub rsp,imm32
--   48 83 EC xx 48|4C 89 /r 24         sub rsp,imm8; mov [rsp],reg   (small frameless methods)
local SPILL_MODRM = { [0x04] = true, [0x0C] = true, [0x14] = true, [0x1C] = true, [0x2C] = true,
  [0x34] = true, [0x3C] = true }

--- Displaced bytes of a recognised Mono prologue at `site`, or nil plus the bytes found.
function hook.prologue(site)
  local b = readBytes(site, 11, true)
  if b[1] == 0x55 and b[2] == 0x48 and b[3] == 0x8B and b[4] == 0xEC and b[5] == 0x48 and b[7] == 0xEC then
    if b[6] == 0x83 then return { table.unpack(b, 1, 8) } end
    if b[6] == 0x81 then return { table.unpack(b, 1, 11) } end
  end
  if b[1] == 0x48 and b[2] == 0x83 and b[3] == 0xEC and (b[5] == 0x48 or b[5] == 0x4C) and b[6] == 0x89
      and SPILL_MODRM[b[7]] and b[8] == 0x24 then
    return { table.unpack(b, 1, 8) }
  end
  local shown = {}
  for i = 1, 11 do shown[i] = string.format("%02X", b[i]) end
  return nil, table.concat(shown, " ")
end

-- Displaced bytes for spec: explicit expectation, Mono prologue, or decoded instructions.
local function displacedFor(spec)
  if spec.expect then
    local bytes = hook.pattern(spec.expect)
    if not sameBytes(spec.site, bytes) then
      fail((spec.label or "Hook site") .. " does not contain the expected original bytes")
    end
    return bytes
  end
  if spec.prologue then
    local bytes, found = hook.prologue(spec.site)
    if not bytes then fail((spec.label or "The game method") .. " starts with unexpected code: " .. found) end
    return bytes
  end
  local ok, x64len = pcall(require, "x64len")
  if not ok then fail("Give the hook expect= bytes, prologue=true, or ship lua/x64len.lua") end
  local window = readBytes(spec.site, 32, true)
  local length = spec.length and spec.length or x64len.boundary(window, 5)
  local covered = 0
  while covered < length do
    local len, relative = x64len.decode(window, covered + 1)
    if relative then fail((spec.label or "Hook site") .. ": displaced code is position dependent") end
    covered = covered + len
  end
  if covered ~= length then fail((spec.label or "Hook site") .. ": length is not an instruction boundary") end
  return { table.unpack(window, 1, length) }
end

--- Installs a cave hook. spec:
---   id        unique label prefix (letters/digits/_; not all-hex), also the registry key
---   site      absolute address; label  human name for errors
---   expect | prologue=true | (x64len)  how the displaced bytes are proven copyable
---   body      assembly run before the displaced bytes; may use <id>_<cell> data labels and
---             jump to <id>_ret to skip the displaced bytes (for example to return early)
---   cells     list of data cell names (8 bytes each, zero-initialised) at cave+0x800
---             Jump targets local to body/after are NOT declared: the assembler resolves
---             undeclared labels inside their chunk, while a declared label that is used before
---             its binding in the same chunk fails with "script label is not bound".
---   after     optional assembly after the displaced bytes; skipOriginal  body replaces them
--- Returns a handle: address(name), setFlag/getFlag (dword), setFloat, setQword/getQword,
--- installed(), remove().
function hook.install(spec)
  if installed[spec.id] and installed[spec.id].cave then return installed[spec.id] end
  if not spec.id:match("^[%a_][%w_]*$") or spec.id:match("^%x+$") then fail("Invalid hook id " .. spec.id) end
  local displaced = displacedFor(spec)
  local length = #displaced
  if length < 5 then fail("A hook needs at least 5 displaced bytes") end
  local cave, message = allocateMemory(CAVE_SIZE, spec.site)
  if not cave then fail("Allocation for a hook cave failed: " .. tostring(message)) end
  local delta = cave - (spec.site + 5)
  if delta > 0x7FFFFFFF or delta < -0x80000000 then deAlloc(cave); fail("No memory near the hook site") end

  local id, lines = spec.id, {}
  local function add(text) lines[#lines + 1] = text end
  -- Declared labels (one name per label()) are the cross-chunk names: data cells, return point
  -- and cave. Each is bound by its own address header, emitted before the chunks that use it.
  add(string.format("label(%s_ret)", id))
  add(string.format("label(%s_cave)", id))
  local cells = spec.cells or {}
  for _, name in ipairs(cells) do add(string.format("label(%s_%s)", id, name)) end
  if #cells > 0 then
    add(string.format("0x%X:", cave + hook.DATA_AT))
    for _, name in ipairs(cells) do
      add(string.format("%s_%s:", id, name))
      add("  .dq 0")
    end
  end
  add(string.format("0x%X:", spec.site + length))
  add(id .. "_ret:")
  add(string.format("0x%X:", cave))
  add(id .. "_cave:")
  add(spec.body or "")
  if not spec.skipOriginal then add("  .db " .. hexList(displaced)) end
  add(spec.after or "")
  add(string.format("  jmp %s_ret", id))
  add(string.format("0x%X:", spec.site))
  add(string.format("  jmp %s_cave", id))
  if length > 5 then
    local pad = {}
    for i = 1, length - 5 do pad[i] = 0x90 end
    add("  .db " .. hexList(pad))
  end

  local ok, failure = pcall(assemble, table.concat(lines, "\n"))
  if not ok then
    if not sameBytes(spec.site, displaced) then writeBytes(spec.site, displaced) end
    deAlloc(cave)
    fail((spec.label or id) .. ": " .. failure)
  end

  local handle = { id = id, site = spec.site, cave = cave, original = displaced, keepCave = spec.keepCave }
  local jump = readBytes(spec.site, length, true)
  local index = {}
  for i, name in ipairs(cells) do index[name] = cave + hook.DATA_AT + CELL * (i - 1) end
  function handle.address(name) return index[name] or fail("Unknown hook cell " .. tostring(name)) end
  function handle.setFlag(name, value)
    if type(value) == "boolean" then value = value and 1 or 0 end
    writeInteger(handle.address(name), value or 0)
  end
  function handle.getFlag(name) return readInteger(handle.address(name)) end
  function handle.setFloat(name, value) writeFloat(handle.address(name), value) end
  function handle.setQword(name, value) writeQword(handle.address(name), value) end
  function handle.getQword(name) return readQword(handle.address(name)) end
  function handle.installed() return handle.cave ~= nil and sameBytes(handle.site, jump) end
  function handle.remove()
    if not handle.cave then return end
    if sameBytes(handle.site, jump) then writeBytes(handle.site, handle.original) end
    if not handle.keepCave then
      pcall(sleep, 50) -- let a game thread that is already inside the cave finish
      deAlloc(handle.cave)
    end
    handle.cave = nil
    installed[handle.id] = nil
  end
  installed[id] = handle
  return handle
end

--- Hook at the start of a JIT-compiled Mono method (displaces its recognised prologue).
function hook.atPrologue(spec)
  local copy = {}
  for k, v in pairs(spec) do copy[k] = v end
  copy.prologue = true
  return hook.install(copy)
end

--- In-place byte patch. `original` is verified before writing and restored on removal.
function hook.patch(id, site, original, replacement)
  if installed[id] then return installed[id] end
  original, replacement = hook.pattern(original), hook.pattern(replacement)
  if not sameBytes(site, original) then fail(string.format("Unexpected code at 0x%X: refusing to patch", site)) end
  writeBytes(site, replacement)
  local handle = { id = id, site = site }
  function handle.installed() return sameBytes(site, replacement) end
  function handle.remove()
    if sameBytes(site, replacement) then writeBytes(site, original) end
    installed[id] = nil
  end
  installed[id] = handle
  return handle
end

--- Makes a Mono method return true (`xor eax,eax; mov al,1; ret`) without running it.
function hook.returnTrue(id, site)
  local displaced = hook.prologue(site) or fail(string.format("Unexpected method start at 0x%X", site))
  return hook.patch(id, site, { table.unpack(displaced, 1, 5) }, { 0x33, 0xC0, 0xB0, 0x01, 0xC3 })
end

--- Byte patch at `at` bytes into the unique match of `pattern` within [site, site+scanLength).
function hook.patchInMethod(id, site, scanLength, pattern, at, replacement)
  local match = hook.findUnique(site, scanLength, pattern, id)
  local target = match + at
  replacement = hook.pattern(replacement)
  return hook.patch(id, target, readBytes(target, #replacement, true), replacement)
end

--- Cave address of an installed `jmp rel32` at `site` (tests: their Lua state cannot see the
--- package's handles, so they recover the cave and its cells from the game code).
function hook.caveOf(site)
  if readBytes(site, 1, true)[1] ~= 0xE9 then return nil end
  return site + 5 + readInteger(site + 1, true)
end

function hook.get(id) return installed[id] end

function hook.removeAll()
  local ids = {}
  for id in pairs(installed) do ids[#ids + 1] = id end
  for _, id in ipairs(ids) do installed[id].remove() end
end

return hook
