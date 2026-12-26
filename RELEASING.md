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

> **AI assistants:** pushing a tag publishes to every player (a beta tag: to every tester). Never create or push a release tag, and never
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

**Beta versions** (`v1.1.0-beta1`) only go to testers: see [Beta versions for testers](#beta-versions-for-testers).
Any other tag name fails the release, and tags containing `-alpha` are skipped.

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
   **Make it look nice, every release** (also for a beta):
   - Every note under New has a fitting icon in `tools/whats_new_icons.json` (`"note-name-with-dashes": <icon file ID>`;
     `--check` fails without one).
   - Everything new that is nice to see gets a picture: `media/whats-new/<note-name-with-dashes>.jpg`, 1024x512 or 512x256.
     Take a screenshot in game of just that feature, with nothing private (names, chat) in view, and cut it to twice as wide as
     high. Keep the list below up to date, so the next one is quick. If this addon gets many pictures, copy BetterTransmog's
     `tools/WhatsNewShots.lua` (takes them by itself) and `tools/whats_new_pictures.py` (cuts them).
   - How each picture was made: *(none yet)*
   - `python tools/make_changelog.py` lists the New notes that have no picture. New pictures show in game after a full restart.
3. Regenerate and verify:

   ```sh
   python tools/make_changelog.py
   python tools/make_changelog.py --check
   ```

4. If something works differently now, update `docs/GUIDE.md`. The README only changes for a big new feature.
5. Commit (`git commit -m "Release v1.2.0"`).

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

## Beta versions for testers

A beta is a real upload to CurseForge, but only players who chose beta versions for this addon get it.
Everyone else stays on the last stable version. Use it for anything you want tested before it goes out.

**1. Publish a beta.** Commit the work with its notes under `## Unreleased`. Leave that heading as it is: the
workflow puts the beta's name there in the zip. Then:

```sh
python tools/make_changelog.py            # regenerate ChangelogData.lua, commit it if it changed
python tools/make_changelog.py --check    # must print nothing and exit 0
git push origin main
git tag -a v1.1.0-beta1 -m "v1.1.0-beta1"
git push origin v1.1.0-beta1
```

The number is the version it will become, plus `-beta1`. A beta can also be tagged on a feature branch that
is not merged yet (push the branch instead of `main`).

**2. Testers find something.** Fix it, commit, and tag `v1.1.0-beta2`, then `-beta3`, ... Never move or reuse a
beta tag. There is no need for a stable patch version.

**3. All good: release it.** Follow the normal steps from step 4: rename `## Unreleased` to
`## v1.1.0 (date)`, commit, tag `v1.1.0`. The notes cover everything since the last stable version. Testers
get it too, because it is newer than the last beta. Don't change the beta's file type to *Release* on the
website instead: players would then have a version called `-beta2`.

**A stable fix while a beta is running.** `main` then has unreleased work, so start from the last stable tag:

```sh
git checkout -b hotfix v1.0.1
# fix it, add "## v1.0.2 (date)" at the top of CHANGELOG.md, run tools/make_changelog.py, commit
git tag -a v1.0.2 -m "v1.0.2"
git push origin hotfix v1.0.2
git checkout main
git merge hotfix                          # keep "## Unreleased" above "## v1.0.2", run make_changelog.py
```

Then publish a new beta: the fix is now the newest file, so testers may have been moved to it.

**What testers do** (once per addon):

- CurseForge app: My Addons, open the addon's menu, set its release type to **Beta**, then update.
- WowUp: right-click the addon > **Channel** > **Beta**.
- By hand: the zip of the *Pre-release* on the GitHub releases page.

In game, the What's new window (All versions > "Installed:") shows which beta they run. Ask for it in every report.
To go back, set it to Release/Stable and reinstall. A beta can change saved settings, so a tester who wants to
be safe first copies the game's `WTF` folder.

---

## Troubleshooting

**"Check tag name" failed.** The tag is not `vX.Y.Z` or `vX.Y.Z-beta1`. Nothing was published: delete it
(`git tag -d <tag>`, `git push origin :refs/tags/<tag>`) and push the right one.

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
4. `.pkgmeta` controls the zip: files in its `ignore` list (developer docs, `docs/`, `tools/`, `art/`, `.github/`) are not shipped.
