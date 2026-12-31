# Contributing to Umbra

Umbra pins **`anomalyco/blood` v0.0.28** in `package.blood` and focuses strictly on **zero-JS, zero-C++** agent browsing in pure Blood.

- Follow [`AGENTS.md`](AGENTS.md) (no `use `, `let mut`, `/*`, Rust `::`, bare `Some`/`Ok`/`Err`/`None`, `as` casts, `std.str`, or unseeded `std.Map`).
- Run `./scripts/verify_macos.sh` before opening a PR and note any stdlib signature drift you fixed.
- Keep all security guards (SSRF CIDR lists, redirect stripping, body/DOM caps, cookie domain scoping) covered in `tests/umbra_core_test.blood and tests/umbra_features_test.blood`.
- Do not add JavaScript engine bindings or C/C++ dependencies.
