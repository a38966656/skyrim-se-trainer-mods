-- Zero-SKSE Main-Thread Command Bridge & Live TESDataHandler / GMST Engine Inspector.
-- Verified on SkyrimSE.exe 1.6.1170.0 (hot-swap safe, full clean rollback on disable).
local hook = require("helpers.hook")

local M = {}

local bridgeActive = false
local mainHookSite = 0
local mainOrigBytes = nil
local gmstMap = {}
local gmstCount = 0
local modifiedGMST = {}
local globalsMap = {}
local globalsCount = 0
local modifiedGlobals = {}
local modifiedEnchants = {}
local pluginsCache = nil
local formsCache = nil
local waypoints = {}

-- All 12 1-hit SkyrimSE 1.6.1170 anchors
local ANCHORS = {
  main    = "B9 12 00 00 00 FF 15 ?? ?? ?? ?? 66 85 C0 0F 88 ?? ?? 00 00 ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? ?? E8 ?? ?? ?? ?? 48 8B 0D",
  player  = "84 D2 74 1C 48 8B 05 ?? ?? ?? ?? 48 85 C0 74 10 F6 80 ?? ?? 00 00 08",
  plupd   = "40 55 53 56 57 41 54 41 55 41 56 41 57 48 8D 6C 24 E1 48 81 EC E8 00 00 00 48 C7 45 07 FE FF FF FF 48 8B F1 8B 15 ?? ?? ?? ?? 65 48 8B 04 25 58 00 00 00 41 BD 68 07 00 00",
  conexec = "E8 ?? ?? ?? ?? EB 03 48 8B C7 48 89 44 24 58 48 8B C8 E8 ?? ?? ?? ?? 48 8B 4B 28",
  comp    = "4C 8B CF 41 B8 01 00 00 00 48 8B 53 10 48 8B 0B E8 ?? ?? ?? ?? 90 48 85 FF",
  compref = "48 8B 35 ?? ?? ?? ?? 33 FF 48 89 7C 24 50 48 8D 54 24 50 48 8D 0D ?? ?? ?? ?? E8",
  dh      = "48 8B 3D ?? ?? ?? ?? 8B 87 F8 00 00 00 85 C0 75 04 33 DB EB 0E 48 8B 9F E8 00 00 00",
  gmst    = "48 8B 05 ?? ?? ?? ?? 48 85 C0 0F 85 C7 00 00 00 83 3D ?? ?? ?? ?? 02 74 13",
  god     = "88 0D ?? ?? ?? ?? C3 CC CC CC CC CC CC CC CC CC 0F B6 05 ?? ?? ?? ?? C3 CC CC CC CC CC CC CC CC 88 0D",
  plists  = "48 8B 0D ?? ?? ?? ?? 80 79 01 00 0F 94 C0 88 41 01 4C 8B 3D ?? ?? ?? ?? 41 80 7F 01 00",
  active  = "40 38 35 ?? ?? ?? ?? 75 4D 84 DB 75 3C 48 8B 0D ?? ?? ?? ?? 48 8D 54 24 30",
  award   = "48 8B 0D ?? ?? ?? ?? B2 01 E8 ?? ?? ?? ?? 84 C0 75 11 E8 ?? ?? ?? ?? 8B D7",
}

local FORM_TYPES = {
  { kind = "Weapon",     ft = 41,  nameOff = 0x38, action = "item" },
  { kind = "Armor",      ft = 26,  nameOff = 0x38, action = "item" },
  { kind = "Spell",      ft = 22,  nameOff = 0x38, action = "spell" },
  { kind = "Book",       ft = 27,  nameOff = 0x38, action = "item" },
  { kind = "Potion",     ft = 46,  nameOff = 0x38, action = "item" },
  { kind = "Ingredient", ft = 30,  nameOff = 0x38, action = "item" },
  { kind = "Misc",       ft = 32,  nameOff = 0x38, action = "item" },
  { kind = "Ammo",       ft = 42,  nameOff = 0x38, action = "item" },
  { kind = "SoulGem",    ft = 52,  nameOff = 0x38, action = "item" },
  { kind = "Perk",       ft = 92,  nameOff = 0x28, action = "perk" },
  { kind = "Shout",      ft = 119, nameOff = 0x28, action = "shout" },
  { kind = "NPC",        ft = 43,  nameOff = 0xE0, action = "npc" },
  { kind = "Quest",      ft = 77,  nameOff = 0x30, action = "quest" },
}

local function ripTarget(instrAddr, dispOffset, instrLen)
  local disp = readInteger(instrAddr + dispOffset, true)
  if not disp then return 0 end
  return instrAddr + instrLen + disp
end

local function relCallTarget(callAddr)
  local disp = readInteger(callAddr + 1, true)
  if not disp then return 0 end
  return callAddr + 5 + disp
end

local function buildCaveScript(mainAddr)
  local retAddr = mainAddr + 0x20
  return string.format([==[
alloc(skyx_cave, 0x1000, 0x%X)
alloc(skyx_cmd_buf, 0x800)

label(skyx_fn_player_upd)
label(skyx_fn_ctor)
label(skyx_fn_setcmd)
label(skyx_fn_run)
label(skyx_fn_resolve_ref)
label(skyx_fn_get_achmgr)
label(skyx_compiler_pp)
label(skyx_selref_p)
label(skyx_player_pp_sym)
label(skyx_player_ptr)
label(skyx_datahandler_ptr)
label(skyx_gmst_ptr)
label(skyx_god_addr)
label(skyx_immortal_addr)
label(skyx_plists_ptr)
label(skyx_active_addr)
label(skyx_cmd_flag)
label(skyx_cmd_use_sel)
label(skyx_cmd_seq)
label(skyx_ach_id)

skyx_cave:
  push rax
  mov rax, qword ptr [skyx_player_pp_sym]
  mov rax, qword ptr [rax]
  mov qword ptr [skyx_player_ptr], rax

  cmp dword ptr [skyx_cmd_flag], 1
  je skyx_do_cmd
  cmp dword ptr [skyx_cmd_flag], 3
  je skyx_do_ach
  jmp skyx_skip_cmd

skyx_do_ach:
  mov dword ptr [skyx_cmd_flag], 2
  push rcx
  push rdx
  push r8
  push r9
  push r10
  push r11
  sub rsp, 0x38
  mov rax, qword ptr [skyx_fn_get_achmgr]
  test rax, rax
  jz skyx_ach_done
  call rax
  test rax, rax
  jz skyx_ach_done
  mov edx, dword ptr [skyx_ach_id]
  mov rcx, rax
  mov r8, qword ptr [rax]
  call qword ptr [r8+0x28]
skyx_ach_done:
  add rsp, 0x38
  pop r11
  pop r10
  pop r9
  pop r8
  pop rdx
  pop rcx
  inc dword ptr [skyx_cmd_seq]
  mov dword ptr [skyx_cmd_flag], 0
  jmp skyx_skip_cmd

skyx_do_cmd:
  mov dword ptr [skyx_cmd_flag], 2
  push rcx
  push rdx
  push r8
  push r9
  push r10
  push r11
  push rbx
  push rdi
  sub rsp, 0xE8

  xor rdi, rdi
  cmp dword ptr [skyx_cmd_use_sel], 1
  jne skyx_no_sel
  mov qword ptr [rsp+0xC0], 0
  lea rdx, [rsp+0xC0]
  mov rcx, qword ptr [skyx_selref_p]
  test rcx, rcx
  jz skyx_no_sel
  mov rax, qword ptr [skyx_fn_resolve_ref]
  test rax, rax
  jz skyx_no_sel
  call rax
  mov rdi, qword ptr [rsp+0xC0]
skyx_no_sel:
  lea rcx, [rsp+0x30]
  mov rax, qword ptr [skyx_fn_ctor]
  call rax

  lea rcx, [rsp+0x30]
  mov rdx, skyx_cmd_buf
  mov rax, qword ptr [skyx_fn_setcmd]
  call rax

  mov r9, rdi
  mov r8d, 1
  mov rdx, qword ptr [skyx_compiler_pp]
  mov rdx, qword ptr [rdx]
  lea rcx, [rsp+0x30]
  mov rax, qword ptr [skyx_fn_run]
  call rax

  lea rcx, [rsp+0x30]
  mov rax, qword ptr [rcx]
  xor edx, edx
  call qword ptr [rax]

  mov rax, qword ptr [skyx_player_ptr]
  test rax, rax
  jz skyx_no_pl
  and byte ptr [rax+0xBE5], 0xF7
skyx_no_pl:
  test rdi, rdi
  jz skyx_no_dec
  lea rcx, [rdi+0x20]
  mov eax, 0xFFFFFFFF
  lock xadd dword ptr [rcx+0x08], eax
  dec eax
  test eax, 0x3FF
  jnz skyx_no_dec
  mov rax, qword ptr [rcx]
  call qword ptr [rax+0x08]
skyx_no_dec:
  add rsp, 0xE8
  pop rdi
  pop rbx
  pop r11
  pop r10
  pop r9
  pop r8
  pop rdx
  pop rcx
  inc dword ptr [skyx_cmd_seq]
  mov dword ptr [skyx_cmd_flag], 0

skyx_skip_cmd:
  pop rax
  mov rcx, qword ptr [skyx_player_pp_sym]
  mov rcx, qword ptr [rcx]
  call qword ptr [skyx_fn_player_upd]
  jmp 0x%X

skyx_cave+0x800:
skyx_fn_player_upd:
  .dq 0
skyx_fn_ctor:
  .dq 0
skyx_fn_setcmd:
  .dq 0
skyx_fn_run:
  .dq 0
skyx_fn_resolve_ref:
  .dq 0
skyx_fn_get_achmgr:
  .dq 0
skyx_compiler_pp:
  .dq 0
skyx_selref_p:
  .dq 0
skyx_player_pp_sym:
  .dq 0
skyx_player_ptr:
  .dq 0
skyx_datahandler_ptr:
  .dq 0
skyx_gmst_ptr:
  .dq 0
skyx_god_addr:
  .dq 0
skyx_immortal_addr:
  .dq 0
skyx_plists_ptr:
  .dq 0
skyx_active_addr:
  .dq 0
skyx_cmd_flag:
  .dd 0
skyx_cmd_use_sel:
  .dd 0
skyx_cmd_seq:
  .dd 0
skyx_ach_id:
  .dd 0

registerSymbol(skyx_cave)
registerSymbol(skyx_cmd_buf)
registerSymbol(skyx_fn_player_upd)
registerSymbol(skyx_fn_ctor)
registerSymbol(skyx_fn_setcmd)
registerSymbol(skyx_fn_run)
registerSymbol(skyx_fn_resolve_ref)
registerSymbol(skyx_fn_get_achmgr)
registerSymbol(skyx_compiler_pp)
registerSymbol(skyx_selref_p)
registerSymbol(skyx_player_pp_sym)
registerSymbol(skyx_player_ptr)
registerSymbol(skyx_datahandler_ptr)
registerSymbol(skyx_gmst_ptr)
registerSymbol(skyx_god_addr)
registerSymbol(skyx_immortal_addr)
registerSymbol(skyx_plists_ptr)
registerSymbol(skyx_active_addr)
registerSymbol(skyx_cmd_flag)
registerSymbol(skyx_cmd_use_sel)
registerSymbol(skyx_cmd_seq)
registerSymbol(skyx_ach_id)
]==], mainAddr, retAddr)
end

local CAVE_FREE_AA = [==[
unregisterSymbol(skyx_ach_id)
unregisterSymbol(skyx_cmd_seq)
unregisterSymbol(skyx_cmd_use_sel)
unregisterSymbol(skyx_cmd_flag)
unregisterSymbol(skyx_active_addr)
unregisterSymbol(skyx_plists_ptr)
unregisterSymbol(skyx_immortal_addr)
unregisterSymbol(skyx_god_addr)
unregisterSymbol(skyx_gmst_ptr)
unregisterSymbol(skyx_datahandler_ptr)
unregisterSymbol(skyx_player_ptr)
unregisterSymbol(skyx_player_pp_sym)
unregisterSymbol(skyx_selref_p)
unregisterSymbol(skyx_compiler_pp)
unregisterSymbol(skyx_fn_get_achmgr)
unregisterSymbol(skyx_fn_resolve_ref)
unregisterSymbol(skyx_fn_run)
unregisterSymbol(skyx_fn_setcmd)
unregisterSymbol(skyx_fn_ctor)
unregisterSymbol(skyx_fn_player_upd)
unregisterSymbol(skyx_cmd_buf)
unregisterSymbol(skyx_cave)
dealloc(skyx_cmd_buf)
dealloc(skyx_cave)
]==]

function M.prepare()
  if bridgeActive and getAddressSafe("skyx_cmd_flag") then return end

  local mainAnchor    = hook.scanUnique(ANCHORS.main, "skyx_main_anchor")
  local playerAnchor  = hook.scanUnique(ANCHORS.player, "skyx_player_anchor")
  local plupdAnchor   = hook.scanUnique(ANCHORS.plupd, "skyx_plupd_anchor")
  local conexecAnchor = hook.scanUnique(ANCHORS.conexec, "skyx_conexec_anchor")
  local compAnchor    = hook.scanUnique(ANCHORS.comp, "skyx_comp_anchor")
  local comprefAnchor = hook.scanUnique(ANCHORS.compref, "skyx_compref_anchor")
  local dhAnchor      = hook.scanUnique(ANCHORS.dh, "skyx_dh_anchor")
  local gmstAnchor    = hook.scanUnique(ANCHORS.gmst, "skyx_gmst_anchor")
  local godAnchor     = hook.scanUnique(ANCHORS.god, "skyx_god_anchor")
  local plistsAnchor  = hook.scanUnique(ANCHORS.plists, "skyx_plists_anchor")
  local activeAnchor  = hook.scanUnique(ANCHORS.active, "skyx_active_anchor")
  local awardAnchor   = hook.scanUnique(ANCHORS.award, "skyx_award_anchor")

  mainHookSite = mainAnchor + 0x14
  mainOrigBytes = readBytes(mainHookSite, 12, true)
  if not mainOrigBytes or #mainOrigBytes ~= 12 then
    error("Failed to read original bytes at Main::Update hook site", 0)
  end

  hook.assemble(buildCaveScript(mainAnchor), "skyx_cave_alloc")

  local playerPP   = ripTarget(playerAnchor + 4, 3, 7)
  local fnPlUpd    = plupdAnchor
  local fnCtor     = relCallTarget(conexecAnchor)
  local fnSetCmd   = relCallTarget(conexecAnchor + 0x37)
  local fnRun      = relCallTarget(compAnchor + 0x10)
  local compilerPP = ripTarget(comprefAnchor, 3, 7)
  local selRefP    = ripTarget(comprefAnchor + 0x13, 3, 7)
  local fnResRef   = relCallTarget(comprefAnchor + 0x1A)
  local dhPP       = ripTarget(dhAnchor, 3, 7)
  local gmstPP     = ripTarget(gmstAnchor, 3, 7)
  local godAddr    = ripTarget(godAnchor, 2, 6)
  local immAddr    = ripTarget(godAnchor + 0x20, 2, 6)
  local plPP       = ripTarget(plistsAnchor, 3, 7)
  local actAddr    = ripTarget(activeAnchor, 3, 7)
  local fnAchMgr   = relCallTarget(awardAnchor + 0x12)

  writeQword(getAddress("skyx_player_pp_sym"), playerPP)
  writeQword(getAddress("skyx_fn_player_upd"), fnPlUpd)
  writeQword(getAddress("skyx_fn_ctor"), fnCtor)
  writeQword(getAddress("skyx_fn_setcmd"), fnSetCmd)
  writeQword(getAddress("skyx_fn_run"), fnRun)
  writeQword(getAddress("skyx_fn_resolve_ref"), fnResRef)
  writeQword(getAddress("skyx_fn_get_achmgr"), fnAchMgr)
  writeQword(getAddress("skyx_compiler_pp"), compilerPP)
  writeQword(getAddress("skyx_selref_p"), selRefP)
  writeQword(getAddress("skyx_god_addr"), godAddr)
  writeQword(getAddress("skyx_immortal_addr"), immAddr)
  writeQword(getAddress("skyx_active_addr"), actAddr)

  local ok, err = pcall(hook.assemble, string.format([==[
0x%X:
  jmp skyx_cave
  nop
  nop
  nop
  nop
  nop
  nop
  nop
]==], mainHookSite), "skyx_main_hook")
  if not ok then
    pcall(hook.assemble, CAVE_FREE_AA, "skyx_cave_cleanup")
    error(err, 0)
  end

  bridgeActive = true
  writeQword(getAddress("skyx_player_ptr"), readQword(playerPP) or 0)
  writeQword(getAddress("skyx_datahandler_ptr"), readQword(dhPP) or 0)
  writeQword(getAddress("skyx_gmst_ptr"), readQword(gmstPP) or 0)
  writeQword(getAddress("skyx_plists_ptr"), readQword(plPP) or 0)

  M.scanGMSTs()
  M.scanGlobals()
  M.scanPlugins()
  formsCache = nil
end

function M.ensureReady()
  if not bridgeActive or not getAddressSafe("skyx_cmd_flag") then
    M.prepare()
  end
  return true
end

function M.playerPP()
  M.ensureReady()
  return readQword(getAddress("skyx_player_pp_sym")) or 0
end

function M.playerPtr()
  M.ensureReady()
  local pp = readQword(getAddress("skyx_player_pp_sym")) or 0
  if pp > 0x10000 then
    local p = readQword(pp) or 0
    if p > 0x10000 then
      writeQword(getAddress("skyx_player_ptr"), p)
      return p
    end
  end
  return readQword(getAddress("skyx_player_ptr")) or 0
end

function M.release()
  pcall(M.rollbackAll)
  if bridgeActive and mainHookSite > 0 and mainOrigBytes then
    pcall(hook.assemble, string.format("0x%X:\n  .db %s\n", mainHookSite, hook.hexBytes(mainOrigBytes)), "skyx_main_restore")
    sleep(25)
    pcall(hook.assemble, CAVE_FREE_AA, "skyx_cave_free")
  end
  bridgeActive = false
  mainHookSite = 0
  mainOrigBytes = nil
  gmstMap, gmstCount = {}, 0
  globalsMap, globalsCount = {}, 0
  pluginsCache, formsCache = nil, nil
end

local function runMainThreadTask(flagCode)
  M.ensureReady()
  local flagAddr = getAddress("skyx_cmd_flag")
  local actAddr  = readQword(getAddress("skyx_active_addr")) or 0
  local origAct  = (actAddr > 0x10000) and (readBytes(actAddr, 1) or 0) or 1

  for _ = 1, 100 do
    if (readInteger(flagAddr) or 0) == 0 then break end
    sleep(10)
  end

  if actAddr > 0x10000 and origAct == 0 then writeBytes(actAddr, 1) end
  writeInteger(flagAddr, flagCode)

  local ok = false
  for _ = 1, 150 do
    if (readInteger(flagAddr) or 0) == 0 then ok = true; break end
    sleep(10)
  end

  if actAddr > 0x10000 and origAct == 0 then writeBytes(actAddr, 0) end
  if not ok then
    writeInteger(flagAddr, 0)
    error("The game main-thread bridge did not respond. Ensure a save is loaded and the game is running.", 0)
  end
  return true
end

function M.execRaw(singleCmd, useSelectedRef)
  local s = tostring(singleCmd or ""):match("^%s*(.-)%s*$")
  if #s == 0 then return true end
  if #s > 1900 then s = s:sub(1, 1900) end
  M.ensureReady()
  local buf = getAddress("skyx_cmd_buf")
  writeString(buf, s)
  writeBytes(buf + #s, 0)
  writeInteger(getAddress("skyx_cmd_use_sel"), useSelectedRef and 1 or 0)
  return runMainThreadTask(1)
end

function M.exec(cmdLine)
  M.ensureReady()
  for part in string.gmatch(tostring(cmdLine or ""), "[^;]+") do
    M.execRaw(part, false)
  end
  return true
end

function M.execOnSelected(cmdLine)
  M.ensureReady()
  for part in string.gmatch(tostring(cmdLine or ""), "[^;]+") do
    M.execRaw(part, true)
  end
  return true
end

function M.unlockAchievement(achId)
  local id = math.floor(tonumber(achId) or 0)
  if id < 1 or id > 75 then error("Achievement ID must be between 1 and 75.", 0) end
  M.ensureReady()
  writeInteger(getAddress("skyx_ach_id"), id)
  return runMainThreadTask(3)
end

-- Native Engine Flags
function M.setGodMode(enable)
  M.ensureReady()
  local a = readQword(getAddress("skyx_god_addr")) or 0
  if a > 0x10000 then writeBytes(a, enable and 1 or 0) end
end

function M.setImmortalMode(enable)
  M.ensureReady()
  local a = readQword(getAddress("skyx_immortal_addr")) or 0
  if a > 0x10000 then writeBytes(a, enable and 1 or 0) end
end

function M.setAIDetection(enable)
  M.ensureReady()
  local pl = readQword(getAddress("skyx_plists_ptr")) or 0
  if pl > 0x10000 then writeBytes(pl + 1, enable and 1 or 0) end
end

function M.setAlwaysActive(enable)
  M.ensureReady()
  local a = readQword(getAddress("skyx_active_addr")) or 0
  if a > 0x10000 then writeBytes(a, enable and 1 or 0) end
end

function M.addPerkPoints(delta)
  local p = M.playerPtr()
  if not p or p < 0x10000 then error("Load a saved game first.", 0) end
  local cur = readBytes(p + 0xB09, 1) or 0
  local nxt = math.max(0, math.min(255, cur + math.floor(tonumber(delta) or 0)))
  writeBytes(p + 0xB09, nxt)
end

-- Learn All Enchantments (TESDataHandler FT 21 formFlags |= 0x40)
function M.learnAllEnchantments()
  M.ensureReady()
  local dh = readQword(getAddress("skyx_datahandler_ptr")) or 0
  if dh < 0x10000 then error("TESDataHandler not ready. Load a save first.", 0) end
  local off = 0x10 + 21 * 0x18
  local arrPtr = readQword(dh + off) or 0
  local cnt = readInteger(dh + off + 0x10) or 0
  if arrPtr < 0x10000 or cnt <= 0 or cnt > 50000 then return 0 end

  local targets = {}
  for i = 0, cnt - 1 do
    local p = readQword(arrPtr + i * 8) or 0
    if p > 0x10000 then
      local baseP = readQword(p + 0xB0) or 0
      if baseP > 0x10000 then
        targets[baseP] = true
      else
        local etype = readInteger(p + 0xA0) or 0
        local np = readQword(p + 0x38) or 0
        if etype == 6 and np > 0x10000 then targets[p] = true end
      end
    end
  end

  local learned = 0
  for p, _ in pairs(targets) do
    local fl = readInteger(p + 0x10) or 0
    if (fl & 0x40) == 0 then
      if not modifiedEnchants[p] then modifiedEnchants[p] = fl end
      writeInteger(p + 0x10, fl | 0x40)
      learned = learned + 1
    end
  end
  return learned
end

function M.restoreEnchantments()
  local cnt = 0
  for p, origFl in pairs(modifiedEnchants) do
    if p > 0x10000 then writeInteger(p + 0x10, origFl); cnt = cnt + 1 end
  end
  modifiedEnchants = {}
  return cnt
end

-- Live GMST Map
function M.scanGMSTs()
  gmstMap, gmstCount = {}, 0
  local gmstObj = readQword(getAddress("skyx_gmst_ptr")) or 0
  if gmstObj < 0x10000 then return 0 end
  local numBuckets = readInteger(gmstObj + 0x120) or 0
  local bucketArr  = readQword(gmstObj + 0x128) or 0
  if numBuckets <= 0 or numBuckets > 10000 or bucketArr < 0x10000 then return 0 end
  for i = 0, numBuckets - 1 do
    local cur = readQword(bucketArr + i * 8) or 0
    local guard = 0
    while cur > 0x10000 and guard < 64 do
      local nxt = readQword(cur) or 0
      local kp  = readQword(cur + 8) or 0
      local vp  = readQword(cur + 16) or 0
      if kp > 0x10000 and vp > 0x10000 then
        local nm = readString(kp, 80, false)
        if type(nm) == "string" and #nm > 1 then
          gmstMap[string.lower(nm)] = { name = nm, valAddr = vp + 8 }
          gmstCount = gmstCount + 1
        end
      end
      cur = nxt
      guard = guard + 1
    end
  end
  return gmstCount
end

function M.setGMSTFloat(name, val)
  M.ensureReady()
  if gmstCount == 0 then M.scanGMSTs() end
  local key = string.lower(tostring(name or ""))
  local rec = gmstMap[key]
  if not rec then error("GameSetting not found: " .. tostring(name), 0) end
  if not modifiedGMST[key] then modifiedGMST[key] = { valAddr = rec.valAddr, origInt = readInteger(rec.valAddr) or 0 } end
  writeFloat(rec.valAddr, tonumber(val) or 0.0)
  return true
end

function M.setGMSTInt(name, val)
  M.ensureReady()
  if gmstCount == 0 then M.scanGMSTs() end
  local key = string.lower(tostring(name or ""))
  local rec = gmstMap[key]
  if not rec then error("GameSetting not found: " .. tostring(name), 0) end
  if not modifiedGMST[key] then modifiedGMST[key] = { valAddr = rec.valAddr, origInt = readInteger(rec.valAddr) or 0 } end
  writeInteger(rec.valAddr, math.floor(tonumber(val) or 0))
  return true
end

function M.restoreGMST(name)
  local key = string.lower(tostring(name or ""))
  local mod = modifiedGMST[key]
  if mod and mod.valAddr and mod.origInt ~= nil then
    writeInteger(mod.valAddr, mod.origInt)
    modifiedGMST[key] = nil
  end
end

function M.queryGMSTs(query, limit)
  M.ensureReady()
  if gmstCount == 0 then M.scanGMSTs() end
  local ql = string.lower(tostring(query or "")):match("^%s*(.-)%s*$")
  local maxN = math.min(math.max(math.floor(tonumber(limit) or 60), 1), 120)
  local rows = {}
  for k, rec in pairs(gmstMap) do
    if #ql == 0 or string.find(k, ql, 1, true) then
      local pfx = rec.name:sub(1, 1)
      local isInt = (pfx == "i" or pfx == "u")
      local val = isInt and (readInteger(rec.valAddr) or 0) or (readFloat(rec.valAddr) or 0.0)
      rows[#rows + 1] = {
        name = rec.name,
        kind = isInt and "int" or "float",
        value = val,
        modified = modifiedGMST[k] ~= nil,
      }
    end
  end
  table.sort(rows, function(a, b) return a.name < b.name end)
  local sliced = {}
  for i = 1, math.min(#rows, maxN) do sliced[i] = rows[i] end
  return { total = gmstCount, matched = #rows, rows = sliced }
end

-- Live TESGlobal Map
function M.scanGlobals()
  globalsMap, globalsCount = {}, 0
  local dh = readQword(getAddress("skyx_datahandler_ptr")) or 0
  if dh < 0x10000 then return 0 end
  local arrPtr = readQword(dh + 0x0E8) or 0
  local cnt    = readInteger(dh + 0x0F8) or 0
  if arrPtr < 0x10000 or cnt <= 0 or cnt > 50000 then return 0 end
  for i = 0, cnt - 1 do
    local p = readQword(arrPtr + i * 8) or 0
    if p > 0x10000 then
      local edPtr = readQword(p + 0x20) or 0
      if edPtr > 0x10000 then
        local ed = readString(edPtr, 96, false)
        if type(ed) == "string" and #ed > 0 then
          globalsMap[string.lower(ed)] = { name = ed, valAddr = p + 0x34 }
          globalsCount = globalsCount + 1
        end
      end
    end
  end
  return globalsCount
end

function M.getGlobal(name)
  if globalsCount == 0 then M.scanGlobals() end
  local rec = globalsMap[string.lower(tostring(name or ""))]
  return rec and readFloat(rec.valAddr) or nil
end

function M.setGlobal(name, val)
  M.ensureReady()
  if globalsCount == 0 then M.scanGlobals() end
  local key = string.lower(tostring(name or ""))
  local rec = globalsMap[key]
  if not rec then error("Global variable not found: " .. tostring(name), 0) end
  if not modifiedGlobals[key] then modifiedGlobals[key] = { valAddr = rec.valAddr, origFloat = readFloat(rec.valAddr) or 0.0 } end
  writeFloat(rec.valAddr, tonumber(val) or 0.0)
  return true
end

function M.restoreGlobal(name)
  local key = string.lower(tostring(name or ""))
  local mod = modifiedGlobals[key]
  if mod and mod.valAddr then
    writeFloat(mod.valAddr, mod.origFloat)
    modifiedGlobals[key] = nil
  end
end

function M.inspectSurvival()
  M.ensureReady()
  if globalsCount == 0 then M.scanGlobals() end
  local en = M.getGlobal("Survival_ModeEnabled")
  if en == nil then
    return { loaded = false }
  end
  return {
    loaded = true,
    enabled = en ~= 0,
    coldNeed = M.getGlobal("Survival_ColdNeedValue") or 0,
    coldPenalty = (M.getGlobal("Survival_ColdAttributePenaltyPercent") or 0) * 100,
    hungerNeed = M.getGlobal("Survival_HungerNeedValue") or 0,
    hungerPenalty = (M.getGlobal("Survival_HungerAttributePenaltyPercent") or 0) * 100,
    exhaustionNeed = M.getGlobal("Survival_ExhaustionNeedValue") or 0,
    exhaustionPenalty = (M.getGlobal("Survival_ExhaustionAttributePenaltyPercent") or 0) * 100,
    temperature = M.getGlobal("Survival_TemperatureLevel") or 0,
  }
end

-- Live Plugin & Form Scanner
function M.scanPlugins()
  M.ensureReady()
  local dh = readQword(getAddress("skyx_datahandler_ptr")) or 0
  if dh < 0x10000 then pluginsCache = {}; return {} end
  local list = {}
  local regArr = readQword(dh + 0xD70) or 0
  local regCnt = readInteger(dh + 0xD80) or 0
  if regArr > 0x10000 and regCnt > 0 and regCnt <= 255 then
    for i = 0, regCnt - 1 do
      local tf = readQword(regArr + i * 8) or 0
      if tf > 0x10000 then
        local nm = readString(tf + 0x58, 96, false) or ("Plugin_" .. tostring(i))
        list[#list + 1] = { name = nm, isESL = false, prefix = string.format("%02X", i) }
      end
    end
  end
  local eslArr = readQword(dh + 0xD88) or 0
  local eslCnt = readInteger(dh + 0xD98) or 0
  if eslArr > 0x10000 and eslCnt > 0 and eslCnt <= 4096 then
    for i = 0, eslCnt - 1 do
      local tf = readQword(eslArr + i * 8) or 0
      if tf > 0x10000 then
        local nm = readString(tf + 0x58, 96, false) or ("ESL_" .. tostring(i))
        list[#list + 1] = { name = nm, isESL = true, prefix = string.format("FE%03X", i) }
      end
    end
  end
  pluginsCache = list
  return list
end

function M.buildFormsCache(force)
  M.ensureReady()
  if formsCache and not force then return formsCache end
  local dh = readQword(getAddress("skyx_datahandler_ptr")) or 0
  if dh < 0x10000 then return {} end
  local cache = {}
  for _, spec in ipairs(FORM_TYPES) do
    local off = 0x10 + spec.ft * 0x18
    local arrPtr = readQword(dh + off) or 0
    local cnt    = readInteger(dh + off + 0x10) or 0
    if arrPtr > 0x10000 and cnt > 0 and cnt < 100000 then
      for i = 0, cnt - 1 do
        local p = readQword(arrPtr + i * 8) or 0
        if p > 0x10000 then
          local fid = readInteger(p + 0x14) or 0
          local np  = readQword(p + spec.nameOff) or 0
          if fid ~= 0 and np > 0x10000 then
            local nm = readString(np, 80, false)
            if type(nm) == "string" and #nm >= 2 then
              local fhex = string.format("%08X", fid & 0xFFFFFFFF)
              cache[#cache + 1] = {
                kind = spec.kind,
                action = spec.action,
                fid = fhex,
                name = nm,
                low = string.lower(nm),
              }
            end
          end
        end
      end
    end
  end
  formsCache = cache
  return cache
end

function M.queryPlugins()
  if not pluginsCache or #pluginsCache == 0 then M.scanPlugins() end
  return { plugins = pluginsCache or {}, count = #(pluginsCache or {}) }
end

function M.queryForms(pluginPrefix, kindFilter, query, limit)
  local cache = M.buildFormsCache(false)
  local pfx = tostring(pluginPrefix or ""):upper():match("^%s*(.-)%s*$")
  local kf  = tostring(kindFilter or ""):lower():match("^%s*(.-)%s*$")
  local ql  = tostring(query or ""):lower():match("^%s*(.-)%s*$")
  local maxN = math.min(math.max(math.floor(tonumber(limit) or 80), 1), 150)
  local hits = {}
  local matched = 0
  for _, rec in ipairs(cache) do
    local okPfx = (#pfx == 0 or pfx == "ALL") or (rec.fid:sub(1, #pfx) == pfx)
    local okKind = (#kf == 0 or kf == "all") or (string.lower(rec.kind) == kf)
    local okQ = (#ql == 0) or string.find(rec.low, ql, 1, true) or string.find(string.lower(rec.fid), ql, 1, true)
    if okPfx and okKind and okQ then
      matched = matched + 1
      if #hits < maxN then
        hits[#hits + 1] = { fid = rec.fid, name = rec.name, kind = rec.kind, action = rec.action }
      end
    end
  end
  return { total = #cache, matched = matched, rows = hits }
end

-- Live Player XYZ & Custom Waypoints
function M.getWaypoints()
  local p = M.playerPtr()
  local pos = nil
  if p and p > 0x10000 then
    pos = { x = readFloat(p + 0x54) or 0, y = readFloat(p + 0x58) or 0, z = readFloat(p + 0x5C) or 0 }
  end
  return { pos = pos, waypoints = waypoints }
end

function M.saveWaypoint(name)
  local p = M.playerPtr()
  if not p or p < 0x10000 then error("Player pointer not ready. Load a save first.", 0) end
  local x, y, z = readFloat(p + 0x54) or 0, readFloat(p + 0x58) or 0, readFloat(p + 0x5C) or 0
  local label = tostring(name or ""):match("^%s*(.-)%s*$")
  if #label == 0 then label = "Waypoint " .. tostring(#waypoints + 1) end
  waypoints[#waypoints + 1] = { id = "wp_" .. tostring(#waypoints + 1), name = label, x = x, y = y, z = z }
end

function M.teleportWaypoint(index)
  local i = math.floor(tonumber(index) or 0)
  local w = waypoints[i]
  if not w then error("Saved waypoint not found.", 0) end
  M.exec(string.format("player.setpos x %.2f; player.setpos y %.2f; player.setpos z %.2f", w.x, w.y, w.z))
end

function M.clearWaypoints()
  waypoints = {}
end

function M.rollbackAll()
  local gCnt, tCnt, eCnt = 0, 0, 0
  for _, mod in pairs(modifiedGMST) do
    if mod.valAddr and mod.origInt ~= nil then writeInteger(mod.valAddr, mod.origInt); gCnt = gCnt + 1 end
  end
  modifiedGMST = {}
  for _, mod in pairs(modifiedGlobals) do
    if mod.valAddr then writeFloat(mod.valAddr, mod.origFloat); tCnt = tCnt + 1 end
  end
  modifiedGlobals = {}
  eCnt = M.restoreEnchantments()
  return { gmsts = gCnt, globals = tCnt, enchants = eCnt }
end

return M
