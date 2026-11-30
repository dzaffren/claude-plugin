#!/usr/bin/env python3
"""Print the git invocations a shell command actually runs.

Reads one shell command on stdin. Prints one line per `git` word — bare, or
a path to git or git.exe, or a path to git's dashed form `git-push` (D139) — its
arguments, unquoted and space-joined, with redirections and git's own options
dropped so the subcommand comes first. A preceding word does not hide it:
`sudo git commit` and `VAR=x git commit` both count. A `git commit` inside a
quoted argument, a heredoc body or a comment is text, not a command, so it is
not printed. A comment follows bash's rule: it starts at an unquoted `#` at the
start of a word, so the `#` in `x#` or `${#name}` is part of the word.

A command that bash runs from inside another one is a command too (D138): a
`$( )` or backtick in double quotes or in an unquoted heredoc body, the
string of a `bash -c`, and the words after `eval`. So is the command that git
runs for an alias set with `-c alias.NAME=VALUE` (D140), or saved in git's
config, and a push with each refspec that `remote.*.push` adds to it. The
config is the one git reads in each directory the command can run in, from
the start dir that `--base <dir>`, `--dir` or `--candidate-dirs` names, or
else this process's working directory. A key whose value the text does not
show is refused.

So is the script a shell, `source` or `.` runs from stdin (D207): a heredoc
body or a here-string. A shell that runs any other stdin, such as a pipe or
a `<( )`, is refused. A `$'...'` word is read with bash's escapes, and
`$"..."` as `"..."` (D209).

With `--dir <base>`, each line is prefixed with the directory that invocation
runs in and a tab: `<base>` moved by a `cd` or `pushd` earlier in a plain `&&`
chain, then by git's own `-C`. The prefix is empty when the text cannot say
where git runs, and the caller must then judge every directory it could be.

With `--candidate-dirs <base>`, it prints those directories, one per line:
`<base>`, then each existing directory that a `cd`, `pushd`, `-C`, `--git-dir`,
`--work-tree`, `GIT_DIR=` or `GIT_WORK_TREE=` word in the command names. Over
64 of them is exit 3.

With `--rm`, it prints the first path that a recursive rm call deletes and
that is /, a path one level under /, or a home dir, and exits 1 (D158). It
exits 0 when there is none.

With `--hidden-words`, it prints nothing and exits 1 when bash may give a git
call words its printed line cannot show: an unquoted backtick ends the call, or
a word before git other than a keyword or `NAME=value` runs it, as `xargs`
does with the words it reads.

Exit 0 with or without output. Exit 3 when the command cannot be parsed, with
the reason on stderr. bash still runs the lines before an unclosed quote, and an
unclosed heredoc to the end of the text, so the caller must block it (D52).
Exit 4 when it is over the length limit.
"""
import fnmatch
import importlib.util
import os
import posixpath
import re
import shlex
import subprocess
import sys

# By its path, not `import program`: a hook that loads this file from
# `python3 -` has the project folder first on sys.path.
_spec = importlib.util.spec_from_file_location(
    "program", os.path.join(os.path.dirname(os.path.abspath(__file__)), "program.py"))
program = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(program)

# <<EOF, <<-EOF, <<'EOF', <<"EOF".
HEREDOC = re.compile(r'<<-?[ \t]*(["\']?)(\w+)\1')

# The same inside a double-quoted `$( )` or backticks, where the walk must
# know the whole delimiter: in `<<EOF-1` bash's is `EOF-1`, not `EOF`.
INNER_HEREDOC = re.compile(HEREDOC.pattern + r"(?=[ \t\n;&|()<>]|$)")

# What ends one command. shlex glues a run of punctuation into a single token,
# so `&&\n` and a blank line both arrive as one token — test the characters,
# not the token. Redirections are not here: `git > log commit` is still one
# command, and treating `>` as an end would lose the subcommand.
SEPARATOR_CHARS = set(";&|()`\n")

# `>`, `>>`, `<`, `>&`. A bare `&` is a separator and is tested first.
REDIRECTION_CHARS = set("<>&")

# A backslash at end of line. The shell deletes the pair outright before it ever
# sees a command, so this is not a separator. Left in, a wrapped invocation
# parses as a bare subcommand and every flag after the break is lost.
#
# Deleted, never replaced with a space: the break can fall inside a word, and
# `git pu\<newline>sh --force` runs as `git push --force`. A space would split
# it into `pu` and `sh` and the force-push guard would never see a `push`.
CONTINUATION = re.compile(r"\\\n")

# shlex grows a word one character at a time, so its parse time is quadratic:
# a 1.1 MB command took a guard 20 s, and a hook that times out lets the call
# through. Over this length tokenise refuses at once, and every caller takes
# its own cannot-parse path (D51). Heredoc bodies are gone before it counts.
# main() gives it its own exit code, so block-dangerous.sh can say what to change.
MAX_COMMAND_CHARS = 65536


# The most directories --candidate-dirs prints. Each named directory is
# resolved from each one found before it, and a hook that times out lets the
# call through.
MAX_CANDIDATE_DIRS = 64

# A word that names the directory git runs in, with the name after the `=`.
DIR_WORD = re.compile(r"^(?:--git-dir=|--work-tree=|GIT_DIR=|GIT_WORK_TREE=)(.+)$")


class TooLong(ValueError):
    pass

# Each nested command is parsed again, one level deeper. Past this depth the
# command is refused, as block-pentest-target.sh refuses shells nested deeper.
MAX_NESTING = 3

# The shells whose -c string is a command, as block-pentest-target.sh lists them.
SHELLS = {"bash", "sh", "zsh", "dash", "ksh", "fish"}

# Inside backticks, bash drops a backslash before `$`, a backtick or a
# backslash, so `\`` there is a nested backtick.
BACKTICK_ESCAPE = re.compile(r"\\([$`\\])")

# NAME=value before a command.
ASSIGNMENT = re.compile(r"^[A-Za-z_][A-Za-z0-9_]*=")

# A -c option group: -c, -lc, -ec.
SHELL_C = re.compile(r"^-[A-Za-z]*c[A-Za-z]*$")

# Words that can stand before `eval` where bash still runs it as a command:
# a keyword, `command`, `builtin` or `time`. As any other word's argument,
# as in `git log -S eval`, it is text.
EVAL_LEADS = {"command", "builtin", "time", "!", "if", "then", "else", "elif",
              "do", "while", "until", "{"}

# Shell options that take the next word as their value: --rcfile, and any
# group with an o or O in it, as bash reads `-euo pipefail` and `-oe pipefail`.
SHELL_OPTIONS_WITH_VALUE = {"--rcfile", "--init-file"}
SHELL_O_GROUP = re.compile(r"^[-+][A-Za-z]*[oO][A-Za-z]*$")

# Where bash starts a new word, so that a `#` after one starts a comment. Not
# `)`: after `$(date)` bash keeps `#x` in the word, and after a subshell's `)`
# it starts a comment, so a `#` there is unclear.
WORD_BREAKS = set(" \t;&|(<>")

# Inside `${...}`, `$'...'`, a backtick, or a `$(` in double quotes, bash's
# quotes and comments are not the walk's, so after one the walk is lost: it
# cannot tell whether a `#` at a word start starts a comment.
LOST_AFTER = ("${", "$'", "`")

# Each bracket the walk counts inside `(( ))`, `$(( ))`, `$[ ]` and `${ }`,
# and the one that closes it.
CLOSES = {"(": ")", "[": "]", "{": "}"}

# Two characters that open a heredoc, arithmetic or an expansion. bash joins
# them across a backslash-newline, but the walk reads one line at a time.
JOINED_OPENERS = ("((", "$(", "${", "$[", "<<")

# Text after an unclear `#` that would change what the walk reads next, if it
# is read as text: a quote, a backtick, a heredoc, or a line continuation.
CHANGES_THE_WALK = re.compile(r"""['"`]|<<|\\$""")

# git's own options, which sit before the subcommand. These take a value.
# git 2.52.0 also takes --attr-source's, --config-env's and --shallow-file's
# as the next word.
GLOBAL_OPTIONS_WITH_VALUE = {
    "-C", "-c", "--git-dir", "--work-tree", "--namespace", "--exec-path",
    "--super-prefix", "--attr-source", "--config-env", "--shallow-file",
}

# `-c alias.NAME=VALUE`. Alias names ignore case: `alias.P` sets `p`.
ALIAS_OPTION = re.compile(r"^alias\.([^=]+)=(.*)$", re.S | re.I)

# Where a config key `alias.NAME` stands in a word: the whole word, as `git
# config` takes it, after the `=` of `GIT_CONFIG_KEY_0=` or `--config-env=`, or
# in quotes, as GIT_CONFIG_PARAMETERS holds it. A message that only mentions
# `alias.p` in a sentence does not match.
ALIAS_KEY = r"(^|[='])alias\.%s('?=|'?$)"

# The config keys that change what a git call runs: an alias, and a remote's
# push refspecs and mirror flag, as `git config --get-regexp` takes them.
CONFIG_KEYS = r"^(alias\..*|remote\..*\.(push|mirror))$"

# `-c remote.NAME.push=VALUE` and `-c remote.NAME.mirror=VALUE`.
PUSH_OPTION = re.compile(r"^remote\..*\.(push|mirror)=(.*)$", re.S | re.I)

# Where a push key stands in a word, in the places ALIAS_KEY looks.
PUSH_KEY = re.compile(r"(?:^|[='])(remote\.[^=']*\.(?:push|mirror))(?:'?=|'?$)", re.I)

# A word that names a config file git reads: `.git/config`, `~/.gitconfig`,
# `/etc/gitconfig` or `~/.config/git/config`. A write to it names no key.
CONFIG_FILE = re.compile(r"git/config|gitconfig", re.I)

# The words a `!` alias gets as `$@` or `$*`, quoted or not.
ALL_ARGS = re.compile(r'"\$[@*]"|\$[@*]')

# The values git reads as false. A key with no `=` is true.
FALSE = {"false", "no", "off", "0", ""}

# The start dir whose config git reads: the <base> of --base, --dir or
# --candidate-dirs, or else this process's working directory.
config_base = None

# What read_config found in each directory, so each parse asks git once.
config_cache = {}

# The one-letter escapes of a `$'...'` word, as bash reads them.
ANSI_C_ESCAPES = {"a": "\a", "b": "\b", "e": "\x1b", "E": "\x1b", "f": "\f", "n": "\n",
                  "r": "\r", "t": "\t", "v": "\v", "\\": "\\", "'": "'", '"': '"', "?": "?"}

# The escapes of a `$'...'` word that take a number or a letter: octal, hex,
# a Unicode code point, and a control character.
ANSI_C_NUMBER = re.compile(r"[0-7]{1,3}|x[0-9A-Fa-f]{1,2}|u[0-9A-Fa-f]{1,4}|U[0-9A-Fa-f]{1,8}|c.", re.S)

# The body of each heredoc that strip_heredocs dropped, and whether its
# delimiter is quoted, under the mark that takes the place of its delimiter.
heredoc_bodies = {}

# A `$( )` or backtick: bash runs it and puts what it prints in the text.
SUBSTITUTION = re.compile(r"\$\(|`")

# The paths that name an fd: /dev/stdin, /dev/stdout and /dev/stderr, and
# /dev/fd/N or /proc/<pid or self>/fd/N.
FD_NAMES = {"/dev/stdin": 0, "/dev/stdout": 1, "/dev/stderr": 2}
FD_PATH = re.compile(r"^/(?:dev/fd|proc/(?:self|\d+)/fd)/(\d+)$")

# The fd before a redirection: a number, as in `2>`, or a name that bash gives
# a new fd, as in `{x}>`.
FD_WORD = re.compile(r"^(?:\d+|\{[A-Za-z_][A-Za-z0-9_]*\})$")

# Why a shell's script cannot be read, with the shell's name. It has no ": ",
# because block-dangerous.sh prints only the part after the last one.
UNREADABLE_SCRIPT = ("%s reads its commands from another program's output; "
                     "write the commands out, or put them in a file")

# What one parse found across each command nested in it: why the push config
# can change before git reads it, and whether a push runs. A push that an
# alias or a `bash -c` runs reads the config that the outer text sets.
parse_state = {"sets": [], "push": False}


def openers_in(line, state):
    """Heredoc delimiters opened by this line, each with where its `<<` word
    starts and ends, and where its comment starts (None for no comment). `state` carries the quote, whether the next
    character starts a word (None when unclear), and whether the walk is lost,
    from one line to the next.

    `echo '<<EOF'` opens nothing — it is a string. Only an unquoted `<<` does,
    which is why the quote state has to be carried in from the line before.
    A comment opens nothing either: `# it's` is no quote, `# <<EOF` no heredoc.

    A backslash that ends the line joins the next line to this word, as bash
    deletes the pair, so the next line starts a word only where the backslash
    stood at one: after `echo a\\`, a `#` on the next line is inside `a#`.

    An unclear `#` is read as text, so the rest of the line is checked too.
    When that text could change what the walk reads next, a quote or a
    heredoc that hides the lines after it, the command cannot be read.

    Inside `(( ))`, `$(( ))`, `$[ ]` and `${ }`, bash reads `<<` as a shift,
    and the line after it runs. But `((cat << X); (true))` is two subshells
    and a heredoc. `closers` holds the bracket that closes each one open
    since one of these started, and a `<<` while any is open cannot be read.
    A bracket closes only its own kind: in `${v:-)}` the `)` is text.
    `tail` is the character before a backslash-newline that ended the line
    before, so that a pair split across the two can be refused.

    Once the walk is lost, a `<<` inside double quotes may open a heredoc in
    a `$( )` or backticks, which bash reads and the walk does not. `inner`
    holds each one, as its delimiter, whether it is `<<-`, and whether it is
    quoted, until strip_heredocs finds the line that ends its body. One found
    on a line of such a body counts too: bash may have ended that body already
    (at `EOF)`, or at a closing backtick), or never opened it (`<<` in single
    quotes or `${ }`), and then the `<<` opens a real heredoc.
    """
    if state["tail"] + line[:1] in JOINED_OPENERS:
        raise ValueError("cannot tell what this backslash-newline joins; put the two lines on one line")
    delimiters = []
    quote, word_start, lost = state["quote"], state["word_start"], state["lost"]
    closers = state["closers"]
    at = 0
    while at < len(line):
        char = line[at]
        if quote:
            if char == quote:
                quote = None
            elif char == "\\" and quote == '"':
                at += 1
            elif quote == '"' and line.startswith(("$(", "${", "`"), at):
                lost = True
            elif (quote == '"' and lost and line.startswith("<<", at)
                    and not line.startswith("<<<", at) and line[at - 1:at] != "<"):
                match = INNER_HEREDOC.match(line, at)
                if not match:
                    raise ValueError('cannot tell where a heredoc inside "$( )" ends; put the command in a file')
                state["inner"].append((match.group(2), match.group(0).startswith("<<-"),
                                       bool(match.group(1))))
            word_start = False
        elif char in "'\"":
            quote = char
            word_start = False
        elif char == "\\":
            if at == len(line) - 1:
                state.update(quote=quote, word_start=word_start, lost=lost, closers=closers,
                             tail=line[at - 1:at])
                return delimiters, None
            at += 1
            word_start = False
        elif char == "#" and (word_start is None or (word_start and lost)):
            if CHANGES_THE_WALK.search(line, at):
                raise ValueError("cannot tell whether a # starts a comment here; remove the comment")
            word_start = False
        elif char == "#" and word_start:
            state.update(quote=quote, word_start=True, lost=lost, closers=closers, tail="")
            return delimiters, at
        elif line.startswith("<<<", at):
            at += 2                      # a here-string, not a heredoc
            word_start = True
        else:
            lost = lost or line.startswith(LOST_AFTER, at)
            if closers and line.startswith("<<", at):
                raise ValueError("cannot tell whether this << starts a heredoc or shifts a number; put the command in a file")
            if line.startswith("((", at) or (char in "[{" and line[at - 1:at] == "$"):
                closers.append(CLOSES[char])
            elif closers and CLOSES.get(char) == closers[-1]:
                closers.append(closers[-1])
            elif closers and char == closers[-1]:
                closers.pop()
            match = INNER_HEREDOC.match(line, at)
            if not match and line.startswith("<<", at):
                # A delimiter read only in part (`<<E-F`), or quoted in a form
                # the walk does not read (`<<'E-F'`, `<<\EOF`), hides where
                # bash ends the body, and the lines after it.
                word = re.split(r"[ \t;&|()<>]", line[at + 2:].lstrip("-").lstrip(" \t"), 1)[0]
                raise ValueError("cannot tell where heredoc %s ends; put the command in a file"
                                 % (word or "after <<"))
            if match:
                delimiters.append((match.group(2), match.group(0).startswith("<<-"),
                                   bool(match.group(1)), match.start(), match.end()))
                at = match.end() - 1
                word_start = False
            else:
                word_start = None if char == ")" else char in WORD_BREAKS
        at += 1
    state.update(quote=quote, word_start=True, lost=lost, closers=closers, tail="")
    return delimiters, None


def walk_state(state):
    return state["quote"], state["word_start"], state["lost"], tuple(state["closers"]), state["tail"]


def strip_heredocs(command):
    """Drop heredoc bodies and comments. They are raw text; shlex would read
    them as words.

    A heredoc inside a double-quoted `$( )` stays: its body is the text of
    the quoted word, as in `git commit -m "$(cat <<'EOF'`. bash skips the
    quotes in that body, but the walk and shlex read them. So each line of the
    body must leave the walk's state as it found it, or a `"` there would turn
    the lines after the heredoc into a string. A body that bash may join to
    the next line at a backslash, or that holds a heredoc the walk would drop,
    has no line the walk can trust as its end.

    bash runs each `$( )` and backtick in the body of a heredoc whose
    delimiter is not quoted. The command in each one, with its own heredoc
    bodies and comments dropped, is added at the end as lines of their own,
    so tokenise reads it as a command.

    Each body is kept in `heredoc_bodies` under a mark, and the mark takes the
    place of its delimiter, so stdin_scripts can read the body a shell gets.
    """
    lines = command.split("\n")
    kept = []
    found = []
    index = 0
    state = {"quote": None, "word_start": True, "lost": False, "closers": [], "tail": "",
             "inner": []}
    while index < len(lines):
        line = lines[index]
        body = bool(state["inner"])
        before = walk_state(state)
        delimiters, comment = openers_in(line, state)
        kept.append(line if comment is None else line[:comment])
        index += 1
        if state["inner"]:
            delimiter, dash, quoted = state["inner"][0]
            if body and walk_state(state) != before:
                raise ValueError('cannot tell whether the lines after a heredoc inside "$( )" are quoted; put the command in a file')
            if delimiters or (line.endswith("\\") and not (body and quoted)):
                raise ValueError('cannot tell where a heredoc inside "$( )" ends; put the command in a file')
            if body and (line.lstrip("\t") if dash else line) == delimiter:
                state["inner"].pop(0)
        marks = []
        for delimiter, dash, quoted, opens, ends in delimiters:
            # Bodies are never scanned for quotes: an apostrophe in prose is
            # an apostrophe, not the start of a string. The end is the line
            # bash compares: the delimiter alone, or after tabs for `<<-`.
            start = index
            while index < len(lines) and (lines[index].lstrip("\t") if dash else lines[index]) != delimiter:
                index += 1
            if index >= len(lines):
                raise ValueError("heredoc %s is never closed" % delimiter)
            if not quoted:
                found.extend(within_recursion(body_commands, "\n".join(lines[start:index])))
            mark = "ZUKO_HEREDOC_%d" % len(heredoc_bodies)
            heredoc_bodies[mark] = ("\n".join(body.lstrip("\t") if dash else body
                                              for body in lines[start:index]), quoted)
            marks.append((opens, ends, mark))
            index += 1
        for opens, ends, mark in reversed(marks):
            kept[-1] = kept[-1][:opens] + "<< " + mark + kept[-1][ends:]
    if state["quote"]:
        raise ValueError("unbalanced %s quote" % state["quote"])
    return "\n".join(kept + found)


def within_recursion(scan, text):
    """scan(text), with Python's recursion limit read as a parse failure:
    each nested `$( )` is one more call, and every caller handles ValueError."""
    try:
        return scan(text)
    except RecursionError:
        raise ValueError("substitutions nested too deep; put the inner command in a file")


def substitution_end(text, at):
    """The index after the `)` or backtick that closes the `$(` or backtick
    at `at`, as bash reads it.

    Inside `$( )` bash starts a new command: its own quotes, nested `$( )`
    and backticks, comments and heredoc bodies, so a `)` in any of them does
    not close it. A `case` there has a `)` that closes nothing, so it is
    refused. Inside backticks, a backslash escapes the next character, and the
    next backtick closes it.
    """
    if text[at] == "`":
        index = at + 1
        while index < len(text):
            if text[index] == "\\":
                index += 1
            elif text[index] == "`":
                return index + 1
            index += 1
        raise ValueError("a backtick is never closed")
    index = at + 2
    depth = 1
    heredocs = []
    word_start = True
    while index < len(text):
        char = text[index]
        if char == "\n" and heredocs:
            index = heredoc_bodies_end(text, index + 1, heredocs)
            heredocs = []
            word_start = True
            continue
        if char == "\\":
            index += 2
            word_start = False
            continue
        if char == "'":
            close = text.find("'", index + 1)
            if close < 0:
                raise ValueError("a ' quote inside $( ) is never closed")
            index = close + 1
        elif char == '"':
            index = quoted_end(text, index + 1, [])
        elif text.startswith("$$", index):
            index += 2                  # the shell's PID: a quote after it is a plain quote
        elif text.startswith("$'", index):
            index = ansi_quoted_end(text, index + 2)
        elif text.startswith("${", index):
            index = parameter_end(text, index)
        elif char == "`" or text.startswith("$(", index):
            index = arithmetic_end(text, index, []) or substitution_end(text, index)
        elif char == "#" and word_start:
            newline = text.find("\n", index)
            index = len(text) if newline < 0 else newline
            continue
        elif text.startswith("<<", index) and not text.startswith("<<<", index):
            match = INNER_HEREDOC.match(text, index)
            if not match:
                raise ValueError("cannot tell where a heredoc inside $( ) ends; put the command in a file")
            heredocs.append((match.group(2), match.group(0).startswith("<<-")))
            index = match.end()
        elif text.startswith("<<<", index):
            index += 3
        elif word_start and re.match(r"case[ \t\n]", text[index:index + 5]):
            raise ValueError("cannot tell where a $( ) with a case in it ends; put the command in a file")
        else:
            if char == "(":
                depth += 1
            elif char == ")":
                depth -= 1
                if depth == 0:
                    return index + 1
            word_start = char in WORD_BREAKS or char in "\n)"
            index += 1
            continue
        word_start = False
    raise ValueError("a $( ) is never closed")


def heredoc_bodies_end(text, index, heredocs):
    """The index after the bodies of `heredocs`, which start at `index`.

    bash 5.1 also ends a body in `$( )` at a line such as `EOF)`, which other
    versions read as body text, so a line that starts with the delimiter and
    is not the delimiter alone is refused.
    """
    for delimiter, dash in heredocs:
        while True:
            if index >= len(text):
                raise ValueError("heredoc %s inside $( ) is never closed" % delimiter)
            newline = text.find("\n", index)
            end = len(text) if newline < 0 else newline
            line = text[index:end]
            line = line.lstrip("\t") if dash else line
            index = end + 1
            if line == delimiter:
                break
            if line.startswith(delimiter):
                raise ValueError("cannot tell where heredoc %s inside $( ) ends; put the command in a file" % delimiter)
    return min(index, len(text))


def quoted_end(text, index, found):
    """The index after the `"` that closes a double-quoted word whose text
    starts at `index`. The text of each `$( )` and backtick in it goes on
    `found`."""
    while index < len(text):
        char = text[index]
        if char == "\\":
            index += 2
            continue
        if char == '"':
            return index + 1
        if char == "`" or text.startswith("$(", index):
            index = substitution_or_arithmetic_end(text, index, found)
            continue
        index += 1
    raise ValueError('a " quote is never closed')


def substitution_or_arithmetic_end(text, at, found):
    """The index after the `$( )`, backtick or `$(( ))` at `at`. A
    substitution's text goes on `found`, and so does each one in arithmetic."""
    end = arithmetic_end(text, at, found)
    if end is None:
        end = substitution_end(text, at)
        found.append(text[at:end])
    return end


def arithmetic_end(text, at, found):
    """The index after the `))` that closes the `$((` at `at`, or None when it
    is not arithmetic. A `<<` there is a shift. The text of each `$( )` and
    backtick in it goes on `found`.

    bash reads `$((git push) )` and `$((git push); true)` as a `$( )` that
    starts with a subshell: the `(` after `$(` closes with no `)` right after
    it. Then it is not arithmetic.
    """
    if not text.startswith("$((", at):
        return None
    inner = []
    index = at + 3
    depth = 2
    while index < len(text):
        char = text[index]
        if char == "\\":
            index += 2
            continue
        if char == "`" or text.startswith("$(", index):
            index = substitution_or_arithmetic_end(text, index, inner)
            continue
        if char == "(":
            depth += 1
        elif char == ")":
            depth -= 1
            if depth == 1:
                if text[index + 1:index + 2] != ")":
                    return None
                found.extend(inner)
                return index + 2
        index += 1
    return None


def parameter_end(text, at):
    """The index after the `}` that closes the `${` at `at`. A `)` in it,
    as in `${x:-)}`, does not close a `$( )` around it."""
    index = at + 2
    while index < len(text):
        char = text[index]
        if char == "\\":
            index += 2
        elif char == "'":
            close = text.find("'", index + 1)
            if close < 0:
                raise ValueError("a ' quote inside ${ } is never closed")
            index = close + 1
        elif char == '"':
            index = quoted_end(text, index + 1, [])
        elif text.startswith("${", index):
            index = parameter_end(text, index)
        elif char == "`" or text.startswith("$(", index):
            index = substitution_or_arithmetic_end(text, index, [])
        elif char == "}":
            return index + 1
        else:
            index += 1
    raise ValueError("a ${ } is never closed")


def ansi_quoted_end(text, index):
    """The index after the `'` that closes a `$'...'` word, where a backslash
    escapes the next character."""
    while index < len(text):
        if text[index] == "\\":
            index += 2
            continue
        if text[index] == "'":
            return index + 1
        index += 1
    raise ValueError("a $' quote is never closed")


def ansi_c_value(body):
    """The text of a `$'...'` word whose body is `body`, with bash's escapes
    read. A NUL ends it, as it ends bash's word. An escape bash does not know
    keeps its backslash."""
    out = []
    index = 0
    while index < len(body):
        char = body[index]
        escape = body[index + 1:index + 2]
        if char != "\\" or not escape:
            out.append(char)
            index += 1
        elif escape in ANSI_C_ESCAPES:
            out.append(ANSI_C_ESCAPES[escape])
            index += 2
        else:
            match = ANSI_C_NUMBER.match(body, index + 1)
            if not match:
                out.append(char)
                index += 1
                continue
            code = match.group(0)
            if code[0] == "c":
                out.append(chr(ord(code[1]) & 0x1f))
            elif code[0] in "xuU":
                point = min(int(code[1:], 16), 0x10FFFF)
                out.append("\ufffd" if 0xD800 <= point <= 0xDFFF else chr(point))
            else:
                out.append(chr(int(code, 8) & 0xff))
            index = match.end()
    return "".join(out).split("\0")[0]


def body_commands(body):
    """The command in each `$( )` and backtick of an unquoted heredoc body,
    with its own heredoc bodies and comments dropped. bash reads quotes there
    as text, and a backslash escapes `$`, a backtick or a backslash."""
    found = []
    index = 0
    while index < len(body):
        if body[index] == "\\":
            index += 2
        elif body[index] == "`" or body.startswith("$(", index):
            index = substitution_or_arithmetic_end(body, index, found)
        else:
            index += 1
    return [strip_heredocs(inner_command(sub)) for sub in found]


def quoted_substitutions(text):
    """The text inside each `$( )` and backtick that sits in double quotes.

    An unquoted one is not taken: shlex splits it at its `(` or backtick, so
    the walk already reads the command in it. Its quotes are the walk's
    quotes, so this walk goes on through it.
    """
    found = []
    index = 0
    while index < len(text):
        char = text[index]
        if char == "\\":
            index += 2
        elif text.startswith("$$", index):
            index += 2                  # the shell's PID: a quote after it is a plain quote
        elif text.startswith("$'", index):
            index = ansi_quoted_end(text, index + 2)
        elif char == "'":
            close = text.find("'", index + 1)
            if close < 0:
                raise ValueError("unbalanced ' quote")
            index = close + 1
        elif char == '"':
            index = quoted_end(text, index + 1, found)
        else:
            index += 1
    return [inner_command(sub) for sub in found]


def bash_quotes(command):
    """`command` with each `$'...'` written as a plain quoted word of its value,
    and the `$` of each `$"` dropped, outside other quotes (D209). shlex reads
    `$'\\x70ush'` as `$\\x70ush`, where bash runs `push`."""
    out = []
    index = 0
    while index < len(command):
        char = command[index]
        if char == "\\":
            out.append(command[index:index + 2])
            index += 2
        elif command.startswith("$$", index):
            out.append("$$")            # the shell's PID: a quote after it is a plain quote
            index += 2
        elif command.startswith("$'", index):
            end = ansi_quoted_end(command, index + 2)
            out.append("'%s'" % ansi_c_value(command[index + 2:end - 1]).replace("'", "'\\''"))
            index = end
        elif command.startswith('$"', index):
            index += 1
        elif char == "'":
            close = command.find("'", index + 1)
            if close < 0:
                raise ValueError("unbalanced ' quote")
            out.append(command[index:close + 1])
            index = close + 1
        elif char == '"':
            end = quoted_end(command, index + 1, [])
            out.append(command[index:end])
            index = end
        else:
            out.append(char)
            index += 1
    return "".join(out)


def inner_command(substitution):
    """The command inside a `$( )` or backtick, as written in the text."""
    if substitution.startswith("`"):
        return BACKTICK_ESCAPE.sub(r"\1", substitution[1:-1])
    return substitution[2:-1]


def shell_strings(tokens):
    """The command string of each `bash -c` and the like, and the words after
    each `eval` that bash runs as a command, joined as eval joins them."""
    found = []
    words = []
    for token in tokens + ["\n"]:
        if not is_separator(token):
            words.append(token)
            continue
        for at, word in enumerate(words):
            if word == "eval" and all(lead in EVAL_LEADS or ASSIGNMENT.match(lead)
                                      for lead in words[:at]):
                found.append(" ".join(words[at + 1:]))
                break
            if os.path.basename(word) in SHELLS:
                string = shell_string(words[at + 1:])
                if string is not None:
                    found.append(string)
        words = []
    return found


def shell_string(args):
    """The string a shell runs from -c: its first word that is not an option,
    when a -c group is among its options. `--` ends the options, and
    `-o pipefail`, `-O extglob` and `--rcfile f` take a value."""
    has_c = False
    rest = list(args)
    while rest:
        word = rest.pop(0)
        if word in ("--", "-"):
            break
        if word.startswith(("-", "+")):
            has_c = has_c or bool(SHELL_C.match(word))
            if takes_shell_value(word) and rest:
                rest.pop(0)
            continue
        return word if has_c else None
    return rest[0] if has_c and rest else None


def path_fd(word):
    """The fd that a path names, in any spelling: 0 for /dev//stdin, 3 for
    /dev/./fd/3. None for any other word."""
    if not word.startswith("/"):
        return None
    path = posixpath.normpath(re.sub(r"/+", "/", word))
    match = FD_PATH.match(path)
    return int(match.group(1)) if match else FD_NAMES.get(path)


def script_fd(args):
    """The fd a shell reads its commands from: 0 with -s, or with no -c string
    and no script file, else the fd its script path names, such as
    /dev/stdin or /dev/fd/3. None for a -c string or a script file."""
    if shell_string(args) is not None:
        return None
    rest = list(args)
    while rest:
        word = rest.pop(0)
        if word in ("--", "-"):
            break
        if not word.startswith(("-", "+")):
            return path_fd(word)
        if re.match(r"^-[A-Za-z]*s[A-Za-z]*$", word):
            return 0
        if takes_shell_value(word) and rest:
            rest.pop(0)
    return path_fd(rest[0]) if rest else 0


def reads_stdin(args):
    """True when a shell takes its commands from stdin or another fd, not
    from a -c string or a script file."""
    return script_fd(args) is not None


def takes_shell_value(option):
    return option in SHELL_OPTIONS_WITH_VALUE or bool(SHELL_O_GROUP.match(option))


def script_word(args):
    """The script a shell runs: its first word that is not an option or an
    option's value, or None. `--` and `-` end the options."""
    rest = list(args)
    while rest:
        word = rest.pop(0)
        if word in ("--", "-"):
            return rest[0] if rest else None
        if not word.startswith(("-", "+")):
            return word
        if takes_shell_value(word) and rest:
            rest.pop(0)
    return None


def prints_and_exits(args):
    """True when a shell gets --version or --help as an option: among the long
    options that come before any short option or `--`."""
    for word in args:
        if word in ("--version", "--help"):
            return True
        if not word.startswith("--") or word == "--":
            return False
    return False


def stdin_shell(words):
    """The name of the shell in this command that runs its commands from an
    fd (D208), or of `source` or `.` at its start that does, with that fd.
    None when there is none. A `<( )` as the script is another program's
    output, and is refused."""
    for at, word in enumerate(words):
        args = words[at + 1:]
        name = os.path.basename(word)
        if name in SHELLS and shell_string(args) is None:
            if script_word(args) == "<(":
                raise ValueError(UNREADABLE_SCRIPT % name)
            fd = script_fd(args)
            if fd is not None and not prints_and_exits(args):
                return name, fd
        elif (word in ("source", ".")
              and all(lead in EVAL_LEADS or ASSIGNMENT.match(lead) for lead in words[:at])):
            if args[:1] == ["<("]:
                raise ValueError(UNREADABLE_SCRIPT % word)
            fd = path_fd(args[0]) if args else 0
            return None if fd is None else (word, fd)
    return None


def stdin_scripts(tokens):
    """The text that each shell runs from its stdin, or from the fd its script
    path names, as a command (D207): a heredoc body or a here-string. A script
    file after `<` is not read, as `bash script.sh` is not. Any other input,
    such as a pipe, `< <( )`, or a here-string or unquoted heredoc that holds
    a `$( )` or backtick, is another program's output, and is refused. Each
    redirection sets the fd its number names, 0 by default, and `<&3` or
    `< /dev/fd/3` copies fd 3 as it stands, in the order bash applies them."""
    found = []
    command = []
    for token in tokens + ["\n"]:
        if not is_separator(token):
            command.append(token)
            continue
        words, fds, at = [], {}, 0
        while at < len(command):
            fd = 0
            if FD_WORD.match(command[at]) and is_redirection(command[at + 1] if at + 1 < len(command) else ""):
                fd, at = int(command[at]) if command[at].isdigit() else command[at], at + 1
            word = command[at]
            if word.startswith("<") and word != "<(" and not is_redirection(word):
                fds[fd] = ("<(", word)  # a `<<<` that shlex glued to a backtick
                break
            if not is_redirection(word):
                words.append(word)
                at += 1
                continue
            target = command[at + 1] if at + 1 < len(command) else ""
            at += 2
            if word == "<&" or (word == "<" and path_fd(target) is not None):
                source = path_fd(target) if word == "<" else int(target) if target.isdigit() else None
                fds[fd] = fds.get(source, (None, None))
            elif word.startswith("<"):
                fds[fd] = (word, target)
            if target == "<(":
                break                   # the words after it are the substitution's
        command = []
        reader = stdin_shell(words)
        if reader is None:
            continue
        name, fd = reader
        kind, target = fds.get(fd, (None, None))
        if kind == "<<<" and target and not target.endswith("$") and not SUBSTITUTION.search(target):
            found.append(target)
        elif kind == "<<" and target in heredoc_bodies:
            body, quoted = heredoc_bodies[target]
            if not quoted and SUBSTITUTION.search(body):
                raise ValueError(UNREADABLE_SCRIPT % name)
            found.append(body)
        elif kind != "<" or target == "<(":
            raise ValueError(UNREADABLE_SCRIPT % name)
    return found


def read_config(directory):
    """The (key, value) pairs of CONFIG_KEYS that git reads in `directory`:
    the system, global and repo files, with their includes, in git's order.
    A key with no `=` has the value None. A git that cannot start, or a
    directory git cannot read, gives none, as git then runs no alias there."""
    if directory not in config_cache:
        pairs = []
        try:
            result = subprocess.run(program.argv(["git", "-C", native_path(directory), "config", "--null",
                                                  "--get-regexp", CONFIG_KEYS]),
                                    capture_output=True, timeout=5)
        except subprocess.TimeoutExpired:
            raise ValueError("git config did not answer in 5 seconds")
        except (OSError, ValueError):
            result = None
        if result is not None and result.returncode == 0:
            for entry in result.stdout.decode("utf-8", "surrogateescape").split("\0"):
                if entry:
                    key, newline, value = entry.partition("\n")
                    pairs.append((key, value if newline else None))
        config_cache[directory] = pairs
    return config_cache[directory]


def config_entries(tokens):
    """read_config of each directory a git call in `tokens` can run in: the
    start dir, the project dir, and each one that candidate_dirs lists."""
    dirs = candidate_dirs(tokens, config_base or os.getcwd())
    if os.environ.get("CLAUDE_PROJECT_DIR"):
        dirs.append(os.environ["CLAUDE_PROJECT_DIR"])
    return [pair for directory in dict.fromkeys(dirs) for pair in read_config(directory)]


def config_strings(tokens):
    """For each git call, the commands git runs for the config it reads (D140,
    config-aliases). An alias that the call sets with `-c alias.NAME=VALUE`,
    or else each one in git's config, is the same words with the alias
    replaced, so the next parse reads a chain. A `!` value is a shell command
    with the call's arguments after it and in place of `$@`, in a directory
    the walk cannot know. The call as written stays, because git ignores an
    alias that has a builtin's name.

    The second list holds the words of each push call with a `remote.*.push`
    refspec that forces or deletes, `+` or `:`, at its end, and with
    `--mirror` for a true `remote.*.mirror`. git gives these values to no
    shell, so the words are not parsed again, and a plain refspec, glob or
    not, is left out. The call as written stays here too: a refspec on it
    still takes a `+`.

    A key the text names but does not show the value of, as in
    `--config-env alias.p=X`, `GIT_CONFIG_KEY_0=alias.p` or `git config
    alias.p push`, raises ValueError, and so does an inline value with `$` or
    a backtick: shlex has dropped the quotes that say whether bash expands it.
    A push key in such a place, a word outside a git call that names a config
    file, and a `git remote` with `--mirror` go to parse_state, which tokenise refuses when a
    push runs anywhere in the command. An inline push key of a call whose
    alias is a `!` value goes there too: git hands it to the shell's git."""
    found = []
    pushed = []
    words = []
    config = None
    read_all = set()
    git_words = set()
    for index, token in enumerate(tokens + ["\n"]):
        if not is_separator(token):
            words.append((index, token))
            continue
        for at, (_, word) in enumerate(words):
            if program_word(word, "git") != []:
                continue
            git_words.update(index for index, _ in words[at:])
            aliases = {}
            pushes = []
            read = set()
            at_sub = at + 1
            while at_sub < len(words):
                option = words[at_sub][1]
                if is_redirection(option):
                    at_sub += 2
                elif option.isdigit() and at_sub + 1 < len(words) and is_redirection(words[at_sub + 1][1]):
                    at_sub += 1
                elif option.startswith("-"):
                    if option in GLOBAL_OPTIONS_WITH_VALUE and at_sub + 1 < len(words):
                        value_at, value = words[at_sub + 1]
                        alias = ALIAS_OPTION.match(value) if option == "-c" else None
                        push = PUSH_OPTION.match(value) if option == "-c" else None
                        if alias and not any(ch in alias.group(2) for ch in "$`"):
                            aliases[alias.group(1).lower()] = alias.group(2)
                            read.add(value_at)
                        elif push and not any(ch in push.group(2) for ch in "$`"):
                            pushes.append((push.group(1).lower(), push.group(2)))
                            read.add(value_at)
                        at_sub += 2
                    else:
                        at_sub += 1
                else:
                    break
            if at_sub >= len(words):
                continue
            name = words[at_sub][1].lower()
            hidden = [other for other_at, other in enumerate(tokens) if other_at not in read]
            named = re.compile(ALIAS_KEY % re.escape(name), re.I)
            if any(named.search(other) for other in hidden):
                raise ValueError("the git alias %s gets a value this guard cannot read; "
                                 "write out the command it stands for" % name)
            plain = [word for _, word in words]
            if name in aliases:
                values = [aliases[name]]
            else:
                config = config_entries(tokens) if config is None else config
                values = [value for key, value in config if key == "alias." + name and value]
            for value in values:
                if value.startswith("!"):
                    args = shlex.join(plain[at_sub + 1:])
                    found.append('cd "$GIT_PREFIX" && %s %s' % (ALL_ARGS.sub(lambda _: args, value[1:]), args))
                elif [part.lower() for part in shlex.split(value)[:1]] != [name]:
                    found.append(shlex.join(plain[:at_sub] + shlex.split(value) + plain[at_sub + 1:]))
            if not any(value.startswith("!") for value in values):
                read_all |= read
            if name == "remote" and any(other.startswith("--mi") and not other.endswith("=fetch")
                                        for _, other in words[at_sub + 1:]):
                parse_state["sets"].append("the git push reads remote.*.mirror, which git remote add "
                                           "--mirror sets; run the git remote add first, then the push")
            if name != "push":
                continue
            parse_state["push"] = True
            if not pushes:
                config = config_entries(tokens) if config is None else config
                pushes = [(key.rsplit(".", 1)[1], value) for key, value in config
                          if key.startswith("remote.") and key.endswith((".push", ".mirror"))]
            for kind, value in pushes:
                if kind == "push" and value and value.startswith(("+", ":")):
                    pushed.append(plain + [value])
                elif kind == "mirror" and (value is None or value.lower() not in FALSE):
                    pushed.append(plain + ["--mirror"])
        words = []
    for other_at, other in enumerate(tokens):
        if other_at in read_all:
            continue
        if key := PUSH_KEY.search(other):
            parse_state["sets"].append("the git push reads %s, which this command sets; "
                                       "run the git config first, then the push" % key.group(1))
        elif other_at not in git_words and CONFIG_FILE.search(other):
            parse_state["sets"].append("the git push reads git's config file, which this command "
                                       "names; run that command first, then the push")
    return found, pushed


def tokenise(command, depth=0):
    """The words of `command`, then, after a newline token, the words of each
    command nested in it: a `$( )` or backtick in double quotes, the string of
    a `bash -c`, the words after `eval` (D138), a shell's script on stdin
    (D207), and each git call as its config makes git run it. A newline is a
    separator, so each caller judges a nested command as one of its own."""
    command = CONTINUATION.sub("", command)
    if len(command) > MAX_COMMAND_CHARS:
        raise TooLong("the command is over %d characters" % MAX_COMMAND_CHARS)
    command = within_recursion(bash_quotes, command)
    if depth == 0:
        parse_state["sets"], parse_state["push"] = [], False
    lex = shlex.shlex(command, posix=True, punctuation_chars="();<>|&`\n")
    lex.whitespace_split = True
    lex.whitespace = " \t\r"
    lex.commenters = ""                  # strip_heredocs drops comments, as bash reads them
    tokens = list(lex)
    expanded, pushed = config_strings(tokens)
    nested = (within_recursion(quoted_substitutions, command) + shell_strings(tokens)
              + stdin_scripts(tokens) + expanded)
    if nested and depth >= MAX_NESTING:
        raise ValueError("commands nested more than %d deep; put the inner command in a file" % MAX_NESTING)
    for inner in nested:
        tokens.append("\n")
        tokens.extend(tokenise(strip_heredocs(inner), depth + 1))
    for words in pushed:
        tokens.append("\n")
        tokens.extend(words)
    if depth == 0 and parse_state["push"] and parse_state["sets"]:
        raise ValueError(parse_state["sets"][0])
    return tokens


def is_separator(token):
    return bool(token) and all(ch in SEPARATOR_CHARS for ch in token)


def is_redirection(token):
    return (bool(token) and all(ch in REDIRECTION_CHARS for ch in token)
            and any(ch in "<>" for ch in token))


def subcommand_args(args):
    """Walk past redirections and git's own options: `> log commit` -> `commit`."""
    rest = list(args)
    while rest:
        head = rest[0]
        if is_redirection(head):
            rest.pop(0)
            if rest:
                rest.pop(0)                       # its target
        elif head.isdigit() and len(rest) > 1 and is_redirection(rest[1]):
            rest.pop(0)                           # the fd in `2>&1`
        elif head.startswith("-"):
            option = rest.pop(0)
            if option in GLOBAL_OPTIONS_WITH_VALUE and rest:
                rest.pop(0)
        else:
            break
    return rest


def native_path(path):
    """`path` as this Python can open it.

    Git Bash converts `/tmp/x` to `C:/.../Temp/x` only when it passes a path to
    a program as an argument. A hook gets the command as text, so native
    Windows Python reads `/tmp/x` as `\\tmp\\x` on the current drive. On Windows
    a path that starts with `/` goes through the `cygpath -m` on PATH, as one
    argument with no shell. Any failure, a cygpath that is not on PATH, and
    every other OS give the path back unchanged.
    """
    if os.name != "nt" or not path.startswith("/"):
        return path
    try:
        result = subprocess.run(program.argv(["cygpath", "-m", "--", path]), capture_output=True,
                                encoding="utf-8", timeout=5)
    except (OSError, subprocess.SubprocessError, ValueError):
        return path
    converted = result.stdout.strip()
    return converted if result.returncode == 0 and converted else path


def resolve(current, path):
    """`current` moved to `path`, or None when the text cannot say where.

    An absolute path needs no `current`: `git -C /repo` is known even after a
    move the walk lost track of.
    """
    if not path or any(ch in path for ch in "$`"):
        return None
    path = native_path(os.path.expanduser(path))
    if not os.path.isabs(path):
        if current is None:
            return None
        path = os.path.join(current, path)
    moved = os.path.normpath(path)
    return moved if os.path.isdir(moved) else None


def git_dir(args, current):
    """Where git runs once its own options before the subcommand are applied."""
    rest = list(args)
    while rest and rest[0].startswith("-"):
        option = rest.pop(0)
        if option.startswith(("--git-dir", "--work-tree")):
            return None
        if option == "-C" and rest:
            current = resolve(current, rest.pop(0))
        elif option in GLOBAL_OPTIONS_WITH_VALUE and rest:
            rest.pop(0)
    return current


def program_word(token, program):
    """The arguments a call of `program` starts with when bash runs `token`, or
    None. bash runs the same program from a path, and Windows from any case and
    with `.exe`, so the last part of a `/` or `\\` path is the name (D139). With
    a path, git's dashed form `git-push` is `git push`. Without one it is text,
    as in `grep -rn git-commit docs/`. A `NAME=value` word sets a variable,
    so `A=/x/git` runs nothing."""
    if ASSIGNMENT.match(token):
        return None
    parts = re.split(r"[/\\]", token)
    name = parts[-1].lower()
    if name.endswith(".exe"):
        name = name[:-len(".exe")]
    if name == program:
        return []
    if program == "git" and len(parts) > 1 and name.startswith("git-") and len(name) > len("git-"):
        return [name[len("git-"):]]
    return None


def invocations_with_dirs(tokens, base, program="git"):
    """(directory, arguments) for every `program` word, `git` unless
    told otherwise. git's own options and a GIT_DIR= prefix apply to git only.

    A move is trusted only where the shell is sure to keep it for the git call:
    a `cd` or `pushd` that starts a command in a plain `&&` chain from the start
    of the text. After a move, any other separator — `;`, `|`, `&`, `||`, a
    newline, a paren, a backtick — may mean the cd did not run, ran in a
    subshell, or was undone, so the directory turns to None. So does a `popd`,
    and a `cd` or `pushd` anywhere the walk does not track, such as after `{`
    or `then`. None is never a guess: the caller checks every candidate.
    """
    def where(args):
        if program != "git":
            return current
        return None if overridden else git_dir(args, current)

    found = []
    current = base
    moved = False
    at_start = True
    moving = False          # the last token was a tracked `cd` or `pushd`
    overridden = False      # a GIT_DIR= or GIT_WORK_TREE= word in this command
    calls = []
    for token in tokens:
        if is_separator(token):
            if moving:
                current = None                    # a bare `cd` goes home
            found.extend((where(args), subcommand_args(args)) for args in calls)
            calls = []
            if moved and token != "&&":
                current = None
            at_start, moving, overridden = True, False, False
            continue
        if re.match(r"GIT_(DIR|WORK_TREE)=", token):
            overridden = True
        if calls:
            for args in calls:
                args.append(token)
            if (start := program_word(token, program)) is not None:
                calls.append(start)
        elif moving:
            current = resolve(current, token)
            moving = False
        elif token in ("cd", "pushd", "popd"):
            if at_start and token != "popd":
                moving = moved = True
            else:
                current, moved = None, True
        elif (start := program_word(token, program)) is not None:
            calls.append(start)
        at_start = False
    found.extend((where(args), subcommand_args(args)) for args in calls)
    return found


def candidate_dirs(tokens, base):
    """Each directory a git call could run in where `invocations_with_dirs`
    cannot say: `base`, then each existing directory that a `cd` or `pushd`,
    a `-C`, `--git-dir` or `--work-tree`, or a `GIT_DIR=` or `GIT_WORK_TREE=`
    word names. A relative one is resolved from each directory found before
    it, and a bare `cd` names home. Over MAX_CANDIDATE_DIRS raises ValueError.
    """
    named = []
    taking = None           # the word before: "cd", or an option that takes a dir
    for token in tokens + ["\n"]:
        if taking == "cd":
            if is_separator(token):
                named.append("~")
            elif token.startswith("-") and token != "-":
                continue                          # cd -P, cd --
            elif token != "-":
                named.append(token)
            taking = None
        elif taking:
            if not is_separator(token):
                named.append(token)
            taking = None
        if token in ("cd", "pushd"):
            taking = "cd"
        elif token in ("-C", "--git-dir", "--work-tree"):
            taking = "dir"
        elif match := DIR_WORD.match(token):
            named.append(match.group(1))
    found = [base.replace(os.sep, "/")]
    for name in named:
        absolute = name.startswith(("/", "~")) or re.match(r"[A-Za-z]:[/\\]", name)
        for current in [None] if absolute else list(found):
            moved = resolve(current, name)
            if moved is not None:
                moved = moved.replace(os.sep, "/")
            if moved is not None and moved not in found:
                found.append(moved)
        if len(found) > MAX_CANDIDATE_DIRS:
            raise ValueError("the command names more than %d directories; "
                             "split it into shorter commands" % MAX_CANDIDATE_DIRS)
    return found


def invocations(tokens, program="git", walk=subcommand_args):
    """The arguments of every `program` word, `git` unless told otherwise: the
    bare name, or a path to it, as `program_word` reads it. Each one runs to the
    end of its command, so a later word starts a call of its own and is also an
    argument of the one before: in `env -C /srv/git git push --force` the
    `git` after the path is still read.

    That is the whole test. Quoting collapses "how to git commit" into one
    token, and heredoc bodies are gone by now, so prose can never produce a
    `git` token on its own. Everything else is treated as a real invocation —
    `sudo git`, `VAR=x git`, `do git` inside a loop — because a guard that
    tries to list the wrappers it knows about will always miss one.

    `gh` gets the same rule, because `gh release create -n "..."` quoted in
    prose is just as much text. Its arguments go through the same walk: gh
    takes no options before its subcommand, so in practice the walk only
    drops redirections for it.

    `walk` is what each call's words go through. `walk=list` keeps them all,
    for a program such as rm whose options can come after its paths.
    """
    found = []
    calls = []
    for token in tokens:
        if is_separator(token):
            found.extend(walk(args) for args in calls)
            calls = []
            continue
        for args in calls:
            args.append(token)
        if (start := program_word(token, program)) is not None:
            calls.append(start)
    found.extend(walk(args) for args in calls)
    return found


def home_start(word):
    """The length of the home-dir start of word, or 0: `~`, `~NAME`, `$HOME`,
    or `${HOME` then `}` or an operator, up to its own `}`, so that a default
    with braces, as in `${HOME:-${TMPDIR}}`, stays inside (D201). The start
    must end the word or come before a `/`."""
    match = re.match(r"~[^/]*|\$HOME", word)
    end = match.end() if match else 0
    if word.startswith("${HOME") and word[6:7] and word[6] in "}:#%/^,@+=?-":
        depth = 0
        for at, char in enumerate(word):
            depth += (char == "{") - (char == "}")
            if char == "}" and depth == 0:
                end = at + 1
                break
    return end if end and word[end:end + 1] in ("", "/") else 0


def protected_path(word):
    """True when a recursive rm of `word` deletes /, a path one level under /,
    or a home dir (D158). `~`, `~NAME`, `$HOME`, and `${HOME` then `}` or an
    operator, as in `${HOME:-x}` or `${HOME%/}`, are a home dir (D201).
    `//`, `.` and `..` fold as the kernel reads them. A last part that is all
    glob after its leading dots, as in `*` or `.*`, can match every name, so
    its parent is judged. A relative path or another variable is not judged."""
    home = home_start(word)
    if home:
        rest = word[home:]
    elif word.startswith("/"):
        rest = word
    else:
        return False
    parts = [part for part in rest.split("/") if part not in ("", ".")]
    if parts and parts[-1].lstrip(".")[:1] in ("*", "?", "["):
        parts.pop()
    folded = []
    for part in parts:
        if part != "..":
            folded.append(part)
        elif folded:
            folded.pop()
        elif home:
            return True                      # above the home dir
    if home:
        return not folded
    return (len(folded) <= 1
            or (len(folded) == 2 and could_be(folded[0], ("home", "users")))
            or (len(folded) == 3 and (len(folded[0]) == 1 or could_be(folded[0], DRIVES))
                and could_be(folded[1], ("users",))))


DRIVES = tuple("abcdefghijklmnopqrstuvwxyz")


BRACKET = re.compile(r"\[[!^]?\]?(?:\[:[a-z]+:\]|[^\]])*\]")


def could_be(part, names):
    """True when part, with case ignored, is one of names, or is a glob that
    can match one (D202): /h*/jane can be /home/jane. A bash bracket, such as
    [^x], [!A-Z] or [[:alpha:]], is read as any one character, because
    fnmatch reads [^x] as ^ or x and knows no class."""
    if not any(char in part for char in "*?["):
        return part.lower() in names
    pattern = BRACKET.sub("?", part).lower()
    return any(fnmatch.fnmatchcase(name, pattern) for name in names)


BRACE_WORDS = 256


def expansions(word):
    """The words that bash's brace expansion makes of word (D202): a `{...}`
    with a comma at its own depth makes one word for each part, nested braces
    too, and a sequence such as `{h..h}` or `{1..3}` makes one word for each
    step. Any other brace, as in `{}`, and the `{` of `${`, stay text. More than BRACE_WORDS words is a ValueError, so the hook blocks the
    command as one it cannot check."""
    depth, start, commas = 0, None, []
    for at, char in enumerate(word):
        if char == "{" and not (at and word[at - 1] == "$" and depth == 0):
            if depth == 0:
                start, commas = at, []
            depth += 1
        elif char == "}" and depth:
            depth -= 1
            parts = None
            if depth == 0 and commas:
                parts, edges = [], [start] + commas + [at]
                for left, right in zip(edges, edges[1:]):
                    parts.append(word[left + 1:right])
            elif depth == 0:
                parts = sequence(word[start + 1:at])
            if parts is not None:
                found = []
                for part in parts:
                    for rest in expansions(word[:start] + part + word[at + 1:]):
                        found.append(rest)
                        if len(found) > BRACE_WORDS:
                            raise ValueError("a brace makes more than %d words" % BRACE_WORDS)
                return found
        elif char == "," and depth == 1:
            commas.append(at)
    return [word]


SEQUENCE = re.compile(r"(-?[0-9]+|[A-Za-z])\.\.(-?[0-9]+|[A-Za-z])(?:\.\.(-?[0-9]+))?")


def sequence(text):
    """The words of a bash sequence brace such as `h..h`, `1..3` or `01..12`,
    or None when text is not one. Two numbers or two letters only, as bash
    reads it. More than BRACE_WORDS words is a ValueError."""
    match = SEQUENCE.fullmatch(text)
    if not match:
        return None
    first, last, step = match.group(1), match.group(2), abs(int(match.group(3) or 1)) or 1
    if first.lstrip("-").isdigit() != last.lstrip("-").isdigit():
        return None
    numbers = first.lstrip("-").isdigit()
    low, high = (int(first), int(last)) if numbers else (ord(first), ord(last))
    if (abs(high - low) // step) + 1 > BRACE_WORDS:
        raise ValueError("a brace makes more than %d words" % BRACE_WORDS)
    values = range(low, high + (1 if high >= low else -1), step if high >= low else -step)
    if not numbers:
        return [chr(value) for value in values]
    width = max(len(first), len(last)) if first.lstrip("-").startswith("0") or last.lstrip("-").startswith("0") else 0
    return [str(value).zfill(width) if value >= 0 else "-" + str(-value).zfill(width - 1) for value in values]


def rm_target(tokens):
    """The first protected path of an rm call with a recursive flag, or None.
    A recursive flag is a short bundle with r or R, or `--recursive` or a
    prefix of it from `--r`, anywhere before `--`: GNU rm reads options after
    a path. A redirection and its target are not paths."""
    for args in invocations(tokens, "rm", walk=list):
        recursive, options, paths = False, True, []
        words = iter(args)
        for word in words:
            if is_redirection(word):
                next(words, None)
            elif options and word == "--":
                options = False
            elif options and word.startswith("--"):
                recursive = recursive or (len(word) > 2 and "--recursive".startswith(word))
            elif options and word.startswith("-") and len(word) > 1:
                recursive = recursive or "r" in word or "R" in word
            else:
                paths.append(word)
        if recursive:
            for path in paths:
                if any(protected_path(word) for word in expansions(path)):
                    return path
    return None


def hidden_words(tokens, program="git"):
    """True when bash may give a `program` call words its printed line cannot
    show. A separator that holds an unquoted backtick ends the call: in
    `git pull --ff-only `echo --no-ff``, bash passes --no-ff to git. A backtick
    in quotes is inside a word, not here. Or a word before the call other than
    a keyword or NAME=value runs it: in `echo --no-ff | xargs git merge
    --ff-only`, xargs adds --no-ff."""
    calling = False
    leads = []
    for token in tokens:
        if is_separator(token):
            if calling and "`" in token:
                return True
            calling, leads = False, []
        elif program_word(token, program) is not None:
            if not calling and not all(lead in EVAL_LEADS or ASSIGNMENT.match(lead)
                                       for lead in leads):
                return True
            calling = True
        elif not calling:
            leads.append(token)
    return False


def main():
    global config_base
    command = sys.stdin.read()
    args = sys.argv[1:]
    if args[:1] == ["--base"] and len(args) >= 2:
        config_base, args = args[1], args[2:]
    elif len(args) == 2 and args[0] in ("--dir", "--candidate-dirs"):
        config_base = args[1]
    try:
        tokens = tokenise(strip_heredocs(command))
    except TooLong as err:
        sys.stderr.write("git-command.py: %s\n" % err)
        return 4
    except ValueError as err:
        sys.stderr.write("git-command.py: cannot parse the command: %s\n" % err)
        return 3
    # One call per line, for the shell guards. A newline inside a quoted word
    # prints as a space, as the space between words does, so one call never
    # splits into two lines that each miss the check.
    if args == ["--hidden-words"]:
        return 1 if hidden_words(tokens) else 0
    if args == ["--rm"]:
        try:
            target = rm_target(tokens)
        except ValueError as err:
            sys.stderr.write("git-command.py: cannot check the command: %s\n" % err)
            return 3
        if target is None:
            return 0
        print(target.replace("\n", " "))
        return 1
    if len(args) == 2 and args[0] == "--candidate-dirs":
        try:
            print("\n".join(candidate_dirs(tokens, args[1])))
        except ValueError as err:
            sys.stderr.write("git-command.py: cannot check the command: %s\n" % err)
            return 3
        return 0
    if len(args) == 2 and args[0] == "--dir":
        for where, call in invocations_with_dirs(tokens, args[1]):
            print(("%s\t%s" % (where or "", " ".join(call))).replace("\n", " "))
        return 0
    for call in invocations(tokens):
        print(" ".join(call).replace("\n", " "))
    return 0


if __name__ == "__main__":
    # UTF-8 with LF on every OS; a byte that is not UTF-8 goes out as it came (D98, D99).
    for stream in (sys.stdin, sys.stdout, sys.stderr):
        stream.reconfigure(encoding="utf-8", errors="surrogateescape", newline="\n")
    sys.exit(main())
