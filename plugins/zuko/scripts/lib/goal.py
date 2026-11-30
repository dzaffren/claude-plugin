#!/usr/bin/env python3
"""Check the ## Brief and the ## Goal of each new shape and spec.

Usage: goal.py check <project dir> <path>...

  check  one "<path>\t<message>" line for each finding, in the order of the
         paths given. A path that is not a zuko doc in docs/specs/
         (stop_scope.in_scope, stop_scope.is_zuko_doc) is skipped. So is a
         doc that is already on the base branch, at the merge-base that
         stop_scope.base_commit finds (D183). A new doc opens with a ## Brief,
         its first ## heading, that has a **Where we are**, a **Your call**
         and a **Next** part, and ## Goal comes right after it (D187). The
         ## Goal needs a **Locked:** line, a goal line and two to four
         numbered points. A new shape also needs a Completes column in the
         slice table under ## Slices, and each Completes cell is point
         numbers or "none", each number a point in the Goal (D185). Code
         blocks are not read.

         No work tree or no base branch: one "note\t..." line, and no doc is
         judged. The formats are in references/brief.md and
         references/goal.md.

Exit 0 printed (nothing when every doc passes). Exit 2 bad usage, git failed,
or a doc cannot be read.
"""
import importlib.util
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))


def _load(name, file):
    """A neighbour by its path, not by import: a host that loads this file
    from `python3 -` has the project folder first on sys.path."""
    spec = importlib.util.spec_from_file_location(name, os.path.join(HERE, file))
    module = importlib.util.module_from_spec(spec)
    sys.modules[name] = module
    spec.loader.exec_module(module)
    return module


pr_body = _load("pr_body", "pr_body.py")
stop_scope = _load("stop_scope", "stop_scope.py")

USAGE = "usage: goal.py check <project dir> <path>..."
POINT = re.compile(r"^([0-9]+)\. ")
COMPLETES = re.compile(r"^(none|[0-9]+(\s*,\s*[0-9]+)*)$")
PARTS = ("Where we are", "Your call", "Next")


def relative(project, path):
    return os.path.relpath(os.path.abspath(path), os.path.abspath(project)).replace(os.sep, "/")


def on_base(project, base, rel):
    return bool(stop_scope.git(project, "ls-tree", "--name-only", "-z", base, "--", rel))


def cells(line):
    return [cell.strip() for cell in pr_body.CELL.split(line.strip())[1:-1]]


def goal_findings(lines):
    """([messages], {point numbers}) for the lines under ## Goal."""
    found, locked, goal_line, points = [], False, False, []
    for line in lines:
        text = line.strip()
        if text.startswith("**Locked:**"):
            locked = True
        elif POINT.match(text):
            points.append(int(POINT.match(text).group(1)))
        elif text and text != "Done when:" and not points:
            goal_line = True
    if not locked:
        found.append("## Goal has no **Locked:** line.")
    if not goal_line:
        found.append("## Goal has no goal line before its Done when points.")
    if not 2 <= len(points) <= 4:
        found.append("## Goal has %d Done when point%s. Write 2 to 4." % (len(points), "" if len(points) == 1 else "s"))
    return found, set(points)


def brief_findings(sections):
    """Messages for the ## Brief, which opens the doc right above ## Goal."""
    headings = list(sections)
    if not headings or headings[0] != "Brief":
        return ["has no ## Brief at its top. A new shape or spec opens with it."]
    found = []
    labels = [line.strip() for line in sections["Brief"]]
    for part in PARTS:
        if not any(label.startswith("**%s**" % part) or label.startswith("**%s:**" % part) for label in labels):
            found.append("## Brief has no **%s** part." % part)
    if "Goal" in sections and (len(headings) < 2 or headings[1] != "Goal"):
        found.append("## Brief is not right above ## Goal.")
    return found


def slice_findings(lines, points):
    """Messages for the first table under ## Slices."""
    rows = []
    for line in lines:
        if line.lstrip().startswith("|"):
            rows.append(cells(line))
        elif rows:
            break
    if not rows:
        return []
    header = [cell.lower() for cell in rows[0]]
    if "completes" not in header:
        return ["has a slice table with no Completes column."]
    at, name = header.index("completes"), header.index("slice") if "slice" in header else 0
    found = []
    for row in rows[1:]:
        if set("".join(row)) <= set("-: ") or len(row) <= at:
            continue
        cell, slice_name = row[at], row[name] if len(row) > name else ""
        if not COMPLETES.match(cell):
            found.append('slice %s has Completes "%s". Write point numbers, such as "1, 2", or "none".' % (slice_name, cell))
            continue
        for number in re.findall(r"[0-9]+", cell):
            if points is not None and int(number) not in points:
                found.append('slice %s has Completes "%s", and the Goal has no point %s.' % (slice_name, cell, number))
    return found


def check(path):
    """[message] for a new zuko doc."""
    try:
        with open(path, encoding="utf-8") as handle:
            sections = pr_body.sections(handle.read())
    except (OSError, UnicodeDecodeError) as error:
        raise OSError("cannot read %s: %s" % (path, getattr(error, "strerror", None) or error))
    found, points = brief_findings(sections), None
    if "Goal" in sections:
        goal, points = goal_findings(sections["Goal"])
        found.extend(goal)
    else:
        found.append("has no ## Goal section. A new shape or spec states its goal.")
    if os.path.basename(path) == "shape.md" and "Slices" in sections:
        found.extend(slice_findings(sections["Slices"], points))
    return found


def main(argv):
    if len(argv) < 3 or argv[0] != "check":
        print(USAGE, file=sys.stderr)
        return 2
    project = argv[1]
    try:
        base = stop_scope.base_commit(project)
        if base is None:
            print("note\tno base branch, so the goal check judged no doc")
            return 0
        for path in argv[2:]:
            rel = relative(project, path)
            if not stop_scope.in_scope(rel) or not os.path.isfile(path) or not stop_scope.is_zuko_doc(path) \
                    or on_base(project, base, rel):
                continue
            for message in check(path):
                print("%s\t%s" % (path, message))
    except (stop_scope.GitError, OSError, UnicodeError) as error:
        print("goal.py: %s" % error, file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    # UTF-8 with LF on every OS; a byte that is not UTF-8 goes out as it came (D98, D99).
    for stream in (sys.stdin, sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="surrogateescape", newline="\n")
    sys.exit(main(sys.argv[1:]))
