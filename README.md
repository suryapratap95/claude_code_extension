# Open Claude Code Starter Pack

Companion to the **Claude Code With No Limits** webinar.

This pack gets you from zero to a working Claude Code setup that:

- Routes requests through **our own router** (`cbridge` — Open Claude Code Router, a fork-and-extend of `@bridge-ai/claude-bridge`) so you can use any open-source or hosted model.
- Ships **four config presets** — OpenRouter, hybrid, local-first, free — pick one with a single command.
- Adds a **between-request fallback engine** and a **tool-output trim transformer** for cheaper, more resilient runs.
- Loads two example skills — one technical, one non-technical — that you can adapt to your own work in 10 minutes.
- Runs two hooks — one blocking (safety), one notifying (feedback) — so you see deterministic control in action.
- Ships with a lean `CLAUDE.md` template you can drop into any project.

**Setup time: 15-20 minutes for the working state. 30 minutes if it's your first time.**

---

## What's in the box

```
claude-bridge-starter/
├── README.md                          ← you are here
├── router/                            ← our router (cbridge): fork of bridge-ai + our extensions
│   ├── package.json                   ← @100x/open-claude-bridge (provides `cbridge` CLI)
│   ├── bin/cbridge.js                    ← thin wrapper that loads our extensions and forwards to ccr
│   ├── extensions/
│   │   ├── trim-tool-output.js        ← transformer: collapses huge tool_result payloads
│   │   └── fallback.js                ← circuit-breaker custom router with cooldown
│   ├── presets/
│   │   ├── openrouter.json            ← default (Kimi K2 + Qwen + DeepSeek)
│   │   ├── hybrid.json                ← Sonnet/Opus default, local Ollama for background
│   │   ├── local-first.json           ← Ollama default, OpenRouter for long-context
│   │   └── free.json                  ← OpenRouter free-tier models + Ollama fallback
│   ├── upstream/                      ← vendored bridge-ai/claude-bridge (reference + resync)
│   └── README.md                      ← router architecture + extension model + upstream-resync notes
├── project-template/                  ← copy this folder into any project to get started
│   ├── CLAUDE.md                      ← lean template, under 200 words
│   └── .claude/
│       ├── skills/
│       │   ├── code-review-with-security/SKILL.md
│       │   └── post-in-my-voice/SKILL.md
│       └── hooks/
│           ├── block-dangerous-commands.sh
│           └── notify-on-edit.sh
└── scripts/
    ├── install.sh                     ← one-shot installer (Mac/Linux)
    └── install.ps1                    ← Windows equivalent
```

---

## Quickstart (Mac / Linux)

```bash
# 1. Install everything (will prompt you to choose a preset)
bash scripts/install.sh

# 2. Add your OpenRouter key (free tier works) — if the installer flagged this
echo 'export OPENROUTER_API_KEY="sk-or-..."' >> ~/.zshrc
source ~/.zshrc

# 3. Start the router and open Claude Code
cbridge start
cbridge code

# 4. Verify it works (in Claude Code)
#   /model                ← should show the active preset's default model
#   use the code-review-with-security skill on this file: README.md
```

To switch presets later:

```bash
cbridge preset use hybrid          # or: openrouter | local-first | free
cbridge restart
```

If everything worked, you just ran a real task on an open-source model with a custom skill loaded. That's the foundation.

---

## Quickstart (Windows)

We strongly recommend [WSL2](https://learn.microsoft.com/en-us/windows/wsl/install). Most router issues on Windows trace back to native Node permissions or path issues. Install WSL2, then follow the Mac/Linux quickstart inside it.

If you must use native Windows, run `scripts/install.ps1` from PowerShell.

---

## The four presets

| Preset | Default model | Best for | Cost |
|---|---|---|---|
| `openrouter` | Kimi K2 | Sane default. Single key, OpenRouter only. | ~$5/mo for typical use |
| `hybrid` | Claude Sonnet 4 | Mixed portfolio: Sonnet for default, Opus for thinking, Gemini for long-context, local Ollama for background. | Pay-per-use; cheapest tier per task |
| `local-first` | Qwen3-Coder 30B (Ollama) | Privacy-first, offline-capable. Falls back to OpenRouter for long-context. | $0 if you stay local |
| `free` | Qwen3-Coder free (OpenRouter) | Zero-cost path. Free-tier OpenRouter models with rate-limit fallback. | $0, with caveats |

Switch with `cbridge preset use <name>`. All presets enable `trim-tool-output` (cheaper requests) and `fallback.js` (auto-skip unhealthy providers).

---

## What's different from upstream (`@bridge-ai/claude-bridge`)

This is a fork that adds:

1. **`trim-tool-output` transformer** — collapses any `tool_result` content block over 8000 chars to head+tail+elision. Big win on Bash/grep/find tool calls that dump multi-thousand-line output. Inspired by 9router's RTK, but lossless and runtime-cheap.
2. **`fallback.js` custom router** — circuit-breaker that walks a `Fallback` array per scenario, skipping providers that recorded a recent failure (5-minute cooldown). Inspired by `free-claude-code`'s tier-mapping and 9router's auto-fallback.
3. **Four opinionated presets** — `openrouter`, `hybrid`, `local-first`, `free`. Each one wires up the transformer + fallback router with sensible defaults.
4. **`cbridge` CLI** — thin wrapper around `ccr` that auto-installs extensions and presets into `~/.claude-bridge/` and adds `cbridge preset use <name>` for quick switching.
5. **One-shot installer** — `bash scripts/install.sh` picks a preset, drops extensions and configs, and warns about missing keys.

See [`router/README.md`](router/README.md) for the full architecture and how to resync with upstream.

---

## Get your OpenRouter API key

You need one. The router uses it to talk to Kimi K2, GLM, DeepSeek, Qwen, and other open-source models.

1. Sign up at [openrouter.ai](https://openrouter.ai)
2. Add $5 of credit (this lasts most people a month — Kimi K2 is cheap)
3. Settings → Keys → Create key → copy it
4. Some models are free at the time of writing — the `free` preset uses those

---

## Test it works

After install, run this in your routed Claude Code session:

```
Write me a 5-line poem about Tuesday.
```

If you get a poem, the router works. Now try:

```
use the code-review-with-security skill on this file: README.md
```

If the skill loads and produces a structured review, your skills work. You're done with setup.

---

## What's a skill, really?

A skill is a `SKILL.md` file in `.claude/skills/<skill-name>/`. It's a one-page playbook the model loads on demand when you mention the skill by name.

Three rules:

1. The folder name = the skill name. `code-review-with-security/SKILL.md` is the `code-review-with-security` skill.
2. The frontmatter `description` is what tells Claude when to use it. Write trigger words.
3. Keep it short. If it's longer than one page, it's two skills.

The two skills in this pack are templates. Copy them. Rename them. Rewrite them for your own work. That's the unlock.

---

## What's a hook, really?

A hook is a script Claude runs automatically at specific points — before a tool call, after a file edit, etc. The two in this pack:

- **`block-dangerous-commands.sh`** — runs before bash commands. Blocks `rm -rf /`, `git push --force`, dropping database tables, and a few other footguns.
- **`notify-on-edit.sh`** — runs after file edits. Non-blocking. Logs what changed to `.claude/edit-log.txt`.

Hooks are configured in `.claude/settings.json`. The example settings file is included in `project-template/.claude/`.

**Rule of thumb:** if something must happen every time without exception, it's a hook. If it's preference or context, it's `CLAUDE.md`.

---

## Common stuck points

| Problem | Fix |
|---|---|
| `cbridge: command not found` | Re-run `bash scripts/install.sh`. If it still fails, check Node version (need 18+). |
| `connection refused` when running `cbridge code` | Router isn't running. Run `cbridge start` in another terminal first. |
| `no API key found` | Did you `source ~/.zshrc` after adding the key? Try opening a fresh terminal. |
| Skill doesn't load | Check folder structure. It must be `.claude/skills/<skill-name>/SKILL.md` — capital filename, inside a folder. |
| Hook doesn't run | `chmod +x .claude/hooks/*.sh` — they need to be executable. |
| Model returns nonsense | Try a different model with `/model`, or `cbridge preset use hybrid` to get Sonnet on the default route. |
| Want to confirm the router is healthy | `cbridge doctor` |

---

## What to do next

You've got the foundation. Three paths from here, in roughly increasing depth:

1. **Customize the example skills.** Pick the one closer to your work, rewrite it for your real job. Test it on real input. This is 30 minutes well spent.
2. **Add your own skills.** Whatever you do every week, write a skill for it. Three skills tied to your work makes the system feel personal.
3. **Switch presets to match the task.** `cbridge preset use hybrid` if you want Sonnet as default. `cbridge preset use local-first` if you have Ollama running and want to stay private. `cbridge preset use free` if you're optimizing for zero cost.

The 30-Day Agentic OS Playbook (separate document) walks you through all of this with hard checkpoints.

---

## License

MIT. Use this pack, modify it, share it with anyone. Credit appreciated, not required.

## Credits

Built on top of `@bridge-ai/claude-bridge` (MIT, vendored under `router/upstream/`). Fallback and token-trim ideas borrowed from [`free-claude-code`](https://github.com/Alishahryar1/free-claude-code) and [`9router`](https://github.com/decolua/9router). Skills and hooks patterns are based on the Anthropic Claude Code best practices doc.
