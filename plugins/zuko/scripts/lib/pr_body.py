#!/usr/bin/env python3
"""Read a spec's Decided alone rows and its Review section for /ship.

Usage: pr_body.py check  <spec>
       pr_body.py render <spec> [--red <test>]...

The rows are the table under "## Open items", the Review lines are the lines
under "## Review"; both outside code fences, so an example in the spec is
never read as the spec's own. A row is Decided alone when its Status cell is
exactly that, and its Answer then holds "Chose:", "Other:" and "Undo:",
each with text after it, a date at the end of Undo not counted. A label
inside backticks or double quotes is part of the text, not a label. The
rules live in references/ledger.md, the body layout in skills/ship/SKILL.md.
A row with a cell that reads "decided alone" in any case must be a clean row:
7 cells, an ID of O and a number, and the Status exactly "Decided alone". It
is otherwise a problem line, never a skipped row (D220).

  check   each Decided alone row has all three parts, and the Review section
          has at least one run line ("<YYYY-MM-DD> · ..."). Passing, it prints
          what it read: the row count and the run count
  render  the PR body's first three parts: Your call, as a table of the rows
          copied word for word, then the Review lines as they are, then
          Scenarios (D191): one row for each row of the first table under
          "### Test plan", with its Scenario, Test, Result and Point. Result
          is pass, "by hand" when the Command cell is empty or a dash, and
          "fail, as on the base branch" for a test that --red names, which
          a Decided alone row left red. A spec with no Point column shows a
          dash for each point

Exit 0 printed, or the check passed. Exit 1 the check found problems, one line
each; render prints them to stderr and nothing to stdout. Exit 2 bad usage, or
a spec that cannot be read.
"""
import re
import sys

USAGE = "Usage: pr_body.py check <spec>\n       pr_body.py render <spec> [--red <test>]..."

FENCE = re.compile(r"^ {0,3}(`{3,}|~{3,})")
ROW = re.compile(r"^\s*\|")
ID = re.compile(r"O[0-9]+$")
MARKS = re.compile(r"[\W_]+")
CELL = re.compile(r"(?<!\\)\|")
RUN = re.compile(r"^[0-9]{4}-[0-9]{2}-[0-9]{2} · ")
DATE = re.compile(r"\s*[0-9]{4}-[0-9]{2}-[0-9]{2}\s*$")
PARTS = ("Chose:", "Other:", "Undo:")
QUOTED = re.compile(r'(`+).*?\1|"[^"]*"')


def sections(text):
    """{heading: [lines]} for each "## " heading outside a code fence, with
    the lines outside a fence under it. A fence closes on its own character,
    at least as long, with nothing after it, so a ```` block can hold a ```
    example."""
    found, current, fence = {}, None, ""
    for line in text.splitlines():
        marker = FENCE.match(line)
        if fence:
            if marker and marker.group(1)[0] == fence[0] and len(marker.group(1)) >= len(fence) \
                    and not line[marker.end():].strip():
                fence = ""
            continue
        if marker:
            fence = marker.group(1)
            continue
        if line.startswith("## "):
            current = line[3:].strip()
            found.setdefault(current, [])
        elif current is not None:
            found[current].append(line)
    return found


def masked(text):
    """text with each code span and double-quoted string blanked to spaces, the
    same length, so a label quoted inside a part is not read as the next one."""
    return QUOTED.sub(lambda match: " " * len(match.group(0)), text)


def decided(ledger):
    """(rows, problems). A row is (id, what, {part: text}) for each Decided
    alone row, in order. A row with a cell that reads "decided alone" in any
    case is meant as one: it must have 7 cells, an ID of O and a number, and
    the Status exactly "Decided alone", or it is a problem line and no row."""
    rows, problems = [], []
    for line in ledger:
        if not ROW.match(line):
            continue
        cells = [cell.strip() for cell in CELL.split(line.strip())[1:-1]]
        if not any(MARKS.sub(" ", cell.casefold()).strip() == "decided alone" for cell in cells):
            continue
        name = cells[0]
        if len(cells) != 7:
            problems.append("%s  the row has %d cells, a ledger row has 7. "
                            "Write a pipe inside a cell as \\|, and end the row with a pipe." % (name, len(cells)))
        elif not ID.match(name):
            problems.append('%s  the ID reads "%s". Write it as %s.' % (name, name, name.upper()))
        elif cells[5] != "Decided alone":
            problems.append('%s  the Status reads "%s". Write it as Decided alone.' % (name, cells[5]))
        else:
            rows.append(row_parts(cells))
    return rows, problems


def row_parts(cells):
    answer = cells[6]
    bare = masked(answer)
    at = sorted((bare.find(part), part) for part in PARTS if part in bare)
    parts = {}
    for i, (start, part) in enumerate(at):
        end = at[i + 1][0] if i + 1 < len(at) else len(answer)
        parts[part] = answer[start + len(part):end].strip()
    if "Undo:" in parts:
        parts["Undo:"] = DATE.sub("", parts["Undo:"])
    return (cells[0], cells[1], parts)


def listed(article, labels):
    """'no "Other:" and no "Undo:"', one article before each label."""
    named = ['%s "%s"' % (article, label) for label in labels]
    if len(named) == 1:
        return named[0]
    return ", ".join(named[:-1]) + " and " + named[-1]


def review(lines):
    """The Review lines, blank lines at either end dropped."""
    while lines and not lines[0].strip():
        lines = lines[1:]
    while lines and not lines[-1].strip():
        lines = lines[:-1]
    return lines


def test_plan(lines):
    """(scenario, test, command or None, point) for each row of the first
    table under "### Test plan"."""
    rows, inside = [], False
    for line in lines:
        if line.startswith("### "):
            if rows:
                break
            inside = line[4:].strip() == "Test plan"
        elif inside and line.lstrip().startswith("|"):
            rows.append([cell.strip() for cell in CELL.split(line.strip())[1:-1]])
        elif rows:
            break
    if not rows:
        return []
    header = [cell.lower() for cell in rows[0]]
    at = {name: header.index(name) for name in ("scenario", "test", "command", "point") if name in header}

    def cell(row, name, default):
        return row[at[name]] if name in at and at[name] < len(row) else default

    return [(cell(row, "scenario", row[0]), cell(row, "test", ""), cell(row, "command", None),
             cell(row, "point", "") or "—")
            for row in rows[1:] if not set("".join(row)) <= set("-: ")]


def result(test, command, red):
    if any(re.search(r"(?<![\w-])%s(?![\w-])" % re.escape(name), test) for name in red):
        return "fail, as on the base branch"
    if command is not None and command in ("", "—", "-"):
        return "by hand"
    return "pass"


def read(path):
    """(rows, review lines or None, problems, test plan rows)."""
    found = sections(open(path, encoding="utf-8").read())
    problems = []
    if "Open items" not in found:
        problems.append("No '## Open items' section in the spec.")
    rows, unreadable = decided(found.get("Open items", []))
    problems += unreadable
    for row_id, _, parts in rows:
        gone = [part for part in PARTS if part not in parts]
        empty = [part for part in PARTS if part in parts and not parts[part]]
        if gone:
            problems.append("%s  Decided alone row has %s" % (row_id, listed("no", gone)))
        if empty:
            problems.append("%s  Decided alone row has %s" % (row_id, listed("an empty", empty)))
    lines = None
    if "Review" not in found:
        problems.append("No '## Review' section in the spec. Run /review on this branch first.")
    else:
        lines = review(found["Review"])
        if not any(RUN.match(line) for line in lines):
            problems.append("The '## Review' section has no run line. Run /review on this branch first.")
    return rows, lines, problems, test_plan(found.get("Technical plan", []))


def check(rows, lines):
    if not rows:
        print("Decided alone: no rows")
    elif len(rows) == 1:
        print("Decided alone: 1 row, with Chose, Other and Undo")
    else:
        print("Decided alone: %d rows, each with Chose, Other and Undo" % len(rows))
    runs = sum(1 for line in lines if RUN.match(line))
    print("Review: %d run%s recorded" % (runs, "" if runs == 1 else "s"))


def render(rows, lines, plan, red):
    out = ["## Your call", ""]
    if not rows:
        out.append("Nothing was decided without you.")
    else:
        if len(rows) == 1:
            out.append("1 thing was decided without you. It can be undone.")
        else:
            out.append("%d things were decided without you. Each one can be undone." % len(rows))
        out += ["", "| ID | What | Chose | Other | Undo |", "| --- | --- | --- | --- | --- |"]
        for row_id, what, parts in rows:
            out.append("| %s | %s | %s |" % (row_id, what, " | ".join(parts[part] for part in PARTS)))
    out += ["", "## Review", ""] + lines
    out += ["", "## Scenarios", ""]
    if not plan:
        out.append("The spec has no Test plan table.")
    else:
        out += ["| Scenario | Test | Result | Point |", "| --- | --- | --- | --- |"]
        for scenario, test, command, point in plan:
            out.append("| %s | %s | %s | %s |" % (scenario, test, result(test, command, red), point))
    print("\n".join(out))


def main(argv):
    red = argv[3::2]
    if len(argv) < 2 or len(argv) % 2 or argv[0] not in ("check", "render") \
            or (argv[0] == "check" and red) or any(flag != "--red" for flag in argv[2::2]):
        print(USAGE, file=sys.stderr)
        return 2
    try:
        rows, lines, problems, plan = read(argv[1])
    except (OSError, UnicodeDecodeError) as error:
        print("pr_body.py: cannot read %s: %s" % (argv[1], error), file=sys.stderr)
        return 2
    if problems:
        print("\n".join(problems), file=sys.stdout if argv[0] == "check" else sys.stderr)
        return 1
    if argv[0] == "check":
        check(rows, lines)
    else:
        render(rows, lines, plan, red)
    return 0


if __name__ == "__main__":
    # UTF-8 with LF on every OS; a byte that is not UTF-8 goes out as it came (D98, D99).
    for stream in (sys.stdin, sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="surrogateescape", newline="\n")
    sys.exit(main(sys.argv[1:]))
