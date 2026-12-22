#!/bin/zsh
set -euo pipefail

# Merges upstream Crest's main into this fork.
#
# The merge takes upstream's copies of Config/Version.xcconfig and the
# release-note version files, and upstream's copy of every generated file and
# the built guides. When
# nothing else conflicts it regenerates the contract sources and the Xcode
# project, runs the lint, the script tests and the version check, and commits.
# Anything else that conflicts is left in the index for a person; after
# resolving and staging those files, --continue finishes the same steps.
#
#   sync-upstream.sh [--upstream <remote>] [--branch <name>]
#                            [--no-commit] [--skip-checks] [--build]
#   sync-upstream.sh --continue [--no-commit] [--skip-checks] [--build]
#
# --upstream names the remote for crest-browser/Crest; by default the script finds
# it by URL and adds one called "upstream" when none exists. --no-commit stops
# after resolving so the merge can be reviewed. --build also builds the Crest
# scheme in Debug.

script_root="${0:A:h:h:h:h:h}"
# mise puts the repository's pinned Python, .NET, Node and XcodeGen on the PATH.
eval "$(/opt/homebrew/bin/mise env -s zsh)"
cd "$script_root"

upstream_remote=""
upstream_branch="main"
should_commit=1
should_check=1
should_build=0
continuing=0

fail() {
    print -u2 "sync-upstream: $1"
    exit 1
}

while (( $# > 0 )); do
    case "$1" in
        --upstream) upstream_remote="${2:-}"; shift 2 ;;
        --branch) upstream_branch="${2:-}"; shift 2 ;;
        --no-commit) should_commit=0; shift ;;
        --skip-checks) should_check=0; shift ;;
        --build) should_build=1; shift ;;
        --continue) continuing=1; shift ;;
        -h|--help) sed -n '4,22p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) fail "unknown option $1" ;;
    esac
done

is_generated() {
    case "$1" in
        CrestContracts/include/*.h|CrestCore/src/CrestCore.Native/Generated/*|CrestShared/Infrastructure/Core/Generated/*) return 0 ;;
        *) return 1 ;;
    esac
}

# MARK: - Merge

start_merge() {
    [[ -z "$(git status --porcelain)" ]] || fail "commit or stash your changes first"
    ! git rev-parse -q --verify MERGE_HEAD >/dev/null || fail "a merge is in progress; finish it with --continue or 'git merge --abort'"

    if [[ -z "$upstream_remote" ]]; then
        upstream_remote="$(git remote -v | awk '/github\.com[:\/](pauljoda|crest-browser)\/Crest(\.git)? \(fetch\)/ { print $1; exit }')"
    fi
    if [[ -z "$upstream_remote" ]]; then
        git remote add upstream https://github.com/crest-browser/Crest.git
        upstream_remote="upstream"
        print "Added the upstream remote https://github.com/crest-browser/Crest.git."
    fi

    git fetch --quiet "$upstream_remote" "$upstream_branch"
    local target="$upstream_remote/$upstream_branch"
    local current_branch="$(git branch --show-current)"
    [[ -n "$current_branch" ]] || fail "check out the branch that should receive upstream (detached HEAD)"

    if git merge-base --is-ancestor "$target" HEAD; then
        print "Already up to date with $target ($(git rev-parse --short "$target"))."
        exit 0
    fi

    print "Merging $target ($(git rev-parse --short "$target"), $(git rev-list --count --first-parent "HEAD..$target") upstream commits) into $current_branch."
    # The merge leaves conflicts in the index; the exit status only says so.
    git merge --no-ff --no-commit "$target" >/dev/null 2>&1 || true
}

# Resolves the files upstream owns outright. Prints what still needs a person.
resolve_owned_files() {
    local file
    for file in ${(f)"$(git diff --name-only --diff-filter=U)"}; do
        case "$file" in
            Config/Version.xcconfig)
                # The fork never bumps the version; upstream's line is the base.
                git checkout --quiet --theirs -- "$file"
                git add -- "$file"
                print -u2 "  took upstream's $file"
                ;;
            Documentation/ReleaseNotes/*/*.json)
                # Upstream's version files; the fork's notes are entry files beside them.
                git checkout --quiet --theirs -- "$file"
                git add -- "$file"
                print -u2 "  took upstream's $file"
                ;;
            Crest.xcodeproj/*|Website/guides/*)
                # Regenerated from project.yml, or rebuilt from HelpCenter/.
                git checkout --quiet --theirs -- "$file"
                git add -- "$file"
                ;;
            *)
                if is_generated "$file"; then
                    git checkout --quiet --theirs -- "$file"
                    git add -- "$file"
                fi
                ;;
        esac
    done
    git diff --name-only --diff-filter=U
}

# MARK: - Finish

regenerate() {
    local target="$1"
    if [[ -n "$(git diff --name-only HEAD "$target" -- CrestCore/src/CrestCore/Contracts CrestCore/tools CrestContracts/include CrestCore/src/CrestCore.Native/Generated CrestShared/Infrastructure/Core/Generated)" ]]; then
        # The generated sources are not tracked; they are written for the gates and builds.
        print "Regenerating the contract sources."
        mise run -q generate >/dev/null
    fi
    if [[ -n "$(git diff --name-only HEAD "$target" -- project.yml Crest.xcodeproj)" ]]; then
        print "Regenerating the Xcode project."
        xcodegen generate --quiet >/dev/null
    fi
}

check() {
    print "Running the lint, the script tests and the version check."
    mise run -q lint:dotnet >/dev/null
    mise run -q test:scripts >/dev/null 2>&1 \
        || fail "the script tests fail on the merged tree; the merge is staged, not committed"
    mise run -q version check >/dev/null
    mise run -q notes:check >/dev/null
    if (( should_build )); then
        print "Building the Crest scheme."
        xcodebuild build -scheme Crest -configuration Debug -destination 'platform=macOS' \
            CODE_SIGNING_ALLOWED=NO -quiet >/dev/null \
            || fail "the Debug build fails on the merged tree; the merge is staged, not committed"
    fi
}

commit_merge() {
    local target="$1"
    local message_file="$(mktemp)"
    {
        print "Merge upstream $upstream_branch at $(git rev-parse --short "$target")"
        print ""
        print "Brings in these upstream commits:"
        print ""
        git log --first-parent --format='- %s' "HEAD..$target"
    } > "$message_file"
    git commit --quiet --signoff -F "$message_file"
    rm -f "$message_file"
    print "Merged: $(git log --oneline -1)"
}

finish() {
    local target="$1"
    regenerate "$target"
    (( should_check )) && check
    if (( ! should_commit )); then
        print "Merge resolved and staged; review with 'git diff --cached', then 'git commit'."
        return
    fi
    commit_merge "$target"
}

# MARK: - Main

if (( continuing )); then
    git rev-parse -q --verify MERGE_HEAD >/dev/null || fail "no merge is in progress; run without --continue"
    [[ -z "$(git diff --name-only --diff-filter=U)" ]] || fail "unmerged files remain; resolve and 'git add' them first"
    finish MERGE_HEAD
    exit 0
fi

start_merge
unresolved=("${(@f)$(resolve_owned_files)}")
unresolved=("${(@)unresolved:#}")
if (( ${#unresolved} > 0 )); then
    print ""
    print "These files need a person. Read both sides' commits, resolve and 'git add' them, then"
    print "run '$0 --continue' (or 'git merge --abort' to drop the merge):"
    for file in "${unresolved[@]}"; do print "  $file"; done
    exit 1
fi
finish MERGE_HEAD
