# .config/mise/tasks/fork

Arma's own flow over upstream's mise tasks, run through the root
`Taskfile.yml` (`task --list`): syncing with upstream Crest, keeping one commit
per fork change, naming Arma, and building, signing, notarizing and publishing
a release from a Mac. Every script puts mise's pinned tools on its PATH.

## Goal

Keep `main` as upstream's `main` plus one commit per fork change, and ship
Arma from this Mac without upstream's CI.

## Contents

| Path | What it is |
| --- | --- |
| `sync.sh`, `sync-upstream.sh`, `regroup.py` | `task sync`: merge upstream, replay each fork commit with its `fixup!`s folded, drop the untracked generated files from old commits, verify the tree matches the merge |
| `rebrand.py`, `rebrand.json`, `brand-strings.py` | Arma's name where upstream writes Crest: the rules `task sync` applies to tooling and the desktop shell, and the build phase that renames the shipped strings |
| `generate-arma-icons.py` | Arma's banner into Crest's icon files (`Documentation/Renaming.md`) |
| `release.sh`, `release.entitlements`, `notarize.sh`, `package-installer-dmg.sh`, `publish.sh` | `task release`, `task notarize`, `task publish`: Developer ID build, notarization and installer, GitHub release and Sparkle feeds |
| `build-servo-engine.sh`, `update-servo.sh` | Build the Servo engine and move it to a newer release |

## Depends on

zsh, git, gh, mise (`/opt/homebrew/bin/mise`) with the repository's tools
installed; Xcode for the release scripts.

## Rules

- A fix to a fork feature is a `fixup!` of that feature's commit (`task fixup`);
  `task sync` folds it.
- Never edit `Config/Version.xcconfig` or a per-version release-note file.
- Everything published says Arma (`AGENTS.md`, "Arma fork").

## Read next

`Documentation/ForkRunbook.md`, then `AGENTS.md` ("Keeping up with upstream").
