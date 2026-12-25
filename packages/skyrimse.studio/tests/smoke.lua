-- End-to-end x64 fixture test for skyrimse.studio (tests real SKYX bridge cave,
-- native byte patches, drain/damage/XP caves, GMST/Global/Form/Plugin scanners, and clean restore).
local T = {}

local function baseOf(ctx) return ctx.fixture.modules[1].dataAddress end

-- Layout inside the 256 KiB synthetic SkyrimSE.exe module
local SITE_MAIN     = 0x1000
local SITE_PLAYER   = 0x1200
local SITE_PLUPD    = 0x1400
local SITE_CONEXEC  = 0x1600
local SITE_COMP     = 0x1800
local SITE_COMPREF  = 0x1A00
local SITE_DH       = 0x1C00
local SITE_GMST     = 0x1E00
local SITE_GOD      = 0x2000
local SITE_PLISTS   = 0x2200
local SITE_ACTIVE   = 0x2400
local SITE_AWARD    = 0x2600

local SITE_ACH      = 0x2800
local SITE_ENCH     = 0x2A00
local SITE_LOCK     = 0x2C00
local SITE_AMMO     = 0x2E00
local SITE_ARR1     = 0x3000
local SITE_ARR2     = 0x3200
local SITE_DRAIN    = 0x3400
local SITE_DMG      = 0x3600
local SITE_XP       = 0x3800

-- Executable mock functions
local FN_NOOP       = 0x4000
local FN_CTOR       = 0x4100
local FN_SETCMD     = 0x4200
local FN_RUN        = 0x4400
local FN_DTOR       = 0x4500
local FN_RESREF     = 0x4600
local FN_ACHMGR     = 0x4700
local FN_AWARD_ACH  = 0x4800
local FN_PUMP_LOOP  = 0x4A00
local FN_START_PUMP = 0x4C00

-- Mock engine globals & objects
local G_ZERO        = 0x6000
local G_PLAYER_PP   = 0x6010
local G_COMPILER_PP = 0x6020
local G_SELREF_P    = 0x6030
local G_DH_PP       = 0x6040
local G_GMST_PP     = 0x6050
local G_GOD_BYTE    = 0x6060
local G_IMM_BYTE    = 0x6068
local G_PLISTS_PP   = 0x6070
local G_ACTIVE_BYTE = 0x6078
local G_VTABLE_SCR  = 0x6100
local G_ACHMGR_OBJ  = 0x6120
local G_ACHMGR_VT   = 0x6140
local G_COMPILER    = 0x6180
local G_PLISTS_OBJ  = 0x61A0
local G_PUMP_STOP   = 0x6200
local G_PUMP_EXITED = 0x6204
local G_LOG_COUNT   = 0x6210
local G_ACH_COUNT   = 0x6214
local G_LAST_ACH    = 0x6218
local G_LAST_SEL    = 0x6220
local G_SLEEP_PTR   = 0x6230
local G_CTHREAD_PTR = 0x6238

local OBJ_PLAYER    = 0x7000 -- size 0x1000 (+0x54..0x5C XYZ, +0xB09 perk pts, +0xBE5 modded flag)
local OBJ_DH        = 0x8000 -- TESDataHandler (size 0x1000)
local OBJ_GMST      = 0x9000 -- GameSettingCollection
local DATA_ARRAYS   = 0xA000 -- plugins, forms, globals, enchants, gmst nodes
local CMD_LOG       = 0x18000 -- 0x100 bytes per command string

local function rel32(fromAddr, instrLen, targetAddr)
  return (targetAddr - (fromAddr + instrLen)) & 0xFFFFFFFF
end

local function writePat(addr, bytes)
  writeBytes(addr, bytes)
end

local function addGmst(b, idx, name, isInt, val)
  local node = b + DATA_ARRAYS + 0x2000 + idx * 0x40
  local kstr = b + DATA_ARRAYS + 0x3000 + idx * 0x40
  local vobj = b + DATA_ARRAYS + 0x4000 + idx * 0x20
  writeString(kstr, name)
  writeBytes(kstr + #name, 0)
  if isInt then writeInteger(vobj + 8, val) else writeFloat(vobj + 8, val) end
  writeQword(node + 0, 0)
  writeQword(node + 8, kstr)
  writeQword(node + 16, vobj)
  writeQword(b + DATA_ARRAYS + 0x1800 + idx * 8, node)
end

local function addGlobal(b, idx, name, val)
  local gobj = b + DATA_ARRAYS + 0x5000 + idx * 0x80
  local estr = b + DATA_ARRAYS + 0x5800 + idx * 0x40
  writeString(estr, name)
  writeBytes(estr + #name, 0)
  writeQword(gobj + 0x20, estr)
  writeFloat(gobj + 0x34, val)
  writeQword(b + DATA_ARRAYS + 0x4E00 + idx * 8, gobj)
end

function T.setup(ctx)
  local b = baseOf(ctx)
  fullAccess(b, 0x40000)

  -- Seed globals & pointers
  writeInteger(b + G_ZERO, 0)
  writeQword(b + G_PLAYER_PP, b + OBJ_PLAYER)
  writeQword(b + G_COMPILER_PP, b + G_COMPILER)
  writeQword(b + G_SELREF_P, b + G_ZERO)
  writeQword(b + G_DH_PP, b + OBJ_DH)
  writeQword(b + G_GMST_PP, b + OBJ_GMST)
  writeBytes(b + G_GOD_BYTE, 0)
  writeBytes(b + G_IMM_BYTE, 0)
  writeQword(b + G_PLISTS_PP, b + G_PLISTS_OBJ)
  writeBytes(b + G_PLISTS_OBJ + 1, 1)
  writeBytes(b + G_ACTIVE_BYTE, 1)
  writeQword(b + G_VTABLE_SCR, b + FN_DTOR)
  writeQword(b + G_ACHMGR_OBJ, b + G_ACHMGR_VT)
  writeQword(b + G_ACHMGR_VT + 0x28, b + FN_AWARD_ACH)
  writeInteger(b + G_PUMP_STOP, 0)
  writeInteger(b + G_PUMP_EXITED, 0)
  writeInteger(b + G_LOG_COUNT, 0)
  writeInteger(b + G_ACH_COUNT, 0)
  writeInteger(b + G_LAST_ACH, 0)

  -- Mock PlayerCharacter
  writeFloat(b + OBJ_PLAYER + 0x54, 1234.5)
  writeFloat(b + OBJ_PLAYER + 0x58, -567.25)
  writeFloat(b + OBJ_PLAYER + 0x5C, 89.0)
  writeBytes(b + OBJ_PLAYER + 0xB09, 5)
  writeBytes(b + OBJ_PLAYER + 0xBE5, 0x08)

  -- Mock GMSTs (GameSettingCollection buckets)
  local gmstList = {
    {"fSprintStaminaDrainMult", false, 1.0},
    {"fMoveSprintMult", false, 1.3},
    {"fMaxArmorRating", false, 80.0},
    {"fSneakMaxDistance", false, 2500.0},
    {"fDamageSneakAttackMult", false, 2.0},
    {"fArrowGravityBase", false, 0.35},
    {"fArrowGravityMin", false, 0.1},
    {"fArrowSpeedMult", false, 1500.0},
    {"fArrowMaxDistance", false, 4000.0},
    {"fSweetSpotVeryEasy", false, 20.0},
    {"fSweetSpotEasy", false, 15.0},
    {"fSweetSpotAverage", false, 10.0},
    {"fSweetSpotHard", false, 5.0},
    {"fSweetSpotVeryHard", false, 2.0},
    {"iCrimeAlarmRecDistance", true, 4000},
    {"iCrimeAlarmLowRecDistance", true, 2000},
    {"iMaxSummonedCreatures", true, 1},
    {"fLevelUpCarryWeightMod", false, 5.0},
    {"iHoursToRespawnCell", true, 240},
    {"iHoursToRespawnCellCleared", true, 720},
    {"iTrainingNumAllowedPerLevel", true, 5},
    {"fBarterMax", false, 3.3},
    {"fBarterMin", false, 2.0},
    {"fBarterBuyMin", false, 1.05},
    {"fBarterSellMax", false, 0.95},
    {"iDaysToRespawnVendor", true, 2},
    {"fPickPocketMaxChance", false, 90.0},
  }
  writeInteger(b + OBJ_GMST + 0x120, #gmstList)
  writeQword(b + OBJ_GMST + 0x128, b + DATA_ARRAYS + 0x1800)
  for i, g in ipairs(gmstList) do addGmst(b, i - 1, g[1], g[2], g[3]) end

  -- Mock TESGlobals (Survival Mode + GameHour)
  local globals = {
    {"Survival_ModeEnabled", 1.0},
    {"Survival_ModeEnabledShared", 1.0},
    {"Survival_ColdNeedValue", 120.0},
    {"Survival_ColdAttributePenaltyPercent", 0.3},
    {"Survival_ColdLevelMult", 1.0},
    {"Survival_HungerNeedValue", 80.0},
    {"Survival_HungerAttributePenaltyPercent", 0.2},
    {"Survival_HungerNeedRate", 1.0},
    {"Survival_ExhaustionNeedValue", 60.0},
    {"Survival_ExhaustionAttributePenaltyPercent", 0.15},
    {"Survival_ExhaustionNeedRate", 1.0},
    {"Survival_AfflictionColdChance", 0.5},
    {"Survival_AfflictionHungerChance", 0.5},
    {"Survival_AfflictionExhaustionChance", 0.5},
    {"Survival_TemperatureLevel", -12.0},
    {"GameHour", 8.0},
  }
  writeQword(b + OBJ_DH + 0x0E8, b + DATA_ARRAYS + 0x4E00)
  writeInteger(b + OBJ_DH + 0x0F8, #globals)
  for i, g in ipairs(globals) do addGlobal(b, i - 1, g[1], g[2]) end

  -- Mock EnchantmentItem FT 21 (offset 0x10 + 21*0x18 = 0x208)
  local enchObj = b + DATA_ARRAYS + 0x6000
  local enchName = b + DATA_ARRAYS + 0x6100
  writeString(enchName, "Fire Damage")
  writeBytes(enchName + 11, 0)
  writeInteger(enchObj + 0x10, 0) -- formFlags (0x40 clear)
  writeQword(enchObj + 0x38, enchName)
  writeInteger(enchObj + 0xA0, 6)
  writeQword(enchObj + 0xB0, 0)
  writeQword(b + DATA_ARRAYS + 0x6200, enchObj)
  writeQword(b + OBJ_DH + 0x10 + 21 * 0x18, b + DATA_ARRAYS + 0x6200)
  writeInteger(b + OBJ_DH + 0x10 + 21 * 0x18 + 0x10, 1)

  -- Mock Plugins (TESDataHandler +0xD70 regular, +0xD88 ESL)
  local plug0 = b + DATA_ARRAYS + 0x6400
  writeString(plug0 + 0x58, "Skyrim.esm")
  writeBytes(plug0 + 0x58 + 10, 0)
  writeQword(b + DATA_ARRAYS + 0x6500, plug0)
  writeQword(b + OBJ_DH + 0xD70, b + DATA_ARRAYS + 0x6500)
  writeInteger(b + OBJ_DH + 0xD80, 1)
  writeQword(b + OBJ_DH + 0xD88, 0)
  writeInteger(b + OBJ_DH + 0xD98, 0)

  -- Mock Forms: 1 Weapon (ft=41), 1 Shout (ft=119), 1 Quest (ft=77)
  local function seedForm(ft, nameOff, fid, name, slot)
    local obj = b + DATA_ARRAYS + 0x6800 + slot * 0x100
    local nstr = obj + 0xC0
    writeInteger(obj + 0x14, fid)
    writeString(nstr, name)
    writeBytes(nstr + #name, 0)
    writeQword(obj + nameOff, nstr)
    local arr = b + DATA_ARRAYS + 0x7000 + slot * 0x20
    writeQword(arr, obj)
    writeQword(b + OBJ_DH + 0x10 + ft * 0x18, arr)
    writeInteger(b + OBJ_DH + 0x10 + ft * 0x18 + 0x10, 1)
  end
  seedForm(41, 0x38, 0x000139B9, "Daedric Sword", 0)
  seedForm(119, 0x28, 0x00013E07, "Unrelenting Force", 1)
  seedForm(77, 0x30, 0x0001F7A3, "MS11", 2)

  -- Seed all 12 bridge anchor patterns
  writePat(b + SITE_MAIN, {
    0xB9,0x12,0x00,0x00,0x00, 0xFF,0x15,0x00,0x00,0x00,0x00, 0x66,0x85,0xC0, 0x0F,0x88,0x00,0x00,0x00,0x00,
    0x48,0x8B,0x0D,0x00,0x00,0x00,0x00, 0xE8,0x00,0x00,0x00,0x00,
    0xE8,0x00,0x00,0x00,0x00, 0x48,0x8B,0x0D,0x00,0x00,0x00,0x00, 0xC3,
  })
  writeInteger(b + SITE_MAIN + 0x17, rel32(b + SITE_MAIN + 0x14, 7, b + G_PLAYER_PP))
  writeInteger(b + SITE_MAIN + 0x1C, rel32(b + SITE_MAIN + 0x1B, 5, b + SITE_PLUPD))
  writeInteger(b + SITE_MAIN + 0x21, rel32(b + SITE_MAIN + 0x20, 5, b + FN_NOOP))
  writeInteger(b + SITE_MAIN + 0x28, rel32(b + SITE_MAIN + 0x25, 7, b + G_PLAYER_PP))

  writePat(b + SITE_PLAYER, {
    0x84,0xD2,0x74,0x1C, 0x48,0x8B,0x05,0x00,0x00,0x00,0x00, 0x48,0x85,0xC0,0x74,0x10, 0xF6,0x80,0xE5,0x0B,0x00,0x00,0x08,
  })
  writeInteger(b + SITE_PLAYER + 7, rel32(b + SITE_PLAYER + 4, 7, b + G_PLAYER_PP))

  -- Executable Player::Update stub matching exact 58-byte prologue + clean epilogue
  writePat(b + SITE_PLUPD, {
    0x40,0x55,0x53,0x56,0x57,0x41,0x54,0x41,0x55,0x41,0x56,0x41,0x57,
    0x48,0x8D,0x6C,0x24,0xE1, 0x48,0x81,0xEC,0xE8,0x00,0x00,0x00,
    0x48,0xC7,0x45,0x07,0xFE,0xFF,0xFF,0xFF, 0x48,0x8B,0xF1,
    0x8B,0x15,0x00,0x00,0x00,0x00,
    0x65,0x48,0x8B,0x04,0x25,0x58,0x00,0x00,0x00, 0x41,0xBD,0x68,0x07,0x00,0x00,
    0x48,0x81,0xC4,0xE8,0x00,0x00,0x00, 0x41,0x5F,0x41,0x5E,0x41,0x5D,0x41,0x5C,0x5F,0x5E,0x5B,0x5D,0xC3,
  })
  writeInteger(b + SITE_PLUPD + 38, rel32(b + SITE_PLUPD + 36, 6, b + G_ZERO))

  writePat(b + SITE_CONEXEC, {
    0xE8,0x00,0x00,0x00,0x00, 0xEB,0x03,0x48,0x8B,0xC7,0x48,0x89,0x44,0x24,0x58,0x48,0x8B,0xC8,
    0xE8,0x00,0x00,0x00,0x00, 0x48,0x8B,0x4B,0x28,
  })
  writeInteger(b + SITE_CONEXEC + 1, rel32(b + SITE_CONEXEC, 5, b + FN_CTOR))
  writeBytes(b + SITE_CONEXEC + 0x37, 0xE8)
  writeInteger(b + SITE_CONEXEC + 0x38, rel32(b + SITE_CONEXEC + 0x37, 5, b + FN_SETCMD))

  writePat(b + SITE_COMP, {
    0x4C,0x8B,0xCF,0x41,0xB8,0x01,0x00,0x00,0x00,0x48,0x8B,0x53,0x10,0x48,0x8B,0x0B,
    0xE8,0x00,0x00,0x00,0x00, 0x90,0x48,0x85,0xFF,
  })
  writeInteger(b + SITE_COMP + 0x11, rel32(b + SITE_COMP + 0x10, 5, b + FN_RUN))

  writePat(b + SITE_COMPREF, {
    0x48,0x8B,0x35,0x00,0x00,0x00,0x00, 0x33,0xFF,0x48,0x89,0x7C,0x24,0x50,0x48,0x8D,0x54,0x24,0x50,
    0x48,0x8D,0x0D,0x00,0x00,0x00,0x00, 0xE8,0x00,0x00,0x00,0x00,
  })
  writeInteger(b + SITE_COMPREF + 3, rel32(b + SITE_COMPREF, 7, b + G_COMPILER_PP))
  writeInteger(b + SITE_COMPREF + 0x16, rel32(b + SITE_COMPREF + 0x13, 7, b + G_SELREF_P))
  writeInteger(b + SITE_COMPREF + 0x1B, rel32(b + SITE_COMPREF + 0x1A, 5, b + FN_RESREF))

  writePat(b + SITE_DH, {
    0x48,0x8B,0x3D,0x00,0x00,0x00,0x00, 0x8B,0x87,0xF8,0x00,0x00,0x00,0x85,0xC0,0x75,0x04,0x33,0xDB,0xEB,0x0E,0x48,0x8B,0x9F,0xE8,0x00,0x00,0x00,
  })
  writeInteger(b + SITE_DH + 3, rel32(b + SITE_DH, 7, b + G_DH_PP))

  writePat(b + SITE_GMST, {
    0x48,0x8B,0x05,0x00,0x00,0x00,0x00, 0x48,0x85,0xC0,0x0F,0x85,0xC7,0x00,0x00,0x00,0x83,0x3D,0x00,0x00,0x00,0x00,0x02,0x74,0x13,
  })
  writeInteger(b + SITE_GMST + 3, rel32(b + SITE_GMST, 7, b + G_GMST_PP))

  writePat(b + SITE_GOD, {
    0x88,0x0D,0x00,0x00,0x00,0x00, 0xC3, 0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,
    0x0F,0xB6,0x05,0x00,0x00,0x00,0x00, 0xC3, 0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,0xCC,
    0x88,0x0D,0x00,0x00,0x00,0x00, 0xC3,
  })
  writeInteger(b + SITE_GOD + 2, rel32(b + SITE_GOD, 6, b + G_GOD_BYTE))
  writeInteger(b + SITE_GOD + 0x13, rel32(b + SITE_GOD + 0x10, 7, b + G_GOD_BYTE))
  writeInteger(b + SITE_GOD + 0x22, rel32(b + SITE_GOD + 0x20, 6, b + G_IMM_BYTE))

  writePat(b + SITE_PLISTS, {
    0x48,0x8B,0x0D,0x00,0x00,0x00,0x00, 0x80,0x79,0x01,0x00,0x0F,0x94,0xC0,0x88,0x41,0x01,
    0x4C,0x8B,0x3D,0x00,0x00,0x00,0x00, 0x41,0x80,0x7F,0x01,0x00,
  })
  writeInteger(b + SITE_PLISTS + 3, rel32(b + SITE_PLISTS, 7, b + G_PLISTS_PP))

  writePat(b + SITE_ACTIVE, {
    0x40,0x38,0x35,0x00,0x00,0x00,0x00, 0x75,0x4D,0x84,0xDB,0x75,0x3C,0x48,0x8B,0x0D,0x00,0x00,0x00,0x00,0x48,0x8D,0x54,0x24,0x30,
  })
  writeInteger(b + SITE_ACTIVE + 3, rel32(b + SITE_ACTIVE, 7, b + G_ACTIVE_BYTE))

  writePat(b + SITE_AWARD, {
    0x48,0x8B,0x0D,0x00,0x00,0x00,0x00, 0xB2,0x01, 0xE8,0x00,0x00,0x00,0x00, 0x84,0xC0,0x75,0x11,
    0xE8,0x00,0x00,0x00,0x00, 0x8B,0xD7,
  })
  writeInteger(b + SITE_AWARD + 0x13, rel32(b + SITE_AWARD + 0x12, 5, b + FN_ACHMGR))

  -- Seed all 9 native patch / hook AOB sites
  writePat(b + SITE_ACH, {
    0x48,0x83,0xEC,0x28,0xC6,0x44,0x24,0x38,0x00,0x84,0xD2,0x74,0x1C,0x48,0x8B,0x05,0x00,0x00,0x00,0x00,
    0x48,0x85,0xC0,0x74,0x10,0xF6,0x80,0xE5,0x0B,0x00,0x00,0x08,
  })
  writePat(b + SITE_ENCH, {
    0x8B,0x46,0x20,0x85,0xC0,0x74,0x43,0x3B,0x46,0x28,0x72,0x3E,0x49,0x8B,0x16,0x41,0x8D,0x40,0xFF,0x48,0x8B,0x04,0xC2,0xC6,0x40,0x10,0x00,
  })
  writePat(b + SITE_LOCK, {
    0x48,0x8B,0x15,0x00,0x00,0x00,0x00,0xB9,0x41,0x00,0x00,0x00,0xE8,0x00,0x00,0x00,0x00,0xF3,0x0F,0x10,0x45,0x67,0x0F,0x2E,0xC6,0x75,0x37,
  })
  writePat(b + SITE_AMMO, {
    0xE8,0x00,0x00,0x00,0x00,0x84,0xC0,0x74,0x10,0xB8,0x64,0x00,0x00,0x00,0x48,0x8B,0x5C,0x24,0x30,0x48,0x83,0xC4,0x20,0x5F,0xC3,
  })
  writePat(b + SITE_ARR1, {
    0xE8,0x00,0x00,0x00,0x00,0x84,0xC0,0x0F,0x85,0xBC,0x00,0x00,0x00,0x48,0x8B,0xD6,0x48,0x8B,0xCF,0xE8,0x00,0x00,0x00,0x00,0x83,0xF8,0x01,
  })
  writePat(b + SITE_ARR2, {
    0xE8,0x00,0x00,0x00,0x00,0x84,0xC0,0x0F,0x85,0xBC,0x00,0x00,0x00,0x49,0x8B,0xD6,0x48,0x8B,0xCB,0xE8,0x00,0x00,0x00,0x00,0x83,0xF8,0x01,
  })
  writePat(b + SITE_DRAIN, {
    0x80,0x3D,0x00,0x00,0x00,0x00,0x00, 0x74,0x1A,0x48,0x8B,0x05,0x00,0x00,0x00,0x00,0x48,0x8B,0x4C,0xD8,0x08,
    0x8B,0x41,0x60,0xC1,0xE8,0x14,0xA8,0x01,0x74,0x04,0xF3,0x0F,0x5F,0xF7,0xC3,
  })
  writeInteger(b + SITE_DRAIN + 2, rel32(b + SITE_DRAIN, 7, b + G_GOD_BYTE))
  writePat(b + SITE_DMG, {
    0x48,0x89,0x5C,0x24,0x08,0x57,0x48,0x83,0xEC,0x60,0x0F,0x29,0x7C,0x24,0x40,0x48,0x8B,0xF9,
    0x44,0x0F,0x29,0x44,0x24,0x30,0x0F,0x28,0xFA,0x44,0x0F,0x29,0x54,0x24,0x20,
  })
  writePat(b + SITE_XP, {
    0x48,0x83,0xEC,0x48,0x0F,0x57,0xC0,0x0F,0x2F,0xD0,0x76,0x1E,0x8B,0x44,0x24,0x70,0x48,0x8B,0x89,0xB8,0x09,0x00,0x00,
    0xC6,0x44,0x24,0x30,0x00,0xC6,0x44,0x24,0x28,0x01,
  })

  -- Resolve Sleep and CreateThread from kernel32.dll PE export directory
  local function resolveExport(modName, fnName)
    local direct = getAddressSafe(modName .. "!" .. fnName) or getAddressSafe(fnName)
    if direct and direct ~= 0 then return direct end
    local modBase = getAddressSafe(modName)
    assert(modBase and modBase ~= 0, "module not found: " .. modName)
    local peOff = readInteger(modBase + 0x3C)
    local expRva = readInteger(modBase + peOff + 0x88)
    assert(expRva and expRva ~= 0, "no export table in " .. modName)
    local exp = modBase + expRva
    local numNames = readInteger(exp + 0x18)
    local addrFuncs = modBase + readInteger(exp + 0x1C)
    local addrNames = modBase + readInteger(exp + 0x20)
    local addrOrds  = modBase + readInteger(exp + 0x24)
    for i = 0, numNames - 1 do
      local nRva = readInteger(addrNames + i * 4)
      local nm = readString(modBase + nRva, 64, false)
      if nm == fnName then
        local ord = readSmallInteger(addrOrds + i * 2)
        return modBase + readInteger(addrFuncs + ord * 4)
      end
    end
    error("export not found: " .. modName .. "!" .. fnName)
  end

  writeQword(b + G_SLEEP_PTR, resolveExport("kernel32.dll", "Sleep"))
  writeQword(b + G_CTHREAD_PTR, resolveExport("kernel32.dll", "CreateThread"))

  local stubs = string.format([==[
0x%X:
  ret

0x%X:
  mov rax, 0x%X
  mov qword ptr [rcx], rax
  mov rax, rcx
  ret

0x%X:
  push rsi
  push rdi
  mov r11, 0x%X
  mov eax, dword ptr [r11]
  and eax, 0x3F
  shl eax, 8
  mov rdi, 0x%X
  add rdi, rax
  mov rsi, rdx
  mov ecx, 0xF0
skyx_copy_loop:
  mov al, byte ptr [rsi]
  mov byte ptr [rdi], al
  test al, al
  jz skyx_copy_done
  inc rsi
  inc rdi
  dec ecx
  jnz skyx_copy_loop
skyx_copy_done:
  pop rdi
  pop rsi
  ret

0x%X:
  mov r11, 0x%X
  inc dword ptr [r11]
  mov r10, 0x%X
  mov qword ptr [r10], r9
  ret

0x%X:
  ret

0x%X:
  mov qword ptr [rdx], 0
  ret

0x%X:
  mov rax, 0x%X
  ret

0x%X:
  mov r10, 0x%X
  mov dword ptr [r10], edx
  mov r11, 0x%X
  inc dword ptr [r11]
  ret

0x%X:
  sub rsp, 0x28
skyx_pump_next:
  mov rax, 0x%X
  cmp dword ptr [rax], 0
  jne skyx_pump_exit
  mov rax, 0x%X
  call rax
  mov ecx, 2
  mov rax, 0x%X
  call qword ptr [rax]
  jmp skyx_pump_next
skyx_pump_exit:
  mov rax, 0x%X
  mov dword ptr [rax], 1
  xor eax, eax
  add rsp, 0x28
  ret

0x%X:
  sub rsp, 0x38
  xor ecx, ecx
  xor edx, edx
  mov r8, 0x%X
  xor r9d, r9d
  mov qword ptr [rsp+0x20], 0
  mov qword ptr [rsp+0x28], 0
  mov rax, 0x%X
  call qword ptr [rax]
  add rsp, 0x38
  ret
]==],
    b + FN_NOOP,
    b + FN_CTOR, b + G_VTABLE_SCR,
    b + FN_SETCMD, b + G_LOG_COUNT, b + CMD_LOG,
    b + FN_RUN, b + G_LOG_COUNT, b + G_LAST_SEL,
    b + FN_DTOR,
    b + FN_RESREF,
    b + FN_ACHMGR, b + G_ACHMGR_OBJ,
    b + FN_AWARD_ACH, b + G_LAST_ACH, b + G_ACH_COUNT,
    b + FN_PUMP_LOOP, b + G_PUMP_STOP, b + SITE_MAIN + 0x14, b + G_SLEEP_PTR, b + G_PUMP_EXITED,
    b + FN_START_PUMP, b + FN_PUMP_LOOP, b + G_CTHREAD_PTR
  )
  local ok, err = autoAssemble(stubs)
  assert(ok, tostring(err))

  -- Start the fixture Main::Update pump thread
  local r, e = executeCode(b + FN_START_PUMP, 0, 3000)
  assert(r ~= nil, tostring(e))
end

function T.stop_pump(ctx)
  local b = baseOf(ctx)
  writeInteger(b + G_PUMP_STOP, 1)
  for _ = 1, 100 do
    if (readInteger(b + G_PUMP_EXITED) or 0) == 1 then break end
    sleep(10)
  end
end

function T.verify_native_on(ctx)
  local b = baseOf(ctx)
  local a = readBytes(b + SITE_ACH, 3, true)
  assert(a[1] == 0x31 and a[2] == 0xC0 and a[3] == 0xC3, "achievement patch missing")
  assert(readBytes(b + SITE_ENCH + 0x0A, 1, true)[1] == 0xEB, "multi-enchant patch missing")
  assert(readBytes(b + SITE_LOCK + 0x19, 1, true)[1] == 0xEB, "lockpick patch missing")
  assert(readBytes(b + SITE_AMMO + 0x07, 1, true)[1] == 0x90, "ammo patch missing")
  assert(readBytes(b + SITE_DRAIN, 1, true)[1] == 0xE9, "drain cave jump missing")
  assert(readBytes(b + SITE_DMG, 1, true)[1] == 0xE9, "dmg cave jump missing")
  assert(readBytes(b + SITE_XP, 1, true)[1] == 0xE9, "xp cave jump missing")
  assert(readBytes(b + G_GOD_BYTE, 1, true)[1] == 1, "god mode byte not set")
  assert(readBytes(b + G_IMM_BYTE, 1, true)[1] == 1, "immortal mode byte not set")
  assert(readBytes(b + G_PLISTS_OBJ + 1, 1, true)[1] == 0, "tdetect byte not cleared")
  assert((readInteger(b + DATA_ARRAYS + 0x6000 + 0x10) & 0x40) ~= 0, "enchantment kKnown not set")
end

function T.verify_commands_and_gmst(ctx)
  local b = baseOf(ctx)
  local cnt = readInteger(b + G_LOG_COUNT) or 0
  assert(cnt >= 5, "expected at least 5 main-thread commands, saw " .. tostring(cnt))
  assert((readBytes(b + OBJ_PLAYER + 0xBE5, 1, true)[1] & 0x08) == 0, "modded save flag was not cleared by cave")
  -- Check GMST fSprintStaminaDrainMult (index 0) was set to 0.0
  assert(math.abs((readFloat(b + DATA_ARRAYS + 0x4000 + 8) or 99.0) - 0.0) < 0.001, "GMST fSprintStaminaDrainMult not updated")
  -- Check Survival_ColdNeedValue (index 2) was cleared to 0.0
  assert(math.abs((readFloat(b + DATA_ARRAYS + 0x5000 + 2 * 0x80 + 0x34) or 99.0) - 0.0) < 0.001, "Survival_ColdNeedValue not cleared")
end

function T.verify_surface_and_ach(ctx)
  local b = baseOf(ctx)
  assert((readInteger(b + G_ACH_COUNT) or 0) >= 1, "achievement manager was not called")
  assert((readInteger(b + G_LAST_ACH) or 0) == 42, "expected achievement #42, saw " .. tostring(readInteger(b + G_LAST_ACH)))
  local foundCmd = false
  local cnt = math.min(readInteger(b + G_LOG_COUNT) or 0, 64)
  for i = 0, cnt - 1 do
    local s = readString(b + CMD_LOG + i * 0x100, 120, false) or ""
    if s == "player.additem 0000000F 50000" then foundCmd = true; break end
  end
  assert(foundCmd, "expected surface/control command player.additem 0000000F 50000 in log")
end

function T.verify_restored(ctx)
  local b = baseOf(ctx)
  assert(readBytes(b + SITE_MAIN + 0x14, 1, true)[1] == 0x48, "Main::Update hook not restored")
  assert(readBytes(b + SITE_ACH, 1, true)[1] == 0x48, "achievement patch not restored")
  assert(readBytes(b + SITE_ENCH + 0x0A, 1, true)[1] == 0x72, "multi-enchant patch not restored")
  assert(readBytes(b + SITE_LOCK + 0x19, 1, true)[1] == 0x75, "lockpick patch not restored")
  assert(readBytes(b + SITE_AMMO + 0x07, 1, true)[1] == 0x74, "ammo patch not restored")
  assert(readBytes(b + SITE_DRAIN, 1, true)[1] == 0x80, "drain cave not restored")
  assert(readBytes(b + SITE_DMG, 1, true)[1] == 0x48, "dmg cave not restored")
  assert(readBytes(b + SITE_XP, 1, true)[1] == 0x48, "xp cave not restored")
  -- GMST & Enchantments rolled back on disable
  assert(math.abs((readFloat(b + DATA_ARRAYS + 0x4000 + 8) or 0.0) - 1.0) < 0.001, "GMST not rolled back")
  assert((readInteger(b + DATA_ARRAYS + 0x6000 + 0x10) & 0x40) == 0, "enchantment flag not restored")
end

return T
