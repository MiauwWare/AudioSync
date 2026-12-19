# AudioSync

## v1.0.1 (2026-12-19)

### Fixed

- **Switching the default device in Windows now really moves the game sound.** Before, AudioSync could miss the switch and the sound stayed on the old device.

### Improved

- **No more background checking.** AudioSync no longer checks your devices every few seconds: it only acts when the game reports a device change, so it does nothing at all the rest of the time. The `/async poll` command is gone.

## v1.0.0 (2026-12-18)

### New

- **Game sound follows your computer's default audio device.** Plug in headphones, switch to your speakers, or pick another device in Windows, and the game's sound restarts on the new device by itself. No more `/run Sound_GameSystem_RestartSoundSystem()`.
- Works when the game's **Output Device** (Options > Audio) is set to **System Default**.
- `/async` shows the current default device; `/async restart` restarts the sound by hand; `/async help` lists every command.
