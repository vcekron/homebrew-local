# vcekron/local

Personal Homebrew tap for three kinds of casks:

- **Tracked casks** that `homebrew/cask` disabled on 2026-09-01 because the apps are not signed/notarized (`fails_gatekeeper_check`). They are kept current automatically.
- **Frozen casks** pinned to one version.
- **Patched casks** built from my own forks.

## Casks

| Cask | Kind | Notes |
|------|------|-------|
| `ghostty-qtfocus` | patched | Ghostty from [vcekron/ghostty](https://github.com/vcekron/ghostty): hiding the quick terminal restores focus to the most recently active app instead of the one active when it was shown. See below. |
| `aegisub` | tracked | Notarized since 3.5.0 (arm64 build), so no quarantine removal; still disabled in `homebrew/cask`. |
| `mpv-app` | tracked | Own cask (not a `homebrew/cask` copy): official ad-hoc-signed builds from [mpv-player/mpv releases](https://github.com/mpv-player/mpv/releases), replacing `stolendata-mpv`. Named `mpv-app` because the `mpv` token clashes with the `homebrew/core` formula. See below. |
| `mumble` | tracked | Unsigned upstream. |
| `syncplay` | tracked | Unsigned upstream. |
| `xld` | tracked | Unsigned upstream. |
| `vcekron-transmission-4-1-3` | frozen | Transmission 4.0.6 shipped a tracker-announce bug and was banned by many private trackers ([transmission#7083](https://github.com/transmission/transmission/issues/7083)). Pinned so a future bad release cannot arrive via `brew upgrade`. |

---

## Installation

```bash
brew tap vcekron/local
brew trust vcekron/local
brew install --cask vcekron/local/<cask>
```

Always use the fully-qualified name for the first install: tracked casks share their token with the disabled `homebrew/cask` originals. Homebrew records the tap a cask was installed from, so `brew upgrade` (and `brewup`) follow this tap afterwards.

To move an app installed from `homebrew/cask` to this tap:

```bash
brew uninstall --cask <cask>
brew install --cask vcekron/local/<cask>
```

---

## Tracked casks

Each file is a copy of the upstream `homebrew/cask` file with these changes:

- `disable!` removed.
- `auto_updates true` removed, so `brew outdated` reports new versions.
- For apps that are not notarized, a `postflight_steps` block that removes `com.apple.quarantine` from the installed app. **This bypasses Gatekeeper for that app**: macOS will not check its signature on first launch. Check with `spctl -a -vv /Applications/<App>.app`; if an app becomes notarized upstream, drop the block.
- If upstream changes its download file names, the bump fails and the cask's `url` needs a manual fix.

The upstream `livecheck` block is kept unchanged; it is how new versions are found.

**Automatic updates** (`.github/workflows/autobump.yml`) run daily at 05:17 UTC and on demand (Actions → autobump → Run workflow). For each cask that livecheck reports as outdated, the workflow runs `brew bump-cask-pr --write-only --commit`, audits the result with `brew audit --cask --strict --online`, and pushes passing bumps straight to `main`. A cask that fails to bump or audit is skipped and the run is marked failed, which triggers a GitHub email. A cask whose livecheck errors (e.g. upstream site changed) also fails the run; `brew livecheck` itself exits 0 in that case, so the workflow reads the `"status": "error"` entries from its JSON. Livecheck is retried up to three times, two minutes apart, before an error counts, because some upstream servers (e.g. `dl.mumble.info`) occasionally time out from GitHub's runners. Each run re-enables the workflow so GitHub's 60-day inactivity rule cannot switch off the schedule during a quiet period.

**Failures show up in `brewup`.** After `brew update`, it reads the latest completed run of `autobump`, `tests` and the fork's `qtfocus-sync` and `qtfocus-release`, and lists any that failed, with their error annotations and a link. It also flags `autobump` or `qtfocus-sync` if neither has completed a run in 48 hours (schedule disabled, or no runners available). Nothing is printed when everything is healthy. Single failed runs that the next day's run fixes (e.g. GitHub having no macOS runner available) clear themselves.

**`mumble` stays at 1.5.901.** Upstream stopped building macOS binaries for the 1.5 series (v1.5.939 release notes); `dl.mumble.info/latest/stable/client-macos-x64` still points at 1.5.901, so livecheck reports no update even though GitHub has newer 1.5 releases. If 1.6 ships with macOS builds, the redirect moves and autobump picks it up. 1.5.901 is Intel-only and runs under Rosetta.

**`mpv-app` build selection.** mpv publishes one zip per minimum macOS version (`mpv-v<ver>-macos-<NN>-arm.zip`). The cask version is `"<ver>,<NN>"`; its livecheck picks the highest `NN` that is ≤ `local_macos_major` (currently `27`), and `depends_on macos:` is derived from `NN`. A release that moves to a newer `NN` bumps both parts automatically. After upgrading macOS, raise `local_macos_major` to get builds for the new version; if it is left alone, older builds keep working. If no build ≤ `local_macos_major` exists, livecheck errors and the run fails.

The new `sha256` is whatever upstream serves at bump time; there is no human review.

To check by hand: `brewup -l`, or `brew livecheck --tap vcekron/local`.

Adding a tracked cask: copy `brew cat --cask homebrew/cask/<cask>` into `Casks/<first-letter>/<cask>.rb`, apply the changes above, and run `brew style` and `brew audit --cask --strict --online` on it.

---

## Frozen casks

**Naming convention**

```
vcekron-<app>-<major>-<minor>-<patch>[-buildid]
```

The `vcekron-` prefix ensures frozen casks never shadow upstream casks like `transmission`, and the version in the token makes the pin explicit. Each has `livecheck do skip ... end` so the autobump workflow ignores it, and `auto_updates false`.

**In-app updaters**

`auto_updates false` only stops Homebrew from upgrading the app. Apps with a built-in updater (Transmission uses Sparkle) can still update themselves; turn off automatic update checks in the app's preferences to keep the pin.

**Bumping a frozen cask**

1) Rename the file so history follows it, and update the token inside:
```bash
git mv Casks/v/vcekron-transmission-4-1-3.rb Casks/v/vcekron-transmission-<x>-<y>-<z>.rb
```

2) Update `version` and `sha256`. Copy the rest from the current upstream cask (`brew cat --cask transmission`), keeping the skipped `livecheck` and `auto_updates false`.

3) Verify:
```bash
brew style --cask vcekron/local/<token>
brew audit --cask --strict --online vcekron/local/<token>
brew fetch --cask --force vcekron/local/<token>
```

4) Commit, push, and replace the installed version:
```bash
git commit -am "Bump frozen cask: <token>"
git push
brew uninstall --cask <old-token>
brew install --cask vcekron/local/<token>
```

**Switching back to upstream**

```bash
brew uninstall --cask vcekron-transmission-4-1-3
brew install --cask homebrew/cask/transmission
```

---

## Patched casks

**`ghostty-qtfocus`** installs a build of the `qtfocus` branch of [vcekron/ghostty](https://github.com/vcekron/ghostty): one commit on top of the latest upstream release tag, holding the patch and the `qtfocus-release.yml` and `qtfocus-sync.yml` workflows. All upstream workflows are disabled on the fork, and `qtfocus` is its default branch. GitHub's "N commits behind main" banner is expected; do not sync the fork.

- Pushing a `v<upstream>-qtfocus.<n>` tag builds a universal app on the `xcode-27` runner (~17 min cold), signs it with the self-signed `vcekron Code Signing` certificate (secrets `MACOS_CERTIFICATE` and `MACOS_CERTIFICATE_PWD`), and publishes `Ghostty.zip` as a release. The autobump workflow then picks it up like a tracked cask.
- Running the workflow by hand (Actions → qtfocus-release → Run workflow) builds without releasing; the zip is a run artifact.
- The app is signed with hardened runtime plus `com.apple.security.cs.disable-library-validation`; without it, dyld refuses to load the embedded Sparkle.framework because a self-signed certificate has no Team ID. GitHub's runners do not enforce this, so the verify step only checks the entitlement is present.
- Sparkle stays off: the build keeps `SUEnableAutomaticChecks = false` from the source `Info.plist`.
- macOS ties the Accessibility grant (needed for the `global:` quick terminal keybind) to the signing certificate, so it survives updates. If the certificate is ever replaced, update the secrets and re-grant Accessibility once. The certificate and its `.p12` are in the password manager.
- Conflicts with `ghostty`; switching between the two requires re-granting Accessibility.

**New upstream release** is handled by `qtfocus-sync.yml`, daily at 04:41 UTC and on demand. It finds the newest upstream `vX.Y.Z` tag; if `qtfocus` is based on an older one, it rebases, force-pushes `qtfocus`, and pushes `vX.Y.Z-qtfocus.1`, which starts the release build. It pushes with the `SYNC_TOKEN` secret, a fine-grained PAT for `vcekron/ghostty` with Contents, Workflows and Actions read/write: `GITHUB_TOKEN` can neither push commits that touch workflow files nor trigger the release workflow with its tag. Each run re-enables the workflow so GitHub's 60-day inactivity rule does not switch off the schedule.

- A rebase conflict or a build failure fails the run and GitHub emails me. Then do the release by hand (below).
- When the PAT expires the sync fails the same way. After renewing it (`gh secret set SYNC_TOKEN -R vcekron/ghostty`), check it with Actions → qtfocus-sync → Run workflow with "rehearse" ticked.

By hand:

```bash
cd ~/workspace/ghostty
git fetch origin && git checkout qtfocus && git reset --hard origin/qtfocus
git fetch upstream --tags
git rebase --onto v<new> v<old> qtfocus
git push --force-with-lease origin qtfocus
git tag -a v<new>-qtfocus.1 -m "Ghostty <new> with quick terminal focus fix"
git push origin v<new>-qtfocus.1
```

If the release needs a newer Xcode or Zig, update `xcode-select` and `setup-zig` in the workflow to match upstream's `.github/workflows/release-tag.yml`.

**Switching back to upstream:** `brew uninstall --cask ghostty-qtfocus && brew install --cask ghostty`, then re-grant Accessibility.

---

## Docs

- `brew help`, `man brew`
- Homebrew docs: https://docs.brew.sh/Taps , https://docs.brew.sh/Cask-Cookbook
