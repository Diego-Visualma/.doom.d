# AGENTS.md - Doom Emacs private config

A personal Doom Emacs config (`$DOOMDIR`). Cloned to `~/.config/doom`
on every host; the GitHub repo is named `.doom.d` for historical reasons.

This file is the single source of project instructions for every agent.
Claude Code reads it through the `@AGENTS.md` import in `CLAUDE.md`.

## What this setup is for

In priority order. Weigh every change against these.

1. **Org mode as a daily notes and to-do system**, synced privately across
   hosts (Pop!_OS, NixOS, NixOS on WSL2, an Android phone). Org-roam is
   optional, not a goal in itself.
2. **A companion to agent-driven coding**: Magit for reviewing what agents
   changed, Org for plans and notes, quick edits. It is not meant to replace
   T3 Code / Claude Code as the place where code gets written.

Past attempts stalled on three things. Don't reintroduce them:

- Copy and paste between Emacs in WSLg and Windows apps (must work, both
  ways, with accents and emoji intact).
- Sync that produced diverging copies and conflict files.
- A poor phone experience for to-dos and notes.

## Layout

| File | Role |
| --- | --- |
| `init.el` | `doom!` block: which Doom modules and flags are on. |
| `config.el` | Private configuration, loaded after the modules. |
| `packages.el` | Extra packages (`package!`), pins and unpins. |
| `custom.el` | Written by Emacs' Customize. Don't edit by hand. |

Outside this repo, don't change without asking:

- `~/.config/emacs`: the Doom checkout (`$EMACSDIR`), a plain git clone, not
  managed by Nix. Packages and build output live in `~/.config/emacs/.local`.
  Doom's modules mostly moved out of that repo's `modules/` directory: read them
  under `~/.config/emacs/sources/doom+/modules/<category>/<module>/`
  (`README.org` lists each module's flags).
- `~/org`: the notes. Its own git repo, with a private remote. Never
  commit, rewrite or reorganise notes as a side effect of config work.
- The Emacs module of the user's private Nix workstation config (Home
  Manager): where Emacs itself (`emacs-pgtk`), the `emacs.service` user
  daemon and every external tool (ripgrep, hunspell, pandoc, texlive,
  `emacs-lsp-booster`, ...) come from. A missing binary is fixed there, not
  with a package manager. The user runs the rebuild.

## Commands

`doom` is on PATH in the user's fish shell, not in an agent's bash. Use the
full path.

```sh
~/.config/emacs/bin/doom sync --force   # after editing init.el or packages.el
~/.config/emacs/bin/doom doctor         # missing tools, deprecated flags
systemctl --user restart emacs.service  # the daemon picks up nothing by itself
journalctl --user -u emacs -n 40        # why the daemon didn't start
```

- `doom sync` asks a y/n question when the Emacs version changed since the
  last sync and aborts with `end-of-file ("Error reading from stdin")`
  without a terminal. `--force` (`-!`) skips the prompt and the rebuild
  still happens. A full rebuild took about 2 minutes on the WSL host.
- A change to `config.el` alone needs no sync, only a daemon restart.
- Ask before `doom upgrade` (moves the Doom checkout and every pin) and
  before `doom sync -u`.
- No Doom envvar file exists on the WSL host, and none is needed: the daemon gets
  its environment from systemd and Nix. Don't create one (`doom sync --env`)
  from an agent's shell; it would bake that shell's environment in.
- After a Nix update that bumps Emacs, `emacs.service` fails with "Doom
  hasn't been initialized yet" until `doom sync` has run. That is the usual
  cause of a dead daemon here.

### Verify a change

`doom sync` and `doom doctor` don't load `config.el`. Boot a throwaway
daemon, so the user's own daemon and frames stay untouched:

```sh
(timeout 150 emacs --fg-daemon=agent-smoke >/tmp/agent-smoke.log 2>&1 &)
for i in $(seq 60); do emacsclient -s agent-smoke -e t >/dev/null 2>&1 && break; sleep 1; done
emacsclient -s agent-smoke -e '(progn (require (quote org)) (require (quote org-roam)) org-roam-directory)'
emacsclient -s agent-smoke -e '(with-current-buffer "*Messages*" (buffer-string))'
emacsclient -s agent-smoke -e '(kill-emacs)'
```

Read `*Messages*` for errors. Anything visual (fonts, child frames,
clipboard) can't be checked this way: say so and ask the user to look.
Don't open GUI frames on the user's desktop or touch the Windows clipboard
without being asked.

## Conventions

- Use Doom's macros: `after!`, `use-package!`, `map!`, `add-hook!`,
  `setq-hook!`. `use-package!` skips packages disabled with
  `package! ... :disable t`; plain `use-package` doesn't.
- Prefer a module flag in `init.el` over hand-rolled config. Check the
  module's `README.org` first; flags get renamed and deprecated.
- Keep Emacs startup lazy: `:after`, `:defer`, `:commands`. No bare
  `(require ...)` at top level or in `:init`.
- Variables a package reads while loading (`org-directory`,
  `org-roam-directory`) are set at top level, before the package loads, not
  in `:config`.
- One config for every host. Guard host-specific code with a predicate
  (`(featurep :system 'wsl)`, `(featurep :system 'linux)`), never with a
  hostname.
- Every `package!` from a git host gets a `:pin`. An unpinned package can
  break `doom sync` on one host and not another.
- No secrets in this repo (it is on GitHub): API keys go through
  `auth-source` (`~/.authinfo.gpg`) or the environment.

## Hosts

- **NixOS on WSL2**: GUI frames are native Wayland (pgtk) windows shown by
  WSLg. Limits that shape the config:
  - A pgtk Emacs exits when its display connection closes. WSLg's compositor
    (weston) restarting kills the daemon and every unsaved buffer with it.
    Open WSLg bugs can crash it (microsoft/wslg#1519, #1258). So: autosave
    matters here, and nothing should depend on the daemon living for days.
  - Clipboard under WSLg, tested 2026-12-17 (WSLg 1.0.79, real keypresses
    in a pgtk frame): the plain pgtk clipboard works both ways with accents,
    emoji, CRLF and a 300 KB copy. One setting is needed: WSLg offers
    Windows text as `STRING` and `text/plain;charset=utf-8` only, and Emacs
    picks `STRING` by default, which turns emoji into `??`. So
    `text/plain;charset=utf-8` comes first in `x-select-request-type`. The
    reported `select-active-regions` problem did not reproduce; either
    value works.
  - Don't bring back a `clip.exe` bridge: it doesn't read UTF-8 (`añ¿🙂x`
    arrived in Windows as `a├▒┬┐≡ƒÖéx`) and it ran on every kill.
  - A clipboard test must use real key events in a focused frame. A copy
    made through `emacsclient -e` never reaches Windows (Wayland wants an
    input serial), which looks like a failure and isn't.
  - WSLg's compositor can hang (it did on 2026-12-17: 91% CPU, no client
    could connect). `wsl --shutdown` fixes it; so does restarting weston in
    WSLg's system distro. Ask first.
  - The systemd daemon starts without `WAYLAND_DISPLAY`; frames get their
    display from `emacsclient -c`.
- **Pop!_OS desktops and laptops**: Emacs comes from standalone Home
  Manager, same module. Syncthing there is the Flatpak, not the Home Manager
  service.
- **NixOS desktops and laptops**: GNOME, and niri on one laptop. The niri
  config binds `emacsclient -c` and an Org capture frame
  (`+org-capture/open-frame`, window title `doom-capture`). Renaming or
  removing those breaks the keybindings.

## The `~/org` sync

Set up on 2026-12-18, the phone on 2026-12-22. The moving parts are in
three repos and on the phone:

- **Nix workstation config**, `users/apps/org-sync.nix`: a systemd user
  timer (`org-sync.timer`, every 2 minutes) runs a plain-git script:
  commit everything, fetch, then fast-forward, push, or rebase and push.
  It uses the passphrase-less `~/.ssh/id_ed25519`. Home Manager's
  `services.git-sync` was the first plan and was dropped: it commits on
  every save and hides failures (that file's header has the reasons).
- **This repo**, `config.el`: a sync that needs a person (a conflict, a
  git operation left half done, no network for 20 minutes) writes the
  reason to `~/.local/state/org-sync/failed`, and the mode line shows
  "org-sync failed" while that file exists. The next good run removes it.
- **`~/org`**: `.gitignore` keeps per-host and build files out (`.orgids`,
  LaTeX by-products); `.attach/` is tracked, with binary formats as
  git-lfs files (`.gitattributes`). LFS needs nothing per clone: Home
  Manager sets the filters (`programs.git.lfs`), and git-lfs installs its
  hooks the first time a filter runs.

- **Phone** (GrapheneOS): Orgzly Revived, installed with Obtainium,
  clones the GitHub repo into its own app storage and syncs with a key
  it made itself (deploy key `orgzly-phone`, read-write, on the notes
  repo only). What shaped the setup:
  - Only the `fdroid` APK has git (Obtainium: APK filter `fdroid`), and
    "Git repository type" must be turned on under Developer options.
  - 1.26.0 can't generate SSH keys or sync over SSH (upstream issue
    #1153). The phone runs `weekly-unstable-26.12.22`, which has the fix
    and still reports itself as 1.26.0. Go back to stable releases once
    one newer than 1.26.0 is out.
  - "Support repository subfolders" is on: most notes are in `roam/`.
  - The app ships JGit without the LFS module (read in its source,
    2026-12-22): attachments arrive as small pointer files and can't be
    opened on the phone. It loads only Org files and commits only the
    file it changed, so the pointers are not rewritten.
  - The first save of a notebook on the phone rewrites its blank lines
    (`notes.org`: 190 added, 14 removed, text intact).
  - It merges where `org-sync` rebases. The two fit: `org-sync` only
    rebases commits it has not pushed. Per its source, a conflict leaves
    the phone's edit on a `merge-<file>-<hash>-<date>` branch.
  - Its commits are authored as "Diego-orgzly".

```sh
systemctl --user list-timers org-sync.timer
journalctl --user -u org-sync -n 20
cat ~/.local/state/org-sync/failed      # absent when the last run was good
```

A conflict never touches the notes: the script tests the merge in memory,
fails, and leaves local and remote commits side by side. Merge
`origin/main` by hand in Magit; the next run pushes the result. `~/org`
must never be a Syncthing folder again.

## Things that look wrong and aren't

- Org, org-roam and consult-org-roam are loaded seconds after the daemon
  starts. That is Doom's incremental loader plus its `org-load` hook, not
  this config.
- `doom sync --force` prints "Emacs version has changed since last sync"
  on every run after an Emacs bump, until an interactive `doom sync` has
  answered the rebuild question once.
- The hand-written `emacs-lsp-booster` advice in `config.el` is needed with
  lsp-mode: Doom's `+booster` flag only works with `+eglot`.
- `doom doctor` warns about language tools that aren't installed
  system-wide. That is by design: they come from each project's devShell
  through `:tools direnv`.
- Only Org files under `org-directory` are saved on idle
  (`auto-save-visited-mode` with a predicate). Code buffers are left out on
  purpose: saving them on idle would trigger file watchers and builds.
- To-dos are plain Org (capture, agenda, `org-super-agenda`). `org-gtd`,
  `delve`, `lister` and `org-roam-ui` were tried and removed on 2026-12-17.

## Status (as of 2026-12-22)

Verified on the WSL host only: Emacs 31.1 (pgtk), Doom 2.2.4, `doom sync`
succeeds, the daemon starts, Org and org-roam load, the clipboard works.
The other hosts have not pulled or synced this state yet.

Next steps, in order:

1. Finish the `~/org` sync decided on 2026-12-17: git is the only
   transport between computers and the phone. How it works is in "The
   `~/org` sync" above. State as of 2026-12-22:
   - WSL host: the timer has run every 2 minutes since 2026-12-18. Runs
     without network were retried and left no warning, as designed. The
     mode line text, face and hover reason come out right in a throwaway
     daemon with a test file.
   - Phone: an edit made there reached GitHub and the WSL host's timer
     fast-forwarded to it.
   - The Nix workstation config with `org-sync.nix` is pushed, merged
     with commits from other hosts. The merged config builds
     for the WSL host (built 2026-12-22, not switched to: the running
     system predates the merge) and evaluates, with the timer, for the
     four other NixOS hosts and the four Home Manager hosts.

   To do, in order:
   - Other hosts (next, because nothing else is left that an agent on
     the WSL host can do; each needs the user at the machine, planned
     for 2026-12-23). The user said on 2026-12-22 that only four hosts
     matter besides the phone: this one, `armadillo-pop`, and the laptop's
     WSL and Pop!_OS sides (`nixwsl-lap` and `machaca-lap`, going by the
     flake's names).
     - `armadillo-pop` is the only one with Syncthing set up: remove the
       `~/org` folder from Syncthing first (the timer refuses to start
       while `~/org/.stfolder` exists). If its `~/org/.attach` holds
       files the WSL host didn't have, it will commit them; the same
       file on both sides merges cleanly.
     - The laptop is a clean install on both sides: clone the notes repo
       to `~/org`, then `systemctl --user start org-sync.timer` (the
       timer's condition is only checked when it starts).
     - On each: check that `~/.ssh/id_ed25519` reaches GitHub without a
       prompt, pull the Nix config, then switch.
   - Not yet seen anywhere: the commit of a note edited in Emacs, that
     edit arriving on the phone, the mode line warning in a real frame,
     a conflict between the phone and a computer, Orgzly's auto-sync.
   - Phone leftover, the user's call: the old Syncthing copy of the
     notes is still on the phone. (On 2026-12-22 the user deleted the
     stubs and outdated notes from the phone, Orgzly's sample notebook
     included; the deletions reached the repo and the WSL host.)
   - Decided on 2026-12-18: the account-wide key stays for now; each
     host gets a repo-scoped key later (one line, `key`, in
     `org-sync.nix`).
   - Open, the user's call: moving the remote to the self-hosted Forgejo
     (LFS without GitHub's quota). The phone and every host must reach it
     from outside the LAN. After a move: `git lfs push --all <remote>`,
     and a new deploy key for the phone.
2. Fix `doom sync` on the Pop!_OS desktop where it fails. The error hasn't
   been captured: get its output before guessing. The Doom checkout there
   may be too old for Emacs 31.
3. Set up Org capture templates and an agenda view for the plain-Org to-do
   workflow. Talked through on 2026-12-22:
   - Agreed: a short keyword list, `TODO` `NEXT` `WAIT` | `DONE` `KILL`,
     in place of Doom's nine. Orgzly's keyword settings must match.
   - Files: `inbox.org` (captures from computers), `phone.org` (captures
     from Orgzly; a separate file because two sides appending to one
     file conflict in git), `todo.org`, `projects.org`. The user created
     `inbox.org` and `phone.org` and deleted `agenda.org` and the Org
     files in `gtd/` from the phone.
   - Proposed, not confirmed: a "meeting" capture template into
     `inbox.org`; `org-roam-directory` moved up to `~/org`, so links
     from `projects.org` show as backlinks; a second roam template for
     `roam/mba/` and an `mba.org` agenda file (the user starts an MBA
     soon); refile targets that allow creating a parent.
4. Migrate the old notes (Standard Notes, and `.txt` files on the Windows
   side) into `~/org`. Agreed on 2026-12-22: a bulk import, then
   promotion on use; no hand curation of everything. Some of these notes
   are the only documentation of past installations.
   - Needs the user first: a decrypted Standard Notes export and the
     location of the Windows notes, in a staging folder outside `~/org`
     (the timer pushes anything in `~/org` within 2 minutes). The export
     format has not been looked at.
   - Write a converter: one Org file per source
     (`legacy-standard-notes.org`, `legacy-windows.org`), one heading per
     note with its title and original dates, the text untouched. Old
     to-dos stay plain text, with no keywords, so they don't flood the
     agenda. Show the user a sample before anything goes into `~/org`.
   - Before the import: the user checks the notes for secrets (Wi-Fi
     keys, device passwords, licence keys); the repo is on GitHub and on
     the phone.
   - After: one triage pass by the user (an hour at most), then a roam
     note for each installation that is still running. Other notes are
     promoted with `org-roam-extract-subtree` when a search lands on
     them. Nothing new is written in Standard Notes from import day.

Open items:

- `init.el` enables LSP for about 15 languages. Trimming them is the
  user's call.
- `org-agenda-files` still lists `~/org/agenda.org` (deleted on
  2026-12-22, so the agenda asks about a missing file) and `~/org/gtd/`
  (no Org files left). Step 3 replaces the list.
- The clipboard was not re-tested with real keypresses after the final
  config edit; the setting is the one that passed.
