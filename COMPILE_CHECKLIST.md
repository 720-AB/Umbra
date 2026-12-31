# Compile Verification Checklist (macOS Apple Silicon, Blood `v0.0.28`)

Verified on `Darwin arm64` with `blood 0.0.28 (#43475fb3, store vintage #b6a0044a)`.

- [x] Install Blood `v0.0.28` and confirm `blood --version`.
- [x] Run `./scripts/verify_macos.sh`:
  - Static forbidden-pattern check passed (16 `.blood` files).
  - `blood check` passed (`ok: check`, 0 errors).
  - `blood test` passed (`14 passed, 0 failed, 0 skipped, 0 refused`).
  - `blood test --engine vm` passed (`14 passed, 0 failed, 0 skipped, 0 refused`, tests use `std.sys.Random.Fixed`).
  - CLI smoke tests passed: `--version`, `doctor`, `schema`, SSRF block (`exit 3`, `SSRF_BLOCKED`).
- [x] Align stdlib signatures with Blood `v0.0.28`:
  - `src/http_client.blood`: `std.sys.Dns.resolve`, `std.sys.SocketAddr.parse_ip`, `std.sys.Net.connect(addr, .Some(connect_timeout))`, `buf.into_str_lossy()`.
  - `src/cache.blood`: `std.sys.write_text`, `std.SecureMap.new()` with `needs { std.sys.Random } fails { std.sys.IoError }`.
  - `src/main.blood` / `src/mcp_server.blood`: `std.io.StdinLineReader.new(.{})` + `next_line()?`, `std.sys.Clock.now()`, `cli.parse<CliArgs>(std.os.args())`, `default: ""` on `command` and `target`.
  - `src/discover.blood` / `src/extract.blood` / `src/html_parser.blood` / `src/markdown.blood` / `src/net_guard.blood` / `src/cookies_forms.blood` / `src/cdp_server.blood`: `std.text.find`, `std.text.rfind`, `Vec.pop`, and `std.num.parse_u64_radix` handled as failing calls via `try/catch`.
  - `src/session.blood`: `std.sys.Clock.now() / 1_000_000`, `std.tasks.CancelSource.close(move cancel_src)`, `std.SecureMap` + `std.sys.Dns` effect propagation.
- [x] Confirm **DNS-to-socket IP pinning** via `std.sys.Dns.resolve` -> validate all returned IPs -> `std.sys.SocketAddr.parse_ip(resolved_ips[0], target.port)` -> `std.sys.Net.connect`.
- [ ] **TODO (upstream / next):** TTFB, read, and total HTTP deadlines (`std.tasks.with_timeout` is absent in Blood `v0.0.28`; only the 5s connect timeout is enforced).
- [x] `McpRequest` defaults optional fields (`id = 0`, `tool_name = ""`, etc.) so minimal JSON-RPC 2.0 payloads like `{"jsonrpc":"2.0","id":1,"method":"tools/list"}` decode cleanly; `./scripts/verify_macos.sh` asserts `"ok":true`.
- [ ] **TODO:** Direct `https://` remains disabled until Blood's `std.crypto`/`pkg/tls` are audited.
- [x] Measure real macOS binary size, cold start, parse latency, and RSS, then replace `TBD` rows in `README.md`.
- [x] Smoke-test live HTTP `discover` and `fetch --wrap-untrusted` against a local loopback server (and fixed `src/http_client.blood` to loop `recv_upto` until EOF).
- [ ] **TODO:** Smoke-test `extract` and `fetch --cache-dir` (exit `0` -> exit `4` on `304`) against a local loopback server.
- [ ] **TODO:** Test dropping `skills/umbra/SKILL.md` into Claude Code / OpenCode / Cursor and confirm clean agent invocations.
