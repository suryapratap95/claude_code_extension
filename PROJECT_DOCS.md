# Open Claude Code Starter Pack - Documentation

## Overview
The **Open Claude Code Starter Pack** is a comprehensive setup designed to supercharge your Claude Code experience. Originally built as a companion to the *Claude Code With No Limits* webinar, this project provides a quick and robust way to route Claude Code requests through various open-source and hosted models instead of relying solely on default APIs.

## Core Components

### 1. OCCR (Open Claude Code Router)
At the heart of the project is `cbridge`, a customized fork of `@bridge-ai/claude-bridge`. It serves as a middleman, allowing you to use multiple LLMs for Claude Code. 
Key features added in this fork:
- **`trim-tool-output` transformer:** Automatically trims huge tool outputs (e.g., from `bash`, `find`, or `grep`) that exceed 8,000 characters, reducing token usage and costs without losing context.
- **`fallback.js` custom router:** Acts as a circuit breaker. If a provider fails, it temporarily skips them (5-minute cooldown), ensuring more resilient task execution.

### 2. Configuration Presets
The project ships with four distinct configuration presets that can be easily switched using `cbridge preset use <name>`:
- **`openrouter`:** The default. Uses Kimi K2 as the main model via OpenRouter. Ideal for standard use (~$5/mo).
- **`hybrid`:** A mixed portfolio using Claude Sonnet/Opus for defaults, Gemini for long context, and local Ollama for background tasks.
- **`local-first`:** Privacy-centric. Uses local Ollama (e.g., Qwen3-Coder) by default, falling back to OpenRouter for long-context needs.
- **`free`:** A zero-cost setup relying on OpenRouter's free tier models with rate-limit fallbacks.

### 3. Skills System
Skills are custom playbooks for Claude, stored as `SKILL.md` files within `.claude/skills/`. The starter pack includes templates like:
- **Code Review with Security:** A technical skill example.
- **Post in My Voice:** A non-technical skill example.
Users are encouraged to adapt these short, one-page markdown files to automate their repetitive tasks.

### 4. Hooks System
Hooks are automated scripts executed by Claude at specific trigger points (configured in `.claude/settings.json`).
- **`block-dangerous-commands.sh`:** Intercepts bash execution to prevent destructive commands like `rm -rf /` or `git push --force`.
- **`notify-on-edit.sh`:** A non-blocking hook that logs any file edits made by Claude to an edit log.

### 5. CLAUDE.md Template
A lean, empirically tested template (under 200 words) to provide project-specific instructions to Claude without overwhelming the model context.

## Installation & Usage
The setup is designed to be fast (15-30 minutes):
1. **Install:** Run `bash scripts/install.sh` (Mac/Linux) or `scripts/install.ps1` (Windows via WSL2).
2. **API Keys:** Add your OpenRouter API key to your environment (`OPENROUTER_API_KEY`).
3. **Run:** Start the router with `cbridge start` and launch Claude with `cbridge code`.

## What's Next?
Once installed, users are encouraged to:
- Customize the included example skills for their specific workflow.
- Write new skills for weekly repetitive tasks.
- Experiment with the provided presets to balance cost, privacy, and performance.