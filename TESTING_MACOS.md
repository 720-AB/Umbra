# Testing & Publishing Umbra v0.4.0 on macOS

## (a) Install Blood `v0.0.28` on macOS Apple Silicon

Official `anomalyco/blood` `v0.0.28` ships **`blood-0.0.28-macos-arm64.tar.gz`** for macOS 15+ Apple Silicon with Xcode Command Line Tools (`xcode-select --install`). There is no official Intel `macos-x86_64` prebuilt archive in `v0.0.28`, and `brew install anomalyco/tap/blood-tools` installs the 5 CLI apps (`bgrep`, `bfd`, `bdu`, `bjq`, `bawk`) rather than the compiler.

```sh
curl -fsSL https://blood-lang.org/install.sh -o /tmp/blood-install.sh
less /tmp/blood-install.sh
sh /tmp/blood-install.sh
export PATH="$HOME/.blood/bin:$PATH"
echo 'export PATH="$HOME/.blood/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
blood --version
```

## (b) Run One-Pass Verification

```sh
chmod +x scripts/verify_macos.sh
./scripts/verify_macos.sh
```

## (c) Manual Commands

```sh
blood check
blood test
blood test --engine vm
blood run -- --version
blood run -- doctor
blood run -- schema
blood run -- discover http://example.com
blood run -- fetch http://example.com --format markdown --max-tokens 1500 --wrap-untrusted
blood run -- extract http://example.com --wrap-untrusted
printf "http://example.com\n" | blood run -- scrape --stdin --jsonl --concurrency 8
echo '{"jsonrpc":"2.0","id":1,"method":"tools/list"}' | blood run -- mcp
```

## (d) Fix Signature Drift

```sh
blood map --sig 'std.sys.Net.*'
blood map --sig 'std.text.*'
blood map --sig 'std.json.*'
blood map --sig 'std.tasks.*'
blood map --sig 'std.SecureMap.*'
```

## (e) Add Banner Asset Before Pushing

Drop the generated `v0.4.0` banner JPG into `docs/assets/umbra-banner.jpg` (so `README.md` renders it immediately), and upload the same image under **GitHub Repository → Settings → General → Social Preview**.

## (f) Publish to GitHub Once Green

```sh
git init -b main
git add .
git commit -m "Release v0.4.0: Umbra zero-JS headless browser for AI agents (pure Blood v0.0.28)"
gh repo create umbra-blood-browser --public --source=. --remote=origin --push
```
