# .config/mise/tests

The retained Python suite for the repository scripts: the release, version,
release-note, public-source, contribution-check, Xcode Cloud and Chromium
fork contracts. Standard-library `unittest`, one module per contract.

## Goal

Keep the scripts that gate releases and pull requests honest, so a change to
a script fails here before it fails in a release.

## Contents

| File | What it is |
| --- | --- |
| `test_chromium_fork.py`, `test_chromium_profile_adoption.py` | Upstream selection, build ownership and publication gates; profile migration that resumes after an interrupted launch |
| `test_release_workflow.py`, `test_release_build_ordering.py`, `test_release_publication_recovery.py` | Release preflight, Sparkle feed ordering, interrupted GitHub Release recovery |
| `test_release_notes.py`, `test_release_note_catalog.py`, `test_release_note_publication.py` | The release-note catalog and its per-channel publication |
| `test_version_contract.py` | The semantic-version contract, the version computed from git |
| `test_direct_distribution_contract.py`, `test_cloudkit_environment_configuration.py` | Direct macOS signing, the CloudKit environment |
| `test_chromium_engine_hosts.py`, `test_content_filter_fetch.py` | The engine key across hosts; the content filter fetch |
| `test_ci_changed_areas.py`, `test_macos_release_recovery.py`, `test_testflight.py`, `test_windows_update_feed.py` | CI area selection, macOS release recovery, TestFlight, the Windows update feed |
| `test_contribution_checks.py`, `test_public_source_contract.py`, `test_repository_guardrails.py` | The pull request checks, the public-source gate, the repository guardrails |

## Depends on

The libraries in `../lib/` and the tasks in `../tasks/` that each module
loads or runs, and the files whose contracts they read: `project.yml`,
`Config/`, `ci_scripts/`, `.github/workflows/` and
`Documentation/ReleaseNotes/`. Run by `mise run test:scripts` (`task check`)
and by upstream's workflows.

## Rules

- Run with `mise run test:scripts` (`Documentation/RepositoryGuardrails.md`, "Focused guard tests").
- `test_chromium_engine_hosts.py` names the key Arma's engine inputs hash to; a change to them updates it.
- Keep only durable contracts; remove temporary probes before handing off (`AGENTS.md`, "Test retention and cleanup").
- Keep a small focused suite for the scripts' durable failure modes (`Documentation/RepositoryGuardrails.md`, "Feature organization").

## Read next

`Documentation/RepositoryGuardrails.md` ("Focused guard tests"), then the
script the module covers.
