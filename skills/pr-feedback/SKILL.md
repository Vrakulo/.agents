---
name: pr-feedback
description: Process GitHub PR review comments and failing CI checks through three checkpointed steps - fetch and analyze the feedback, fix and commit, then push. Use when the user wants to address reviewer comments on a GitHub PR, work through pending PR feedback, respond to a code review left on GitHub, or find out why a PR's checks are red.
---

Three-step workflow for acting on GitHub PR review comments and CI results, run with the `gh` CLI. Each step ends at a **checkpoint**: stop and get the user's explicit go-ahead before starting the next step. Never skip a checkpoint, even when a fix looks obvious or the user seems in a hurry.

## 1. Fetch and analyze

Identify the PR: if the current branch has one open, use it (`gh pr view --json number,url,headRefName`); otherwise ask the user for the PR number or URL.

Fetch every piece of feedback and every failing check. Start from the head commit the feedback applies to, so stale results from earlier pushes can be told apart:

```
gh pr view <pr> --json headRefOid,headRefName,statusCheckRollup
```

### Review comments

- Inline review comments: `gh api repos/{owner}/{repo}/pulls/{pr}/comments --paginate`
- Review summaries (approve / request changes / general remarks): `gh pr view <pr> --json reviews`
- Top-level PR comments: `gh pr view <pr> --comments`

For each distinct comment, call one of:

- **Needs a fix** — describe the concrete code change you'd make.
- **No action needed** — state why (already addressed by a later commit, out of scope, a misreading of the code, a style opinion not worth chasing, etc.).

### CI results

List the checks, then read the log of each failing one rather than inferring from its name:

```
gh pr checks <pr> --json name,state,bucket,link
gh run view <run-id> --log-failed
```

A check still running is not a result. When any check carries the `pending` bucket, wait for it to settle before analyzing anything, so the summary reflects finished runs only:

```
gh pr checks <pr> --watch
```

Read the checks again after the watch returns, and restart it if a run was queued behind another.

Find the run behind a failing check through its `link`, or, when the link is not a run, through `gh run list --branch <branch> --json databaseId,name,conclusion,headSha`, matching on `headSha`. Read the first failing assertion, compiler error, or task, not the last line of output.

Call each failing check one of:

- **Needs a fix** — quote the failing check and the log line, and name the code change that addresses the cause.
- **No action needed** — flake or infrastructure failure: say which, and propose `gh run rerun <run-id> --failed`. Discard checks whose `headSha` predates the current head.

Checkpoint: present the full comment list and the CI summary (each check's state, plus your needs-fix/no-action call with the supporting log line and proposed fix), then wait for the user to approve, adjust, or reject entries before touching any code. If every check passes on the current head and there are no comments to act on, report that and stop here.

## 2. Fix and commit

Apply only the fixes the user approved at the checkpoint above. Run the project's existing build/lint/test commands relevant to the changed files before committing (skip only if the project has none).

Commit the changes, referencing the addressed comment(s) in the message where it aids traceability.

Checkpoint: show the diff summary and the commit(s) created, then wait for the user's go-ahead before pushing.

## 3. Push and settle threads

Push the branch to the PR's remote (`git push`).

Then settle every comment from step 1's list, so each thread reflects what actually happened:

- **Fixed**: mark its review thread resolved. Resolving needs the thread's GraphQL node ID, not the REST comment ID, so look it up first:

  ```
  gh api graphql -f query='
    query($owner:String!, $repo:String!, $number:Int!) {
      repository(owner:$owner, name:$repo) {
        pullRequest(number:$number) {
          reviewThreads(first:100) {
            nodes { id isResolved comments(first:1) { nodes { databaseId } } }
          }
        }
      }
    }' -f owner=<owner> -f repo=<repo> -F number=<pr>
  ```

  Match `databaseId` to the comment ID from step 1, then resolve its thread:

  ```
  gh api graphql -f query='mutation($id:ID!){ resolveReviewThread(input:{threadId:$id}){ thread { isResolved } } }' -f id=<thread-node-id>
  ```

- **No action needed**: reply on the same thread explaining why, so the reviewer sees the reasoning instead of silence:

  ```
  gh api repos/{owner}/{repo}/pulls/{pr}/comments/{comment_id}/replies -f body="<reason>"
  ```

  Leave this thread unresolved; that call belongs to the reviewer once they've read the explanation.

A push restarts CI on the new head, so the step 1 CI analysis applies again to whatever it produces.

Checkpoint: report the push result (branch, remote, commit SHAs), which threads you resolved, which replies you posted explaining unaddressed comments, and the state of the newly triggered checks (running at this point is normal), then confirm with the user that the PR is ready for re-review.
