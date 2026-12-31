# AGENTS.md — Umbra v0.4.0 (Blood v0.0.28)

Umbra is a zero-JS, zero-C++ headless web browser for AI agents written in pure **Blood** (`anomalyco/blood`, toolchain `0.0.28`).

- Manifest: `package.blood` (`caps` is declarative metadata, **not** a runtime sandbox in pre-alpha).
- Strict Blood syntax rules:
  - No `use` keyword; use `namespace a.b` and full dot paths (never `::` path syntax).
  - No `let mut`; `let` bindings are mutable by default.
  - Line comments only (`//` and `///`).
  - No `+` string concatenation; use `s.push(t)` or `"$name"` / `"${expr}"`.
  - Always qualify variants: `.Some(x)`, `.None`, `.Ok(v)`, `.Err(e)`.
  - No `as` casts; use `.to_u64()`, `.to_u32()`, `.to_u16()`, `.to_u8()`.
  - String helpers live in `std.text` (not `std.str`).
  - Use `std.SecureMap` for all untrusted web, header, cookie, and attribute keys.
  - Hot-path lookups: prefer `get_view` / `at_view`.
  - Checked arithmetic traps in `--release`; use `@overflow(wrap)` where wrapping is intended.
  - Note: `blood daemon` was removed in `v0.0.26`.
