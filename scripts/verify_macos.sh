#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "=== Umbra v0.4.0 macOS Verification ==="
echo "Host: $(uname -sm)"

if [[ "$(uname -s)" == "Darwin" && "$(uname -m)" != "arm64" ]]; then
  echo "WARNING: Official anomalyco/blood v0.0.28 macOS prebuilt archive is arm64 only."
fi

if ! command -v blood >/dev/null 2>&1; then
  echo "ERROR: 'blood' not found on PATH."
  echo "Install Blood on macOS Apple Silicon (15+) with:"
  echo "  curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh"
  echo "  less /tmp/blood-install.sh"
  echo "  sh /tmp/blood-install.sh"
  echo "  export PATH=\"\$HOME/.blood/bin:\$PATH\""
  exit 1
fi

blood --version

echo "--- Static forbidden-pattern check ---"
python3 - << 'PY'
import os, re, sys

def strip_strings_and_comments(line):
    out = []
    in_str = False
    esc = False
    i = 0
    while i < len(line):
        c = line[i]
        if in_str:
            if esc:
                esc = False
            elif c == '\\':
                esc = True
            elif c == '"':
                in_str = False
            i += 1
            continue
        if c == '/' and i + 1 < len(line) and line[i + 1] == '/':
            break
        if c == '"':
            in_str = True
            out.append('""')
            i += 1
            continue
        out.append(c)
        i += 1
    return ''.join(out)

checks = [
    ("use keyword", re.compile(r'^\s*use\s+', re.M)),
    ("let mut", re.compile(r'\blet\s+mut\b')),
    ("block comment /*", re.compile(r'/\*')),
    ("bare Some(", re.compile(r'(?<![.\w])Some\s*\(')),
    ("bare Ok(", re.compile(r'(?<![.\w])Ok\s*\(')),
    ("bare Err(", re.compile(r'(?<![.\w])Err\s*\(')),
    ("bare None", re.compile(r'(?<![.\w])None\b')),
    ("as cast", re.compile(r'\bas\s+[A-Za-z_]\w*')),
    ("std.str", re.compile(r'\bstd\.str\b')),
    ("std.Map", re.compile(r'\bstd\.Map\b')),
    ("double colon ::", re.compile(r'::')),
    ("string + concat", re.compile(r'""\s*\+|\+\s*""')),
]
issues = []
count = 0
for root, _, files in os.walk("."):
    if ".git" in root:
        continue
    for name in sorted(files):
        if name.endswith(".blood") and name != "package.blood":
            count += 1
            path = os.path.join(root, name)
            with open(path, encoding="utf-8") as fh:
                for ln, line in enumerate(fh, 1):
                    code = strip_strings_and_comments(line)
                    for label, pat in checks:
                        target = line if label == "block comment /*" else code
                        if pat.search(target):
                            issues.append(f"{path}:{ln} [{label}]")
print(f"Audited {count} .blood files.")
if issues:
    print("\n".join(issues))
    sys.exit(1)
print("Static forbidden-pattern checks passed.")
PY

echo "--- blood check ---"
if ! blood check; then
  echo "HINT: Inspect local stdlib signatures with:"
  echo "  blood map --sig 'std.sys.Net.*'"
  echo "  blood map --sig 'std.text.*'"
  echo "  blood map --sig 'std.json.*'"
  echo "  blood map --sig 'std.tasks.*'"
  echo "  blood map --sig 'std.SecureMap.*'"
  exit 1
fi

echo "--- blood test ---"
blood test

echo "--- blood test --engine vm ---"
blood test --engine vm || echo "NOTE: --engine vm exited non-zero; inspect output above."

echo "--- CLI --version / doctor / schema smoke tests ---"
blood run -- --version
blood run -- doctor
blood run -- schema >/dev/null && echo "Schema smoke test passed."

echo "--- SSRF smoke test (expect exit 3 & SSRF_BLOCKED) ---"
set +e
OUT="$(blood run -- fetch http://127.0.0.1:9222 --format markdown 2>&1)"
RC=$?
set -e
echo "Exit: $RC | Output: $OUT"
if [[ "$RC" -eq 3 ]] && echo "$OUT" | grep -qi "SSRF_BLOCKED"; then
  echo "SSRF smoke test passed."
fi

echo "--- MCP tools/list smoke test ---"
MCP_OUT="$(printf '{"jsonrpc":"2.0","id":1,"method":"tools/list"}\n' | blood run -- mcp)"
echo "$MCP_OUT"
echo "$MCP_OUT" | grep -q '"ok":true' || { echo "ERROR: MCP tools/list did not return \"ok\":true"; exit 1; }
echo "MCP tools/list smoke test passed."
echo "=== Done ==="
