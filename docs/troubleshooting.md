# Skyrim SE / AE Trainer & Cheat Table Troubleshooting

Quick fixes for common issues when using the `Skyrim_SE_AE_Cheat_Table_888_Features.CT` table or the [Hexinton Mod](https://www.hexinton.com) Skyrim SE packages.

---

## "Main-thread command timed out (is game paused on a non-updating screen?)"

This happens when a command (`player.additem`, teleport, perk unlock, etc.) is triggered while Skyrim is paused on the ESC menu, main title screen, loading screen, or Cheat Engine is covering a frozen window.

**Fix:**
1. Alt-Tab back into Skyrim or run in Borderless Windowed mode.
2. Close the ESC pause menu so your character is standing live in the game world.
3. Re-toggle the option — commands execute immediately on the next game frame.

---

## "Failed to scan/allocate engine bridge (verify SkyrimSE.exe 1.6.1170)"

1. Verify your Steam installation is updated to **`SkyrimSE.exe` `1.6.1170.0`** (right-click `SkyrimSE.exe` -> Properties -> Details -> File version).
2. Older `1.5.97` downgraded builds and GOG `1.6.1179` builds use different binary offsets than Steam `1.6.1170.0`.
3. If you ran Cheat Engine manually, make sure Cheat Engine is `7.4` or `7.5` (64-bit) and attach after reaching the main menu or loaded save.

---

## Steam Achievements Not Unlocking After Using Console/Mods

1. Enable **Achievement Enabler** under `[1] Native Memory Patches` **before** saving or running console commands.
2. If your save already carries the `[M]` modded tag, keep **Achievement Enabler** active while loading that save so Steam tracks new unlocks properly.

---

## Reverting Edited GMSTs or Survival Mode Tweaks

Run **Clean Rollback All Session Changes (Restore GMSTs & Survival Globals)** under `[0] One-Click Start and Global Engine Tools`. Since memory edits and GMST tweaks are runtime-only, restarting `SkyrimSE.exe` also returns all memory patches to vanilla defaults.

---

## Need Help or Want to Request a Feature?

Join Discord: https://discord.gg/fpJQhEbtHB

Back to [README](../README.md) | [Zero-SKSE Features Deep Dive](skse-free-features.md) | [Changelog](../CHANGELOG.md)
