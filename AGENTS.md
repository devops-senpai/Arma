# Crest repository instructions

These instructions apply to every coding agent working in this repository.
They hold on any machine and contain nothing private.

## Load the contribution skill first

Before changing source, tests, documentation or pull request text, load the
`crest-contribution` skill at `.agents/skills/crest-contribution/SKILL.md`
(Claude Code finds the same skill through `.claude/skills/crest-contribution`).
It carries the C# and Swift style, the architecture, UI and test rules, and
the pull request requirements. Every AI-assisted pull request must follow it,
and the pull request template asks the author to confirm that it did.

`CONTRIBUTING.md` and `Documentation/RepositoryGuardrails.md` remain the base
contract for setup, validation and change discipline.

Someone who isn't a vetted contributor can have only one pull request open
at a time (see "Who can contribute code" in `CONTRIBUTING.md`). Keep their
work in that one pull request.

## Addresses leaving Crest

Every address Crest hands to another app (copying, sharing, Markdown,
dragging) goes through Super Copy: Swift passes a `BrowserCopiedLink` that
only the core's `LinkToCopy` makes, and new trackers are `$removeparam` rules
in the core, never Swift code. The contribution skill's Architecture section
has the details.

## Versions come from git

- Pull requests never change the version. `Config/Version.xcconfig` holds the
  release line's anchor version and changes only when a maintainer opens a
  new line with `mise run version set --release X.Y.Z`.
- Every commit on `main` takes its version from git: the anchor plus the
  commits on main's first-parent history since it, as
  `.config/mise/lib/crest_version.py` computes. Pull requests therefore merge in any
  order without re-bumping.
- Do not change `CURRENT_PROJECT_VERSION`; the release pipeline owns
  distributed build numbers.

## Explicit release notes

- A pull request that changes app code adds one new fragment,
  `Documentation/ReleaseNotes/changes/<slug>.json`, holding its entries as
  `{"entries": [...]}`. The entries belong to the version of the commit that
  merges the pull request; one with several fixes lists one entry for each.
  Add `"platforms"` listing `mac`, `ios`, `windows` or `linux` when a change
  reaches only those platforms. An entry without `platforms` reaches every
  platform, the desktop shell for Windows and Linux included, so a change only
  the Apple apps receive lists `["mac", "ios"]`.
- Use a unique lowercase kebab-case ID and one of `new`, `improved`, `fixed`,
  or `internal`. Use `internal` only when the change should not appear in
  public release notes.
- Write public entry messages as concise user-facing outcomes rather than
  commit subjects, implementation details, issue IDs, or test descriptions.
- When a change includes a community contribution, from a pull request's
  author or co-author, end its public entry, and its line in the release
  write-up, with `Thanks to <Name> (@<GitHub login>).`
- Never reuse, change, move, or delete an existing entry, whether it is in a
  fragment or in the per-version files under
  `Documentation/ReleaseNotes/<major>.<minor>/`, which are history. The
  **Version and release notes** check enforces these rules on every pull
  request; after committing, run it locally with `mise run notes:check`.

## Generated localization catalog

- Whenever `CrestShared/Resources/Localizable.xcstrings` changes, treat the
  regenerated catalog as task-owned output and include it with the current
  work instead of leaving it as unrelated worktree noise.

## Published Chromium engine

- The release workflows cannot build Chromium; each downloads a prebuilt
  engine for its host, named by the key `.config/mise/lib/chromium_engine.py`
  computes over that host's inputs. Every host shares
  `CrestEngines/Chromium/source.lock.json`, `host-inputs.json`, `Patches/`,
  `Overlay/`, the engine contract headers, and the `engine:prepare`, `engine:apply`,
  `engine:configure` and `engine:build` tasks with the `chromium_host.py` they import. Each host adds its own: the
  Mac's `Apple/CrestChromiumHost.h`, and Windows' `Hosts/win-x64.json` with the
  layers it names under `Layers/` (`Desktop`, the desktop shell, and
  `Windows`).
- Keep code where only the hosts that compile it read it. Desktop shell
  sources and patches go in `Layers/Desktop`, Windows-only ones in
  `Layers/Windows`, never in the shared `Overlay/` or `Patches/`, so a desktop
  change needs only the Windows engine and the Mac's stays valid. A change to
  a shared input needs every host's engine.
- Any change to a host's inputs needs that host's engine published by a
  maintainer, as described under "Releasing" in
  `CrestEngines/Chromium/README.md`. A branch whose key has no published
  engine fails that host's next release. State in the pull request which
  hosts' engine inputs the change touches so the publishes are planned with
  the merge.
- Swift, native core, and packaging changes reuse the published engine and
  need no new one.
- The core links a prebuilt content filter by key:
  `CrestCore/native/ContentFilter/artifact.lock.json` names it. A change to
  that crate or its build recipe runs `mise run filter lock` and commits the
  lock; the `Content filter` workflow builds and publishes the new
  `content-filter-<key>` release in the merge queue, as its README describes.
  Say in the pull request that the content filter changed.

## Test retention and cleanup

- Never create, commit, or upload task-specific validation or results
  Markdown, security findings or audit reports, benchmark logs, screenshots,
  or closeout packets in this repository, including `Documentation/`. Put
  concise evidence in the pull request; keep necessary local artifacts outside
  the checkout.
- Documentation is for maintained product behavior and contributor
  instructions, not dated test totals, machine paths, investigation
  transcripts, or cleanup narratives. `Documentation/ReleaseNotes` and the
  generated roadmap remain supported public records.
- Keep the permanent suite focused on important, durable contracts: shared
  browsing and state behavior, persistence and migration, privacy and
  authorization boundaries, extension compatibility and recovery, and measured
  performance limits.
- Visual appearance, layout, animation, styling, and static UI copy are
  covered by manual product review. Do not add or retain permanent tests
  solely for those details. Retain UI-driven tests when their assertions
  protect browsing state, Space or window ownership, privacy, native input
  routing, accessibility semantics, or another durable behavioral contract.
- Temporary tests, probes, fixtures, and diagnostic harnesses may be used
  while reproducing an issue, developing a fix, or validating an experiment.
  Before handing off completed work, remove those temporary artifacts and any
  obsolete or redundant tests made unnecessary by the final implementation.
- Retain a regression test from a bug fix only when it protects an important
  behavior that is not adequately covered elsewhere. Its origin in a bug fix,
  age, or filename alone is not a reason to keep or delete it.
- Prefer one focused behavioral test at the owning layer over duplicated
  platform cases, source-text assertions, file-layout checks, trivial wrapper
  tests, or tests that mirror implementation details. Preserve separate
  platform coverage when adapters have distinct behavior.
- Before removing a permanent test, identify the contract it covered and the
  stronger retained coverage, or explain why that contract is obsolete. Do not
  delete a failing test merely to obtain a green run; resolve whether the
  product contract or the expectation changed.
- During cleanup, consolidate overlapping fixtures and cases rather than
  adding a new test framework. Run the affected retained tests and report what
  was removed, what protection remains, and any remaining validation gaps.

## Arma fork

Arma is a fork of crest-browser/Crest. Where this section and the sections above
or the contribution skill differ, this section wins; everything above is
upstream's text, kept verbatim so syncs merge cleanly.

### Versioning and release notes

- Arma versions and notes its changes the way upstream does (see the
  sections above): `Config/Version.xcconfig` changes only when upstream opens
  a release line, `mise run version` prints the version a commit
  builds as, and each change adds one fragment,
  `Documentation/ReleaseNotes/changes/<id>.json`, in the same commit. Never
  edit a per-version file under `Documentation/ReleaseNotes/<major>.<minor>/`.
- `task release` (`.config/mise/tasks/fork/release.sh`) never releases below the newest published tag:
  folding commits at a sync can lower the count, and it then takes the next
  patch.

### Find the code before reading it

Start each task at `ROUTING.md`: find the row for the kind of change, then
read the root `CONTEXT.md` and the `CONTEXT.md` of each folder you touch. They
name the files and documents to load and the ones to skip. When a change adds,
moves or removes something a folder's `CONTEXT.md` lists, update that file in
the same commit.

### Keeping up with upstream

Arma is a fork of crest-browser/Crest. Its `main` is upstream's `main` plus one
commit per fork change, with no merge commits: each fix to Crest's code is
its own commit, and each feature Arma adds is one commit with every later
change to it folded in. `Documentation/ForkRunbook.md` has the steps and
`Taskfile.yml` the commands (`task --list`).

- Sync with `task sync` (`.config/mise/tasks/fork/sync.sh`). It merges upstream on a
  temporary branch with
  `sync-upstream.sh` beside it (which takes upstream's copies of
  `Config/Version.xcconfig` and the release-note version files, regenerates
  the untracked generated sources and runs the lint, script tests and version check),
  replays each fork commit onto upstream's `main` with its
  `fixup!` commits folded in, and checks the result matches the merge. Anything that conflicts in the merge
  it leaves for a person.
- A change to an existing fork feature is committed with
  `task fixup -- '<that commit's subject>'`, so it folds into the feature.
- Fork work never edits `Config/Version.xcconfig` or a release-note version
  file under `Documentation/ReleaseNotes/<major>.<minor>/`. Those change only
  as upstream wrote them, through a merge; a fork change adds its note as a fragment,
  `Documentation/ReleaseNotes/changes/<id>.json`, as upstream's changes do.
  This keeps them out of every merge conflict.
- A change that adds something over upstream adds one line to the README's
  "What Arma adds" list in the same commit, under its kind.
- Resolve a code conflict by reading both sides' commits. When upstream fixed
  what a fork commit fixed, keep upstream's version and drop the fork's.
- Arma builds its own Chromium engine. Its engine inputs differ from
  upstream's: the patches, overlay, host header, source lock and host inputs
  under `CrestEngines/Chromium`, the engine tasks and libraries under
  `.config/mise` (`lib/chromium_host.py` names Arma's content filter header),
  and `CrestContracts/include/crest_engine_contract.h` (which carries Arma's
  third engine kind, Servo). Upstream's prebuilt engine therefore never
  matches. After any change to those inputs, or a sync that changes
  `mise run engine:key tag`, build with `task engine:build` on the build Mac
  and publish with `task engine:publish` to this repository. Resolve
  conflicts in those inputs by keeping upstream's change and re-applying
  Arma's on top.
- Arma builds its own content filter too: the crate is `arma-content-filter`,
  its library `libarma_content_filter.a` and its header
  `include/arma_content_filter.h`, and its lock holds Arma's key alone
  (`mise run filter lock`). A sync that changes the crate or its recipe
  needs `task filter:build` (the pinned Rust toolchain) and
  `task filter:publish` to this repository; never mirror upstream's archive.
- Everything Arma ships or publishes says Arma, never Crest: release titles,
  notes, asset and zip names, the files inside them and the app bundle's own
  files (`ArmaChromiumUI.framework`, `ArmaCore.dylib`,
  `ArmaDockTilePlugin.docktileplugin`, `Arma.icns`, the `Arma-*` markers).
  Strings that name the app say Arma through `brand-strings.py`;
  everything else upstream keeps writing (the desktop shell's strings, build
  and published names) is renamed by `rebrand.py` from the rules
  in `rebrand.json`, all under `.config/mise/tasks/fork/`, which `task sync`
  runs after every sync. Add
  a rule there, with a `keep` entry for any heraldic phrase, rather than
  editing upstream's text by hand. Only the README's
  attribution, non-affiliation and licence notes name Crest. Source paths and
  identifiers stay as upstream wrote them.

### Fix it the way upstream would

Arma's code should read like Paul Davis's, so it merges cleanly and stays
native. His fixes share a shape; follow it.

- **Find the exact cause first.** Name the mechanism, not the symptom: which
  view, which event, which framework behavior. "`.onDrag` in a `List` starts a
  drag after one point and the drag session takes the click's mouse-up" is a
  cause; "the row sometimes ignores clicks" is not.
- **Then make the smallest native change at that spot.** Swap the one API
  that misbehaves for the one the framework meant for the job before touching
  anything around it: `.onDrag` became `.itemProvider` (#1010), a
  `LazyVStack` became a `VStack` (#927), one `.fixedSize` held a row to its
  height (#933). Look up the alternative modifiers in Apple's documentation
  before deciding a container is broken.
- **Don't rebuild a container to dodge one modifier.** Replacing a `List`,
  hand-rolling drag or focus, or reimplementing what AppKit or SwiftUI already
  does is a last resort, and only after the narrow change has been tried and
  shown not to work. If two symptoms appear together, fix each at its own
  cause; don't pick a rewrite because it covers both.
- **Check upstream before a large fix.** Read Paul's recent commits in the
  same area; he may have fixed it, or his fix shows the native route.
- **Comment the why at the change.** A short comment where the code changed
  says what the framework does and why this API avoids it, as #1010's does.
- **Say what was and wasn't verified.** The commit body states the cause,
  the change, and the validation that ran, and names what was not run.
