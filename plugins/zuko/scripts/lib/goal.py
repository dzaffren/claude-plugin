#!/usr/bin/env python3
"""Check the ## Brief and the ## Goal of each new shape and spec.

Usage: goal.py check <project dir> <path>...
       goal.py story <project dir> <path>...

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
         references/goal.md. The story findings below are printed too.

  story  the same lines, for the same new docs, about each ## Interface (up
         to the next ## heading) and ### Approach (up to the next ## or ###
         heading) that tells no story (D189): no numbered list of two or more
         steps, no line that starts **Like:**, or no line that starts
         **Where it stops:** after it. Code blocks are not read. The format is in
         references/voice.md › "Stories".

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
fence = _load("fence", "fence.py")
stop_scope = _load("stop_scope", "stop_scope.py")

USAGE = "usage: goal.py check <project dir> <path>...\n       goal.py story <project dir> <path>..."
POINT = re.compile(r"^([0-9]+)\. ")
STORIES = ("## Interface", "### Approach")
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


def story_sections(text):
    """[(heading, [lines])] for each ## Interface and ### Approach, with the
    lines outside a code fence under it."""
    found, current, opened = [], None, ""
    for line in text.splitlines():
        if opened:
            if fence.closes(line, opened):
                opened = ""
            continue
        marker = pr_body.FENCE.match(line)
        if marker:
            opened = marker.group(1)
            continue
        if line.startswith("## ") or line.startswith("### "):
            heading = line.strip()
            if heading in STORIES:
                current = (heading, [])
                found.append(current)
            elif line.startswith("## ") or (current and current[0] == "### Approach"):
                current = None
            continue
        if current:
            current[1].append(line)
    return found


def has_steps(lines):
    """A numbered list of two or more items. A blank or indented line goes on
    with the list; any other line ends it."""
    run = 0
    for line in lines:
        if POINT.match(line.strip()):
            run += 1
            if run >= 2:
                return True
        elif line.strip() and not line[:1].isspace():
            run = 0
    return False


def story_findings(text):
    """Messages for each ## Interface and ### Approach that tells no story."""
    found = []
    for heading, lines in story_sections(text):
        labels = [line.strip() for line in lines]
        like = next((at for at, label in enumerate(labels) if label.startswith("**Like:**")), None)
        if not has_steps(lines):
            found.append("%s has no numbered steps. Walk one real example as 1. 2. 3." % heading)
        if like is None:
            found.append("%s has no **Like:** line. Add one analogy from ordinary life." % heading)
        if not any(label.startswith("**Where it stops:**") for label in labels[(like or 0):]):
            found.append("%s has no **Where it stops:** line. Say in one line where the analogy stops working."
                         % heading)
    return found


def read(path):
    try:
        with open(path, encoding="utf-8") as handle:
            return handle.read()
    except (OSError, UnicodeDecodeError) as error:
        raise OSError("cannot read %s: %s" % (path, getattr(error, "strerror", None) or error))


def story(path):
    """[message] for each story that a new zuko doc lacks."""
    return story_findings(read(path))


def check(path):
    """[message] for a new zuko doc."""
    text = read(path)
    sections = pr_body.sections(text)
    found, points = brief_findings(sections), None
    if "Goal" in sections:
        goal, points = goal_findings(sections["Goal"])
        found.extend(goal)
    else:
        found.append("has no ## Goal section. A new shape or spec states its goal.")
    if os.path.basename(path) == "shape.md" and "Slices" in sections:
        found.extend(slice_findings(sections["Slices"], points))
    return found + story_findings(text)


def main(argv):
    if len(argv) < 3 or argv[0] not in ("check", "story"):
        print(USAGE, file=sys.stderr)
        return 2
    project, judge = argv[1], check if argv[0] == "check" else story
    try:
        docs = [path for path in argv[2:] if stop_scope.in_scope(relative(project, path))
                and os.path.isfile(path) and stop_scope.is_zuko_doc(path)]
        if not docs:
            return 0
        base = stop_scope.base_commit(project)
        if base is None:
            print("note\tno base branch, so the %s check judged no doc" % ("goal" if judge is check else "story"))
            return 0
        for path in docs:
            if on_base(project, base, relative(project, path)):
                continue
            for message in judge(path):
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
