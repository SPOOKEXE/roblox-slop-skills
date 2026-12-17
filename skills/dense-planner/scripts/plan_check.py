#!/usr/bin/env python3
"""Checks a dense-planner plan against its repo. Standard library and git only.

Errors (exit 1): a missing section, a path or recipe that does not exist, a name
that no code has, a slice without a gate or a command, an unknown without a
probe, a placeholder, an em dash. Warnings (exit 0): a gate nobody can fail, a name that
only documents mention, a line number past the file's end, a plan too long.

A proposed name or recipe is written `Name` (new) once, anywhere in the plan.
One that history removed is `Name` (gone), and must then really be gone.
A long list goes in a fenced block opened with ```names 184: each name is looked
up, and the number must be how many there are. Other counts and command options
are not checked.

    plan_check.py PLAN.md --repo REPO
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

SECTIONS = ["Goal", "Decisions for you", "Known", "Unknown", "Joins", "Model", "Placement",
            "Instruments", "Goes away", "Slices", "Not doing"]
VAGUE = re.compile(r"\b(fast(er)?|smooth(ly)?|works?|well|proper(ly)?|robust|efficient(ly)?|clean(ly)?|good|better|stable|"
                   r"correct(ly)?|as expected|acceptable)\b", re.I)
OBSERVABLE = re.compile(r"\d|\b(equal|identical|same|every|all|none|no|zero|one|never|only|fails?|refuse[sd]?|gone)\b", re.I)
PLACEHOLDER = re.compile(r"\b(TBD|TODO|FIXME|XXX)\b|\?\?\?|^\s*\.\.\.\s*$", re.M)
FILE_EXTENSIONS = ("md|txt|toml|json|ya?ml|[ch]|cc|cpp|cxx|hpp|hh|inl|rs|cs|py|js|ts|tsx|jsx|lua|luau|go|java|kt|swift|"
                   "glsl|hlsl|wgsl|vert|frag|comp|slang|sh|cmake|gradle|xml|html|css|sql|csproj|sln")
PATH = re.compile(rf"^(?P<path>[\w.@+-]+(/[\w.@+-]+)*(/|\.({FILE_EXTENSIONS})))(:(?P<line>\d+)(-\d+)?)?$")
# CamelCase with two humps, snake_case, ALL_CAPS with an underscore, or scoped names: words prose would not contain.
CAPS = re.compile(r"^[A-Z][A-Z0-9]*(_[A-Z0-9]+)+$")
SCRIPT = re.compile(r"^(\./)?(?P<path>[\w.@+-]+(/[\w.@+-]+)+\.(py|sh|js|ts|mjs|lua|luau|rb|pl|ps1))$")
RUNNER = re.compile(r"(?:^|&&|;|\|)\s*(?:[A-Z_]+=\S+\s+)*(?P<runner>just|make|npm run|pnpm run)\s+(?P<rest>[^&;|]+)")
RECIPE_FILES = {"just": re.compile(r"(^|/)(\.?justfile|[^/]+\.just)$", re.I),
                "make": re.compile(r"(^|/)(GNU)?makefile$|\.mk$", re.I),
                "npm run": re.compile(r"(^|/)package\.json$"),
                "pnpm run": re.compile(r"(^|/)package\.json$")}
NAME = re.compile(r"^(?=.*[a-z])([A-Z]\w*[a-z]\w*[A-Z]\w*|[A-Z][A-Z0-9]*[a-z]\w*[A-Z]\w*|[a-z]+[A-Z]\w*|\w+_\w+|\w+(::|\.)\w[\w:.]*)(\(\))?$")


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True, errors="replace")


def sections(text):
    """Heading to body for every level two heading, outside code blocks."""
    found, name, fenced = {}, None, False
    for line in text.splitlines():
        if line.lstrip().startswith("```"):
            fenced = not fenced
        if not fenced and (match := re.match(r"^##\s+(.*?)\s*$", line)):
            name = match[1]
            found[name] = []
        elif name is not None:
            found[name].append(line)
    return {heading: "\n".join(body) for heading, body in found.items()}


def cells(line):
    return [cell.strip() for cell in re.split(r"(?<!\\)\|", line.strip().strip("|"))]


def tables(body):
    """Every table in a section, as lists of rows keyed by lower case header."""
    result, lines = [], body.splitlines()
    for index, line in enumerate(lines[:-1]):
        if line.lstrip().startswith("|") and re.match(r"^\s*\|[\s:|-]+\|?\s*$", lines[index + 1]):
            header = [cell.lower() for cell in cells(line)]
            rows = []
            for row in lines[index + 2:]:
                if not row.lstrip().startswith("|"):
                    break
                rows.append(dict(zip(header, cells(row) + [""] * len(header))))
            result.append((header, rows))
    return result


def recipes(repo, tracked, runner):
    """Recipe names of one runner over every recipe file in the repo, or None when it has none."""
    files = [file for file in tracked if RECIPE_FILES[runner].search(file) and (repo / file).is_file()]
    if not files:
        return None
    names = set()
    for file in files:
        text = (repo / file).read_text(encoding="utf-8", errors="replace")
        if file.endswith(".json"):
            try:
                names.update(json.loads(text).get("scripts", {}))
            except ValueError:
                continue
        else:
            names.update(re.findall(r"^@?([A-Za-z_][\w.-]*)(?:[ \t][^:\n]*)?:(?!=)", text, re.M))
            names.update(re.findall(r"^alias\s+([\w-]+)", text, re.M))
    return names


def check_lists(repo, text, own):
    """Faults in every ```names N block: a wrong count, a name twice, a name no code has."""
    faults = []
    for stated, body in re.findall(r"^```names[ \t]*(\d*)[ \t]*\n(.*?)^```", text, re.S | re.M):
        listed = re.findall(r"[\w:.]+", body)
        unique = set(listed)
        if stated != str(len(unique)):
            faults.append(f"names block says {stated or 'nothing'}, holds {len(unique)}")
        faults += [f"names block has `{name}` twice" for name in sorted(unique) if listed.count(name) > 1]
        # One search finds most; a name seen only inside a longer listed one is then searched alone.
        code = ["--", ".", ":!*.md", ":!*.txt", *([f":!{own}"] if own else [])]
        patterns = [part for name in sorted(unique) for part in ("-e", name)]
        seen = set(git(repo, "grep", "--untracked", "-ohIF", *patterns, *code).stdout.split()) if patterns else set()
        for name in sorted(unique - seen):
            if not git(repo, "grep", "--untracked", "-lIF", "-e", name, *code).stdout:
                faults.append(f"names block: no code has `{name}`")
    return faults


def check(plan, repo):
    text = plan.read_text(encoding="utf-8")
    errors, warnings = [], []
    found = sections(text)

    def body_of(wanted):
        return next((body for heading, body in found.items() if heading.lower().startswith(wanted.lower())), None)

    for wanted in SECTIONS:
        body = body_of(wanted)
        if body is None:
            errors.append(f"section missing: {wanted} (keep the heading, with one line saying why it does not apply)")
        elif not body.strip():
            errors.append(f"section empty: {wanted}")

    for number, line in enumerate(text.splitlines(), 1):
        if "\u2014" in line:
            errors.append(f"line {number}: em dash")
        if PLACEHOLDER.search(re.sub(r"`[^`]*`", "", line)):
            errors.append(f"line {number}: placeholder: {line.strip()[:80]}")
        if re.search(r"!\[[^\]]*\]\(https?://|<img[^>]+https?://", line):
            warnings.append(f"line {number}: remote image, which will rot")

    slices = [row for header, rows in tables(body_of("Slices") or "") if "done when" in header for row in rows]
    if body_of("Slices") and not slices:
        errors.append("Slices has no table with a 'done when' column")
    for row in slices:
        label = row.get("id") or row.get("slice") or "?"
        gate, command = row.get("done when", ""), row.get("command", "")
        if len(gate) < 4:
            errors.append(f"slice {label}: no gate")
        elif not OBSERVABLE.search(gate) or (VAGUE.search(gate) and not re.search(r"\d", gate)):
            warnings.append(f"slice {label}: can anyone fail this gate? '{gate[:80]}'")
        if len(command) < 2:
            errors.append(f"slice {label}: no command that shows the gate")
        if len(row.get("stop when", "")) < 2:
            warnings.append(f"slice {label}: no stop rule")

    for header, rows in tables(body_of("Unknown") or ""):
        for row in rows:
            label = row.get("#") or row.get("question", "?")[:40]
            for column in ("probe", "settles"):
                if column in header and len(row.get(column, "")) < 4:
                    errors.append(f"unknown {label}: no {column}")

    prose = re.sub(r"^```.*?^```\s*$", "", text, flags=re.S | re.M)
    proposed = {name.removesuffix("()") for name in re.findall(r"`([^`]+)`\s*\(new\)", prose)}
    tracked = set(git(repo, "ls-files", "--cached", "--others", "--exclude-standard").stdout.splitlines())
    gone = {name.removesuffix("()") for name in re.findall(r"`([^`]+)`\s*\(gone\)", prose)}
    known_recipes = {runner: recipes(repo, tracked, runner) for runner in RECIPE_FILES}

    def check_command(quoted):
        for match in RUNNER.finditer(quoted):
            runner = match["runner"]
            # Settings such as preset=release and flags come before the recipe.
            recipe = next((word for word in match["rest"].split() if "=" not in word and not word.startswith("-")), None)
            if recipe is None or known_recipes[runner] is None or not re.match(r"^[A-Za-z_][\w.:-]*$", recipe):
                continue
            marked = any(name == recipe or name.startswith(f"{runner} ") and recipe in name.split() for name in proposed)
            if recipe not in known_recipes[runner] and not marked:
                errors.append(f"no such recipe: `{runner} {recipe}` (mark it (new) if this plan makes it)")
        for word in quoted.split():
            if (match := SCRIPT.match(word)) and match["path"] not in proposed and not (repo / match["path"]).exists():
                errors.append(f"command runs a missing script: `{match['path']}` (mark it (new) if this plan makes it)")

    names = set()
    for quoted in sorted({quote.strip() for quote in re.findall(r"`([^`\n]+)`", prose)}):
        bare = quoted.removesuffix("()")
        if bare in proposed or any(bare.startswith(name.rstrip("/") + "/") for name in proposed):
            continue
        if " " in quoted:
            check_command(quoted)
        elif match := PATH.match(quoted):
            path = match["path"].rstrip("/")
            here = repo / path
            if quoted in gone:
                if here.exists():
                    errors.append(f"marked (gone) but still there: `{quoted}`")
                elif not git(repo, "log", "--all", "-1", "--format=%h", "--", path, f":(glob)**/{path}").stdout:
                    errors.append(f"marked (gone) but history never had it: `{quoted}`")
                continue
            if not here.exists():
                ending = [name for name in tracked if name.endswith("/" + path) or ("/" + path + "/") in "/" + name]
                if not ending:
                    errors.append(f"path not in the repo: `{quoted}` (mark it (new) if this plan makes it)")
                    continue
                here = repo / ending[0]
            if match["line"] and here.is_file():
                length = len(here.read_bytes().splitlines())
                if int(match["line"]) > length:
                    warnings.append(f"`{quoted}`: the file has {length} lines")
        elif NAME.match(quoted) or CAPS.match(quoted):
            names.add(bare)
    own = str(plan.resolve().relative_to(repo)) if plan.resolve().is_relative_to(repo) else None
    errors += check_lists(repo, text, own)
    for name in sorted(names):
        last = re.split(r"::|\.", name)[-1]
        where = git(repo, "grep", "--untracked", "-lIwF", "-e", last).stdout.splitlines()
        where = [file for file in where if file != own]
        in_code = [file for file in where if not file.endswith((".md", ".txt"))]
        if not in_code and CAPS.match(last):
            # Switches and macros are often written without their prefix.
            where = [file for file in git(repo, "grep", "--untracked", "-lIF", "-e", last).stdout.splitlines() if file != own]
            in_code = [file for file in where if not file.endswith((".md", ".txt"))]
        if name in gone:
            if in_code:
                errors.append(f"marked (gone) but still there: `{name}`: {in_code[0]}")
            continue
        if not where:
            errors.append(f"name not in the repo: `{name}` (mark it (new) if this plan makes it)")
        elif not in_code:
            warnings.append(f"only documents mention `{name}`: {where[0]}")

    size = len(text.encode())
    if size > 30_000:
        warnings.append(f"{size // 1000} KB: plans of 7 to 25 KB got built; cut speculation or split by system")
    if not re.search(r"\[(M|C|U|W|G)\]", text):
        warnings.append("no evidence tags: [M] measured, [C] code, [U] user, [W] web, [G] guess")
    return list(dict.fromkeys(errors)), warnings


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("plan", type=Path)
    parser.add_argument("--repo", type=Path, default=Path("."))
    options = parser.parse_args()
    root = git(options.repo, "rev-parse", "--show-toplevel").stdout.strip()
    if not root:
        sys.exit(f"not a git repository: {options.repo}")
    errors, warnings = check(options.plan, Path(root).resolve())
    for line in errors:
        print("error  ", line)
    for line in warnings:
        print("warning", line)
    print(f"{len(errors)} errors, {len(warnings)} warnings")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
