# AudioSync

## Unreleased

### Improved

- **A new What's new window.** It shows the changes at a glance and opens by itself after an update.
  - Click a line to read more about it.
  - The "All versions" button takes you to the notes of any earlier version.
  - It is now on for everyone. To turn it off, untick "Show this after an update" at the bottom of the window. It then stays off.

## v1.0.1 (2026-12-19)

### Fixed

- **Switching the default device in Windows.** This now really moves the game sound.
  - Before, AudioSync could miss the switch and the sound stayed on the old device.

### Improved

- **No more background checking.** AudioSync only acts when the game reports a device change.
  - It no longer checks your devices every few seconds, so it does nothing at all the rest of the time.
  - The `/async poll` command is gone.

## v1.0.0 (2026-12-18)

### New

- **Game sound follows your computer's default audio device.** Plug in headphones, and the sound moves to them.
  - It also works when you switch to your speakers or pick another device in Windows: the game's sound restarts on the new device by itself.
  - No more `/run Sound_GameSystem_RestartSoundSystem()`.
  - Works when the game's **Output Device** (Options > Audio) is set to **System Default**.
- **Slash commands.** Type `/async` to see the current default device.
  - `/async restart` restarts the sound by hand.
  - `/async help` lists every command.
