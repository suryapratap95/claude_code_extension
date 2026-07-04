# @100x/open-claude-bridge (`cbridge`)

A fork-and-extend of [`@bridge-ai/claude-bridge`](https://github.com/bridge-ai/claude-bridge) that adds opinionated presets, a tool-output trim transformer, and a circuit-breaker fallback router. Drop-in replacement for `ccr` — same wire protocol, same `~/.claude-bridge/config.json`, same Anthropic-compatible local proxy on port 3456.

## Layout

```
router/
├── package.json         @100x/open-claude-bridge — bin `cbridge`
├── bin/cbridge.js          Wrapper: installs extensions to ~/.claude-bridge, forwards to ccr
├── extensions/
│   ├── trim-tool-output.js   Custom transformer (loaded via `transformers` config)
│   └── fallback.js           Custom router (loaded via `CUSTOM_ROUTER_PATH`)
├── presets/
│   ├── openrouter.json       Default. Single key, OpenRouter only.
│   ├── hybrid.json           Sonnet/Opus/Gemini/Ollama portfolio.
│   ├── local-first.json      Ollama default, OpenRouter fallback.
│   └── free.json             OpenRouter free-tier + Ollama.
└── upstream/                 Vendored bridge-ai source (reference; not in npm tarball)
```

## Architecture

`cbridge` does **not** patch upstream source. It runs `ccr` from npm with two extension files written to `~/.claude-bridge/extensions/` and referenced from the active preset by path. This keeps upstream resyncs mechanical and our overlay maintainable.

The data flow on every request:

```
Claude Code  ──▶  cbridge (= ccr) :3456
                  │
                  ├── 1. CUSTOM_ROUTER_PATH → extensions/fallback.js
                  │      reads Fallback config + ~/.claude-bridge/health.json
                  │      returns "provider,model" skipping recent failures
                  │
                  ├── 2. provider request transformer chain:
                  │      [..., "trim-tool-output"]  → collapses huge tool_result blocks
                  │
                  └── 3. upstream forwards to OpenRouter / Ollama / etc.
```

## The two extensions

### `trim-tool-output.js`

A request-side transformer. Walks `request.messages`, finds `tool_result` content blocks (Anthropic shape) and `role: "tool"` strings (OpenAI shape), and replaces anything over `maxChars` (default 8000) with `head(2000) + "…[trimmed N chars]…" + tail(2000)`. Lossless heuristic. No LLM-side summarization.

Why: Bash, grep, find, and similar tool calls routinely emit 50k+ char outputs. Sending the full blob to the next model turn pays for tokens you'll mostly ignore. Head+tail keeps the diagnostic shape (start of command + final status) cheap.

Tune via the preset's transformer options:

```json
{ "path": "$HOME/.claude-bridge/extensions/trim-tool-output.js",
  "options": { "maxChars": 8000, "headChars": 2000, "tailChars": 2000 } }
```

### `fallback.js`

A `CUSTOM_ROUTER_PATH` function. Reads `Fallback: { default: [...], background: [...], ... }` from config and returns the first entry that isn't recorded as "recently failed" in `~/.claude-bridge/health.json`. Cooldown is 5 minutes per entry.

Honest limitation: upstream exposes the router as a *pre-request* hook only — there is no in-flight retry callback. So this is a **between-request failover**, not a mid-request retry. A failed request still fails once; the *next* request avoids that provider until cooldown expires. To record a failure, write to `~/.claude-bridge/health.json`:

```json
{ "openrouter,moonshotai/kimi-k2": { "failedAt": 1731960000000 } }
```

A future enhancement is to wire automatic failure capture by patching upstream's request pipeline (search for `forwardRequest` in `router/upstream/packages/core/src`).

## CLI

`cbridge` forwards every command to `ccr` except for two:

- `cbridge preset use <name>` — copies `~/.claude-bridge/presets/<name>.json` to `config.json`. After this, run `cbridge restart`.
- `cbridge doctor` — sanity-check the install (extensions present, config present, API key set).

Everything else (`start`, `stop`, `restart`, `code`, `status`, `model`, `ui`, `preset export/install/list`) is upstream's own.

## Resyncing the vendored upstream

The `router/upstream/` tree is a snapshot of bridge-ai/claude-bridge. To update:

```bash
# from the repo root
cd /tmp
git clone --depth 1 https://github.com/bridge-ai/claude-bridge.git ccr-vendor
cd ccr-vendor && rm -rf .git docs blog && rm -f pnpm-lock.yaml
rsync -a --delete --exclude='LICENSE' ./ /path/to/claude-bridge-starter/router/upstream/
```

We don't patch anything inside `upstream/`. If you need to truly diverge from upstream (e.g. wire automatic failure capture for `fallback.js`), do it as a separate fork and `npm install` from there instead of npm.

## Publishing

Not yet on npm. Until then, the installer falls back to `npm install -g <repo>/router`. To publish:

1. Confirm `@100x` npm org access for the publisher.
2. `cd router && npm publish --access public`.
3. Drop the local-fallback branch from `scripts/install.sh` (the `npm view` check).

## License

MIT. Upstream is also MIT (see `upstream/LICENSE`).
