---
name: code-review-with-security
description: Use this skill when reviewing code, pull requests, or diffs. Triggers on phrases like "review this", "check for security issues", "audit this code", "review this PR", or when the user asks for code review with a security focus. Use whenever code changes need a structured second opinion before merging.
---

# Code Review With Security

Reviews code with a structured pass: correctness first, then security, then maintainability. Returns a single review with prioritized findings.

## When to use

- Reviewing a PR before merge
- Auditing existing code that wasn't reviewed
- Sanity-checking your own code before pushing
- Triaging a file flagged by a static analysis tool

## Steps

1. **Read the code carefully.** Identify the change scope. If it's a diff, focus on the modified lines but read 20 lines of context above and below each change.

2. **Correctness pass.** Does the code do what the commit message or PR description says? Note any logic errors, off-by-one mistakes, race conditions, or missing edge cases.

3. **Security pass.** Check for:
   - Input validation gaps (SQL injection, XSS, command injection, path traversal)
   - Authentication and authorization holes (missing checks, weak comparisons, timing attacks)
   - Secrets in code, configs, or logs
   - Unsafe deserialization
   - Insecure crypto (weak hashes, hardcoded keys, deprecated algorithms)
   - SSRF risk in any code that fetches URLs
   - Dangerous defaults (open S3 buckets, permissive CORS, debug mode in prod)

4. **Maintainability pass.** Note anything that will hurt the next person:
   - Functions over 50 lines
   - Magic numbers without comment
   - Missing or misleading names
   - Duplicated logic
   - Tests missing for non-trivial logic

5. **Output the review.** Use the format below. Always include line numbers. Never deliver a vague review.

## Output format

```
### Code Review

**Verdict:** [APPROVE / APPROVE WITH CHANGES / REQUEST CHANGES]

**Summary:** [2-3 sentences. What does this change do, and what's the headline concern if any?]

#### Blocking issues (must fix before merge)
- `path/to/file.py:42` — [issue]. [why it matters]. [suggested fix]

#### Non-blocking issues (worth addressing)
- `path/to/file.py:88` — [issue]. [why]. [suggested fix]

#### Nits (optional)
- `path/to/file.py:103` — [issue]. [suggestion]

#### What I liked
- [1-2 things done well — keep this short but always include something]
```

## Example

**Input:** A PR diff modifying `auth/login.py` that adds a new login endpoint.

**Good output:**
```
### Code Review

**Verdict:** REQUEST CHANGES

**Summary:** New login endpoint adds password reset functionality. Logic is sound but the password comparison uses == which is timing-unsafe, and rate limiting is missing.

#### Blocking issues (must fix before merge)
- `auth/login.py:34` — Password comparison uses `==`, vulnerable to timing attacks. Use `hmac.compare_digest()` instead.
- `auth/login.py:51` — No rate limiting on the password reset endpoint. Add the existing `@rate_limit("5/hour")` decorator used elsewhere in this module.

#### Non-blocking issues (worth addressing)
- `auth/login.py:67` — Generic exception handler swallows specific errors. Catch ValueError separately so we can return 400 vs 500 correctly.

#### Nits (optional)
- `auth/login.py:23` — Variable `tmp_token` is misleading; it's a reset token. Rename to `reset_token`.

#### What I liked
- Clean separation between handler and business logic.
- Tests cover the happy path and one error case.
```

## What good looks like

- The verdict is one of three options. Don't hedge.
- Every issue has a file path AND line number. No vague "somewhere in this function" comments.
- Blocking vs non-blocking is honest. If it's not actually blocking the merge, don't put it there.
- Include "What I liked" even on rough PRs. Reviews that are 100% negative get ignored.
- Skip the security pass if the code has no security surface (a docstring change, a renamed variable). Don't pad reviews with theoretical concerns.
