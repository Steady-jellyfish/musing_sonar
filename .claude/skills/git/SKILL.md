---
name: git
description: Git workflow skill. Executes commit/PR directly without subagent. Usage: `/git commit`, `/git pr`, `/git pr main`.
user_invocable: true
allowed-tools: Bash
---

# SKILL — Git Workflow

Execute all steps directly using Bash. Do not delegate to a subagent.

## Project conventions

- Commit style: `type(scope): 한국어 요약`
  Types: feat / fix / refactor / style / chore / docs / test / build / ci / perf
- Branch strategy: work branch → dev (squash merge) → main (merge commit, NOT squash)
- Work branch prefix = commit type: feature / fix / refactor / docs / chore / ci / build / test / perf / style (+ hotfix / release reserved). Spaces → `-`; issue number may lead the name (`feature/162-readme-update`).
- dev → main uses a merge commit so each dev commit (with its `(#N)`) stays in main history.
- Repo: resolve with `gh repo view --json nameWithOwner`. Use gh CLI (already authenticated).
- Versioning: v0.1, v0.2, ... v0.9, v0.10, v0.11, ... (minor +1 per release; v1.0 ONLY on explicit user command "공식 런칭" — never auto-increment to v1.0)
- Labels must exist before use; create with: `gh label create <name>`

---

## `/git commit`

1. Verify current branch: `git branch --show-current`

   If dev or main, stop and tell the user:
   `commit은 feature 브랜치에서만 실행할 수 있습니다. 현재 브랜치: <branch>`

2. Check working tree state:
   ```
   git status -sb
   git diff --staged
   ```
   Only stage files worked on in the current conversation context.
   Exclude unrelated files (leftover from other sessions, lock files, etc.).
   After git add, confirm the final diff with `git diff --staged`.

3. If nothing is staged, check for unstaged changes and inform the user. Stop.

4. Detect issue number from the conversation (e.g. #123, 이슈 123, closes #45).

5. Draft commit message:
   ```
   <type>(optional scope): <summary> (#이슈번호 if detected)
   ```
   - Summary in Korean, imperative mood, within ~50 characters, no trailing period
   - Optional body: Korean bullet list of changes
   - Footer: `Closes #N` only if user explicitly asks to close; otherwise (#N) in subject only
   - Do NOT append Co-Authored-By or any auto-generated metadata

   Examples:
   ```
   feat(dashboard): 주간 업무 카드 추가 (#123)

   - 사이드바에 주간 투입 현황 카드 추가
   - 사이드바 카드 컴포넌트 분리

   Closes #123
   ```
   ```
   fix(chart): 데이터 계산 오류 수정
   ```

6. Propose the message to the user and wait for confirmation.

7. After confirmation, commit and push:
   ```
   git commit -m '<message>'
   git rev-parse --abbrev-ref --symbolic-full-name @{u} 2>/dev/null
   ```
   - Upstream exists → `git push`
   - No upstream → `git push --set-upstream origin <branch>`

8. Return the commit message used.

---

## `/git pr`

1. Verify current branch: `git branch --show-current`

   If dev or main, stop and tell the user:
   `PR 생성은 feature 브랜치에서만 실행할 수 있습니다. 현재 브랜치: <branch>`

2. Run in parallel:
   ```
   git log origin/dev..HEAD --oneline
   git status -sb
   ```

3. Push:
   - No upstream → `git push --set-upstream origin <branch>`
   - Upstream exists → `git push`

4. Create PR:
   | Field | Value |
   |---|---|
   | Title | Latest commit message (Korean) |
   | Description | Bullet list of changes in Korean (no emoji, no subheadings). Append `Closes #N` if user mentioned issue with closing intent. |
   | Target | dev |
   | Assignee | @me |
   | Labels | Inferred from branch/commits: feat→feature / fix→bug / docs / style / refactor / perf→performance / test / build / ci / chore |

   Body format:
   ```
   - 변경 내용 1
   - 변경 내용 2

   Closes #N
   ```
   (Omit `Closes #N` if no issue is being closed. Always use `Closes` — not Fixes or Resolves.)

   ```
   gh pr create --base dev --title '<title>' --body '<body>' --assignee @me --reviewer kkineh --label '<label>'
   ```

5. Return the PR URL.

---

## `/git pr main`

1. Determine next version:
   ```
   gh api repos/:owner/:repo/releases --jq '.[0].tag_name'
   ```
   - null or empty → v0.1
   - Otherwise → increment minor by 1 (v0.3 → v0.4, v0.9 → v0.10, v0.10 → v0.11)
   - NEVER auto-increment to v1.0; v1.0 only on explicit "공식 런칭"

2. List merged PRs since last release:
   ```
   LAST_RELEASE=$(gh api repos/:owner/:repo/releases --jq '.[0].published_at')
   gh pr list --base dev --state merged --json number,mergedAt --jq "[.[] | select(.mergedAt > \"$LAST_RELEASE\") | .number]"
   ```
   Use PR numbers only — not git log (squash merge makes it unreliable).

3. Create PR:
   | Field | Value |
   |---|---|
   | Title | `release: vX.Y` |
   | Description | `### 📦 변경 사항\n- #N (PR 번호만, 제목 없이)\n\n### 📎 참고 사항\n-` |
   | Target | main |
   | Assignee | @me |
   | Labels | release |

   ```
   gh pr create --base main --title 'release: vX.Y' --body '<body>' --assignee @me --reviewer kkineh --label 'release'
   ```

4. Return the PR URL.
