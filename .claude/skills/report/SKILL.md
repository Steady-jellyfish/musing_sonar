---
name: report
description: Turn a conversation about a feature idea or bug into a fully-specified GitHub issue — draft the body from the repo's issue templates, recommend required metadata (assignee, label, type, priority, effort, dates), confirm with the user, then create it.
user_invocable: true
argument-hint: "[feature|bug] [free-text description]"
allowed-tools: Bash, Read, AskUserQuestion
---

# SKILL — Conversational GitHub Issue Reporter

Counterpart to `.claude/skills/issue/SKILL.md` (which *executes* an existing issue). This skill *creates* one: it takes an underspecified request from the user, fills in the gaps through conversation, and registers a GitHub issue with all required metadata set — so the user never has to open the GitHub web UI.

## When to use

Trigger on `/report`, or naturally when the user describes a bug or feature idea and asks to file/register/track it as an issue.

---

## Step 1 — Determine issue kind

If the user's first argument is `feature` or `bug`, use it. Otherwise infer from phrasing ("안 된다", "에러", "깨짐" → bug; "추가해줘", "만들고 싶다" → feature). If genuinely ambiguous, ask via `AskUserQuestion` (single question, two options: Feature / Bug).

This determines which template body to draft against:

| Kind | Template | `--type` |
|---|---|---|
| Feature | `.github/ISSUE_TEMPLATE/feature.yml` | `Feature` |
| Bug | `.github/ISSUE_TEMPLATE/bug.yml` | `Bug` |

Read the template file to confirm current section headers before drafting — it may have changed since this skill was written.

---

## Step 2 — Clarify content through conversation

Do not draft from a single vague sentence. Ask follow-ups (plain chat, not necessarily `AskUserQuestion`) until you have enough to fill every template section:

- **Feature**: background/why, what the feature does, completion criteria
- **Bug**: one-line summary, exact repro steps, current vs. expected behavior

If the user already gave a complete description in one message, don't force extra questions — proceed to drafting.

---

## Step 3 — Draft the issue body

Fill the template sections exactly as structured in the `.yml` file (headers, emoji, order). Keep it in the language the user is writing in (this repo's issues are written in Korean).

Show the full draft (title + body) to the user as a preview before doing anything else.

---

## Step 4 — Recommend metadata

Query current valid values before recommending anything — do not rely on memory, these can change:

```bash
gh label list --json name,description
gh api repos/{owner}/{repo}/assignees --jq '.[].login'
gh api graphql -f query='
query {
  repository(owner: "OWNER", name: "REPO") {
    issueFields(first: 20) {
      nodes {
        ... on IssueFieldSingleSelect { id name dataType options { id name } }
        ... on IssueFieldDate { id name dataType }
      }
    }
  }
}'
```

Use `gh repo view --json owner,name` to resolve `OWNER`/`REPO` if not already known in-session.

Recommend a value for every required field, based on the drafted content:

**Feature** — assignee, label, priority, start_date, target_date, effort
**Bug** — assignee, label, priority, effort

Recommendation heuristics:
- **assignee**: default to the current `gh` authenticated user (`gh api user --jq .login`) unless the conversation named someone else.
- **label**: match content to the existing label set (`feature`, `bug`, `refactor`, `style`, `performance`, `docs`, `chore`, `test`, etc.) — pick the closest single match.
- **priority**: `Urgent`/`High`/`Low` only when the conversation gives clear signal (e.g. "급해요", data loss, blocking other work); default `Medium`.
- **effort**: rough size from scope described — small/isolated change → `Low`, multi-file/new-module → `Medium`, cross-cutting/design+backend+migration → `High`.
- **start_date**: today, unless the user specified otherwise.
- **target_date**: only offer a recommendation if the user gave a hint of urgency/deadline; otherwise ask, don't invent a deadline.

Present all recommendations together in one `AskUserQuestion` call (max 4 questions per call — batch label/priority/effort/assignee first, then a second call for dates if needed, or fold dates into free-text confirmation). Let the user override any of them. Every field listed above is required — do not submit with one left unset.

---

## Step 5 — Final confirmation

Show the complete final package (title, body, assignee, label, type, priority, effort, dates) and ask for explicit go-ahead before creating anything. This is an irreversible, visible action (creates public repo state) — never skip confirmation.

---

## Step 6 — Create the issue

```bash
gh issue create \
  --repo OWNER/REPO \
  --title "TITLE" \
  --label "LABEL" \
  --assignee "ASSIGNEE" \
  --type "Feature|Bug" \
  --body "BODY"
```

Capture the returned issue URL, then extract the issue number from it and the node ID for the field mutation:

```bash
gh api graphql -f query='query { repository(owner:"OWNER", name:"REPO") { issue(number: N) { id } } }' --jq '.data.repository.issue.id'
```

Set the custom fields (Priority, Effort, and for features Start date/Target date) via `setIssueFieldValue`, one `issueFields` entry per field:

```bash
gh api graphql -f query='
mutation {
  setIssueFieldValue(input: {
    issueId: "ISSUE_NODE_ID"
    issueFields: [
      { fieldId: "PRIORITY_FIELD_ID", singleSelectOptionId: "OPTION_ID" }
      { fieldId: "EFFORT_FIELD_ID", singleSelectOptionId: "OPTION_ID" }
      { fieldId: "START_DATE_FIELD_ID", dateValue: "YYYY-MM-DD" }
      { fieldId: "TARGET_DATE_FIELD_ID", dateValue: "YYYY-MM-DD" }
    ]
  }) { clientMutationId }
}'
```

Field IDs and single-select option IDs come from the `issueFields` query in Step 4 — re-fetch if this is a fresh session rather than assuming prior values still hold.

---

## Step 7 — Report result

Give the user the created issue URL and a one-line summary of what was set. Do not suggest running `/issue` immediately — let the user decide when to pick it up.
