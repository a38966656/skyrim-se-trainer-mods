-- Skyrim Special Edition / Anniversary Edition Engine Studio & World Tools (v1.0.0)
-- Verified on SkyrimSE.exe 1.6.1170.0 (Zero SKSE, Main-Thread Safe, Full Clean Rollback).
local bridge = require("bridge")
local patches = require("native_patches")

local workshopBonus = 0
local carryBonusApplied = 0
local vanillaCarryApplied = false
local targetCarryApplied = false
local resistancesApplied = false
local zeroSpellCostApplied = false
local absorbApplied = false
local critApplied = false
local unarmedApplied = false
local noclipOn = false
local tcaiOn = false
local taiOn = false
local tfcFrozenOn = false
local tfcLiveOn = false
local hudHiddenOn = false

local HEX_FID = "^[0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f][0-9A-Fa-f]$"
local SAFE_AV = "^[A-Za-z][A-Za-z0-9_]*$"

local VANILLA_PERK_IDS = {
  "0003AFA7","0003AF9E","000CB407","00052D52","000C5C07","000C5C06","000C5C05","000C1E97","000C1E96","0003AF84",
  "00052D51","000C1E95","000C1E94","0003AF83","00079349","00079348","00079347","00079346","000BABE8","001090A5",
  "00058F79","00105F29","00058F7B","001090A2","00058F7A","00058F72","00058F75","000C07D1","000C07D0","000C07CF",
  "000C07CE","000BE128","00058214","00105F24","00105F23","0005820C","00058211","00058213","00058210","001036F0",
  "000C07C9","000C07C8","000C07C7","000C07C6","000BE126","00052190","000CB413","000CB411","000CB412","000CB414",
  "000CB410","000CB40F","0005218E","000CB40E","000CB40D","000C44CA","000C44C9","000581E4","000C44C8","000A3F64",
  "00068BCC","000581F9","000581F8","000C44C7","000153D1","000581F5","000581F4","000F2CAA","00058205","000D79A0",
  "00058201","00105F28","00096590","00058204","00058202","00018E6D","00018E6C","00018E6B","00018E6A","000BE124",
  "0003AFA6","00106258","000CB406","0003AF81","00106257","00106256","00052D50","000C1E93","000C1E92","0005F592",
  "000C3679","000C3678","0003FFFA","000C1E91","000C1E90","0005F56F","00079345","00079344","00079342","00079343",
  "000BABE4","00058209","00105F26","00058208","000C3682","00107830","0005820A","000C3681","00106259","000C3680",
  "000BE125","000F392A","00105F22","00107831","00051B1C","00051B17","00051B1B","00079392","00079391","00079389",
  "00079376","000BE123","000C44C6","00059B76","000C44C5","000C44B5","000581FD","000C44C4","00059B78","000581E2",
  "000153D0","000C44C3","00059B77","000581E1","000F2CA9","00105F33","00107832","00058F6D","00058F6C","000BCD2B",
  "00058F6F","00058F6E","00079374","00079362","00079361","0007935E","000BCD2A","00058F82","00058F81","00058F7D",
  "00108A44","00058F80","00058F7E","00058F7C","00058F7F","000C367F","000C367E","000C367D","000C367C","000BEE97",
  "000C44C2","000C44C1","000153D2","000F3F0E","000F3933","000F392E","00105F32","000C44C0","000153CF","0010FCFA",
  "00058200","0010FCF9","000581EA","0010FCF8","000581E7","000C44BF","000F2CA8","000C44BE","000D799C","000C44BD",
  "000D5F1C","000D799E","000C44BC","000CB41A","000581DE","00105F31","00105F30","000640B3","000153CE","000C44BB",
  "000CB419","000581DD","000F2CA7","00058F6A","00058F66","00106253","0005F594","00058F69","00058F67","000D8C33",
  "00058F68","00079358","00079357","00079356","00079355","000BCCAE","00058F64","00058F63","00105F19","00051B12",
  "00103ADB","00103ADA","00058F62","00105F1F","00105F1E","00105F1C","00058F61","00079354","0007934D","0007934B",
  "0007934A","000BABED","000581F7","000C44BA","000581FC","000C44B9","000D799B","000D799A","000D7999","000C44B8",
  "000153CD","000C44B7","0005312A","00053129","00053128","000F2CA6","0005821D","00105F2E","00105F2C","00105F2F",
  "00105F2B","00105F2A","00058218","00058217","00058216","00058215","000C07CD","000C07CC","000C07CB","000C07CA",
  "000BE127",
}

local SKILL_BOOK_IDS = {
  "0001AFC4","0001AFC7","0001AFC8","0001AFC5","0001AFC6","0001B236","0001AFC9","0001AFCC","0001AFCB","0001AFCD",
  "0001B008","0001B009","0001B005","0001B26D","0001B007","0001AFDF","0002F83C","0001AFDD","0001AFDE","0001AFE0",
  "0001AFEA","0001AFE9","0001AFE8","0001AFE7","0001AFEB","0001AFEE","0001AFEC","0001AFF0","0001AFED","0001AFEF",
  "0002F838","0002F83B","0002F83A","0002F837","0002F839","0001AFF7","0001AFF8","0001AFF6","0001AFF9","0001AFFA",
  "0001B010","0001B012","0001B00F","0001B013","0001B011","0001B001","0001B002","0001B004","0001B000","0001B003",
  "0001B01C","0001B01B","0001B01D","0001B019","0001B01A","0001AFD9","0001AFDA","0001AFE6","0001AFE4","0001AFE3",
  "0001ACE6","0001AFD6","0002F836","0001B022","0001AFBF","0001B017","0001B018","0001B015","0001B016","0001B014",
  "0001AFD1","0001AFD2","0001AFCF","0001AFD0","0001AFCE","0001B01F","0001B021","0001B020","0001AFD5","0001B276",
  "0001B025","0001B00D","0001B00E","0001B023","0001B00A","0001AFDC","0001AFE5","0001AFDB","0001AFE2","0001AFD8",
}

local function numberInRange(val, low, high, label)
  local n = tonumber(val)
  if not n or n < low or n > high then error(label .. " must be between " .. low .. " and " .. high .. ".", 0) end
  return n
end

local function intInRange(val, low, high, label)
  local n = numberInRange(val, low, high, label)
  return math.floor(n)
end

-- Lifecycle ----------------------------------------------------------------------------------
function enable()
  bridge.prepare()
end

function disable()
  patches.releaseAll()
  bridge.release()
  workshopBonus = 0
  carryBonusApplied = 0
  vanillaCarryApplied = false
  targetCarryApplied = false
  resistancesApplied = false
  zeroSpellCostApplied = false
  absorbApplied = false
  critApplied = false
  unarmedApplied = false
  noclipOn, tcaiOn, taiOn = false, false, false
  tfcFrozenOn, tfcLiveOn, hudHiddenOn = false, false, false
end

-- Group 1: Native Engine Patches & Multipliers ----------------------------------------------
function achievement_enabler_on() patches.setAchievementEnabler(true) end
function achievement_enabler_off() patches.setAchievementEnabler(false) end

function unlimited_enchantments_on() patches.setUnlimitedEnchantments(true) end
function unlimited_enchantments_off() patches.setUnlimitedEnchantments(false) end

function learn_all_enchantments_on() bridge.learnAllEnchantments() end
function learn_all_enchantments_off() bridge.restoreEnchantments() end

function unbreakable_lockpicks_on() patches.setUnbreakableLockpicks(true) end
function unbreakable_lockpicks_off() patches.setUnbreakableLockpicks(false) end

function infinite_arrows_on() patches.setInfiniteArrows(true) end
function infinite_arrows_off() patches.setInfiniteArrows(false) end

function infinite_weapon_charge_on() patches.setInfiniteWeaponCharge(true) end
function infinite_weapon_charge_off() patches.setInfiniteWeaponCharge(false) end

function set_player_damage_mult(params)
  patches.setPlayerDamageMult(numberInRange(params.value, 0.1, 100.0, "Player damage multiplier"))
end

function set_enemy_damage_mult(params)
  patches.setEnemyDamageMult(numberInRange(params.value, 0.0, 10.0, "Enemy damage multiplier"))
end

function set_skill_xp_mult(params)
  patches.setSkillXpMult(numberInRange(params.value, 1.0, 100.0, "Skill XP multiplier"))
end

function native_god_mode_on() bridge.setGodMode(true) end
function native_god_mode_off() bridge.setGodMode(false) end

function native_immortal_mode_on() bridge.setImmortalMode(true) end
function native_immortal_mode_off() bridge.setImmortalMode(false) end

function undetectable_ai_on() bridge.setAIDetection(false) end
function undetectable_ai_off() bridge.setAIDetection(true) end

function background_active_on() bridge.setAlwaysActive(true) end
function background_active_off() bridge.setAlwaysActive(false) end

-- Group 2: Combat, Stealth & Engine Rules ---------------------------------------------------
function full_restore()
  bridge.exec("player.resethealth; player.restoreav magicka 99999; player.restoreav stamina 99999; player.dispelallspells")
end

function noclip_on() if not noclipOn then bridge.exec("tcl"); noclipOn = true end end
function noclip_off() if noclipOn then bridge.exec("tcl"); noclipOn = false end end

function freeze_combat_ai_on() if not tcaiOn then bridge.exec("tcai"); tcaiOn = true end end
function freeze_combat_ai_off() if tcaiOn then bridge.exec("tcai"); tcaiOn = false end end

function freeze_all_ai_on() if not taiOn then bridge.exec("tai"); taiOn = true end end
function freeze_all_ai_off() if taiOn then bridge.exec("tai"); taiOn = false end end

function stop_combat_alarms() bridge.exec("player.stopcombat; stopcombatalarmonactor") end
function kill_nearby_hostiles() bridge.exec("killall") end

function zero_sprint_stamina_on() bridge.setGMSTFloat("fSprintStaminaDrainMult", 0.0) end
function zero_sprint_stamina_off() bridge.restoreGMST("fSprintStaminaDrainMult") end

function turbo_sprint_on() bridge.setGMSTFloat("fMoveSprintMult", 2.5) end
function turbo_sprint_off() bridge.restoreGMST("fMoveSprintMult") end

function set_weapon_attack_speed(params)
  local v = numberInRange(params.value, 1.0, 5.0, "Weapon attack speed")
  bridge.exec(string.format("player.setav weaponspeedmult %.2f; player.setav leftweaponspeedmult %.2f", v, v))
end

function uncap_armor_rating_on() bridge.setGMSTFloat("fMaxArmorRating", 95.0) end
function uncap_armor_rating_off() bridge.restoreGMST("fMaxArmorRating") end

function shadow_stealth_on() bridge.setGMSTFloat("fSneakMaxDistance", 50.0) end
function shadow_stealth_off() bridge.restoreGMST("fSneakMaxDistance") end

function silent_movement_on() bridge.exec("player.setav movementnoisemult 0") end
function silent_movement_off() bridge.exec("player.setav movementnoisemult 1") end

function set_sneak_attack_mult(params)
  local v = numberInRange(params.value, 1.0, 20.0, "Sneak attack multiplier")
  if math.abs(v - 1.0) <= 0.01 then bridge.restoreGMST("fDamageSneakAttackMult")
  else bridge.setGMSTFloat("fDamageSneakAttackMult", v) end
end

function laser_arrows_on()
  bridge.setGMSTFloat("fArrowGravityBase", 0.0)
  bridge.setGMSTFloat("fArrowGravityMin", 0.0)
  bridge.setGMSTFloat("fArrowSpeedMult", 4500.0)
  bridge.setGMSTFloat("fArrowMaxDistance", 10000.0)
end
function laser_arrows_off()
  bridge.restoreGMST("fArrowGravityBase")
  bridge.restoreGMST("fArrowGravityMin")
  bridge.restoreGMST("fArrowSpeedMult")
  bridge.restoreGMST("fArrowMaxDistance")
end

function easy_lockpick_sweetspot_on()
  for _, k in ipairs({"fSweetSpotVeryEasy","fSweetSpotEasy","fSweetSpotAverage","fSweetSpotHard","fSweetSpotVeryHard"}) do
    bridge.setGMSTFloat(k, 90.0)
  end
end
function easy_lockpick_sweetspot_off()
  for _, k in ipairs({"fSweetSpotVeryEasy","fSweetSpotEasy","fSweetSpotAverage","fSweetSpotHard","fSweetSpotVeryHard"}) do
    bridge.restoreGMST(k)
  end
end

function zero_witness_crime_on()
  bridge.setGMSTInt("iCrimeAlarmRecDistance", 0)
  bridge.setGMSTInt("iCrimeAlarmLowRecDistance", 0)
end
function zero_witness_crime_off()
  bridge.restoreGMST("iCrimeAlarmRecDistance")
  bridge.restoreGMST("iCrimeAlarmLowRecDistance")
end

function set_max_summons(params)
  local n = intInRange(params.value, 1, 50, "Max summoned creatures")
  if n == 1 then bridge.restoreGMST("iMaxSummonedCreatures")
  else bridge.setGMSTInt("iMaxSummonedCreatures", n) end
end

function carry_weight_per_level_on() bridge.setGMSTFloat("fLevelUpCarryWeightMod", 50.0) end
function carry_weight_per_level_off() bridge.restoreGMST("fLevelUpCarryWeightMod") end

function fast_dungeon_respawn_on()
  bridge.setGMSTInt("iHoursToRespawnCell", 1)
  bridge.setGMSTInt("iHoursToRespawnCellCleared", 1)
end
function fast_dungeon_respawn_off()
  bridge.restoreGMST("iHoursToRespawnCell")
  bridge.restoreGMST("iHoursToRespawnCellCleared")
end

function waterbreathing_on() bridge.exec("player.setav waterbreathing 1") end
function waterbreathing_off() bridge.exec("player.setav waterbreathing 0") end

function waterwalking_on() bridge.exec("player.setav waterwalking 1") end
function waterwalking_off() bridge.exec("player.setav waterwalking 0") end

function spell_absorption_on() if not absorbApplied then bridge.exec("player.modav absorbchance 100"); absorbApplied = true end end
function spell_absorption_off() if absorbApplied then bridge.exec("player.modav absorbchance -100"); absorbApplied = false end end

function crit_chance_on() if not critApplied then bridge.exec("player.modav critchance 100"); critApplied = true end end
function crit_chance_off() if critApplied then bridge.exec("player.modav critchance -100"); critApplied = false end end

function unarmed_brawler_on() if not unarmedApplied then bridge.exec("player.modav unarmeddamage 200"); unarmedApplied = true end end
function unarmed_brawler_off() if unarmedApplied then bridge.exec("player.modav unarmeddamage -200"); unarmedApplied = false end end

function all_resistances_on()
  if not resistancesApplied then
    bridge.exec("player.modav magicresist 100; player.modav fireresist 100; player.modav frostresist 100; player.modav electricresist 100; player.modav poisonresist 100; player.modav diseaseresist 100")
    resistancesApplied = true
  end
end
function all_resistances_off()
  if resistancesApplied then
    bridge.exec("player.modav magicresist -100; player.modav fireresist -100; player.modav frostresist -100; player.modav electricresist -100; player.modav poisonresist -100; player.modav diseaseresist -100")
    resistancesApplied = false
  end
end

function zero_spell_cost_on()
  if not zeroSpellCostApplied then
    bridge.exec("player.modav alterationmod 100; player.modav conjurationmod 100; player.modav destructionmod 100; player.modav illusionmod 100; player.modav restorationmod 100")
    zeroSpellCostApplied = true
  end
end
function zero_spell_cost_off()
  if zeroSpellCostApplied then
    bridge.exec("player.modav alterationmod -100; player.modav conjurationmod -100; player.modav destructionmod -100; player.modav illusionmod -100; player.modav restorationmod -100")
    zeroSpellCostApplied = false
  end
end

-- Group 3: Character, Economy & Crafting Rules ----------------------------------------------
function add_septims(params)
  local n = intInRange(params.value, 1, 9999999, "Septims amount")
  bridge.exec("player.additem 0000000F " .. tostring(n))
end

function add_dragon_souls(params)
  local n = intInRange(params.value, 1, 500, "Dragon Souls")
  bridge.exec("player.modav dragonsouls " .. tostring(n))
end

function level_up_once() bridge.exec("advlevel") end

function set_player_level(params)
  local n = intInRange(params.value, 1, 252, "Player level")
  bridge.exec("player.setlevel " .. tostring(n))
end

function max_all_skills()
  bridge.exec("player.setav onehanded 100; player.setav twohanded 100; player.setav marksman 100; player.setav block 100; player.setav smithing 100; player.setav heavyarmor 100; player.setav lightarmor 100; player.setav pickpocket 100; player.setav lockpicking 100; player.setav sneak 100; player.setav alchemy 100; player.setav speechcraft 100; player.setav alteration 100; player.setav conjuration 100; player.setav destruction 100; player.setav illusion 100; player.setav restoration 100; player.setav enchanting 100")
end

function unlimited_training_on() bridge.setGMSTInt("iTrainingNumAllowedPerLevel", 999) end
function unlimited_training_off() bridge.restoreGMST("iTrainingNumAllowedPerLevel") end

function set_bonus_carry_weight(params)
  local n = intInRange(params.value, 0, 50000, "Bonus carry weight")
  local diff = n - carryBonusApplied
  if diff ~= 0 then
    bridge.exec("player.modav carryweight " .. tostring(diff))
    carryBonusApplied = n
  end
end

function set_player_scale(params)
  local s = numberInRange(params.value, 0.3, 3.0, "Player scale")
  bridge.exec(string.format("player.setscale %.2f", s))
end

function open_racemenu() bridge.exec("showracemenu") end

function best_vendor_prices_on()
  bridge.setGMSTFloat("fBarterMax", 1.0)
  bridge.setGMSTFloat("fBarterMin", 1.0)
end
function best_vendor_prices_off()
  bridge.restoreGMST("fBarterMax")
  bridge.restoreGMST("fBarterMin")
end

function super_merchant_profit_on()
  bridge.setGMSTFloat("fBarterBuyMin", 0.5)
  bridge.setGMSTFloat("fBarterSellMax", 2.0)
end
function super_merchant_profit_off()
  bridge.restoreGMST("fBarterBuyMin")
  bridge.restoreGMST("fBarterSellMax")
end

function instant_vendor_restock_on() bridge.setGMSTInt("iDaysToRespawnVendor", 0) end
function instant_vendor_restock_off() bridge.restoreGMST("iDaysToRespawnVendor") end

function pickpocket_100_on() bridge.setGMSTFloat("fPickPocketMaxChance", 100.0) end
function pickpocket_100_off() bridge.restoreGMST("fPickPocketMaxChance") end

function set_workshop_boost(params)
  local map = { off = 0, ["100"] = 100, ["250"] = 250 }
  local target = map[tostring(params.value)]
  if target == nil then error("Choose off, 100, or 250.", 0) end
  local diff = target - workshopBonus
  if diff ~= 0 then
    bridge.exec(string.format("player.modav smithing %d; player.modav enchanting %d; player.modav alchemy %d", diff, diff, diff))
    workshopBonus = target
  end
end

-- Group 4: Survival Mode Decoupling (Anniversary Edition) -----------------------------------
function survival_mode_on()
  bridge.setGlobal("Survival_ModeEnabled", 1.0)
  bridge.setGlobal("Survival_ModeEnabledShared", 1.0)
end
function survival_mode_off()
  bridge.setGlobal("Survival_ModeEnabled", 0.0)
  bridge.setGlobal("Survival_ModeEnabledShared", 0.0)
end

function freeze_cold_on()
  bridge.setGlobal("Survival_ColdNeedValue", 0.0)
  bridge.setGlobal("Survival_ColdAttributePenaltyPercent", 0.0)
  bridge.setGlobal("Survival_ColdLevelMult", 0.0)
end
function freeze_cold_off() bridge.restoreGlobal("Survival_ColdLevelMult") end

function freeze_hunger_on()
  bridge.setGlobal("Survival_HungerNeedValue", 0.0)
  bridge.setGlobal("Survival_HungerAttributePenaltyPercent", 0.0)
  bridge.setGlobal("Survival_HungerNeedRate", 0.0)
end
function freeze_hunger_off() bridge.restoreGlobal("Survival_HungerNeedRate") end

function freeze_exhaustion_on()
  bridge.setGlobal("Survival_ExhaustionNeedValue", 0.0)
  bridge.setGlobal("Survival_ExhaustionAttributePenaltyPercent", 0.0)
  bridge.setGlobal("Survival_ExhaustionNeedRate", 0.0)
end
function freeze_exhaustion_off() bridge.restoreGlobal("Survival_ExhaustionNeedRate") end

function disable_survival_afflictions_on()
  bridge.setGlobal("Survival_AfflictionColdChance", 0.0)
  bridge.setGlobal("Survival_AfflictionHungerChance", 0.0)
  bridge.setGlobal("Survival_AfflictionExhaustionChance", 0.0)
end
function disable_survival_afflictions_off()
  bridge.restoreGlobal("Survival_AfflictionColdChance")
  bridge.restoreGlobal("Survival_AfflictionHungerChance")
  bridge.restoreGlobal("Survival_AfflictionExhaustionChance")
end

function unlock_survival_fast_travel() bridge.exec("enablefasttravel 1") end

function restore_vanilla_carry_on()
  if not vanillaCarryApplied then bridge.exec("player.modav carryweight 300"); vanillaCarryApplied = true end
end
function restore_vanilla_carry_off()
  if vanillaCarryApplied then bridge.exec("player.modav carryweight -300"); vanillaCarryApplied = false end
end

-- Group 5: World, Time, Camera & Target Tools -----------------------------------------------
function reveal_map_fast_travel() bridge.exec("tmm 1") end
function reveal_map_unvisited() bridge.exec("tmm 1,0,1") end

function set_world_timescale(params)
  local map = { ["20"] = 20, ["0"] = 0, ["6"] = 6, ["100"] = 100 }
  local v = map[tostring(params.value)]
  if v == nil then error("Choose a valid time scale.", 0) end
  bridge.exec("set timescale to " .. tostring(v))
end

function set_time_of_day(params)
  local h = numberInRange(params.value, 0, 23.99, "Time of day")
  bridge.setGlobal("GameHour", h)
end

function free_camera_frozen_on() if not tfcFrozenOn then bridge.exec("tfc 1"); tfcFrozenOn = true end end
function free_camera_frozen_off() if tfcFrozenOn then bridge.exec("tfc 1"); tfcFrozenOn = false end end

function free_camera_live_on() if not tfcLiveOn then bridge.exec("tfc"); tfcLiveOn = true end end
function free_camera_live_off() if tfcLiveOn then bridge.exec("tfc"); tfcLiveOn = false end end

function toggle_hud_on() if not hudHiddenOn then bridge.exec("tm"); hudHiddenOn = true end end
function toggle_hud_off() if hudHiddenOn then bridge.exec("tm"); hudHiddenOn = false end end

function set_fov(params)
  local v = intInRange(params.value, 40, 140, "FOV")
  bridge.exec("fov " .. tostring(v))
end

function clear_all_bounties()
  bridge.exec("player.setcrimegold 0 000267EA; player.setcrimegold 0 00028170; player.setcrimegold 0 000267E3; player.setcrimegold 0 00029DB0; player.setcrimegold 0 0002816D; player.setcrimegold 0 0002816E; player.setcrimegold 0 0002816F; player.setcrimegold 0 0002816C; player.setcrimegold 0 0002816B")
end

function target_resurrect() bridge.execOnSelected("resurrect 1") end
function target_heal() bridge.execOnSelected("resethealth") end
function target_kill() bridge.execOnSelected("kill") end
function target_unlock() bridge.execOnSelected("unlock") end
function target_inventory() bridge.execOnSelected("openactorcontainer 1") end
function target_clear_stolen() bridge.execOnSelected("setownership") end
function target_make_follower() bridge.execOnSelected("setrelationshiprank player 4; addfac 0005C84D 1; addfac 0005A1A4 1") end
function target_make_marriable() bridge.execOnSelected("setrelationshiprank player 4; addfac 00019809 1") end
function target_carry_weight_on()
  if not targetCarryApplied then bridge.execOnSelected("modav carryweight 5000"); targetCarryApplied = true end
end
function target_carry_weight_off()
  if targetCarryApplied then bridge.execOnSelected("modav carryweight -5000"); targetCarryApplied = false end
end
function target_restock_vendor() bridge.execOnSelected("resetinventory") end
function target_disable_on() bridge.execOnSelected("disable") end
function target_disable_off() bridge.execOnSelected("enable") end
function target_set_scale(params)
  local s = numberInRange(params.value, 0.2, 5.0, "Target scale")
  bridge.execOnSelected(string.format("setscale %.2f", s))
end

function summon_shadowmere() bridge.exec("prid 0009CCD8; enable; resurrect 1; moveto player") end
function summon_frost() bridge.exec("prid 00097E1F; enable; resurrect 1; moveto player") end
function learn_arvak() bridge.exec("player.addspell 0200C600") end

-- Custom Surface Commands & Queries ---------------------------------------------------------
function surface_exec(params)
  local cmd = tostring(params.command or ""):match("^%s*(.-)%s*$")
  if #cmd == 0 then error("Command cannot be empty.", 0) end
  if params.selected then bridge.execOnSelected(cmd) else bridge.exec(cmd) end
end

function surface_spawn_items(params)
  local qty = intInRange(params.quantity or 1, 1, 99999, "Quantity")
  local list = params.formIds
  if type(list) ~= "table" or #list == 0 then error("Provide at least one FormID.", 0) end
  for _, raw in ipairs(list) do
    local fid = tostring(raw or ""):match("^%s*(.-)%s*$")
    if not fid:match(HEX_FID) then error("Invalid FormID: " .. fid, 0) end
    bridge.execRaw("player.additem " .. fid .. " " .. tostring(qty), false)
  end
end

function surface_grant_all_skill_books()
  for _, fid in ipairs(SKILL_BOOK_IDS) do
    bridge.execRaw("player.additem " .. fid .. " 1", false)
  end
end

function surface_apply_form(params)
  local fid = tostring(params.fid or ""):match("^%s*(.-)%s*$")
  if not fid:match(HEX_FID) then error("Invalid FormID: " .. fid, 0) end
  local act = tostring(params.action or "item")
  if act == "item" then
    local qty = intInRange(params.quantity or 1, 1, 99999, "Quantity")
    bridge.execRaw("player.additem " .. fid .. " " .. tostring(qty), false)
  elseif act == "spell" then
    bridge.execRaw("player.addspell " .. fid, false)
  elseif act == "perk" then
    bridge.execRaw("player.addperk " .. fid, false)
  elseif act == "shout" then
    bridge.execRaw("player.addshout " .. fid, false)
  elseif act == "npc" then
    bridge.execRaw("player.placeatme " .. fid .. " 1", false)
  elseif act == "quest" then
    local stg = intInRange(params.stage or 100, 0, 9999, "Quest stage")
    bridge.execRaw("setstage " .. fid .. " " .. tostring(stg), false)
  else
    error("Unknown form action: " .. act, 0)
  end
end

function surface_add_perks(params)
  local list = params.formIds
  if type(list) ~= "table" or #list == 0 then error("Provide at least one perk FormID.", 0) end
  for _, raw in ipairs(list) do
    local fid = tostring(raw or ""):match("^%s*(.-)%s*$")
    if not fid:match(HEX_FID) then error("Invalid perk FormID: " .. fid, 0) end
    bridge.execRaw("player.addperk " .. fid, false)
  end
end

function surface_respec_perks(params)
  local refund = intInRange(params.refund or 0, 0, 255, "Perk points refund")
  for _, fid in ipairs(VANILLA_PERK_IDS) do
    bridge.execRaw("player.removeperk " .. fid, false)
  end
  if refund > 0 then bridge.addPerkPoints(refund) end
end

function surface_learn_spells(params)
  local list = params.formIds
  if type(list) ~= "table" or #list == 0 then error("Provide at least one spell FormID.", 0) end
  for _, raw in ipairs(list) do
    local fid = tostring(raw or ""):match("^%s*(.-)%s*$")
    if not fid:match(HEX_FID) then error("Invalid spell FormID: " .. fid, 0) end
    bridge.execRaw("player.addspell " .. fid, false)
  end
end

function surface_unlock_all_shouts()
  local cache = bridge.buildFormsCache(false)
  for _, rec in ipairs(cache) do
    if rec.kind == "Shout" then
      bridge.execRaw("player.addshout " .. rec.fid, false)
    end
  end
end

function surface_faction_peace(params)
  local fid = tostring(params.fid or ""):match("^%s*(.-)%s*$")
  if not fid:match(HEX_FID) then error("Invalid faction FormID: " .. fid, 0) end
  if params.peace then
    bridge.execRaw("player.addfac " .. fid .. " 0", false)
  else
    bridge.execRaw("player.removefac " .. fid, false)
  end
end

function surface_unlock_achievement(params)
  bridge.unlockAchievement(intInRange(params.id, 1, 75, "Achievement ID"))
end

function surface_save_waypoint(params)
  bridge.saveWaypoint(params.name)
end

function surface_tp_waypoint(params)
  bridge.teleportWaypoint(intInRange(params.index, 1, 200, "Waypoint index"))
end

function surface_clear_waypoints()
  bridge.clearWaypoints()
end

function surface_set_gmst(params)
  local name = tostring(params.name or ""):match("^%s*(.-)%s*$")
  if #name < 2 then error("Invalid GMST name.", 0) end
  if params.restore then
    bridge.restoreGMST(name)
  elseif params.kind == "int" then
    bridge.setGMSTInt(name, tonumber(params.value) or 0)
  else
    bridge.setGMSTFloat(name, tonumber(params.value) or 0.0)
  end
end

function surface_set_av(params)
  local av = tostring(params.av or ""):match("^%s*(.-)%s*$")
  if not av:match(SAFE_AV) then error("Invalid ActorValue name.", 0) end
  local val = tonumber(params.value)
  if val == nil then error("Enter a numeric value.", 0) end
  bridge.execRaw("player.setav " .. av .. " " .. tostring(val), false)
end

function surface_rollback_all()
  bridge.rollbackAll()
end

-- Read-Only Queries for Custom Surfaces -----------------------------------------------------
function query_plugins() return bridge.queryPlugins() end

function query_forms(params)
  params = params or {}
  return bridge.queryForms(params.plugin, params.kind, params.query, params.limit)
end

function query_gmsts(params)
  params = params or {}
  return bridge.queryGMSTs(params.query, params.limit)
end

function query_survival() return bridge.inspectSurvival() end

function query_waypoints() return bridge.getWaypoints() end
