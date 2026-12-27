# AudioSync guide

How everything works in the current version. For what changed when, see [What's new](../CHANGELOG.md).

- [How it works](#how-it-works)
- [If the sound doesn't move](#if-the-sound-doesnt-move)
- [Commands](#commands)

## How it works

When your computer's default audio device changes, or a device is added or removed, AudioSync restarts the game's
sound, so it plays on the new device. You get one line in chat. The sound is never restarted when you log in, and
nothing runs in the background.

## If the sound doesn't move

- **Check the game's output device.** **Options > Audio > Output Device** must be set to **System Default**. If you
  chose a specific device there, the game stays on that device and AudioSync does nothing.
- **Check that it's on.** Type `/async` to see the status, and `/async on` to turn it on.
- **Voice chat isn't connected yet?** The game's voice chat tells AudioSync that you switched the default device in
  Windows. Until it is connected, only adding or removing a device is noticed. `/async` tells you when this is so.
- **Game sound is off.** Then there is nothing to restart.
- **Restart it yourself** with `/async restart`.

## Commands

| Command | What it does |
|---|---|
| `/async` | Shows the status |
| `/async on` / `off` | Turns the automatic restart on or off |
| `/async restart` | Restarts the game's sound now |
| `/async quiet` | Turns the chat message on restart on or off |
| `/async debug` | Shows every device event in chat |
| `/async help` | Lists the commands |
| `/async changelog` | What's new |
| `/async whatsnew` | Opens What's new by itself after an update (on or off) |
| `/async kofi` | Buy me a coffee: shows the link to my Ko-fi page |

`/audiosync` works too.
