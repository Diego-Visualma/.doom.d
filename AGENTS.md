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

Set up on 2026-12-18. The moving parts are in three repos:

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

## Status (as of 2026-12-18)

Verified on the WSL host only: Emacs 31.1 (pgtk), Doom 2.2.4, `doom sync`
succeeds, the daemon starts, Org and org-roam load, the clipboard works.
The other hosts have not pulled or synced this state yet.

Next steps, in order:

1. Finish the `~/org` sync decided on 2026-12-17: git is the only
   transport between computers; on the phone, Orgzly Revived's git sync
   first (experimental), Syncthing-Fork to one always-on server as the
   fallback. How it works is in "The `~/org` sync" above. State as of
   2026-12-18:
   - Working on the WSL host only: the timer's first runs succeeded and
     pushed, the LFS attachment included. Checked on 2026-12-22: the
     timer has run every 2 minutes since; three runs without network
     (2026-12-19, 2026-12-22) failed, were retried and left no warning,
     as designed; the mode line text, face and hover reason come out
     right in a throwaway daemon with a test file. Not yet seen there:
     the commit of a note edited in Emacs (no note changed since
     2026-12-18), and the mode line warning in a real frame.
   - The Nix workstation config's commit that adds `org-sync.nix`
     (`ad15a71`) was pushed on 2026-12-22, merged with 8 commits from
     other hosts. The other hosts pull it before they switch; the merged
     config was not built on the WSL host.

   To do, in order:
   - Other hosts (all offline on 2026-12-18): remove the `~/org` folder
     from Syncthing first (the timer refuses to start while
     `~/org/.stfolder` exists), check that `~/.ssh/id_ed25519` reaches
     GitHub without a prompt, then switch. A host whose `~/org/.attach`
     holds files the WSL host didn't have will commit them; the same
     file on both sides merges cleanly.
   - Phone: Orgzly Revived with a repo-scoped deploy key. Read in its
     source on 2026-12-22 (commit `c6aa0b2`), not tried on the phone:
     - The app makes the SSH key itself (ed25519, kept in the Android
       keystore) and shows the public half: add that to the GitHub repo
       as a deploy key with write access.
     - It ships JGit without the LFS module, so attachments arrive as
       small pointer files and stay that way. It loads only Org files and
       commits only the file it changed, so the pointers are not
       rewritten. Attachments can't be opened on the phone.
     - Subfolders are off by default. Most notes are in `roam/`, so turn
       on the subfolder setting before the first sync.
     - It merges where `org-sync` rebases. The two fit: `org-sync` only
       rebases commits it has not pushed. A conflict on the phone leaves
       the phone's edit on a `merge-<file>-<hash>-<date>` branch.
   - Decided on 2026-12-18: the account-wide key stays for now; each
     host gets a repo-scoped key later (one line, `key`, in
     `org-sync.nix`).
   - Open, the user's call: moving the remote to the self-hosted Forgejo
     (LFS without GitHub's quota). The phone and every host must reach it
     from outside the LAN. After a move: `git lfs push --all <remote>`.
2. Fix `doom sync` on the Pop!_OS desktop where it fails. The error hasn't
   been captured: get its output before guessing. The Doom checkout there
   may be too old for Emacs 31.
3. Set up Org capture templates and an agenda view for the plain-Org to-do
   workflow.

Open items:

- `init.el` enables LSP for about 15 languages. Trimming them is the
  user's call.
- `org-agenda-files` still lists `~/org/gtd/`, which holds three files
  from 2023. Moving or deleting them is the user's call.
- The clipboard was not re-tested with real keypresses after the final
  config edit; the setting is the one that passed.
