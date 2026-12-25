-- Shared AOB scanner, code-cave hook, and byte-patch helper for SkyrimSE.exe.
local M = {}

local MODULES = { "SkyrimSE.exe" }

local function moduleNames()
  local list, seen = {}, {}
  local candidates = { process, MODULES[1] }
  for _, name in ipairs(candidates) do
    if type(name) == "string" and not seen[name:lower()] and getAddressSafe(name) then
      seen[name:lower()] = true
      list[#list + 1] = name
    end
  end
  return list
end

function M.scanAll(pattern)
  local found = {}
  for _, name in ipairs(moduleNames()) do
    local ok, hits = pcall(AOBScanModule, name, pattern)
    if ok and hits then
      for i = 0, #hits - 1 do
        found[#found + 1] = tonumber(hits[i], 16)
      end
      hits:destroy()
      if #found > 0 then break end
    end
  end
  return found
end

function M.scanUnique(pattern, label)
  local hits = M.scanAll(pattern)
  if #hits == 0 then
    error((label or "AOB") .. ": pattern not found in SkyrimSE.exe", 0)
  end
  return hits[1]
end

function M.hexBytes(bytes)
  local parts = {}
  for i = 1, #bytes do
    parts[i] = string.format("0x%02X", bytes[i] & 0xFF)
  end
  return table.concat(parts, ", ")
end

function M.assemble(text, what)
  local ok, message = autoAssemble(text)
  if not ok then
    error((what or "assembly") .. " failed: " .. tostring(message), 0)
  end
end

function M.floatBits(value)
  return (string.unpack("<I4", string.pack("<f", tonumber(value) or 0.0)))
end

function M.setFloat(symbol, value)
  local addr = getAddressSafe(symbol)
  if not addr or addr == 0 then error("Symbol not ready: " .. tostring(symbol), 0) end
  writeFloat(addr, tonumber(value) or 0.0)
end

-- Byte patches at pattern-relative sites. Verifies original bytes before patching.
function M.patches(sites, tag)
  local applied = {}
  local function writeAt(address, bytes)
    M.assemble(string.format("0x%X:\n  .db %s\n", address, M.hexBytes(bytes)), tag)
  end
  local function undo()
    for i = #applied, 1, -1 do
      pcall(writeAt, applied[i].address, applied[i].original)
    end
    applied = {}
  end
  for _, site in ipairs(sites) do
    local found = nil
    for _, address in ipairs(M.scanAll(site.pattern)) do
      local actual = readBytes(address + site.offset, #site.original, true)
      local same = actual ~= nil
      if same then
        for i, b in ipairs(site.original) do
          if actual[i] ~= b then same = false; break end
        end
      end
      if same then found = address + site.offset; break end
    end
    if not found then
      undo()
      error(tag .. ": expected bytes not found", 0)
    end
    local ok, err = pcall(writeAt, found, site.patch)
    if not ok then
      undo()
      error(err, 0)
    end
    applied[#applied + 1] = { address = found, original = site.original }
  end
  return { undo = undo }
end

return M
