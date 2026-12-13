# eco

Top-down battle royale for Android, built in Godot 4.3. No license key, no Epic or Unity account.

The game opens straight into the menu. The Godot splash is disabled in the Android export preset.

## Anti-cheat

Save files are signed with a checksum. Changing coins, unlocks or pass level in a file editor
is detected and the save is reset to safe values. Runtime guards also clamp movement speed,
damage per hit, aim vector, weapon index, fire rate, health and shield. Flag shown in the menu.

## Registration

First launch asks for a nickname and a 4–8 digit PIN. The profile is stored locally in the save
file; the Profile screen shows the name and match stats. There is no online server.

## Menu

- **ИГРАТЬ** — starts a match against 9 bots, shrinking ring, loot, shield and medkits.
- **МАГАЗИН** — skins, swords and emotes. Buy and equip with ECO coins.
- **ПАСС** — 10 levels, XP from matches, claimable rewards.
- **БАЛАНС** — weapon damage, cooldown and range table.
- **НАСТРОЙКИ** — FPS, sensitivity, quality.
- **УПРАВЛЕНИЕ** — joystick size, opacity, sensitivity, button offsets.

## ECO coins

Awarded by placement: 1st 300, 2nd 220, 3rd 160, 4th 120, 5th 90, 6–10 60, lower 25.
First launch gives 150 ECO. Progress is saved in `user://eco_save.json`.

## Controls

Left side of the screen — movement joystick. Right side — aiming and shooting.
Buttons: СМЕНА (swap weapon), ЛОТ (pick up), ЭМОЦИЯ (emote).

## APK build

GitHub Actions installs Godot 4.3 and the export templates, then exports `eco.apk`.
The file appears in the `eco-apk` artifact and in release `eco-1.0`. No secrets are needed.
