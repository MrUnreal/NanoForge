# /qa — Quality Assurance Workflow

Systematic testing with diff-aware analysis, browser verification, and health-scored reports.

## Modes

```
/qa                — Diff-aware: test only surfaces affected by current branch changes
/qa --full         — Full: test every route/page/endpoint in the project
/qa --quick        — Quick: 30-second smoke test (homepage + top pages)
```

## Procedure

### 1. Identify Surfaces
- **Diff-aware** (default): Run `git diff main --stat`, map changed files to routes/pages/APIs.
- **Full**: Enumerate all routes from router config, sitemap, or directory structure.
- **Quick**: Homepage + 3 most important pages.

### 2. Test Each Surface
For each page/route/endpoint:
1. Navigate or request
2. Functional check — does it do what it should?
3. Console errors — any JS errors, failed network requests?
4. Visual check — layout, text, missing elements
5. Edge cases — empty state, error state, long content

### 3. Browser Testing
If Playwright MCP or browser tools are available, use them to navigate, screenshot, and check console logs. If not, generate a manual QA checklist.

### 4. Produce Report
Use the template at `templates/qa-report.md` for the output format.

## Scripts

- **Windows:** `scripts/qa-diff.ps1` — Analyzes git diff and maps files to surfaces.
- **Unix:** `scripts/qa-diff.sh` — Same, for Unix.

## Agent Instructions

1. Detect the testing mode (diff-aware/full/quick).
2. Run the diff analysis script to identify affected surfaces.
3. Test each surface following the procedure above.
4. Produce the QA report using the template.
5. Always follow `.github/agents/qa.agent.md` for persona and rules.
