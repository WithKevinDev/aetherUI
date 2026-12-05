#!/usr/bin/env python3
"""AetherUI bundler and static checker.

Concatenates src/**/*.lua in folder/number order into dist/Library.lua (a module closure returning Library) and
dist/DemoBundle.lua (Library + addons + examples/demo.lua).  Fails the build on:
  * unbalanced blocks / brackets (string and comment aware tokenizer)
  * accidental global assignments and global function definitions
  * deprecated wait/spawn/delay calls
  * load-time use of `A.Name` before the file that defines it
  * leftover TODO / FIXME markers
Usage: python build.py [--check]
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(ROOT, "src")
DIST = os.path.join(ROOT, "dist")

KEYWORDS = {"and", "break", "do", "else", "elseif", "end", "false", "for", "function", "if", "in", "local", "nil",
            "not", "or", "repeat", "return", "then", "true", "until", "while"}


class LuaError(Exception):
    pass


def tokenize(text, name):
    """Yield (kind, value, line, col). kinds: name kw str num op"""
    i, n, line = 0, len(text), 1
    line_start = 0
    toks = []

    def long_bracket(pos):
        m = re.match(r"\[(=*)\[", text[pos:])
        return m

    while i < n:
        c = text[i]
        if c == "\n":
            line += 1
            i += 1
            line_start = i
            continue
        if c in " \t\r":
            i += 1
            continue
        if text.startswith("--", i):
            m = long_bracket(i + 2)
            if m:
                close = "]" + m.group(1) + "]"
                j = text.find(close, i + 2 + len(m.group(0)))
                if j < 0:
                    raise LuaError("%s:%d: unfinished long comment" % (name, line))
                line += text.count("\n", i, j)
                i = j + len(close)
                line_start = text.rfind("\n", 0, i) + 1
            else:
                j = text.find("\n", i)
                i = n if j < 0 else j
            continue
        col = i - line_start
        if c in "\"'":
            q, j = c, i + 1
            while j < n and text[j] != q:
                if text[j] == "\\":
                    j += 1
                if j < n and text[j] == "\n" and text[j - 1] != "\\":
                    raise LuaError("%s:%d: unfinished string" % (name, line))
                j += 1
            if j >= n:
                raise LuaError("%s:%d: unfinished string" % (name, line))
            toks.append(("str", text[i:j + 1], line, col))
            i = j + 1
            continue
        if c == "[":
            m = long_bracket(i)
            if m:
                close = "]" + m.group(1) + "]"
                j = text.find(close, i + len(m.group(0)))
                if j < 0:
                    raise LuaError("%s:%d: unfinished long string" % (name, line))
                toks.append(("str", "[[...]]", line, col))
                line += text.count("\n", i, j)
                i = j + len(close)
                line_start = text.rfind("\n", 0, i) + 1
                continue
        if c.isdigit() or (c == "." and i + 1 < n and text[i + 1].isdigit()):
            m = re.match(r"0[xX][0-9a-fA-F_]+|[0-9][0-9_]*\.?[0-9_]*(?:[eE][+-]?[0-9]+)?|\.[0-9]+(?:[eE][+-]?[0-9]+)?", text[i:])
            toks.append(("num", m.group(0), line, col))
            i += len(m.group(0))
            continue
        if c.isalpha() or c == "_":
            m = re.match(r"[A-Za-z_][A-Za-z0-9_]*", text[i:])
            w = m.group(0)
            toks.append(("kw" if w in KEYWORDS else "name", w, line, col))
            i += len(w)
            continue
        for op in ("...", "..", "==", "~=", "<=", ">=", "::"):
            if text.startswith(op, i):
                toks.append(("op", op, line, col))
                i += len(op)
                break
        else:
            toks.append(("op", c, line, col))
            i += 1
    return toks


def check_blocks(toks, name):
    stack = []  # (kind, line)
    pending_do = 0
    pairs = {")": "(", "]": "[", "}": "{"}
    for kind, val, line, _ in toks:
        if kind == "kw":
            if val in ("function", "if"):
                stack.append((val, line))
            elif val in ("for", "while"):
                stack.append((val, line))
                pending_do += 1
            elif val == "do":
                if pending_do > 0:
                    pending_do -= 1
                else:
                    stack.append(("do", line))
            elif val == "repeat":
                stack.append(("repeat", line))
            elif val == "end":
                if not stack or stack[-1][0] not in ("function", "if", "for", "while", "do"):
                    raise LuaError("%s:%d: unexpected 'end'" % (name, line))
                stack.pop()
            elif val == "until":
                if not stack or stack[-1][0] != "repeat":
                    raise LuaError("%s:%d: unexpected 'until'" % (name, line))
                stack.pop()
        elif kind == "op":
            if val in "([{":
                stack.append((val, line))
            elif val in pairs:
                if not stack or stack[-1][0] != pairs[val]:
                    raise LuaError("%s:%d: unexpected '%s'" % (name, line, val))
                stack.pop()
    if stack:
        raise LuaError("%s:%d: unclosed '%s'" % (name, stack[-1][1], stack[-1][0]))
    if pending_do:
        raise LuaError("%s: loop without 'do'" % name)


def check_globals(toks, name):
    declared = set()
    n = len(toks)
    for idx, (kind, val, line, _) in enumerate(toks):
        if kind == "kw" and val == "local":
            j = idx + 1
            if j < n and toks[j][1] == "function":
                if j + 1 < n:
                    declared.add(toks[j + 1][1])
                continue
            while j < n and toks[j][0] == "name":
                declared.add(toks[j][1])
                j += 1
                if j < n and toks[j][1] == ",":
                    j += 1
                else:
                    break
        elif kind == "kw" and val == "function":
            j = idx + 1
            if j + 1 < n and toks[j][0] == "name" and toks[j + 1][1] == "(":
                pass  # global function definition, flagged below
            while j < n and toks[j][1] != "(":
                j += 1
            j += 1
            while j < n and toks[j][1] != ")":
                if toks[j][0] == "name":
                    declared.add(toks[j][1])
                j += 1
        elif kind == "kw" and val == "for":
            j = idx + 1
            while j < n and toks[j][1] not in ("in", "="):
                if toks[j][0] == "name":
                    declared.add(toks[j][1])
                j += 1
    errors = []
    depth_b = depth_p = 0
    line_first = {}
    for kind, val, line, col in toks:
        if line not in line_first:
            line_first[line] = (kind, val)
    for idx, (kind, val, line, col) in enumerate(toks):
        if kind == "op":
            if val == "{":
                depth_b += 1
            elif val == "}":
                depth_b -= 1
            elif val == "(":
                depth_p += 1
            elif val == ")":
                depth_p -= 1
        prev = toks[idx - 1] if idx else None
        nxt = toks[idx + 1] if idx + 1 < n else None
        if kind == "name" and val in ("wait", "spawn", "delay") and nxt and nxt[1] == "(" and not (prev and prev[1] in (".", ":")):
            errors.append("%s:%d: deprecated global '%s()' (use task.*)" % (name, line, val))
        if kind == "kw" and val == "function" and nxt and nxt[0] == "name" and idx + 2 < n and toks[idx + 2][1] == "(":
            if not (prev and prev[1] == "local"):
                errors.append("%s:%d: global function '%s' (use local)" % (name, line, nxt[1]))
        if kind == "name" and depth_b == 0 and depth_p == 0 and line_first.get(line) == (kind, val):
            if nxt and nxt[1] == "=" and not (prev and prev[1] in (".", ":")) and val not in declared:
                errors.append("%s:%d: assignment to undeclared global '%s'" % (name, line, val))
    if errors:
        raise LuaError("\n".join(errors))


def gather():
    files = []
    for dp, dn, fn in os.walk(SRC):
        for f in fn:
            if f.endswith(".lua"):
                files.append(os.path.join(dp, f))

    def key(p):
        parts = os.path.relpath(p, SRC).split(os.sep)
        return tuple((i < len(parts) - 1, part) for i, part in enumerate(parts))

    return sorted(files, key=key)


def check_load_order(files):
    provided = set()
    problems = []
    for p in files:
        rel = os.path.relpath(p, ROOT).replace(os.sep, "/")
        src = open(p, encoding="utf-8").read()
        for ln, text in enumerate(src.split("\n"), 1):
            if not text or text[0] in " \t-})]":
                continue
            m = re.match(r"^A\.(\w+)\s*=", text) or re.match(r"^function A\.(\w+)[(.:]", text)
            assign = m.group(1) if m else None
            rhs = text[m.end():] if m else text
            for u in re.findall(r"\bA\.(\w+)", rhs):
                if u not in provided and u != assign:
                    problems.append("%s:%d: load-time use of A.%s before it is defined" % (rel, ln, u))
            m2 = re.match(r"^function A\.(\w+):", text)
            if m2 and m2.group(1) not in provided:
                problems.append("%s:%d: method defined on A.%s before it exists" % (rel, ln, m2.group(1)))
            if assign:
                provided.add(assign)
    if problems:
        raise LuaError("\n".join(problems))


def validate(path, text):
    if re.search(r"\b(TODO|FIXME)\b", text):
        raise LuaError("%s: contains TODO/FIXME marker" % path)
    toks = tokenize(text, path)
    check_blocks(toks, path)
    check_globals(toks, path)


def library_body(files, version):
    out = []
    out.append("local Library = {}")
    out.append("local A = {}")
    out.append("local function __mod(name, fn)")
    out.append("\tlocal ok, err = xpcall(fn, function(e)")
    out.append("\t\treturn tostring(e) .. \"\\n\" .. debug.traceback()")
    out.append("\tend)")
    out.append("\tif not ok then")
    out.append("\t\terror(\"[AetherUI] failed loading \" .. name .. \": \" .. tostring(err), 0)")
    out.append("\tend")
    out.append("end")
    for p in files:
        rel = os.path.relpath(p, ROOT).replace(os.sep, "/")
        out.append("")
        out.append("-- ===== %s =====" % rel)
        out.append("__mod(%r, function()" % rel)
        out.append(open(p, encoding="utf-8").read().rstrip("\n"))
        out.append("end)")
    out.append("")
    out.append("return Library")
    return "\n".join(out)


def compile_check(paths):
    """Run the real Luau compiler when available (PATH, or LUAU_COMPILE env var). Skipped otherwise."""
    import shutil
    import subprocess
    exe = os.environ.get("LUAU_COMPILE") or shutil.which("luau-compile")
    if not exe:
        print("note: luau-compile not found, skipped real compiler check")
        return
    for p in paths:
        r = subprocess.run([exe, "--binary", p], capture_output=True)
        if r.returncode != 0:
            raise LuaError("luau-compile rejected %s:\n%s" % (p, r.stderr.decode("utf-8", "replace")))
    print("Luau compiler accepted %d bundle(s)" % len(paths))


def build(check_only=False):
    files = gather()
    if not files:
        raise LuaError("no source files found in src/")
    for p in files:
        validate(os.path.relpath(p, ROOT), open(p, encoding="utf-8").read())
    check_load_order(files)
    extra = []
    for sub in ("addons", "examples"):
        d = os.path.join(ROOT, sub)
        for f in sorted(os.listdir(d)) if os.path.isdir(d) else []:
            if f.endswith(".lua"):
                extra.append(os.path.join(d, f))
    for p in extra:
        validate(os.path.relpath(p, ROOT), open(p, encoding="utf-8").read())
    version = "1.0.0"
    m = re.search(r'Library\.Version\s*=\s*"([^"]+)"', open(os.path.join(SRC, "01_core", "02_Namespace.lua"), encoding="utf-8").read())
    if m:
        version = m.group(1)
    body = library_body(files, version)
    header = "-- AetherUI v%s | built by build.py from src/ (do not edit; edit src/ and rebuild)\n" % version
    lib = header + "return (function()\n" + body + "\nend)()\n"
    demo_src = open(os.path.join(ROOT, "examples", "demo.lua"), encoding="utf-8").read()
    addons = {}
    for name in ("ThemeManager", "SaveManager"):
        addons[name] = open(os.path.join(ROOT, "addons", name + ".lua"), encoding="utf-8").read()
    demo = header.replace("AetherUI v", "AetherUI DemoBundle v") + "local Library = (function()\n" + body + "\nend)()\n"
    for name, src in addons.items():
        demo += "Library.Addons.%s = (function()\n%s\nend)()\n" % (name, src.rstrip("\n"))
    demo += "do\n" + demo_src.rstrip("\n") + "\nend\n"
    validate("dist/Library.lua", lib)
    validate("dist/DemoBundle.lua", demo)
    if check_only:
        print("OK: %d source files verified (no output written)" % len(files))
        return
    os.makedirs(DIST, exist_ok=True)
    with open(os.path.join(DIST, "Library.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write(lib)
    with open(os.path.join(DIST, "DemoBundle.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write(demo)
    # Obsidian / FishyUI layout: Library.lua at the repo root so switching is a one-URL change.
    with open(os.path.join(ROOT, "Library.lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write(lib)
    compile_check([os.path.join(DIST, "Library.lua"), os.path.join(DIST, "DemoBundle.lua")])
    print("OK: %d source files -> dist/Library.lua (%d KB), dist/DemoBundle.lua (%d KB)" % (len(files), len(lib) // 1024, len(demo) // 1024))


if __name__ == "__main__":
    try:
        build("--check" in sys.argv)
    except LuaError as e:
        print("BUILD FAILED:\n" + str(e))
        sys.exit(1)
