---
description: "Quick diff review — have the Sentinel audit your current changes for bugs and security issues."
agent: sentinel
---

Review the current git diff for bugs, security issues, and quality problems.

Run `git diff` to see the staged/unstaged changes, then analyze them using the Sentinel audit process:

1. Map trust boundaries in the changed code.
2. Check for real bugs: race conditions, N+1 queries, missing error handling, broken invariants.
3. Assess security: injection, access control, secrets exposure.
4. Rate each finding: CRITICAL / HIGH / MEDIUM / LOW.

Output a Sentinel Audit Report with findings and an overall verdict: BLOCK / REVIEW / PASS.
