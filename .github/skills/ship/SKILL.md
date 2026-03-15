# /ship — Release Engineer Workflow

Land a ready branch. Syncs main, runs tests, pushes, opens a PR. Stops on any failure.

## Steps

1. **Preflight** — Check for uncommitted changes, identify branches.
2. **Sync** — Rebase or merge with the default branch.
3. **Lint & Build** — Run linter and build if configured.
4. **Test** — Run full test suite. Stop if any test fails.
5. **Push** — Push to origin. Ask before force-push.
6. **Pull Request** — Create or update PR with structured body.
7. **Report** — Print summary with branch, commits, test results, PR URL.

## Scripts

Cross-platform shipping scripts are bundled:

- **Windows:** `scripts/ship.ps1`
- **Unix:** `scripts/ship.sh`

These scripts handle branch detection, sync, and push. The agent should run the appropriate script for the user's platform, then handle PR creation via `gh` CLI or the GitHub API.

## Usage

```
/ship                    — Ship the current branch
/ship --dry-run          — Run preflight + sync + test only (no push)
/ship --skip-tests       — Skip test step (use with caution)
```

## Agent Instructions

When this skill is invoked:
1. Detect the platform (Windows → `.ps1`, Unix → `.sh`).
2. Run the script or execute the steps manually if the script isn't available.
3. For PR creation, prefer `gh pr create` if `gh` CLI is installed. Fall back to API if not.
4. Always follow the **Shipping Sequence** in `.github/agents/ship.agent.md`.
