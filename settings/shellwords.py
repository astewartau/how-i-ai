"""shellwords: the shell parsing the hooks share (guard-writes, guard-commands, require-jsub).

It splits a Bash command line into words and operators the way the shell does for plain
commands: quotes, backslashes, comments, heredocs and line continuations. Comments and heredoc
bodies are left out. Nothing is expanded: $VAR, $(...), ~ and globs stay as written.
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


def tokens(command):
    """The words (Word) and operators (Op) of a command line. Comments, heredoc bodies and the
    << with its delimiter are left out. Raises ValueError on an unclosed quote."""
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
                    heredocs.append(next(g for g in m.groups() if g is not None))
                    i = m.end()
                continue
            out.append(Op(op))
            while op == "\n" and heredocs:  # the body starts on the next line
                delimiter = heredocs.pop(0)
                while i < n:
                    end = command.find("\n", i)
                    end = n if end < 0 else end
                    line, i = command[i:end], end + 1
                    if line.strip() == delimiter:
                        break
    finish()
    return out


def is_fd(toks, i):
    """Whether toks[i] is a file descriptor number before a redirection (2>/dev/null)."""
    return toks[i].isdigit() and i + 1 < len(toks) and toks[i + 1] in REDIRECTS \
        and not isinstance(toks[i], Op)


def commands(command):
    """The simple commands in a command line, each a list of words, without redirections."""
    out, words, toks, i = [], [], tokens(command), 0
    while i < len(toks):
        tok = toks[i]
        if isinstance(tok, Op) and tok in REDIRECTS:
            i += 1  # and its file
        elif isinstance(tok, Op):
            if words:
                out.append(words)
            words = []
        elif not is_fd(toks, i):
            words.append(tok)
        i += 1
    if words:
        out.append(words)
    return out


def strip_wrappers(words):
    """A command's words without the wrappers in front (sudo, timeout 60, X=1, then, ...)."""
    while words and (os.path.basename(words[0]) in WRAPPERS or re.match(r"^[A-Za-z_]\w*=", words[0])):
        words = words[1:]
        while words and (words[0].startswith("-") or re.fullmatch(r"[\d.]+[smhd]?", words[0])):
            words = words[1:]  # the wrapper's options, or timeout's duration
    return words
