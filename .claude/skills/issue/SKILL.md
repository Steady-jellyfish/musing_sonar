---
name: issue
description: Fetch a GitHub issue by number, score its ambiguity, ask clarifying questions if needed, then execute the work using the appropriate agent or skill.
user_invocable: true
argument-hint: "<issue-number> [--threshold <0-100>]"
allowed-tools: Bash, Read, Edit, Write, AskUserQuestion
---

# SKILL — GitHub Issue-driven Execution

## Parameters

| Parameter | Default | Description |
|---|---|---|
| `issue_number` | required | GitHub issue number. Prompt the user if not provided. |
| `threshold` | `20` | Ambiguity threshold (0–100). Ask clarifying questions when score exceeds this value. |

If `issue_number` is missing, stop and ask:
```
Please provide an issue number. Example: /issue 42
```

---

## Workflow

### Step 1 — Fetch issue from GitHub

```bash
gh issue view $issue_number --json title,body,labels,assignees,milestone
```

Extract: `title`, `body`, `labels`, `assignees`, `milestone`.

Error handling:

| Situation | Action |
|---|---|
| `gh` not installed | Guide user to install gh and run `gh auth login` |
| Issue not found | Ask user to verify the issue number |
| Issue already closed | Inform user and confirm whether to proceed |
| Auth failure | Run `gh auth status` and guide re-authentication |

### Step 1.5 — Create and checkout a working branch

Determine branch prefix from issue labels or title keywords:

| Label / keyword | Prefix |
|---|---|
| `bug`, `fix` | `fix/` |
| `refactor` | `refactor/` |
| `docs`, `documentation` | `docs/` |
| `chore` | `chore/` |
| `ci` | `ci/` |
| `build` | `build/` |
| `test` | `test/` |
| `performance`, `perf` | `perf/` |
| `style` | `style/` |
| `hotfix` | `hotfix/` |
| `release` | `release/` |
| `feature`, `enhancement`, (default) | `feature/` |

Create a slug from the issue title: lowercase, spaces → hyphens, non-alphanumeric characters removed.

Always branch off the latest `dev` to avoid carrying unrelated commits into the PR:

```bash
git fetch origin dev
git checkout -b <prefix><slug> origin/dev
```

Example: label=`bug`, title="Login fails on mobile" → `fix/login-fails-on-mobile`

If the branch already exists, run `git checkout <branch>` without `-b`.

---

### Step 2 — Score ambiguity

Evaluate the issue content against five criteria and sum the weights of any criteria judged ambiguous.

| Criterion | Weight | Ambiguous when… |
|---|---|---|
| Implementation scope | 30% | Only vague verbs ("improve", "fix", "update") with no specific files or components |
| Acceptance condition | 25% | No clear definition of done |
| Technical approach | 20% | No hint of how to implement |
| Impact area | 15% | Affected screens or features are unclear |
| Data / API | 10% | No mention of relevant APIs, types, or data structures |

**Ambiguity score** = sum of weights for ambiguous criteria (0–100%)

### Step 3 — Compare against threshold

```
if ambiguity_score > threshold → Step 4 (clarify)
else                           → Step 5 (plan)
```

### Step 4 — Clarifying questions (only when ambiguity > threshold)

Use `AskUserQuestion` to ask about ambiguous criteria only.
- Maximum 4 questions per call. Prioritize by weight descending if more than 4 criteria are ambiguous.
- Merge user answers into the issue context before proceeding to Step 5.

### Step 5 — Present work plan and confirm

Summarize and show the user:

```
## Work Plan — #$issue_number <title>

**Ambiguity score:** N% (threshold: $threshold%)

### Tasks
1. ...
2. ...

### Expected files
- src/...

Proceed?
```

Wait for confirmation before continuing.

### Step 6 — Execute with the right agent

Select based on the nature of the work:

| Work type | Agent / Skill |
|---|---|
| Bug fix / debugging | `oh-my-claudecode:debugger` agent |
| Refactoring | `oh-my-claudecode:executor` agent (model=opus) |
| New feature / general implementation | `oh-my-claudecode:executor` agent |

### Step 7 — Suggest commit

After work is complete, suggest running `/git commit`.
Explicitly mention issue number `#$issue_number` so the git skill can detect it and append it to the commit subject as `(#$issue_number)`.
