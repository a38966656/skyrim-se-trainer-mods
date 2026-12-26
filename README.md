# Skyrim Special Edition / AE Trainer & Cheat Table (1.6.1170 | 888 Features | No SKSE)

A **Windows PC trainer, mod package, and 888-feature Cheat Engine table (`.CT`) for The Elder Scrolls V: Skyrim Special Edition & Anniversary Edition (Steam `1.6.1170.0`)** — working **100% without SKSE, without Address Library, and without `.esp` plugins**.

Includes a **Live Mod Item Browser** that scans your active `.esm / .esp / .esl` load order directly in memory, a zero-SKSE **Achievement Enabler** (clears the `[M]` modded save flag), **Free Crafting**, **Unlimited Multi-Enchantments**, a **3,619 GMST Engine Settings Editor**, **Survival Mode Decoupling**, and **all 273 Skill, Vampire Lord, and Werewolf Perks**.

[![Skyrim Special Edition and Anniversary Edition 1.6.1170 zero-SKSE trainer and 888-feature Cheat Engine table banner](assets/banner.jpg)](https://youtu.be/ol3rsYw3TXY)

- **Watch Live Demo:** [Stacking 10+ Enchantments on a Lv.1 Iron Dagger in Skyrim (No SKSE) (YouTube)](https://youtu.be/ol3rsYw3TXY)
- **Official Skyrim SE Mod Page (Hexinton Mod):** https://hexinton.com/mods/83fdfb40-876d-4061-9140-b8dab9e5556b
- **Hexinton Mod Home:** https://www.hexinton.com
- **Direct `.CT` Download (Releases):** [Download Skyrim_SE_AE_Cheat_Table_888_Features.CT (v3.0.0)](../../releases)
- **Discord Support & Mod Requests:** https://discord.gg/fpJQhEbtHB
- **Supported Game:** [Skyrim Special Edition on Steam (AppID 489830)](https://store.steampowered.com/app/489830/The_Elder_Scrolls_V_Skyrim_Special_Edition/)

---

## Table of Contents

- [Compatibility Matrix](#compatibility-matrix)
- [Features Overview](#features-overview)
- [Installation and Usage](#installation-and-usage)
- [Documentation](#documentation)
- [Frequently Asked Questions](#frequently-asked-questions)
- [Official Trainer Packages](#official-trainer-packages)

---

## Compatibility Matrix

| Property | Supported Configuration |
|---|---|
| **Game Title** | The Elder Scrolls V: Skyrim Special Edition & Anniversary Edition |
| **Platform / Store** | Steam PC (`AppID 489830`) |
| **Tested Executable** | `SkyrimSE.exe` `1.6.1170.0` (64-bit) |
| **SKSE Required?** | No (0 SKSE / 0 Address Library / 0 `.esp` plugins) |
| **Mod Load Order Support** | Reads all loaded vanilla, DLC, Creation Club, and `.esm / .esp / .esl` mods live |
| **Cheat Engine Version** | Cheat Engine `7.4` / `7.5` (for standalone `.CT`), or zero-setup via [Hexinton Mod](https://www.hexinton.com) |

---

## Features Overview

| Category | Highlights | Details |
|---|---|---|
| **Global Engine Tools** | **Live Mod Item Browser** | Browse and spawn items, spells, perks, shouts, NPCs, and quests from vanilla, DLC, Creation Club, and **any loaded `.esm / .esp / .esl` mod**. |
| **Global Engine Tools** | **3,619 GMST Editor & Rollback** | Search and edit live game settings (`GameSettingCollection`) with one-click session rollback. |
| **Zero-SKSE Memory Patches** | **Achievement Enabler** | Re-enable Steam Achievements on modded saves and clear the `[M]` flag without SKSE. |
| **Zero-SKSE Memory Patches** | **Free Crafting & Unlimited Enchantments** | Craft at any forge, workbench, or smelter with zero materials and stack `3+` enchantments on a single item. |
| **Combat & Resources** | **God Mode, One-Hit Kill, Infinite Resources** | Native `TGM`/`TIM`, damage multipliers (`2x–10x`), infinite Health/Magicka/Stamina/Weapon Charge, zero shout cooldown, unbreakable lockpicks. |
| **Progression & Perks** | **All 20 Perk Trees (273 Ranks) & XP Multipliers** | All 18 vanilla skill trees (`180` perks / `251` ranks) + Vampire Lord (`11`) + Werewolf (`11`), universal Skill XP (`2x–50x`), full perk respec. |
| **Survival Mode (AE)** | **Independent Survival Toggles** | Freeze Cold, Hunger, or Exhaustion individually, unlock Fast Travel, and restore `+300` carry weight without `.esp` mods. |
| **Quest & Save Rescue** | **Softlock Fixes** | Fix *Blood on the Ice (MS11)*, skip Thieves Guild radiant grind, unlock Castle Volkihar gate, clear all 9 Hold bounties, summon lost companions. |
| **Items, Spells & Shouts** | **Complete Spawners** | 18 full armor sets, 27 shouts, 111 playable spells, 90 skill books, Daedric artifacts, Dragon Priest masks, Black Books. |
| **Achievements & World** | **75 Steam Achievements & 41+ Teleports** | Unlock any of all 75 official Steam achievements, reveal map markers, control weather/time, and toggle peace with 13 factions. |

---

## Installation and Usage

### Method 1 — Hexinton Mod Desktop App (Auto-Updated)
1. Download the **[Skyrim SE Trainer on Hexinton Mod](https://hexinton.com/mods/83fdfb40-876d-4061-9140-b8dab9e5556b)** for Windows PC.
2. Select **The Elder Scrolls V: Skyrim Special Edition** and click **Play**.
3. Toggle cheats, search modded items, and adjust multipliers live without installing SKSE or Cheat Engine.

### Method 2 — Standalone Cheat Engine Table (`.CT`)
1. Download `Skyrim_SE_AE_Cheat_Table_888_Features.CT` from [`tables/`](tables/Skyrim_SE_AE_Cheat_Table_888_Features.CT) or [Releases](../../releases).
2. Launch Skyrim Special Edition (`1.6.1170.0`) and load into your save (unpaused in the game world).
3. Open the `.CT` file in Cheat Engine 7.4 or 7.5 and check **One-Click Start Trainer** under `[0] One-Click Start and Global Engine Tools`.

---

## Documentation

Detailed technical breakdowns and troubleshooting hosted directly in this repository:

- [Zero-SKSE Features Deep Dive (1.6.1170)](docs/skse-free-features.md) — How the Live Mod Item Browser, Achievement Enabler, 3,619 GMST Editor, Survival Mode Decoupling, and Quest Softlock Rescue Kit work without SKSE or `.esp` files.
- [Troubleshooting Guide](docs/troubleshooting.md) — Fixing paused-screen timeouts, version checks, achievement flags, and safe session rollbacks.
- [Changelog](CHANGELOG.md) — Version history across `.CT` and Hexinton Mod packages.

---

## Frequently Asked Questions

### Does this Skyrim SE trainer require SKSE or Address Library?
No. All memory patches, main-thread console execution, and live `TESDataHandler` scanning work natively on vanilla Steam `SkyrimSE.exe` (`1.6.1170.0`) with **zero SKSE** and **zero `.esp` plugins**.

### Will it work with my existing Nexus Mods or Creation Club load order?
Yes. The built-in **Live Mod Item Browser** reads your active load order directly from game memory, so any armor, weapon, or spell added by `.esm / .esp / .esl` mods can be searched and spawned immediately.

### Does using it disable Steam Achievements?
Enable **Achievement Enabler** under `[1] Native Memory Patches` first to keep Steam Achievements active while using cheats, mods, or console commands.

---

## Official Trainer Packages

- [`packages/skyrimse.studio/package.json`](packages/skyrimse.studio/package.json)
- [`packages/skyrimse.adventure-kit/package.json`](packages/skyrimse.adventure-kit/package.json)
- [`packages/skyrimse.supplies-kit/package.json`](packages/skyrimse.supplies-kit/package.json)
