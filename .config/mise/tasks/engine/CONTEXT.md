# .config/mise/tasks/engine

The Chromium engine tasks: preparing the pinned upstream tree, installing the
host layer, configuring, building, keying, checking and publishing Arma's
prebuilt engine, and moving it to a newer Chrome release.

## Goal

Build the engine reproducibly and name each prebuilt one by a key over
exactly the inputs that change it, so a release downloads the engine its tree
needs and nothing else.

## Contents

| File | What it is |
| --- | --- |
| `prepare.py`, `apply.py`, `configure.py`, `build.py` | Prepare the pinned upstream tree, install the host headers (Arma's `arma_content_filter.h` lands as `crest_content_filter.h`) and layers, configure, build; all four are engine inputs |
| `key.py` | `mise run engine:key [tag]`: the key and release tag over `lib/chromium_engine.py`'s inputs |
| `affected.py`, `status.py` | Whether a branch rekeys the engine; whether the key is published in Arma's repository |
| `fork.py`, `source.py`, `resolve-upstream.py` | `mise run engine:fork`: the patch fork and persistent build workspace (`task engine:build`, `task chromium:update`); the source lock and the newest Chrome release |
| `fetch-pgo-profile.py` | The profile-guided optimization profile the build uses |
| `hosted.py`, `install-runner.py` | Upstream's hosted engine builds and their GitHub Actions runner; unused by Arma, which builds on the build Mac |

## Depends on

`lib/chromium_engine.py`, `lib/chromium_host.py`, `lib/chromium_fork.py`,
`lib/chromium_workspace.py`; the build workspace under `~/Dev/CrestChromium`
(`CrestEngines/Chromium/README.md`).

## Rules

- A change to `prepare.py`, `apply.py`, `configure.py`, `build.py`,
  `lib/chromium_host.py` or anything under `CrestEngines/Chromium` rekeys the
  engine: build and publish it with `task engine:build` and
  `task engine:publish` before releasing (`AGENTS.md`, "Keeping up with upstream").
- Code that only one host compiles lives in that host's layer, never in the
  shared overlay or patches.

## Read next

`CrestEngines/Chromium/README.md`, then `lib/chromium_engine.py`.
