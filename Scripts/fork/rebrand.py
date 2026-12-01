#!/usr/bin/env python3
"""Name the app Arma wherever Arma's rules say upstream wrote Crest.

    Scripts/fork/rebrand.py            apply the rules (idempotent)
    Scripts/fork/rebrand.py --check    list what would change; exit 1 if anything would

The rules live in Scripts/fork/rebrand.json:

- `strings` renames the word Crest to Arma inside the quoted strings, template
  strings and markup text of the files it includes. Code is left alone: an
  identifier such as CrestCore never matches the word, and a string with no
  space in it (a key, a path, a name) is never changed.
- `exact` replaces literal text in the files it includes, for build and
  published names (archive names, library names, release titles) that are not
  prose.
- `keep` lists the phrases where Crest is the heraldic crest a Space wears,
  which no rule changes.

`task sync` runs it after every sync (Scripts/fork/sync.sh) and commits what it
changed as a fixup of the identity commit, so a string upstream adds is renamed
the next time it arrives. Add a rule here, never a hand edit, for anything that
upstream keeps rewriting. Strings the apps compile from the string catalog are
renamed at build time by Scripts/fork/brand-strings.py instead.
"""
import argparse
import fnmatch
import json
import re
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent.parent
RULES = Path(__file__).resolve().with_suffix(".json")

# A quoted or template string on one line, or the text between two markup tags.
STRING = re.compile(r'"(?:[^"\\\n]|\\.)*"|\'(?:[^\'\\\n]|\\.)*\'|`(?:[^`\\]|\\.)*`|>[^<>{}\n]*<')


def tracked(include, exclude):
    """The tracked files matching any `include` glob and no `exclude` glob."""
    files = subprocess.run(["git", "-C", str(ROOT), "ls-files"], check=True, capture_output=True,
                           text=True).stdout.splitlines()

    def matches(path, globs):
        return any(fnmatch.fnmatch(path, glob) or fnmatch.fnmatch(path, glob.replace("**/", "")) for glob in globs)

    return [path for path in files if matches(path, include) and not matches(path, exclude)]


class Rebrand:
    def __init__(self, rules):
        self.word = re.compile(rf"\b{re.escape(rules['word'])}\b")
        self.name = rules["name"]
        self.keep = re.compile("|".join(rules["keep"])) if rules["keep"] else None

    def branded(self, text):
        """`text` with the app named `name`, its heraldic phrases kept."""
        if not self.word.search(text):
            return text
        kept = []

        def hold(match):
            kept.append(match.group(0))
            return f"\0{len(kept) - 1}\0"

        masked = self.keep.sub(hold, text) if self.keep else text
        masked = self.word.sub(self.name, masked)
        return re.sub(r"\0(\d+)\0", lambda match: kept[int(match.group(1))], masked)

    def strings(self, text):
        def rename(match):
            literal = match.group(0)
            inner = literal[1:-1]
            # Keys, paths and names carry no space; only prose is renamed.
            if not self.word.search(inner) or " " not in inner.strip():
                return literal
            return literal[0] + self.branded(inner) + literal[-1]

        return STRING.sub(rename, text)


def plan(rules):
    """Each file whose text the rules change, with its new text."""
    rebrand = Rebrand(rules)
    changes = {}

    def text_of(path):
        return changes.get(path, (ROOT / path).read_text(encoding="utf-8"))

    for rule in rules.get("strings", []):
        for path in tracked(rule["include"], rule.get("exclude", [])):
            old = text_of(path)
            new = rebrand.strings(old)
            if new != old:
                changes[path] = new
    for rule in rules.get("exact", []):
        for path in tracked(rule["include"], rule.get("exclude", [])):
            new = text_of(path)
            for before, after in rule["replace"]:
                new = new.replace(before, after)
            if new != text_of(path):
                changes[path] = new
    original = {path: (ROOT / path).read_text(encoding="utf-8") for path in changes}
    return {path: text for path, text in changes.items() if text != original[path]}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--check", action="store_true", help="list what would change and fail if anything would")
    args = parser.parse_args()
    rules = json.loads(RULES.read_text())
    changes = plan(rules)
    if args.check:
        for path in sorted(changes):
            print(f"rebrand: {path} still names Crest where Arma's rules say Arma")
        sys.exit(1 if changes else 0)
    for path, text in changes.items():
        (ROOT / path).write_text(text, encoding="utf-8")
    print(f"rebrand: {len(changes)} file(s) renamed to {rules['name']}" if changes
          else f"rebrand: every rule already says {rules['name']}")


if __name__ == "__main__":
    main()
