# Security Policy & Threat Model (Umbra v0.4.0)

## Honest Pre-Alpha Caveats

1. **Blood `caps` is NOT an OS sandbox.** Declared capabilities in `package.blood` (`[.Fs, .Net, .Stdio, .Clock, .Env, .Random, .Scheduler]`) are checked by the compiler for `provide` wiring in `anomalyco/blood` pre-alpha `v0.0.28`, but do not provide OS-level runtime sandboxing. Run Umbra inside an OS container/sandbox when processing hostile inputs.
2. **Unaudited TLS/crypto.** Blood's `std.crypto` and `pkg/tls` are unaudited. Umbra disables direct `https://` by default; terminate TLS via a trusted local reverse proxy (e.g., Caddy or nginx) for production use.
3. **Partial timeouts.** Connect timeout (5s) is enforced via `std.sys.Net.connect(addr, .Some(Timespec))`. TTFB, read, and total request deadlines are **not** yet enforced (`TODO` in `src/http_client.blood`) because `std.tasks.with_timeout` is absent in Blood `v0.0.28`.
4. **Upstream Blood `#12952`.** `ClientError` can print full URLs including query secrets. Umbra routes error messages through `umbra.net_guard.redact_url(...)` to strip query strings and fragments.
5. **Non-cryptographic cache digest & clock-seeded nonce.** `umbra.cache.fnv1a_64_hex` is explicitly an FNV-1a 64-bit content-change hash (not SHA-256) so we do not depend on unaudited crypto primitives. `--wrap-untrusted` derives its nonce from monotonic `std.sys.Clock.now()` (nanoseconds) rather than a CSPRNG.
6. **Tests use `std.sys.Random.Fixed`.** Production `main()` provides `std.sys.Host` (which includes `std.sys.Random.Live`); unit tests provide deterministic `std.sys.Random.Fixed` so all 14 tests run under `--engine vm`.

## Implemented Defenses

- **SSRF Guard (`src/net_guard.blood`, `src/http_client.blood`):** Rejects userinfo, decimal/octal/hex IP bypasses, private/reserved IPv4 (`0/8`, `10/8`, `100.64/10`, `127/8`, `169.254/16`, `172.16/12`, `192.168/16`, `198.18/15`, `224/4`, `240/4`, `255.255.255.255/32`) and IPv6 (`::/128`, `::1/128`, `fc00::/7`, `fe80::/10`, `ff00::/8`, `64:ff9b::/96`, `2002::/16`, `2001::/32`), unwraps `::ffff:a.b.c.d`, strips cross-origin `Cookie`/`Authorization` headers on redirect, caps redirects at 5 with loop detection, resolves hostnames via `std.sys.Dns.resolve`, validates every returned IP with `validate_pinned_ip`, and dials `resolved_ips[0]` via `std.sys.SocketAddr.parse_ip` + `std.sys.Net.connect` (single DNS resolution per request).
- **Prompt-Injection Defense (`src/sanitize.blood`):**
  - Strips zero-width & bidi control bytes (`U+200B..U+200F`, `U+202A..U+202E`, `U+FEFF`).
  - Drops `hidden`, `aria-hidden="true"`, and inline CSS hidden elements (`display:none`, `visibility:hidden`, `font-size:0`, `opacity:0`) before Markdown and `@e` ref emission.
  - Reports non-mutating heuristics in `prompt_injection_signals` (`invisible_chars_present`, `ignore_previous_instructions`, `system_prompt_override`, `role_spoof_tag`, `tool_call_spoof`).
  - `--wrap-untrusted` encloses output in per-run nonce boundary markers (`<<<UNTRUSTED_WEB_CONTENT_<nonce> ...>>>`).
- **Loopback CDP:** `umbra serve` binds strictly to `127.0.0.1:9222` (or `[::1]`) and is marked experimental.
- **Session Isolation:** Cookie jars (`std.SecureMap`), history, forms, and refs live inside per-session `SessionState` with zero cross-session sharing.

## Reporting a Vulnerability

Open a private security advisory on GitHub once published. Do not post live exploits against third-party infrastructure.
