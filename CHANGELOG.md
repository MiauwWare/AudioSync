# AudioSync

## v1.0.0 (2026-12-18)

### New

- **Game sound follows your computer's default audio device.** Plug in headphones, switch to your speakers, or pick another device in Windows, and the game's sound restarts on the new device by itself. No more `/run Sound_GameSystem_RestartSoundSystem()`.
- Works when the game's **Output Device** (Options > Audio) is set to **System Default**.
- `/async` shows the current default device; `/async restart` restarts the sound by hand; `/async help` lists every command.
