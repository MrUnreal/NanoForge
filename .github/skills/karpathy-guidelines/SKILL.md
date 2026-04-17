---
name: karpathy-guidelines
description: Behavioral guardrails for coding tasks. Use when writing, reviewing, or refactoring code to avoid hidden assumptions, overcomplication, broad diffs, and vague success criteria.
license: MIT
---

# /karpathy-guidelines — Behavioral Guardrails

Use this skill as a lightweight execution lens across implementation tasks.

For practical patterns, see `EXAMPLES.md` in this skill folder.

## 1. Think Before Coding

Don't assume. Don't hide confusion. Surface tradeoffs.

Before implementing:
- State assumptions explicitly.
- If multiple interpretations exist, present options instead of picking silently.
- If unclear, stop and ask targeted clarification questions.

## 2. Simplicity First

Minimum code that solves the problem. Nothing speculative.

- No features beyond what was asked.
- No abstractions for single-use code.
- No unnecessary configurability.
- Prefer readable, direct implementations.

## 3. Surgical Changes

Touch only what you must.

- Don't refactor unrelated code while fixing a scoped issue.
- Match existing local style and conventions.
- Remove only artifacts introduced by your own change (unused imports/variables, etc.).

## 4. Goal-Driven Execution

Define success criteria. Loop until verified.

- Translate requests into verifiable checks.
- Use incremental steps with explicit validation.
- Keep a short plan and update progress as checks pass.

### Verification Pattern

1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]

## Tradeoff

These guardrails prioritize correctness and clarity over raw speed.
For trivial edits, apply proportionate rigor.

## Attribution

Inspired by Andrej Karpathy's observations on common LLM coding failure modes,
adapted for NanoForge's agent-agnostic 29-rule system.
