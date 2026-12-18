# AudioSync — project spec for AI assistants

World of Warcraft addon for **Forever** and **Retail**, one TOC and one zip
(`## Interface: 120107, 120105, 16001`). Forever is Classic-era game rules on the **modern** client, so
both clients share the modern APIs. No external libraries; plain Lua + Blizzard API. Sister addons (same
author, same patterns): BagPlanner, BetterTransmog, SpellMuter. When in doubt, do it the way BagPlanner does.

Author / credit: **Miauwware**. "Made with love by Miauwware" must stay in the TOC (`## Author`,
`## Notes`), `/async help` and the README. Repository: https://github.com/MiauwWare/AudioSync.
CurseForge project: **not created yet** (`## X-Curse-Project-ID` in the TOC; see RELEASING.md > One-time setup).

## What it does (user requirements — do not regress)

1. When the computer's **default audio output device** changes, restart the game's sound system
   (`Sound_GameSystem_RestartSoundSystem()`), so the game sound moves to the new device by itself.
2. Simple: no settings page, no minimap button, no window except What's new. Slash commands only.
3. As lightweight as possible.

## How detection works (read before touching Core.lua)

- The game has **no API or event for "the OS default device changed"**. Two sources, both in `Compat.lua`:
  - `Compat.GetSystemDefaultOutput()`: the voice chat device list (`C_VoiceChat.GetAvailableOutputDevices`)
    marks the system default (`isSystemDefault`). Main source: a different default = restart. Can be nil
    until the voice service connects.
  - `Compat.GetOutputDriverList()`: the game's sound driver names joined. Used **only** while the voice list
    is unavailable: a changed list (device added / removed) = restart.
- Triggers: `SOUND_DEVICE_UPDATE`, `VOICE_CHAT_OUTPUT_DEVICES_UPDATED`, `VOICE_CHAT_ACTIVE_OUTPUT_DEVICE_UPDATED`
  (registered at `PLAYER_LOGIN` with pcall, debounced 0.5 s), plus a safety-net `C_Timer.NewTicker`
  (`db.poll`, default 2 s, `/async poll off`). The ticker exists because it is not verified that the client fires an
  event for a default-only switch; if in-game testing shows the events always fire, the default can become 0.
- **Never restart because of an event alone**: only when the value differs from the last seen one. A restart
  itself fires device events; comparing values keeps that from looping. The first reading (login, `/async on`)
  is a baseline and never restarts.
- No automatic restart when the game's sound is off (`Sound_EnableAllSound`) or when the player picked a
  specific device in Options > Audio (`Sound_OutputDriverIndex` ≠ 0): the OS default doesn't matter then.
  `/async restart` always restarts.

## Files

| File | Responsibility |
|---|---|
| `AudioSync.toc` | Metadata, SavedVariables, clients, load order (Compat → Core → ChangelogData → Changelog). |
| `Compat.lua` | Per-client differences and every audio API call; `CreatePanelFrame`, `GetAddOnMetadata`. |
| `Core.lua` | DB defaults, event bus (`ns.RegisterEvent`), `ns.Print`, the detection + restart, slash commands. |
| `ChangelogData.lua` | **GENERATED** from `CHANGELOG.md` by `tools/make_changelog.py`. Never edit by hand. |
| `Changelog.lua` | What's new window (same as BetterTransmog's); after an update one chat line, or the window if `showWhatsNew`. |
| `tools/make_logo.py` | Logo generator (gold cat-eared speaker, blue sync arrows, purple tile). Rerun after editing; never hand-edit outputs. |
| `media/logo.tga` | 64x64 in-game icon. Shipped. `art/` (CurseForge avatar) and `tools/` are not shipped. |

## Saved data

`AudioSyncDB` (account-wide): `enabled`, `announce`, `poll`, `debug`, `showWhatsNew`, `changelogWindow`,
`lastSeenVersion`. New settings: add to `ns.DEFAULTS` (Core.lua) and a slash command.

## Slash commands

`/async` or `/audiosync` → status · `on` / `off` · `restart` · `quiet` · `poll <seconds> | off` · `debug` ·
`changelog` · `whatsnew` · `help`.

## Releasing (CurseForge + GitHub)

**Follow [RELEASING.md](RELEASING.md)**. Pushing a release tag publishes to all players: never tag or push a
release, and never push to `main`, without the user's explicit go-ahead for that version.

Changelog: `CHANGELOG.md` is the single source (CurseForge + in-game What's new via `ChangelogData.lua`),
same subset and rules as BagPlanner. New work goes under `## Unreleased`. Always run
`python tools/make_changelog.py` after editing it.

## Conventions

- Guard APIs that might not exist on this client. Language-server warnings on guarded fallbacks and on
  Blizzard globals are expected.
- No taint: insecure frames only; `Sound_GameSystem_RestartSoundSystem` is not protected.
- Chat output via `ns.Print`. Only edit inside `AudioSync/` (the AddOns folder holds third-party addons).
- Testing is manual in game (`/reload`), on **both** clients before a release (RELEASING.md step 3).
