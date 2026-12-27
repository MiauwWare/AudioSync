# AudioSync — project spec for AI assistants

World of Warcraft addon for **WoW Forever** and **Retail**, one TOC and one zip.

What holds for all of Miauwware's addons (code rules, text, testing, which skill to use) is in the `AGENTS.md` of the
AddOns folder. This file has only what is specific to AudioSync.

Repository: https://github.com/MiauwWare/AudioSync. CurseForge project **1884117**.

**Never tag or push a release, and never push to `main`, without the user's explicit go-ahead for that version** (a beta
too). The steps are in the `wow-addon-release` skill, what is special here in [RELEASING.md](RELEASING.md).

## What it does (user requirements — do not regress)

1. When the computer's **default audio output device** changes, restart the game's sound system
   (`Sound_GameSystem_RestartSoundSystem()`), so the game sound moves to the new device by itself.
2. Simple: no settings page, no minimap button, no window except What's new. Slash commands only.
3. As lightweight as possible.

## How detection works (read before touching Core.lua)

- The game has **no API that says which device is the OS default**. Verified in game (2026-12-19): the voice
  chat list (`C_VoiceChat.GetAvailableOutputDevices`) marks a fixed pseudo-device "Default System Device" as
  `isSystemDefault`; its ID and name never change on a switch, so comparing it detects nothing. Two triggers:
  - `VOICE_CHAT_OUTPUT_DEVICES_UPDATED`: fires when Windows switches the default device (verified). The event
    itself is the signal: event = restart. Exception: if the voice list wasn't available at the previous
    check (voice service just connected), it's a baseline, no restart (`Compat.HasVoiceOutputDevices`).
  - `SOUND_DEVICE_UPDATE` + `Compat.GetOutputDriverList()` (game sound driver names joined): a changed list
    (device added / removed) = restart.
- Registered at `PLAYER_LOGIN` with pcall. Trailing debounce (`DEBOUNCE`, 1 s, `C_Timer.NewTimer` reset on each
  event): one restart per burst. Login and `/async on` take a baseline and never restart.
- **No polling** (user requirement): no ticker, no `OnUpdate`. Nothing runs between events. Earlier builds had a
  safety-net ticker (`db.poll`, `/async poll`); it was removed and `db.poll` is cleared on load. Don't bring a
  ticker back without the user's say.
- **No restart loops**: device events for `QUIET_AFTER_RESTART` (3 s) after any restart are ignored, since a
  restart can fire device events itself.
- No automatic restart when the game's sound is off (`Sound_EnableAllSound`) or when the player picked a
  specific device in Options > Audio (`Sound_OutputDriverIndex` ≠ 0): the OS default doesn't matter then.
  `/async restart` always restarts.
- `Sound_GameSystem_RestartSoundSystem` is not protected (no taint).

## Files

| File | Responsibility |
|---|---|
| `AudioSync.toc` | Metadata, SavedVariables, clients, load order (Compat → Core → ChangelogData → Changelog). |
| `Compat.lua` | Per-client differences and every audio API call; `CreatePanelFrame`, `GetAddOnMetadata`. |
| `Core.lua` | DB defaults, event bus (`ns.RegisterEvent`), `ns.Print`, the detection + restart, slash commands. |

Logo (`tools/make_logo.py`): gold cat-eared speaker, blue sync arrows.

## Saved data

`AudioSyncDB` (account-wide): `enabled`, `announce`, `debug`, `showWhatsNew`, `changelogWindow`,
`lastSeenVersion`, `whatsNewTurnedOn` (`showWhatsNew` was turned on once for existing players).

## Slash commands

`/async` or `/audiosync` → status · `on` / `off` · `restart` · `quiet` · `debug` ·
`changelog` · `whatsnew` · `kofi` · `help`.
