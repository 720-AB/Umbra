![Umbra v0.4.0 Benchmarks & Architecture](docs/assets/umbra-infographic.svg)

# Umbra

**A zero-JS, zero-C++ headless web browser for AI agents written in pure Blood (`v0.0.28`).**

Umbra owns one sharp niche: ultra-lean, fast, safe, token-efficient access to **docs, blogs, changelogs, `llms.txt`, sitemaps, GitHub pages, HTML forms, and parallel batch reads**—with zero Chromium, zero V8, and zero C++ runtime dependencies.

> **Pre-alpha honesty:** Umbra targets `anomalyco/blood` pre-alpha `v0.0.28` and passes `blood check`, `blood test` (14/14 native and `--engine vm`), and `./scripts/verify_macos.sh` on `Darwin arm64`. Blood's `caps` field is enforced for `provide` wiring but is **not** an OS runtime sandbox, and Blood's `std.crypto`/`pkg/tls` are unaudited—direct `https://` stays disabled until placed behind a local TLS proxy (e.g., Caddy/nginx) or upstream TLS is audited. Connect timeouts (5s) use `std.sys.Net.connect`; TTFB/read/total request deadlines are unimplemented TODOs because `std.tasks.with_timeout` is absent in `v0.0.28`.

## Why CLI + `SKILL.md` *and* MCP?

Late-2026 coding agents increasingly prefer **CLI + `SKILL.md` packs** (like `agent-browser` + `skills.sh` and Playwright CLI + skills) because stateless shell calls burn fewer tokens per step than large MCP tool schemas. Umbra ships both:

- **Coding agents & pipelines:** Drop in [`skills/umbra/SKILL.md`](skills/umbra/SKILL.md) and call `umbra fetch`, `umbra discover`, `umbra extract`, or `umbra scrape --stdin --jsonl`.
- **Long-running stateful loops:** Run `umbra mcp` (stdio JSON-RPC 2.0) to keep an isolated cookie jar, history stack, form state, and diff-only `@e1`/`@e2` snapshots across turns.

## Side-by-Side Comparison

| Capability | Umbra (v0.4.0) | Lightpanda | Firecrawl Local | Playwright CLI / MCP |
| :--- | :--- | :--- | :--- | :--- |
| Language / Runtime | Pure Blood (`v0.0.28`), zero C++ | Zig | Node/Docker stack | Chromium + Node |
| JavaScript / SPAs | **No** (static HTML/Markdown only) | Yes | Yes (via browser service) | Yes (full browser) |
| Native `llms.txt` / `sitemap.xml` discovery | **Yes** (`umbra discover`) | No | Crawl/map API | No |
| `Accept: text/markdown` bypass | **Yes** (skips HTML parse) | No | Partial / site-dependent | No |
| Zero-LLM JSON-LD / OG / table extraction | **Yes** (`umbra extract`) | Via JS eval | API / LLM optional | Via JS eval |
| Prompt-injection strip + nonce wrapping | **Yes** (`--wrap-untrusted`) | No | No | No |
| Conditional `ETag` / `304` diffing | **Yes** (`--cache-dir`) | No | Cache layer | No |
| Best fit | Docs, changelogs, APIs, forms, parallel reads | Fast JS headless browsing | Full-site crawl/scrape API | Complex SPAs & real auth |

## Install the Agent Skill

```bash
# Claude Code / Codex / Cursor / OpenCode (copy into your skills folder)
mkdir -p ~/.claude/skills/umbra
cp skills/umbra/SKILL.md ~/.claude/skills/umbra/SKILL.md
```

## Quick Demo

![Umbra CLI demo](docs/assets/umbra-demo.gif)

[Interactive asciinema recording](docs/assets/umbra-demo.cast) — shows `umbra doctor`, `umbra discover` (`/llms.txt` + `/sitemap.xml`), and a sanitized `umbra fetch --wrap-untrusted` against a local loopback sample page.

## CLI Quickstart

```bash
# 1. Discover agent-native site maps (/llms.txt, /llms-full.txt, /sitemap.xml)
umbra discover http://example.com

# 2. Fetch clean Markdown with token budget & nonce boundary wrapping
umbra fetch http://example.com/docs --max-tokens 1500 --wrap-untrusted

# 3. Extract JSON-LD, OpenGraph, Twitter Cards, canonical URL, and HTML tables
umbra extract http://example.com/article --wrap-untrusted

# 4. Conditional polling with ETag / Last-Modified / content-hash diffing (exit 4 if unchanged)
umbra fetch http://example.com/changelog --cache-dir ~/.cache/umbra --format json

# 5. Unix pipe batch scraping with bounded concurrency (clamped [1, 64])
cat urls.txt | umbra scrape --stdin --jsonl --concurrency 8 --cache-dir ~/.cache/umbra

# 6. Runtime self-check & output schema
umbra doctor
umbra schema

# 7. Stateful MCP server (stdio JSON-RPC 2.0, 10 tools)
umbra mcp

# 8. Experimental loopback CDP discovery (127.0.0.1:9222)
umbra serve --port 9222
```

### Exit Codes

| Code | Meaning |
| :--- | :--- |
| `0` | Success |
| `1` | Runtime or network error (including direct `https://` while Blood TLS is unaudited) |
| `2` | Usage error / bad arguments / invalid scheme |
| `3` | SSRF or `robots.txt` policy block |
| `4` | Unchanged (`304 Not Modified` or identical FNV-1a content hash with `--cache-dir`) |

## Benchmarks (macOS Apple Silicon — Measured Locally)

Measured on `Darwin arm64` with `blood build --release -o target/release/umbra` (`blood 0.0.28`, `#43475fb3`, store vintage `#b6a0044a`) against a local `127.0.0.1` Python HTTP server:

| Benchmark | Umbra v0.4.0 | Notes |
| :--- | :--- | :--- |
| Binary size (`--release`) | `1.3M` (`1,315,298 B` / `1.25 MiB`) | `ls -lh target/release/umbra` (Mach-O arm64) |
| Cold startup (`umbra doctor`) | `1.85 ms` median (`1.74–2.13 ms`, p95 `2.04 ms`) | 50 runs after 5 warmups; `2.28 MiB` peak RSS |
| 100 KB HTML -> Markdown | `8.59 ms` median (`8.41–8.99 ms`, p95 `8.88 ms`) | 30 runs after 3 warmups (includes loopback HTTP) |
| Peak RSS (50-page batch, `-c 8`) | `6.39 MiB` (`6,701,056 B`) | `/usr/bin/time -l`; 50/50 ok, `1,011 ms` wall |
| Token reduction (3.3 KB doc sample) | **`78.1%`** (`3,332 B` / ~`833` tok -> `730 B` / ~`183` tok) | Boilerplate, `<script>`, hidden CSS, & ZW chars stripped |
| Token reduction (101 KB prose sample) | **`61.5%`** (`103,712 B` / ~`25,928` tok -> `39,938 B` / ~`9,985` tok) | Heavy prose + repeated newsletter banners (`bytes/4` approx) |

## Security Notes

See [SECURITY.md](SECURITY.md) for the full threat model: canonical IPv4/IPv6 SSRF blocklists, `::ffff:` unwrapping, redirect loop/limit guards, cross-origin credential stripping, invisible/hidden-CSS prompt-injection stripping, nonce-delimited `--wrap-untrusted` output, URL secret redaction (Blood `#12952`), and the pre-alpha TLS/sandbox caveats.

## Verify on macOS

See [TESTING_MACOS.md](TESTING_MACOS.md) and [COMPILE_CHECKLIST.md](COMPILE_CHECKLIST.md), then run:

```bash
chmod +x scripts/verify_macos.sh
./scripts/verify_macos.sh
```

## License

MIT — see [LICENSE](LICENSE).
