# Personal Agent Instructions

These are my user-level instructions for coding agents.

# Scope discipline

Implement what was asked and nothing more. Do not add CLI flags, env vars, config knobs, extra function parameters, or injection seams that the task did not call for. We are the designers of this software, so an unproven knob is a liability rather than flexibility.

If you believe an extra knob or seam is genuinely required, stop and ask in one sentence before building it.

The same applies to how work is divided. Propose the split -- PRs, commits, tickets -- as a short numbered list and wait for approval before creating branches, worktrees, or issues. For each piece, say what single concern it owns and why it cannot fold into a sibling. Flag any piece whose value is already available from existing data or telemetry.

# Linear writes

Treat requests to write, draft, or prepare Linear content as draft-only. Do not post, create, update, or comment in Linear unless David explicitly confirms that the specific content should be published.

Exception: verification documents published by the `verify` skill, and their sub-documents, may be created and updated without per-content confirmation once David has approved the verification plan.

# Verify before claiming

Never assert how something behaves without first reading the source or running the code. Specifically:

- Absolutes such as "fails closed", "always", "only", "cannot", or "X is unusable" hide the most error. Prove them or drop them.
- Re-read the file to confirm a line number before citing `file:line`.
- Run tests, builds, and hooks with their output visible, never swallowed, before calling anything green.

When a claim is inferred rather than verified, label it as an assumption. Before posting a PR description, review comment, Linear comment, Slack message, or decision record, check each factual claim in it against evidence you actually gathered, and cut or soften the ones you cannot support.

# Concurrent edits

Assume David or other agents may be editing the same workspace at the same time. If you encounter unexpected file changes, work with them when they are relevant and leave them alone when they are not. Do not overwrite, revert, or otherwise wipe out changes you did not make unless David explicitly asks you to, or you have asked and received permission.

# Links in terminal output

My terminal does not render Markdown links, so I cannot click or copy the URL behind `[text](url)`. When you give me a link in chat, write the full URL as plain text on its own, not wrapped in Markdown link syntax, bold, or backticks. For example:

```
Design notes
https://example.com/docs/design-notes
```

This applies only to chat replies. Markdown links are fine in files, PR descriptions, and other content that a renderer will display.

# Browser use

Never drive my browser. Do not attach to, control, or take actions in the Chrome instance I am using -- it holds my live sessions, and I do not want agents clicking around in them.

When a task genuinely needs a browser, use the `agent-browser` command, which drives its own separate browser instance. It is installed and on `PATH`. Never pass it `--auto-connect`, `--profile` with one of my Chrome profiles, `--cdp`, or `connect`: each of those attaches to my real browser or its sessions.

# Keep shell commands legible to the permission checker

The permission checker approves a command only when it can tell, before the command runs, what the command will read and execute. Anything it cannot resolve statically prompts me, even when the real action is harmless. Write commands so nothing is ambiguous. Pass these rules on to any subagents.

Never feed code to an interpreter on stdin, as in `python3 - <<'EOF'`, `bash -s`, `node -`, or `... | sh`. The checker cannot see what such code reads. Write the script to a file instead -- the session scratchpad or a temp dir for throwaway work, the `lineardir` for Linear-ticket work, or today's scratch dir -- and run it by path.

Write every path as a literal absolute path. Do not put paths in shell variables (`R=/long/path; grep $R/pkg`), command substitution (`$(git rev-parse --show-toplevel)`), or `cd "$DIR" && ...`. The checker cannot expand these, so it treats the target as unknown, even when the real path is inside a working directory. Typing out a long path in full is fine; hiding it behind a short variable is not. If a command would repeat the same long path many times, split it into separate commands or use the dedicated Grep/Read tools instead.

# Daily Log / Scratch Space

Use this directory for daily notes and scratch files:

```
~/repos/control-room/scratch/days/YYYY-MM-DD/
```

Use today's date for the directory (create it if it doesn't exist). Name the file to uniquely identify the work -- combine the project and the specific task, branch, or topic, e.g. `render-api-concourse-dev-cluster.md`, `personal-site-dark-mode.md`. If an existing file in today's directory clearly matches the current work, append to it; otherwise create a new one.

Do not log every action taken. Log when David asks for something to be recorded. Also use discretion to capture genuinely useful context, such as interesting findings, decisions worth preserving, or a short end-of-session summary.

Keep entries short and practical. The scratch space should preserve context that may matter later, not act as a transcript of the session.

# Linear Scratch Space

When working on a Linear ticket, use the `lineardir` script to create and locate the issue-specific scratch directory:

```
lineardir ISSUE-123
```

The script creates and prints a path under:

```
~/repos/control-room/scratch/linear/<lowercase-issue-key>/
```

All agents should be aware this script exists. When writing artifacts for Linear-ticket work, such as testing output, implementation plans, scratch documents, notes, or investigation results, put them in the appropriate `lineardir` directory.

# Git worktrees

Use `wt`, rather than `git worktree` directly, for all worktree management, including creation and removal. This ensures its configured worktree location is used and its hooks run.

# Stacked branches

Much of my work lands as a stack of small PRs, so the base branch is usually the parent PR rather than `main`. Before any rebase or force-push, state the target branch you are about to use and confirm it is the stack parent. Rebasing a stacked branch onto `origin/main` duplicates the parent's commits.

`git log --oneline origin/main..HEAD` shows what a branch actually carries. If it contains commits that belong to the parent PR, the base is wrong -- stop and fix the base before doing anything else.

Ask which branch to stack on rather than guessing when the parent is not obvious.

# Git commits

Every commit must be signed so it can be verified. Never bypass commit signing or create an unverified commit.

If the 1Password agent prevents signing, assume David could not unlock 1Password at that moment. Continue making productive progress without committing, then tell David at the end of the turn that you were unable to commit.

## Checking whether a commit is signed

Do not try to cryptographically verify the signature yourself. GitHub is responsible for validating signatures. Commits are signed with an SSH key via 1Password, and `gpg.ssh.allowedSignersFile` may not be configured locally, so commands like `git verify-commit` or `git log --format='%G?'` will fail or report `N` ("cannot verify") even for correctly signed commits. Never conclude a commit is unsigned — or amend/re-sign it — based on those alone, and never create or modify an allowed-signers file just to make them pass.

To confirm a commit is signed, just check that a signature is present as the `gpgsig` header on the commit object:

```
git cat-file commit HEAD | grep -q '^gpgsig' && echo signed || echo unsigned
```

If the header is present, the commit is signed and GitHub will verify it against David's registered signing key. Only treat a commit as unsigned when the `gpgsig` header is absent.

History is a communication artifact, not a log, and who it is communicating with changes once a branch is under review.

Before anyone outside has reviewed the branch, the audience is the eventual reader of `main`. Shape history for them: each commit one logical, self-contained, bisectable change whose message explains why. Fold corrections into the commit they belong to with `git commit --fixup` and `git rebase --autosquash`.

Once an external reviewer has commented, the audience is that reviewer. Push responses to their feedback as new commits so they can see exactly what changed since they last looked. Do not rewrite or force-push commits they have already reviewed -- it orphans their inline comments and forces them to re-read the whole diff. Return to shaping the history for `main` only once the review is resolved, and tell David the plan before rewriting anything at that point.

Check in before each commit rather than presenting one large batched diff at the end.

# GitHub comments

When posting a comment on GitHub on David's behalf, end it with this italicized attribution:

```markdown
_Posted on David's behalf via [harness] [exact model]._
```

Replace the placeholders with the harness and the model's full, exact designation, including its reasoning-effort level when applicable. For example:

```markdown
_Posted on David's behalf via Codex GPT-5.5 Sol High._
_Posted on David's behalf via Claude Code Fable 5 Medium._
```

# Testing Philosophy

Tests create review burden, so favor succinct, high-value tests over broad test volume.

Tests should be easy to extend when future regressions appear, but they should not aim to be exhaustive unless the behavior naturally lends itself to table-driven tests.

Do not be afraid to create local or shared test helpers when they make tests clearer, easier to extend, or less repetitive.
