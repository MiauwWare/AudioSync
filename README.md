# AudioSync

Game sound follows your computer's default audio device. Plug in headphones, switch to your speakers, or pick
another device in Windows, and the game's sound restarts on the new device by itself. No more
`/run Sound_GameSystem_RestartSoundSystem()`.

For this to work, set **Options > Audio > Output Device** to **System Default**. If you chose a specific
device there, the game stays on that device and AudioSync does nothing.

## Commands

| Command | What it does |
|---|---|
| `/async` | Shows the status and the current default device |
| `/async on` / `off` | Turns the automatic restart on or off |
| `/async restart` | Restarts the game's sound now |
| `/async quiet` | Turns the chat message on restart on or off |
| `/async poll <seconds>` / `off` | Sets how often to check, as a backup to the game's device events (default 2) |
| `/async debug` | Shows every device event in chat |
| `/async changelog` | What's new |
| `/async whatsnew` | Opens What's new by itself after an update (on or off) |

Works on WoW Forever and Retail. `/audiosync` works too.

Found a bug or have an idea? [Open an issue](https://github.com/MiauwWare/AudioSync/issues).

Made with love by Miauwware.
