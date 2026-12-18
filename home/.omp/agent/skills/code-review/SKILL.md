---
name: code-review
description: Review branches, commit ranges, and GitHub pull requests when explicitly requested with a target, or check whether feedback from a previous review has been addressed. Do not use for routine checks of work in progress, analysis of existing code, or general feedback.
---

# Code Review

For an initial review, use this skill only when both conditions are met:
- The user explicitly asks for a code review.
- The user specifies the branch, commit range, or PR to review.

Do not treat implementation checks, debugging, code explanations, or general requests to inspect or improve code as code-review requests. If the user asks for a code review without a target, ask for the target before starting this workflow. Do not infer one from the current workspace.

After performing a review, also use this skill when the user asks whether its issues or comments have been addressed. Reuse the previously reviewed target unless the user specifies another; follow "Check whether feedback was addressed" below.

Run this workflow directly rather than through OMP's built-in `/review` command, but use OMP's `reviewer` subagents as described under "Analysis".

## Scope and checkout

1. Identify the requested branch, commit range, or GitHub PR. For PRs, read `pr://<owner>/<repo>/<number>` and, when useful, `pr://<owner>/<repo>/<number>/diff/all`. Always include owner and repo.
2. Use jj for repository operations; the workspace may not have a `.git` directory. Fetch with `jj git fetch` before resolving the exact base and head revisions:
   - For a branch, compare its merge base with main or its parent branch to its head.
   - For `A...B`, compare the merge base of A and B to B, not the two branch tips.
   - For a commit range, resolve the requested endpoints.
   - For a PR, compare its merge base with the PR's base branch to the PR head.
   Use the resolved revisions for both analysis and checkout throughout the review.
3. Run `jj new` on the resolved head so the user can inspect the reviewed code in their editor. Leave the working copy there afterward. This skill explicitly authorizes `jj git fetch` and `jj new` for reviews; other VCS writes still require explicit permission. Preserve existing work and stop if checkout would overwrite local changes.

## Analysis

- After checkout, run an independent first bug-finding pass using `reviewer`, `reviewer-secondary`, and `reviewer-tertiary`, which are configured with different models. Use the `task` tool to launch three `tasks[]` items in the same batch: `agent: "reviewer"`, `agent: "reviewer-secondary"`, and `agent: "reviewer-tertiary"`.
- For small diffs, give all three reviewers the complete diff. For large diffs, partition files by locality: same module or related functionality together, tests with their implementation. Launch all three reviewer agents for every partition so all three models review the same code, rather than assigning different files to different models.
- Give each trio identical resolved base and head revisions, intended behavior from the PR description or requirements, assigned files, and review instructions. Tell all three reviewers to read the diff with `jj diff --git --from <base> --to <head>` instead of `git diff` or `gh pr diff`, and that the working copy is checked out at the reviewed head. Require all three to treat the diff as the starting point, not the boundary: read the surrounding implementation and relevant repository contracts, architecture, and conventions, and trace callers, consumers, producers, and dependency implementations beyond the assigned files, including unchanged code, wherever needed to understand behavior and verify findings. Require all three reviewers to cite source evidence for the trigger, not just the code that mishandles it. Keep their first passes independent: do not share any reviewer's findings with the others before all three finish.
- Treat findings from all three models as leads, not results. Verify each one using the standards below before reporting it, including findings raised by only one model, and drop any that fail. Resolve disagreements against source and requirements, not by majority vote; agreement between models is not proof. Deduplicate findings with the same root cause and produce one consolidated review, not separate model reports. If any model cannot complete its pass, disclose the missing coverage rather than presenting the result as a completed three-model review. Reviewers only look for correctness bugs, so do the full analysis below yourself as well.
- Analyze the complete diff in repository context before writing the summary and findings. Review the changes as a whole, not commit by commit.
- Establish the intended behavior from the PR description, linked requirements, and repository contracts. Check whether the implementation satisfies them. Distinguish explicit requirements from your own assumptions.
- When a contract changes, inspect its callers, consumers, and producers—including unchanged code. Check that they agree on inputs, outputs, errors, and lifecycle behavior.
- Look for bugs, security issues, meaningful test-coverage gaps, concrete simplifications or deduplication opportunities, violations of established repository conventions, and incorrect documentation. Report only issues introduced or materially worsened by the changes. Do not focus on backward compatibility or fallbacks.
- Verify every finding against source, including relevant dependency implementations. Do not infer behavior from names, types, constructors, or unused fields alone. Compare with the base revision to establish that the changes introduced or worsened the issue.
- Before reporting a correctness finding, independently verify the trigger, reachability, consequence, and regression. Trace inputs to their producers: what an interface permits is not evidence of what a supported producer does. For adversarial inputs, verify that the threat model requires handling them. Actively look for counterevidence (guards, invariants, caller guarantees, or dependency behavior) and discard findings with any unverified link.
- For maintainability or documentation findings, identify the concrete cost or mismatch. Do not report speculative concerns, personal style preferences, trivial issues, or code that is fine.
- Read relevant tests. Report a coverage gap only when you can name a concrete behavior at risk and a plausible regression the missing test would catch. Do not request tests merely because code changed.
- Do not run tests during a code review. Disclose verification limits; do not claim CI coverage or success without evidence.

## Output

Order findings by impact using the reviewers' P0–P3 priority scale: start from the priorities they assigned, adjust them to match what your verification showed, and place findings from your own analysis on the same scale. Distinguish correctness or security issues from optional maintainability improvements. Consolidate findings with the same root cause unless they require different fixes. If there are no actionable findings, say so without inventing suggestions.

1. For PRs, start with a link to the PR page, then a a brief diff-size line, (e.g. `Diff: +120 / −45 lines`, measured over the exact base-to-head diff reviewed), then a summary, followed by findings. Write the summary for a reader who knows the language but not this area of the codebase. Cover, in order:
   - **Purpose**: the problem or requirement the change addresses and why it matters, from the PR description or linked issues. Say so if the motivation is unclear.
   - **Background**: the subsystems, data flow, and domain concepts needed to understand the change. Explain what each relevant component is responsible for and how it relates to the others before describing what changed. Define project-specific terms and abbreviations on first use.
   - **What changed**: walk through the change by behavior or data flow, not file by file. Describe behavior before and after, including changes to public interfaces, configuration, or data formats. Use file paths to point the reader at code; do not rely on them as the explanation.
   - **Where to look**: the parts that carry the most risk or need the most careful reading, and why.

   Scale the length to the change: a few sentences for trivial changes, several paragraphs for changes that span subsystems. Use a short mermaid diagram when a flow or interaction among several components is easier to see than to read.
2. For each finding:
   - Label it with its priority (P0–P3).
   - Explain the issue briefly for a reader unfamiliar with the changed code.
   - Provide a paste-ready PR comment stating the trigger or relevant context, concrete consequence, and suggested fix.
   - Include the relevant file path and line number in both.

   Use plain, concise, conversational language.
3. End with the last finding. Do not add workflow-status notes or offers, such as that nothing was posted or where the working copy is, even if general instructions ask for next steps.

## Posting to GitHub

- Post comments and replies only when the user asks. Post review comments with the `gh` CLI as a single review.
- Post feedback-check replies in their corresponding PR comment threads, not as a new review or top-level comments.
- Approve a PR only when the user asks or when the feedback check below calls for automatic approval. Approve without a comment unless otherwise specified.

## Check whether feedback was addressed

After posting PR comments on an open PR for the first time, start one background job per PR. Poll `gh pr view <PR-URL> --json state,headRefOid,updatedAt` every 2 minutes. Ignore updates from your own actions such as posting PR comments or resolving threads. Starting from the snapshot right after posting, use `notify` whenever the head or timestamp changes. Stop when all feedback is addressed, the PR closes or merges, or the user asks.

Run the same steps whenever the user requests a check or the watch reports an update:

1. Run `jj git fetch`, retrieve the latest PR metadata, comments, and full review threads (including replies and resolution state) with `gh`, and resolve the current base and head. Run `jj new` on that head with the initial checkout safeguards. This follow-up explicitly authorizes both commands.
2. Evaluate each feedback item against the latest code and discussion using the analysis standards above. Trace whether the original failure or concern is actually addressed; a reply claiming a fix, an outdated diff anchor, or a resolved thread alone is not proof. Include previous findings that were never posted, but do not create threads for them.
3. Resolve each unresolved PR review thread whose feedback is fully addressed, using the `gh` CLI. This follow-up explicitly authorizes resolving addressed threads without further confirmation. Leave partially addressed, unaddressed, or unverifiable threads unresolved. Confirm resolution succeeded before reporting a thread as resolved.
4. Once you’ve verified that all outstanding feedback is fully addressed, automatically approve the open PR with `gh pr review <PR-URL> --approve` without asking for confirmation. If the head or feedback has changed since you checked, repeat the check before approving.
5. Summarize which items are addressed with brief supporting evidence and links to the relevant threads or current code. For each item that remains unaddressed, briefly explain why and provide a paste-ready reply explaining the remaining issue and what needs to change. State any verification limits rather than guessing. End as described in "Output".
