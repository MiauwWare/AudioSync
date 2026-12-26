# AudioSync — project spec for AI assistants

World of Warcraft addon for **Forever** and **Retail**, one TOC and one zip
(`## Interface: 120107, 120105, 16001`). Forever is Classic-era game rules on the **modern** client, so
both clients share the modern APIs. No external libraries; plain Lua + Blizzard API. Sister addons (same
author, same patterns): BagPlanner, BetterTransmog, SpellMuter. When in doubt, do it the way BagPlanner does.

Author / credit: **Miauwware**. "Made with love by Miauwware" must stay in the TOC (`## Author`,
`## Notes`), `/async help` and the README. Repository: https://github.com/MiauwWare/AudioSync.
CurseForge project id **1884117** (`## X-Curse-Project-ID` in the TOC): a pushed version tag uploads there.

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

## Files

| File | Responsibility |
|---|---|
| `AudioSync.toc` | Metadata, SavedVariables, clients, load order (Compat → Core → ChangelogData → Changelog). |
| `Compat.lua` | Per-client differences and every audio API call; `CreatePanelFrame`, `GetAddOnMetadata`. |
| `Core.lua` | DB defaults, event bus (`ns.RegisterEvent`), `ns.Print`, the detection + restart, slash commands. |
| `ChangelogData.lua` | **GENERATED** from `CHANGELOG.md` by `tools/make_changelog.py`. Never edit by hand. |
| `Changelog.lua` | What's new window: one line per change, details (and picture) on click, everything since the player's last version merged after an update; "All versions" is one flat list, newest first; the same file in all of Miauwware's addons except `COMMAND`; after an update it opens once, or one chat line if `showWhatsNew` is off (default on). |
| `README.md` | Short on purpose: what it is, how to start, links. Only changes for a big new feature. Not the place for details. |
| `docs/GUIDE.md` | How every feature, command and setting works **now**. Update it when behavior changes. Not shipped. |
| `tools/make_logo.py` | Logo generator (gold cat-eared speaker, blue sync arrows, purple tile). Rerun after editing; never hand-edit outputs. |
| `media/logo.tga` | 64x64 in-game icon. Shipped. `art/` (CurseForge avatar) and `tools/` are not shipped. |

## Saved data

`AudioSyncDB` (account-wide): `enabled`, `announce`, `debug`, `showWhatsNew`, `changelogWindow`,
`lastSeenVersion`, `whatsNewTurnedOn` (`showWhatsNew` was turned on once for existing players). New settings: add to `ns.DEFAULTS` (Core.lua) and a slash command.

## Slash commands

`/async` or `/audiosync` → status · `on` / `off` · `restart` · `quiet` · `debug` ·
`changelog` · `whatsnew` · `help`.

## Releasing (CurseForge + GitHub)

**Follow [RELEASING.md](RELEASING.md)**. Pushing a release tag publishes to all players: never tag or push a
release, and never push to `main`, without the user's explicit go-ahead for that version. Beta tags (`vX.Y.Z-beta1`)
go to testers only (RELEASING.md > Beta versions for testers) and need the same go-ahead.

Changelog: `CHANGELOG.md` is the single source (CurseForge + in-game What's new via `ChangelogData.lua`),
same subset and rules as BagPlanner. New work goes under `## Unreleased`. Always run
`python tools/make_changelog.py` after editing it.

**Make it look as nice as it can (user requirement, for every note and every release):** every note under New has a fitting icon
in `tools/whats_new_icons.json`, not the same one as its neighbors (`make_changelog.py --check` fails without one). **Before a
release or a beta**, go through all its notes: wherever a player would like to see it, the note gets a picture (the script lists the
New notes without one). Bring the way the screenshots are made up to date first: what to show and how is written down in
RELEASING.md > Update the changelog. Look at every picture before it goes out.

Each note is one line in the window: `- **Name.** One short sentence.` Everything after that sentence, and nested
bullets, show when the player opens the line; end them with `Where: ...`. Pictures are optional:
`media/whats-new/<name-in-lower-case-with-dashes>.jpg`, 512x256 or 1024x512; icons for new features: `tools/whats_new_icons.json`.
The script adds the picture links below the notes in `CHANGELOG.md` itself; never write them by hand, and never move or
rename a released picture in `media/whats-new/` (CurseForge loads them from the main branch).

## Conventions

- Guard APIs that might not exist on this client. Language-server warnings on guarded fallbacks and on
  Blizzard globals are expected.
- No taint: insecure frames only; `Sound_GameSystem_RestartSoundSystem` is not protected.
- Chat output via `ns.Print`. Only edit inside `AudioSync/` (the AddOns folder holds third-party addons).
- Testing is manual in game (`/reload`), on **both** clients before a release (RELEASING.md step 3).
