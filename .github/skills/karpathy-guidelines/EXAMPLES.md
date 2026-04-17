# Karpathy Guardrails — Quick Examples

Short, agent-agnostic examples you can apply in any coding assistant workflow.

---

## 1) Think Before Coding

### ❌ Weak
"I added export support." (assumes format/scope/privacy)

### ✅ Better
"Before implementing, confirm: export format, field scope, and delivery method (download vs API vs background job)."

---

## 2) Simplicity First

### ❌ Weak
Adds strategy classes and config system for one discount calculation.

### ✅ Better
Start with one function that solves today's request. Refactor only when a second real use case appears.

---

## 3) Surgical Changes

### ❌ Weak
Fixes one bug, but also reformats files, renames symbols, and rewrites comments.

### ✅ Better
Only change lines directly tied to the bug + any unused artifacts introduced by that change.

---

## 4) Goal-Driven Execution

### ❌ Weak
"I'll improve auth" with no reproducible checks.

### ✅ Better
1. Add failing test for the reported auth bug.
2. Implement minimal fix.
3. Verify: bug test passes + regression tests remain green.

---

## Mini Checklist (copy/paste)

- Assumptions explicit?
- Smallest working solution?
- Diff only includes requested scope?
- Success criteria verified?
