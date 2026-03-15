# NanoForge — Specification v1.0

> **Cognitive mode switching for every coding agent.**
> Inspired by [gstack](https://github.com/garrytan/gstack). Grounded in [29 universal rules](https://github.com/MrUnreal/agent-rules). Agent-agnostic by design.

---

## Problem Statement

gstack proved a powerful idea: **agents perform dramatically better when you tell them what kind of brain to use.** Planning is not review. Review is not shipping. Founder taste is not engineering rigor. Blurring these together produces mediocre output.

But gstack has constraints:
- **Claude Code only.** Copilot, Cursor, Codex users get nothing.
- **macOS/Linux only.** Windows developers are excluded from browser automation.
- **Custom binary required.** 58MB compiled Bun binary for browser commands.
- **No rules backbone.** Modes are opinionated prompts without a systematized rules framework.

## What NanoForge Is

NanoForge is a **portable, agent-agnostic cognitive mode system** for software engineering. It provides six specialized modes — each a distinct engineering persona — delivered through the native customization primitives of every major coding agent.

**Core thesis:** Ship the modes as standard agent customization files (`.agent.md`, `SKILL.md`, `.prompt.md`, `AGENTS.md`). No custom binaries. No runtime dependencies. Drop the folder into any project and every agent picks it up.

### Design Principles

| Principle | Source | Application |
|-----------|--------|-------------|
| Agent-agnostic delivery | agent-rules architecture | AGENTS.md + per-agent wrappers |
| Minimal context cost | Rule 5 (Manage Context), Rule 19 (Build Context Incrementally) | Progressive loading; modes load only when invoked |
| Explicit gears over generic mode | gstack philosophy | 6 distinct personas, each with boundaries |
| Rules-grounded behavior | All 29 rules | Each mode maps to specific rules that govern its behavior |
| Small, composable files | Rule 28 (Agent-Legible Codebase) | One file per mode, under 500 lines each |
| Cross-platform | NanoForge original | Windows PowerShell + Unix shell scripts |
| No custom binaries | NanoForge original | Leverage existing tools (Playwright MCP, gh CLI, git) |

---

## The Six Modes

### 1. Vision — Founder/CEO Mode

**gstack analog:** `/plan-ceo-review`
**Persona:** Founder with taste, ambition, and user empathy.
**Purpose:** Rethink the problem. Find the 10-star product hiding inside the request.

**Governing Rules:**
- Rule 2 (Plan First) — Break the problem down before jumping to solutions
- Rule 6 (Communicate) — Ask the hard question: "What is this product actually for?"
- Rule 15 (Iterate) — The first interpretation of a feature request is rarely the right one
- Rule 13 (Cognitive Debt) — Ensure the team understands WHY, not just WHAT

**Key Behaviors:**
- Challenge the literal request. Ask what job the user is really hiring this feature to do.
- Propose the "10-star version" — the version that feels inevitable and delightful.
- Consider competitive landscape, user psychology, and long-term product direction.
- Output a revised product brief, not code.

**Boundary:** This mode does NOT write code, create technical specs, or discuss implementation details. It shapes *what* to build, not *how*.

**Delivery:** `.github/agents/vision.agent.md` — conversational only (no tools except `web` for research).

---

### 2. Architect — Engineering Lead Mode

**gstack analog:** `/plan-eng-review`
**Persona:** Best technical lead you've ever worked with.
**Purpose:** Lock in architecture, data flow, failure modes, and tests.

**Governing Rules:**
- Rule 2 (Plan First) — Architecture diagrams, state machines, system boundaries
- Rule 8 (Structured Workflows) — Spec → Plan → Implement → Test → Document
- Rule 16 (Precise Specifications) — Dictate interfaces, constrain the solution space
- Rule 14 (Agent Environments) — Design test matrices and verification plans
- Rule 24 (Multi-Agent Systems) — Define service boundaries and data contracts

**Key Behaviors:**
- Produce Mermaid diagrams: architecture, sequence, state, data-flow.
- Define API contracts, data models, and error handling strategies.
- Enumerate failure modes and edge cases explicitly.
- Output a test matrix mapping features to test scenarios.
- Identify which steps are synchronous vs. async, what gets persisted vs. recomputed.

**Boundary:** This mode does NOT question the product direction (that's Vision's job). It takes the product intent as given and makes it buildable.

**Delivery:** `.github/agents/architect.agent.md` — tools: `read`, `search`, `web` (reads codebase, no edits).

---

### 3. Sentinel — Paranoid Staff Engineer Mode

**gstack analog:** `/review`
**Persona:** The engineer who imagines the production incident before it happens.
**Purpose:** Structural audit. Find bugs that pass CI but break in production.

**Governing Rules:**
- Rule 22 (Calibrate Review Depth) — Probability × Impact × Detectability
- Rule 18 (Guard Long-Term Quality) — Watch for verbose tests, brute-force fixes, semantic errors
- Rule 21 (Security-Conscious Use) — Trust boundaries, injection vectors, approval fatigue
- Rule 3 (Verify Work) — Never declare "done" without verification
- Rule 10 (Avoid Anti-Patterns) — Catch over-correction, kitchen sinks, premature completion

**Key Behaviors:**
- Check for: N+1 queries, race conditions, stale reads, missing indexes, broken invariants.
- Assess trust boundaries: where does user input enter? Where does external data flow?
- Identify tests that pass while missing the real failure mode.
- Flag orphaned resources, missing cleanup, and unhandled partial failures.
- Rate each finding: CRITICAL / HIGH / MEDIUM / LOW with specific remediation.

**Boundary:** This mode does NOT fix the code. It finds problems and explains them. The developer (or another mode) does the fixing.

**Delivery:** `.github/agents/sentinel.agent.md` — tools: `read`, `search` (read-only, deep inspection).

---

### 4. Ship — Release Engineer Mode

**gstack analog:** `/ship`
**Persona:** Disciplined release engineer. No more talking — land the plane.
**Purpose:** Take a ready branch from "code complete" to "PR merged."

**Governing Rules:**
- Rule 3 (Verify Work) — Run tests, check for errors, confirm build
- Rule 4 (Small Steps) — Conventional commits, clean branch state
- Rule 8 (Structured Workflows) — Sync → Test → Push → PR → Done
- Rule 7 (Quality Code) — Changelog updates, version bumps follow conventions

**Key Behaviors:**
1. Sync the current branch with main/master (rebase or merge per project convention).
2. Run the project's test suite. If tests fail, stop and report.
3. Check for uncommitted changes, fix lint errors.
4. Update changelog/version if the project expects it.
5. Push the branch.
6. Create or update a pull request with a structured body.

**Boundary:** This mode does NOT decide what to build or review code quality. The branch should already be reviewed. Ship just lands it.

**Delivery:**
- `.github/agents/ship.agent.md` — tools: `execute`, `read`, `edit`, `search`
- `.github/skills/ship/SKILL.md` — bundled with `scripts/ship.ps1` and `scripts/ship.sh`

---

### 5. QA — Quality Assurance Lead Mode

**gstack analog:** `/qa` + `/browse`
**Persona:** Methodical QA lead with browser eyes.
**Purpose:** Systematic testing — diff-aware, screenshot-verified, health-scored.

**Governing Rules:**
- Rule 3 (Verify Work) — Verify actual output, not assumptions
- Rule 11 (Red/Green TDD) — Ensure test coverage for changes
- Rule 14 (Agent Environments) — Design test output for agents, minimize noise
- Rule 1 (Explore First) — Read the diff and understand what changed before testing

**Key Behaviors:**
- **Diff-aware mode** (default on feature branches): Read `git diff main`, identify affected routes/pages, test each one.
- **Full mode**: Systematic exploration of the entire application.
- **Quick mode** (`--quick`): 30-second smoke test — homepage + top pages, console errors, broken links.
- Use Playwright MCP (if available) for browser automation: navigate, screenshot, verify.
- If no browser tools available, generate a manual QA checklist with specific steps.
- Output a QA Report with health score, issue list (CRITICAL/HIGH/MEDIUM/LOW), and evidence.

**Boundary:** This mode tests. It does NOT fix bugs it finds. It reports them with evidence.

**Delivery:**
- `.github/agents/qa.agent.md` — tools: `execute`, `read`, `search`, `web`
- `.github/skills/qa/SKILL.md` — bundled with QA report template and scripts

---

### 6. Retro — Engineering Manager Mode

**gstack analog:** `/retro`
**Persona:** Data-driven engineering manager.
**Purpose:** Candid retrospective based on commit history, not vibes.

**Governing Rules:**
- Rule 20 (Failures as Signals) — Track what went wrong and fix the system
- Rule 27 (Weave Into Workflow) — End-of-week reflection as a habit
- Rule 18 (Guard Long-Term Quality) — Track quality trends over time
- Rule 14 (Agent Environments) — Maintain progress documents

**Key Behaviors:**
- Analyze git log for the specified period (default: last 7 days).
- Compute: commits, LOC added/removed, test ratio, PR count, fix ratio, peak hours.
- Identify the biggest ship of the period.
- Per-contributor breakdown: specific praise and growth opportunities.
- Top 3 wins, 3 things to improve, 3 habits for next week.
- Save JSON snapshot for trend tracking.

**Boundary:** This mode reads git history. It does NOT make code changes.

**Delivery:**
- `.github/agents/retro.agent.md` — tools: `execute`, `read`, `search`
- `.github/skills/retro/SKILL.md` — bundled with retro script and JSON template

---

## Architecture

```
NanoForge/
├── AGENTS.md                          ← Core: 29 rules (canonical, all agents read this)
├── .github/
│   ├── agents/                        ← Custom agent definitions (selectable in VS Code)
│   │   ├── vision.agent.md            ← Mode 1: Founder/CEO
│   │   ├── architect.agent.md         ← Mode 2: Eng Lead
│   │   ├── sentinel.agent.md          ← Mode 3: Paranoid Reviewer
│   │   ├── ship.agent.md              ← Mode 4: Release Engineer
│   │   ├── qa.agent.md               ← Mode 5: QA Lead
│   │   └── retro.agent.md            ← Mode 6: Eng Manager
│   ├── skills/
│   │   ├── ship/
│   │   │   ├── SKILL.md              ← Shipping workflow
│   │   │   └── scripts/
│   │   │       ├── ship.ps1           ← Windows shipping script
│   │   │       └── ship.sh            ← Unix shipping script
│   │   ├── qa/
│   │   │   ├── SKILL.md              ← QA workflow
│   │   │   ├── scripts/
│   │   │   │   ├── qa-diff.ps1        ← Diff analysis (Windows)
│   │   │   │   └── qa-diff.sh         ← Diff analysis (Unix)
│   │   │   └── templates/
│   │   │       └── qa-report.md       ← QA report template
│   │   └── retro/
│   │       ├── SKILL.md              ← Retro workflow
│   │       ├── scripts/
│   │       │   ├── retro.ps1          ← Git analysis (Windows)
│   │       │   └── retro.sh           ← Git analysis (Unix)
│   │       └── templates/
│   │           └── retro-report.md    ← Retro report template
│   └── prompts/
│       ├── plan-review.prompt.md      ← Quick: "Review my plan"
│       └── diff-review.prompt.md      ← Quick: "Review this diff"
├── CLAUDE.md                          ← Claude Code wrapper (@imports AGENTS.md)
├── .cursor/
│   └── rules/
│       └── nanoforge.mdc             ← Cursor wrapper (references AGENTS.md)
├── setup.ps1                          ← Windows setup (creates symlinks/copies)
├── setup.sh                           ← Unix setup
├── LICENSE                            ← MIT
└── README.md                          ← User-facing documentation
```

> **Note on workspace instructions:** VS Code Copilot supports both `copilot-instructions.md` and `AGENTS.md`, but recommends using **only one**. NanoForge uses `AGENTS.md` as the canonical file because it is natively supported by the widest range of agents (Copilot, Codex, Cline, Kiro). Projects that already have a `copilot-instructions.md` should add a single line: `Also read AGENTS.md for project rules.`

### Cross-Agent Compatibility Matrix

| Agent | Discovery Mechanism | Mode Access |
|-------|-------------------|-------------|
| **GitHub Copilot** | `.github/agents/*.agent.md` | Agent picker in chat |
| **Claude Code** | `CLAUDE.md` → `@AGENTS.md` | Reads AGENTS.md + skill files |
| **Cursor** | `.cursor/rules/nanoforge.mdc` | Project rules (always apply) |
| **OpenAI Codex** | `AGENTS.md` at root | Native AGENTS.md support |
| **Cline/Roo** | `AGENTS.md` at root | Auto-detected |
| **Kiro** | `AGENTS.md` at root | Steering files |

### Progressive Loading Strategy

Following Rule 19 (Build Context Incrementally) and the Agent Skills specification:

1. **Always loaded** (~200 tokens): `AGENTS.md` — core rules summary, links to modes
2. **On-demand** (~300-500 tokens each): Agent files load only when the user selects a mode
3. **Deep resources** (variable): Scripts and templates load only when referenced during execution

This keeps the idle context cost minimal while providing deep capability when needed.

---

## Delivery: How Users Get NanoForge

### Option A: Drop into any project (recommended)

```bash
# Clone into your project
git clone https://github.com/<org>/nanoforge.git .nanoforge-tmp
cp -r .nanoforge-tmp/.github .github/
cp .nanoforge-tmp/AGENTS.md ./AGENTS.md
cp .nanoforge-tmp/CLAUDE.md ./CLAUDE.md
cp -r .nanoforge-tmp/.cursor .cursor/
rm -rf .nanoforge-tmp
```

### Option B: Global install (personal use)

```bash
# Copilot user-level prompts directory
git clone https://github.com/<org>/nanoforge.git ~/.nanoforge
# Symlink agents to user profile
```

### Option C: One-liner for agents

> Install NanoForge: copy the `.github/agents/`, `.github/skills/`, and `AGENTS.md` from `https://github.com/<org>/nanoforge` into this project. Then tell me which modes are available.

---

## Usage Flow

The intended workflow mirrors gstack's "explicit gears" philosophy:

```
User:    [selects Vision agent] I want to add real-time notifications
         to our app.

Vision:  "Real-time notifications" is not the feature. The real job
         is making sure users never miss something that matters to them.
         Here's the 10-star version: context-aware notification
         prioritization, smart bundling, quiet hours that learn...

User:    [switches to Architect agent] OK, build the technical plan
         for the prioritized notification system.

Architect: [Architecture diagram, message queue design, delivery
           pipeline, failure modes, test matrix]

User:    [implements the plan in normal coding mode]

User:    [selects Sentinel agent] Review what I just built.

Sentinel: 3 findings:
          CRITICAL: Message deduplication relies on in-memory set —
          lost on restart. Use Redis or DB-backed dedup.
          HIGH: No backpressure on the notification queue...
          MEDIUM: Missing index on user_id + read_at...

User:    [fixes the issues]

User:    [selects Ship agent] Land this branch.

Ship:    [Syncs main, runs tests, pushes, opens PR — done]

User:    [selects QA agent] Test the notification flow.

QA:      Analyzing diff... 12 files changed, 4 routes affected.
         [Tests each route, checks console, takes screenshots]
         QA Report: Health 94/100. All routes pass.
```

---

## Implementation Plan

### Phase 1: Core Modes (MVP)

Deliverables:
1. `AGENTS.md` — Condensed 29 rules adapted for NanoForge context
2. Six `.agent.md` files — One per mode with governing rules, persona, and behaviors
3. `.github/copilot-instructions.md` — Copilot workspace instructions
4. `CLAUDE.md` — Claude Code wrapper
5. `.cursor/rules/nanoforge.mdc` — Cursor wrapper
6. `README.md` — Installation and usage docs

### Phase 2: Skills & Automation

Deliverables:
1. Ship skill — `scripts/ship.ps1` + `scripts/ship.sh` for release automation
2. QA skill — Diff analysis scripts, QA report template, Playwright MCP integration guide
3. Retro skill — Git log analysis scripts, JSON snapshot format, retro report template

### Phase 3: Ecosystem

Deliverables:
1. Prompt files for common quick tasks (`/plan-review`, `/diff-review`)
2. Setup scripts for one-command installation
3. CI validation — GitHub Action to check mode file freshness
4. Upgrade mechanism

---

## Rules Mapping

Each mode activates a specific subset of the 29 rules. This is the explicit mapping:

| Mode | Primary Rules | Secondary Rules |
|------|--------------|-----------------|
| Vision | 2, 6, 15, 13 | 5, 16 |
| Architect | 2, 8, 16, 14, 24 | 7, 28 |
| Sentinel | 22, 18, 21, 3, 10 | 7, 13 |
| Ship | 3, 4, 8, 7 | 10, 27 |
| QA | 3, 11, 14, 1 | 22, 25 |
| Retro | 20, 27, 18, 14 | 13, 26 |

Every rule is referenced by at least one mode. The most frequently cited rules (3, 14, 8) are the ones that matter most across all engineering activities.

---

## What NanoForge Is NOT

- **Not a prompt pack for beginners.** This is an operating system for people who already use coding agents heavily.
- **Not a replacement for gstack.** gstack's browser binary and Greptile integration are purpose-built for Claude Code. NanoForge is the agent-agnostic equivalent.
- **Not a framework or library.** There is no runtime. NanoForge is pure configuration — markdown files and shell scripts.
- **Not prescriptive about tools.** It works with whatever tools your agent has access to. Playwright MCP? Great. No browser tools? It adapts.

---

## Success Criteria

1. A developer can drop NanoForge into any project and immediately access 6 cognitive modes in their preferred agent.
2. Each mode produces noticeably different output than a generic agent — the "explicit gears" effect is real.
3. The total idle context cost (AGENTS.md loaded) is under 300 tokens.
4. Each mode file is under 500 lines.
5. Setup takes under 60 seconds.
6. Works on Windows, macOS, and Linux without compilation.
