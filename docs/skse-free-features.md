# Skyrim SE / AE (1.6.1170) Zero-SKSE Features Deep Dive

This guide explains the engine-level features inside the **888-feature Skyrim Special Edition / Anniversary Edition trainer and `.CT` table** that work on `SkyrimSE.exe` (`1.6.1170.0`) without SKSE, Address Library, or `.esp` plugins.

---

## 1. Live Mod Item Browser (`.esm` / `.esp` / `.esl` Aware)

Traditional cheat tables only hardcode vanilla FormIDs. If you install custom armor, weapons, spells, or Creation Club packs, hardcoded tables cannot see them.

The **Global Mod-Aware Form Search** reads `TESDataHandler` directly from live game memory after you load a save:
- Dynamically resolves exact load-order FormIDs (including `FE xxx` light `.esl` plugins).
- Searches across **20,000+ vanilla, DLC, Creation Club, and custom mod forms**: Weapons, Armor, Potions/Food, Books, Ingredients, Spells, Perks, Shouts, NPCs, and Quests.
- Spawns selected items or teaches spells safely through the main-thread command bridge.

---

## 2. Native Memory Patches (Zero SKSE)

Under `[1] Native Memory Patches`:
- **Achievement Enabler**: Clears the modded `[M]` save restriction and keeps Steam Achievements active on `1.6.1170.0` without needing SSE Engine Fixes or SKSE.
- **Free Crafting**: Craft weapons, armor, tempering upgrades, and smelter recipes with zero required materials.
- **Unlimited Multi-Enchantments**: Bypass the vanilla 1-enchantment / 2-enchantment cap at Arcane Enchanters to stack `3+` enchantments on one item.
- **Unbreakable Lockpicks & Infinite Weapon Charge**: Native memory hooks that do not touch save-file scripts.

---

## 3. Live Engine GMST Search & Editor (`3,619` Settings + Rollback)

Skyrim's `GameSettingCollection` holds `3,619` live engine variables controlling vendor prices, carry weight per stamina, pickpocket cap, training sessions per level, fall damage, and combat scaling.

- Search any GMST by name (for example `fBarterMax`, `fPickPocketMaxChance`, `iDaysToRespawnVendor`).
- Edit float/int values live without creating an `.esp` patch.
- Click **Clean Rollback All Session Changes** at any time to restore every edited GMST and Survival global back to its original value.

---

## 4. Anniversary Edition Survival Mode Decoupling (Zero `.esp`)

Most players enjoy parts of Creation Club Survival Mode while hating specific penalties. Instead of installing `.esp` rebalance mods that conflict with load orders, toggle each mechanic independently:
- Freeze **Cold**, **Hunger**, or **Exhaustion** individually
- Re-enable **Fast Travel** while keeping Survival Mode active
- Restore the `+300` carry weight penalty removed by Survival Mode

---

## 5. Quest & Save Softlock Rescue Kit

Built-in one-click fixes for classic Skyrim bugs:
- **Blood on the Ice (`MS11`)** quest progression rescue
- **Castle Volkihar** locked gate bypass
- **Thieves Guild** radiant grind shortcuts
- Clear bounties across all **9 Holds**
- Summon missing followers or reset stuck NPC AI

---

## 6. Complete Perk Trees (20 Trees / 273 Ranks) & 75 Steam Achievements

- All **18 vanilla skill trees** (`180` perks / `251` ranks)
- **Vampire Lord** (`11` perks) and **Werewolf** (`11` perks)
- Universal Skill XP Multipliers (`2x–50x`) and clean perk respec
- Direct triggers for all **75 official Steam Achievements**

---

Back to [README](../README.md) | [Troubleshooting](troubleshooting.md) | [Changelog](../CHANGELOG.md)
