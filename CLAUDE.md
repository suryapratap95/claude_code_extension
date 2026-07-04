# CLAUDE.md

This file gives Claude project-level instructions. Keep it under 200 words. Brevity is a performance requirement — long instruction lists get ignored.

## What this project is

[One sentence: what does this project do, and who is it for?]

## How to work in it

- Code style: [match the project's existing style — link the style guide if there is one]
- Tests: run with [your test command]. Keep tests passing on every commit.
- Don't touch: [list any files or directories Claude should never modify]

## Tools available

- Skills: see `.claude/skills/` for project-specific skills.
- Hooks: `.claude/hooks/` enforce the rules below automatically.

## Rules I want enforced

- Never `git push --force` — use `git push --force-with-lease` instead.
- Never run database migrations without confirmation.
- Format code on every save (handled by hook, but double-check).

---

**The pruning rule:** if removing a line from this file doesn't cause Claude to make mistakes, delete it. Tested empirically — over-specified CLAUDE.md files perform worse than lean ones.
