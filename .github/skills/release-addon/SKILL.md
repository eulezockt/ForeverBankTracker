---
name: release-addon
description: Prepare and publish a ForeverBankTracker release by reviewing changes since the last tag, selecting a version, writing curated release notes, synchronizing metadata, validating, and publishing the annotated tag. Use only when the user explicitly invokes /release-addon.
argument-hint: "[MAJOR.MINOR.PATCH]"
user-invocable: true
disable-model-invocation: true
---

# Release ForeverBankTracker

Invoking `/release-addon` is an explicit request to prepare and publish a new release. An optional argument may specify the exact version, such as `/release-addon 2.7.0`. Without an argument, infer the next SemVer version from user-visible changes since the previous release tag.

## Preflight

1. Read the repository's `AGENTS.md`, `.github/RELEASING.md`, `.github/workflows/release.yml`, `.pkgmeta`, `ForeverBankTracker.toc`, `README.md`, and `release-notes.md`.
2. Check the current branch, worktree status, configured remote, latest version tag, and commits since that tag. Inspect relevant diffs and PR descriptions where available; do not rely on commit subjects alone.
3. If there are unrelated uncommitted changes, preserve them and stop before staging or committing. If the branch is not the default branch, the remote is unavailable, or the release target is ambiguous, explain the blocker and ask how to proceed. Never force-push, rewrite a published tag, or include unrelated changes.
4. Exclude internal-only changes from release notes, including CI/release automation, agent instructions, tests, refactors, and documentation, unless users are affected or need to act.
5. If changes since the previous release are only internal and the user did not specify a version, do not create a release. Explain that there is no user-facing release to publish.

## Choose the version and prepare notes

1. If the user specified a version, validate it as `MAJOR.MINOR.PATCH` without a leading `v`. Otherwise choose the smallest suitable bump:
   - Breaking changes: increment major and reset minor and patch.
   - New backwards-compatible features: increment minor and reset patch.
   - Backwards-compatible fixes: increment patch.
2. Confirm that the corresponding `vVERSION` tag does not already exist. Never move or reuse a tag.
3. Draft concise, user-facing notes from the actual changes. Use sections such as `Added`, `Changed`, `Fixed`, and `Known issues` only as needed. Do not copy the commit list or claim behavior that the code does not provide.
4. Replace the contents of `release-notes.md` with the notes for this release. Its version heading must be exactly `## [VERSION]`; `.pkgmeta` uses this file as the manual CurseForge changelog.
5. Update `## Version: VERSION` in `ForeverBankTracker.toc` and the README heading to `# ForeverBankTracker (vVERSION)`. Keep all three version strings identical.
6. Keep the README body current and suitable to copy in full into the CurseForge project Overview. Describe supported behavior in evergreen feature sections rather than adding historical "New in" sections.

## Validate and publish

1. Review the complete diff and make sure it contains only release preparation changes. Run `git diff --check` and any relevant project tests for functional changes. Verify the TOC, README, and release-notes versions match the proposed tag.
2. Summarize the version and user-facing notes before publishing. The user's `/release-addon` invocation authorizes proceeding when the release is unambiguous; ask a focused question only if a real decision or blocker remains.
3. Commit the release preparation with a Conventional Commit subject such as `chore(release): prepare vVERSION release`, including the required Copilot co-author trailer. Do not stage unrelated changes.
4. Ensure the release commit is on the default branch. Create an annotated tag with `git tag -a vVERSION -m "Release vVERSION"`.
5. Push the release commit to the default branch first, then push the tag. The tag push starts the CurseForge workflow; do not claim the upload succeeded until the workflow result confirms it.
6. After the workflow confirms the upload, remind the user to manually copy the complete README into the CurseForge project Overview. The workflow does not update the Overview; report it as pending unless the user confirms the manual update.
7. Report the version, commit, tag, release notes, validation performed, CurseForge workflow result, and Overview sync status. If the push or workflow fails, report the error and do not silently retry or create another tag.
