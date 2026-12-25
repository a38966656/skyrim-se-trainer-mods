-- Native 1-Hit Verified Memory Patches & Code-Cave Hooks for SkyrimSE.exe 1.6.1170.0.
-- Zero CE-only directives; clean restore on toggle-off and package disable.
local hook = require("helpers.hook")
local bridge = require("bridge")

local M = {}

local achPatch = nil
local enchPatch = nil
local lockpickPatch = nil
local arrowsPatch = nil

local drainActive = false
local drainSite = 0
local drainOrig = nil

local dmgActive = false
local dmgSite = 0
local dmgOrig = nil
local dmgOutMult = 1.0
local dmgInMult = 1.0

local xpActive = false
local xpSite = 0
local xpOrig = nil

local function ripTarget(instrAddr, dispOffset, instrLen)
  local disp = readInteger(instrAddr + dispOffset, true)
  if not disp then return 0 end
  return instrAddr + instrLen + disp
end

-- 1. Achievement Enabler & No [M] Modded Save Flag
function M.setAchievementEnabler(on)
  if on then
    if achPatch then return end
    achPatch = hook.patches({
      {
        pattern = "48 83 EC 28 C6 44 24 38 00 84 D2 74 1C 48 8B 05 ?? ?? ?? ?? 48 85 C0 74 10 F6 80 ?? ?? 00 00 08",
        offset = 0,
        original = { 0x48, 0x83, 0xEC },
        patch = { 0x31, 0xC0, 0xC3 },
      },
    }, "skyx_ach")
  elseif achPatch then
    achPatch.undo()
    achPatch = nil
  end
end

-- 2. Unlimited Multi-Enchantments Per Item (Stack 3+ Effects)
function M.setUnlimitedEnchantments(on)
  if on then
    if enchPatch then return end
    enchPatch = hook.patches({
      {
        pattern = "8B 46 20 85 C0 74 43 3B 46 28 72 3E 49 8B 16 41 8D 40 FF 48 8B 04 C2 C6 40 10 00",
        offset = 0x0A,
        original = { 0x72 },
        patch = { 0xEB },
      },
    }, "skyx_ench")
  elseif enchPatch then
    enchPatch.undo()
    enchPatch = nil
  end
end

-- 3. Unbreakable Lockpicks
function M.setUnbreakableLockpicks(on)
  if on then
    if lockpickPatch then return end
    lockpickPatch = hook.patches({
      {
        pattern = "48 8B 15 ?? ?? ?? ?? B9 41 00 00 00 E8 ?? ?? ?? ?? F3 0F 10 45 67 0F 2E C6 75 37",
        offset = 0x19,
        original = { 0x75 },
        patch = { 0xEB },
      },
    }, "skyx_lockpick")
  elseif lockpickPatch then
    lockpickPatch.undo()
    lockpickPatch = nil
  end
end

-- 4. Infinite Arrows & Bolts (Player Only)
function M.setInfiniteArrows(on)
  if on then
    if arrowsPatch then return end
    arrowsPatch = hook.patches({
      {
        pattern = "E8 ?? ?? ?? ?? 84 C0 74 10 B8 64 00 00 00 48 8B 5C 24 30 48 83 C4 20 5F C3",
        offset = 0x07,
        original = { 0x74, 0x10 },
        patch = { 0x90, 0x90 },
      },
      {
        pattern = "E8 ?? ?? ?? ?? 84 C0 0F 85 BC 00 00 00 48 8B D6 48 8B CF E8 ?? ?? ?? ?? 83 F8 01",
        offset = 0x07,
        original = { 0x0F, 0x85, 0xBC, 0x00, 0x00, 0x00 },
        patch = { 0xE9, 0xBD, 0x00, 0x00, 0x00, 0x90 },
      },
      {
        pattern = "E8 ?? ?? ?? ?? 84 C0 0F 85 BC 00 00 00 49 8B D6 48 8B CB E8 ?? ?? ?? ?? 83 F8 01",
        offset = 0x07,
        original = { 0x0F, 0x85, 0xBC, 0x00, 0x00, 0x00 },
        patch = { 0xE9, 0xBD, 0x00, 0x00, 0x00, 0x90 },
      },
    }, "skyx_arrows")
  elseif arrowsPatch then
    arrowsPatch.undo()
    arrowsPatch = nil
  end
end

-- 5. Resource Drain Guard (Weapon Charge Left & Right Hand, bit 8)
local function installDrainGuard()
  if drainActive then return end
  drainSite = hook.scanUnique(
    "80 3D ?? ?? ?? ?? 00 74 1A 48 8B 05 ?? ?? ?? ?? 48 8B 4C D8 08 8B 41 60 C1 E8 14 A8 01 74 04 F3 0F 5F F7",
    "skyx_drain_hook"
  )
  drainOrig = readBytes(drainSite, 7, true)
  local godAddr = ripTarget(drainSite, 2, 7)

  hook.assemble(string.format([==[
alloc(skyx_drain_cave, 0x1000, 0x%X)
label(skyx_drain_god_ptr)
label(skyx_drain_flags)

skyx_drain_cave:
  push rax
  movzx eax, byte ptr [skyx_drain_flags]
  test eax, eax
  jz skyx_drain_pass
  cmp ebx, 0x18
  jne skyx_drain_chk_mp
  test al, 1
  jnz skyx_drain_clamp
  jmp skyx_drain_pass
skyx_drain_chk_mp:
  cmp ebx, 0x19
  jne skyx_drain_chk_sp
  test al, 2
  jnz skyx_drain_clamp
  jmp skyx_drain_pass
skyx_drain_chk_sp:
  cmp ebx, 0x1A
  jne skyx_drain_chk_chg
  test al, 4
  jnz skyx_drain_clamp
  jmp skyx_drain_pass
skyx_drain_chk_chg:
  cmp ebx, 0x40
  je skyx_drain_do_chg
  cmp ebx, 0x52
  jne skyx_drain_pass
skyx_drain_do_chg:
  test al, 8
  jnz skyx_drain_clamp
  jmp skyx_drain_pass
skyx_drain_clamp:
  pop rax
  maxss xmm6, xmm7
  jmp 0x%X
skyx_drain_pass:
  mov rax, qword ptr [skyx_drain_god_ptr]
  cmp byte ptr [rax], 0
  pop rax
  jmp 0x%X

skyx_drain_cave+0x800:
skyx_drain_god_ptr:
  .dq 0
skyx_drain_flags:
  .db 0

registerSymbol(skyx_drain_cave)
registerSymbol(skyx_drain_god_ptr)
registerSymbol(skyx_drain_flags)
]==], drainSite, drainSite + 0x23, drainSite + 7), "skyx_drain_alloc")

  writeQword(getAddress("skyx_drain_god_ptr"), godAddr)
  writeBytes(getAddress("skyx_drain_flags"), 0)

  hook.assemble(string.format([==[
0x%X:
  jmp skyx_drain_cave
  nop
  nop
]==], drainSite), "skyx_drain_patch")
  drainActive = true
end

local function uninstallDrainGuard()
  if not drainActive then return end
  pcall(hook.assemble, string.format("0x%X:\n  .db %s\n", drainSite, hook.hexBytes(drainOrig)), "skyx_drain_restore")
  sleep(20)
  pcall(hook.assemble, [==[
unregisterSymbol(skyx_drain_flags)
unregisterSymbol(skyx_drain_god_ptr)
unregisterSymbol(skyx_drain_cave)
dealloc(skyx_drain_cave)
]==], "skyx_drain_free")
  drainActive = false
  drainSite = 0
  drainOrig = nil
end

function M.setInfiniteWeaponCharge(on)
  if on then
    installDrainGuard()
    local a = getAddress("skyx_drain_flags")
    local cur = readBytes(a, 1) or 0
    writeBytes(a, (cur | 8) & 0xFF)
  elseif drainActive then
    local a = getAddress("skyx_drain_flags")
    local cur = (readBytes(a, 1) or 0) & (~8)
    writeBytes(a, cur & 0xFF)
    if (cur & 0xFF) == 0 then uninstallDrainGuard() end
  end
end

-- 6. Combat Damage Controller (Player Outgoing / Enemy Incoming Multipliers)
local function installDamageCtrl()
  if dmgActive then return end
  local playerPP = bridge.playerPP()
  dmgSite = hook.scanUnique(
    "48 89 5C 24 08 57 48 83 EC 60 0F 29 7C 24 40 48 8B F9 44 0F 29 44 24 30 0F 28 FA 44 0F 29 54 24 20",
    "skyx_dmg_hook"
  )
  dmgOrig = readBytes(dmgSite, 10, true)

  hook.assemble(string.format([==[
alloc(skyx_dmg_cave, 0x1000, 0x%X)
label(skyx_dmg_player_pp)
label(skyx_dmg_out_mult)
label(skyx_dmg_in_mult)

skyx_dmg_cave:
  cmp edx, 0x18
  jne skyx_dmg_done
  push rax
  movd eax, xmm2
  test eax, eax
  jns skyx_dmg_pop
  mov rax, qword ptr [skyx_dmg_player_pp]
  test rax, rax
  jz skyx_dmg_pop
  cmp rcx, qword ptr [rax]
  je skyx_dmg_is_player
  mulss xmm2, dword ptr [skyx_dmg_out_mult]
  jmp skyx_dmg_pop
skyx_dmg_is_player:
  mulss xmm2, dword ptr [skyx_dmg_in_mult]
skyx_dmg_pop:
  pop rax
skyx_dmg_done:
  mov qword ptr [rsp+8], rbx
  push rdi
  sub rsp, 0x60
  jmp 0x%X

skyx_dmg_cave+0x800:
skyx_dmg_player_pp:
  .dq 0
skyx_dmg_out_mult:
  .dd 0x3F800000
skyx_dmg_in_mult:
  .dd 0x3F800000

registerSymbol(skyx_dmg_cave)
registerSymbol(skyx_dmg_player_pp)
registerSymbol(skyx_dmg_out_mult)
registerSymbol(skyx_dmg_in_mult)
]==], dmgSite, dmgSite + 0x0A), "skyx_dmg_alloc")

  writeQword(getAddress("skyx_dmg_player_pp"), playerPP)
  writeFloat(getAddress("skyx_dmg_out_mult"), dmgOutMult)
  writeFloat(getAddress("skyx_dmg_in_mult"), dmgInMult)

  hook.assemble(string.format([==[
0x%X:
  jmp skyx_dmg_cave
  nop
  nop
  nop
  nop
  nop
]==], dmgSite), "skyx_dmg_patch")
  dmgActive = true
end

local function uninstallDamageCtrl()
  if not dmgActive then return end
  pcall(hook.assemble, string.format("0x%X:\n  .db %s\n", dmgSite, hook.hexBytes(dmgOrig)), "skyx_dmg_restore")
  sleep(20)
  pcall(hook.assemble, [==[
unregisterSymbol(skyx_dmg_in_mult)
unregisterSymbol(skyx_dmg_out_mult)
unregisterSymbol(skyx_dmg_player_pp)
unregisterSymbol(skyx_dmg_cave)
dealloc(skyx_dmg_cave)
]==], "skyx_dmg_free")
  dmgActive = false
  dmgSite = 0
  dmgOrig = nil
end

local function syncDamageCtrl()
  local need = (math.abs(dmgOutMult - 1.0) > 0.001) or (math.abs(dmgInMult - 1.0) > 0.001)
  if need then
    installDamageCtrl()
    writeFloat(getAddress("skyx_dmg_out_mult"), dmgOutMult)
    writeFloat(getAddress("skyx_dmg_in_mult"), dmgInMult)
  else
    uninstallDamageCtrl()
  end
end

function M.setPlayerDamageMult(mult)
  dmgOutMult = tonumber(mult) or 1.0
  syncDamageCtrl()
end

function M.setEnemyDamageMult(mult)
  dmgInMult = tonumber(mult) or 1.0
  syncDamageCtrl()
end

-- 7. Universal Skill XP Multiplier (All 18 Skills)
local function installXpHook()
  if xpActive then return end
  xpSite = hook.scanUnique(
    "48 83 EC 48 0F 57 C0 0F 2F D0 76 1E 8B 44 24 70 48 8B 89 B8 09 00 00 C6 44 24 30 00 C6 44 24 28 01",
    "skyx_xp_hook"
  )
  xpOrig = readBytes(xpSite, 10, true)

  hook.assemble(string.format([==[
alloc(skyx_xp_cave, 0x1000, 0x%X)
label(skyx_xp_mult)

skyx_xp_cave:
  sub rsp, 0x48
  xorps xmm0, xmm0
  mulss xmm2, dword ptr [skyx_xp_mult]
  comiss xmm2, xmm0
  jmp 0x%X

skyx_xp_cave+0x800:
skyx_xp_mult:
  .dd 0x3F800000

registerSymbol(skyx_xp_cave)
registerSymbol(skyx_xp_mult)
]==], xpSite, xpSite + 0x0A), "skyx_xp_alloc")

  hook.assemble(string.format([==[
0x%X:
  jmp skyx_xp_cave
  nop
  nop
  nop
  nop
  nop
]==], xpSite), "skyx_xp_patch")
  xpActive = true
end

local function uninstallXpHook()
  if not xpActive then return end
  pcall(hook.assemble, string.format("0x%X:\n  .db %s\n", xpSite, hook.hexBytes(xpOrig)), "skyx_xp_restore")
  sleep(20)
  pcall(hook.assemble, [==[
unregisterSymbol(skyx_xp_mult)
unregisterSymbol(skyx_xp_cave)
dealloc(skyx_xp_cave)
]==], "skyx_xp_free")
  xpActive = false
  xpSite = 0
  xpOrig = nil
end

function M.setSkillXpMult(mult)
  local v = tonumber(mult) or 1.0
  if math.abs(v - 1.0) <= 0.001 then
    uninstallXpHook()
  else
    installXpHook()
    writeFloat(getAddress("skyx_xp_mult"), v)
  end
end

function M.releaseAll()
  M.setAchievementEnabler(false)
  M.setUnlimitedEnchantments(false)
  M.setUnbreakableLockpicks(false)
  M.setInfiniteArrows(false)
  uninstallDrainGuard()
  dmgOutMult, dmgInMult = 1.0, 1.0
  uninstallDamageCtrl()
  uninstallXpHook()
end

return M
