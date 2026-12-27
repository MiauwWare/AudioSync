# Releasing AudioSync

The steps are the same for all of Miauwware's addons: the `wow-addon-release` skill. This file has what is special about
AudioSync.

| | |
|---|---|
| Repository | https://github.com/MiauwWare/AudioSync |
| CurseForge project | 1884117 |
| Games | WoW Forever and Retail, one zip |

## Test in the game

On top of the checks for every addon, which are in the skill. First set Options > Audio > Output Device to **System
Default**.

- [ ] `/async` shows the status.
- [ ] `/async debug`, then change the default output device in Windows (sound settings, or plug in a headset): one *sound
      restarted* line, and the game sound now plays on the new device. Switch back: same. No restart at login and no
      repeated restarts.
- [ ] Unplug the current default device: the sound moves to the next one.
- [ ] Choose a specific device under Output Device: switching in Windows no longer restarts the sound.
- [ ] `/async off`: switching does nothing; `/async on`: it works again. `/async restart` always restarts.
- [ ] With `/async debug` on, a Windows default-only switch (both devices stay plugged in) shows
      `VOICE_CHAT_OUTPUT_DEVICES_UPDATED` and one restart; no restart from zoning, `/reload` or login.

## Pictures

How each picture in the What's new window was made, so that the next one is quick:

*(none yet)*
