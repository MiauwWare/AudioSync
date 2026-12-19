# Releasing AudioSync

How to publish a new version to CurseForge (and GitHub Releases). Written for both humans and AI
assistants: follow the steps in order.

Publishing is automatic once a version tag is pushed: the GitHub Action in
`.github/workflows/release.yml` checks the changelog, the TOC and the CurseForge setup, then runs the
[BigWigsMods packager](https://github.com/BigWigsMods/packager), which zips the addon, uploads it to
CurseForge for **WoW Forever and Retail** (one file, tagged with every client on the TOC's
`## Interface:` line) and creates a GitHub release.

- Repository: https://github.com/MiauwWare/AudioSync
- CurseForge project id: **1884117** (`## X-Curse-Project-ID` in `AudioSync.toc`).
  A version tag uploads there.

> **AI assistants:** pushing a tag publishes to every player. Never create or push a release tag, and never
> push to `main`, without the user's explicit go-ahead for that specific version. Prepare everything (steps
> 1–4), show the user what will be released, and ask before step 5.

---

## Quick reference

```sh
# on main, everything for the release merged and tested
#  CHANGELOG.md: rename "## Unreleased" to "## v1.0.0 (2026-12-24)"
python tools/make_changelog.py            # regenerate ChangelogData.lua
python tools/make_changelog.py --check    # must print nothing and exit 0
git add -A
git commit -m "Release v1.0.0"
git tag -a v1.0.0 -m "v1.0.0"
git push origin main
git push origin v1.0.0                    # this starts the release
```

---

## 1. Pick the version number

Tags look like `vMAJOR.MINOR.PATCH`, e.g. `v1.2.0`. The tag becomes the version players see in game
(`## Version: @project-version@` is filled in from the tag when the addon is packaged).

| Change | Bump | Example |
|---|---|---|
| Bug fixes only | PATCH | `v1.1.0` → `v1.1.1` |
| New features, nothing removed | MINOR | `v1.1.1` → `v1.2.0` |
| Breaking change (settings reset, removed feature) | MAJOR | `v1.2.0` → `v2.0.0` |

Never reuse a version that was already published. Existing tags: `git tag`.

**Test builds:** a tag containing `beta` (e.g. `v1.2.0-beta1`) is uploaded to CurseForge as a *beta*
file. Tags containing `-alpha` are **not** published (the workflow skips them).

## 2. Get the code onto `main`

```sh
git checkout main
git pull
git merge <feature-branch>
```

## 3. Test in game

Test on **both** clients: `_forever_/Interface/AddOns/AudioSync` and `_retail_/Interface/AddOns/AudioSync`
(on Forever: `switch-addons.ps1 -Mode Dev`; on Retail copy or link the folder: `mklink /J`). `/async help`
prints which client the addon thinks it is on. Set Options > Audio > Output Device to **System Default**.
`/reload`, and check at least:

- [ ] No Lua errors on login or `/reload` (turn on `/console scriptErrors 1`).
- [ ] `/async` shows the status.
- [ ] `/async debug`, then change the default output device in Windows (sound settings, or plug in a
      headset): one *sound restarted* line, and the game sound now plays on the new device. Switch back:
      same. No restart at login and no repeated restarts.
- [ ] Unplug the current default device: the sound moves to the next one.
- [ ] Choose a specific device under Output Device: switching in Windows no longer restarts the sound.
- [ ] `/async off`: switching does nothing; `/async on`: it works again. `/async restart` always restarts.
- [ ] With `/async debug` on, a Windows default-only switch (both devices stay plugged in) shows
      `VOICE_CHAT_OUTPUT_DEVICES_UPDATED` and one restart; no restart from zoning, `/reload` or login.
- [ ] `/async changelog` shows the new notes correctly.
- [ ] Anything specific to the changes in this release.

## 4. Update the changelog

`CHANGELOG.md` is the **only** place release notes are written. It is shown on CurseForge *and* in the
in-game What's new window (through the generated `ChangelogData.lua`).

1. Rename the `## Unreleased` heading to the version and today's date: `## v1.2.0 (2026-12-24)`. It must
   match the tag **exactly** (including the `v`, and `-beta1` for a beta).
2. Write for players: short, what changed for *them*, under `### New`, `### Improved`, `### Fixed` or
   `### Removed`. Supported formatting: `-` bullets (indent 2 spaces to nest), paragraphs, `**bold**`, `` `code` ``.
3. Regenerate and verify:

   ```sh
   python tools/make_changelog.py
   python tools/make_changelog.py --check
   ```

4. Commit (`git commit -m "Release v1.2.0"`).

## 5. Tag and push (this publishes)

```sh
git tag -a v1.2.0 -m "v1.2.0"
git push origin main
git push origin v1.2.0
```

Push the tag by name. `git push --follow-tags` only pushes *annotated* tags, so a plain `git tag v1.2.0`
would never reach GitHub, and nothing would be published.

## 6. Check that it went out

1. GitHub → **Actions** → the *Release* run for the tag must be green (`gh run watch`).
2. CurseForge project → **Files**: the new file, with game versions for **both** WoW Forever and Retail.
   Files can take a few minutes to be approved and appear.
3. GitHub → **Releases**: a release for the tag with the zip.

After the release, new work goes under a fresh `## Unreleased` heading at the top of `CHANGELOG.md`.

---

## Troubleshooting

**"Check in-game changelog" failed.** *ChangelogData.lua is out of date*: run `python tools/make_changelog.py`,
commit. *newest heading is ... but the release tag is ...*: fix the heading, regenerate, commit. Then move the
tag to the fixed commit (nothing was published, so this is safe):

```sh
git tag -d v1.2.0
git push origin :refs/tags/v1.2.0
git tag -a v1.2.0 -m "v1.2.0"
git push origin main
git push origin v1.2.0
```

**"Check supported clients in TOC" failed.** The `## Interface:` line lost its Forever (16xxx) or Retail
(12xxxx) number. Put it back.

**"Check CurseForge setup" failed.** `AudioSync.toc` has no `## X-Curse-Project-ID: <id>` line, or the
repository secret `CF_API_KEY` is missing. See One-time setup, then move the tag as above.

**Packager failed uploading to CurseForge.** Usually the API token: create a new one and update the repository
secret `CF_API_KEY`, then re-run the failed job.

**A broken version went out.** Don't delete or reuse the version: fix it and release the next patch version.

---

## Supported clients

One TOC, one zip. `AudioSync.toc` lists every client on one line:

```
## Interface: 120107, 120105, 16001
```

| Number | Client |
|---|---|
| `12xxxx` | Retail (Midnight) |
| `16xxx` | WoW Forever |

**When a client patches**, its interface number changes and players there see the addon as *out of date*
until a release carries the new number (`/dump select(4, GetBuildInfo())` in game). Add it to the line, test,
and release a patch version.

## One-time setup

Done (project 1884117, secret `CF_API_KEY` set). Kept for reference, e.g. when the token expires:

1. Create the CurseForge project (World of Warcraft → Addons, category *Audio & Video*; avatar: `art/logo.png`;
   description: the README). Put its id in `AudioSync.toc`: `## X-Curse-Project-ID: <id>`, and in this file
   and CLAUDE.md.
2. Create a CurseForge API token: https://legacy.curseforge.com/account/api-tokens (the token the other
   Miauwware addons use works too).
3. In the GitHub repository: Settings → Secrets and variables → Actions → new secret `CF_API_KEY` with that token
   (or `gh secret set CF_API_KEY -R MiauwWare/AudioSync` and paste it).
4. `.pkgmeta` controls the zip: files in its `ignore` list (docs, `tools/`, `art/`, `.github/`) are not shipped.
