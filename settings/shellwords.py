"""shellwords: the shell parsing the hooks share (guard-writes, guard-commands, require-jsub).

It splits a Bash command line into words and operators the way the shell does for plain
commands: quotes, backslashes, comments, heredocs and line continuations. Comments and heredoc
bodies are left out of the words; heredoc_commands gives the bodies for a hook that reads them.
Nothing is expanded: $VAR, $(...), ~ and globs stay as written.
"""
import os
import re

# A redirection takes the next word as its file; a separator ends a simple command.
REDIRECTS = {"<", ">", ">>", ">|", "&>", "&>>", "<&", ">&", "<>", "<<<"}
SEPARATORS = {";", ";;", "&", "&&", "|", "||", "|&", "(", ")", "<(", ">(", "`", "\n"}
HEREDOCS = {"<<", "<<-"}
OPERATORS = sorted(REDIRECTS | SEPARATORS | HEREDOCS, key=len, reverse=True)
# Words that run the command after them (with their options), or start one.
WRAPPERS = {"sudo", "env", "nice", "nohup", "time", "command", "exec", "builtin", "ionice", "stdbuf",
            "timeout", "buildq", "then", "do", "else", "if", "while", "until", "!", "{"}
# The delimiter after << or <<-: 'EOF', "EOF", \EOF or EOF.
DELIMITER = re.compile(r"[ \t]*(?:'([^']*)'|\"([^\"]*)\"|\\?([^\s;&|<>()`'\"]+))")


class Word(str):
    """A word after quote removal. quoted: part of it was in quotes; substitution: a
    double-quoted part holds $(...) or `...`, which the shell runs."""
    quoted = False
    substitution = False


class Op(str):
    """An operator: one of REDIRECTS or SEPARATORS."""


def tokens(command, bodies=None):
    """The words (Word) and operators (Op) of a command line. Comments, heredoc bodies and the
    << with its delimiter are left out. If bodies is a list, each heredoc body is added to it as
    (n, text), n being the number of tokens before its <<. Raises ValueError on an unclosed quote."""
    out, heredocs = [], []
    parts, quoted, subst = None, False, False  # the word being read; parts is None between words
    i, n = 0, len(command)

    def add(text, q=False, s=False):
        nonlocal parts, quoted, subst
        if parts is None:
            parts, quoted, subst = [], False, False
        parts.append(text)
        quoted, subst = quoted or q, subst or s

    def finish():
        nonlocal parts
        if parts is not None:
            w = Word("".join(parts))
            w.quoted, w.substitution = quoted, subst
            out.append(w)
            parts = None

    while i < n:
        c = command[i]
        if c in " \t\r":
            finish()
            i += 1
        elif c == "#" and parts is None:  # a comment, to the end of the line
            while i < n and command[i] != "\n":
                i += 1
        elif c == "\\":
            if command[i + 1:i + 2] != "\n":  # a backslash-newline joins lines
                add(command[i + 1:i + 2])
            i += 2
        elif c == "'":
            end = command.find("'", i + 1)
            if end < 0:
                raise ValueError("unclosed '")
            add(command[i + 1:end], q=True)
            i = end + 1
        elif c == '"':
            j, text = i + 1, []
            while j < n and command[j] != '"':
                if command[j] == "\\" and command[j + 1:j + 2] in ('"', "\\", "$", "`", "\n"):
                    text.append(command[j + 1].strip("\n"))
                    j += 2
                else:
                    text.append(command[j])
                    j += 1
            if j >= n:
                raise ValueError('unclosed "')
            body = "".join(text)
            add(body, q=True, s="$(" in body or "`" in body)
            i = j + 1
        else:
            op = next((o for o in OPERATORS if command.startswith(o, i)), None)
            if op is None:
                add(c)
                i += 1
                continue
            finish()
            i += len(op)
            if op in HEREDOCS:
                m = DELIMITER.match(command, i)
                if m:
                    heredocs.append((next(g for g in m.groups() if g is not None), len(out)))
                    i = m.end()
                continue
            out.append(Op(op))
            while op == "\n" and heredocs:  # the body starts on the next line
                delimiter, at = heredocs.pop(0)
                lines = []
                while i < n:
                    end = command.find("\n", i)
                    end = n if end < 0 else end
                    line, i = command[i:end], end + 1
                    if line.strip() == delimiter:
                        break
                    lines.append(line)
                if bodies is not None:
                    bodies.append((at, "\n".join(lines)))
    finish()
    return out


def is_fd(toks, i):
    """Whether toks[i] is a file descriptor number before a redirection (2>/dev/null)."""
    return toks[i].isdigit() and i + 1 < len(toks) and toks[i + 1] in REDIRECTS \
        and not isinstance(toks[i], Op)


def split(toks):
    """(words, first, end) for each simple command in toks, without redirections; first and end
    are the indexes of its first token and of the separator after it."""
    out, words, first, i = [], [], 0, 0
    while i < len(toks):
        tok = toks[i]
        if isinstance(tok, Op) and tok in REDIRECTS:
            i += 1  # and its file
        elif isinstance(tok, Op):
            if words:
                out.append((words, first, i))
            words, first = [], i + 1
        elif not is_fd(toks, i):
            words.append(tok)
        i += 1
    if words:
        out.append((words, first, len(toks)))
    return out


def commands(command):
    """The simple commands in a command line, each a list of words, without redirections."""
    return [words for words, _, _ in split(tokens(command))]


def heredoc_commands(command):
    """(words, bodies) for each simple command: bodies are the texts of its heredocs."""
    bodies = []
    toks = tokens(command, bodies)
    return [(words, [text for at, text in bodies if first <= at <= end]) for words, first, end in split(toks)]


def strip_wrappers(words):
    """A command's words without the wrappers in front (sudo, timeout 60, X=1, then, ...)."""
    while words and (os.path.basename(words[0]) in WRAPPERS or re.match(r"^[A-Za-z_]\w*=", words[0])):
        words = words[1:]
        while words and (words[0].startswith("-") or re.fullmatch(r"[\d.]+[smhd]?", words[0])):
            words = words[1:]  # the wrapper's options, or timeout's duration
    return words
