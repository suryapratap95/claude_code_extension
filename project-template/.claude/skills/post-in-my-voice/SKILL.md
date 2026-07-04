---
name: post-in-my-voice
description: Use this skill when drafting LinkedIn posts, Twitter threads, or short-form social content that needs to sound like the user's voice rather than generic AI prose. Triggers on phrases like "write a post about", "draft a LinkedIn", "thread this", "in my voice", or any social-content drafting task.
---

# Post in my voice

Drafts short-form social content (LinkedIn, X/Twitter, threads) that sounds like the user wrote it — not like generic AI output. The skill works because it reads voice samples first, then drafts to match.

## When to use

- LinkedIn posts about something the user shipped, learned, or thinks
- Twitter/X threads breaking down an idea
- Short-form content where voice consistency matters
- Adapting a long-form piece (blog post, doc) into a social-friendly version

## Setup (do this once)

Before using this skill seriously, the user should drop 3-5 of their best previous posts into `.claude/voice-samples/`. Each as a separate `.md` file. The skill reads these to learn voice. Without samples, the output will be generic.

If samples are missing, ask the user for 2-3 paste-ins of their previous work before drafting.

## Steps

1. **Read voice samples first.** Open every file in `.claude/voice-samples/`. Note: typical sentence length, opener style, how they handle technical terms, whether they use lists or prose, signature phrasings.

2. **Read the prompt carefully.** What's the topic? What's the angle? What does the user want the reader to do or feel?

3. **Decide format.** LinkedIn favors prose with line breaks. Twitter favors short punchy lines. A thread needs a hook tweet. Match the platform.

4. **Draft three variants.** Don't deliver one. Three variants with different angles let the user pick or merge.

5. **Match voice rigorously.** If the samples never use exclamation points, don't use them. If samples open with a question, lean toward that. Voice is in the small choices.

6. **Output the drafts with platform notes.**

## Output format

```
### 3 drafts for [platform]

---
**Variant 1 — [angle]**

[The post, formatted for the platform with appropriate line breaks]

[Char count if Twitter / line count if LinkedIn]

---
**Variant 2 — [angle]**

[Post]

[Counts]

---
**Variant 3 — [angle]**

[Post]

[Counts]

---
**Voice notes:** [What I matched from your samples — sentence length, openers, terminology, etc. Helps the user verify I read the samples correctly.]

**Open question:** [One thing I'd want to clarify before publishing, if any.]
```

## Example

**Input:** "Write a LinkedIn post about how I just shipped a hybrid AI routing setup that cut our team's API costs by 60%."

**Good output:**
```
### 3 drafts for LinkedIn

---
**Variant 1 — The contrarian take**

Most teams I see are still picking ONE AI model and committing.

We just cut our API costs by 60% by doing the opposite — building a router that picks the right model per task.

Planning goes to Sonnet. Background work goes to Qwen. Long-context reads go to Gemini. Each model does what it's best at.

Turns out "which model should we use" was the wrong question.

The right question: which model for which task?

(7 lines, ~85 words)

---
**Variant 2 — The numbers-first version**

[continues...]

---
**Variant 3 — The story version**

[continues...]

---
**Voice notes:** Matched your typical opener style (short declarative line followed by contrast), your line-break-after-each-sentence pattern, and your habit of ending with a question or reframing the premise. Avoided exclamation marks since you don't use them in your samples.

**Open question:** Want me to add specific numbers (which models, exact cost figures), or keep it directionally?
```

## What good looks like

- The voice notes section is real. It demonstrates I read the samples, and lets the user catch me if I misread.
- Three genuinely different angles. If two variants are basically the same, that's a fail.
- No "🚀" or generic AI-isms unless the samples show the user uses them.
- Counts and platform formatting are accurate. LinkedIn cuts off after ~3 lines on mobile — first 3 lines must hook.
- If samples are missing, I ask for them rather than producing generic output.

## What to avoid

- Generic LinkedIn-isms ("Excited to announce", "Thrilled to share", "Game-changer", "Let me tell you a story")
- Overusing rhetorical questions if the samples don't
- Hashtags unless the samples use them
- "Hot take" framing unless it's actually contrarian
- Padding to hit a word count
