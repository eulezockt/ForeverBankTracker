# Agent instructions

## Release and versioning

- The released version is the `MAJOR.MINOR.PATCH` value without the `v` prefix. A release tag uses `vMAJOR.MINOR.PATCH`.
- The version in `ForeverBankTracker.toc` is the version the addon reads at runtime. Do not hard-code a second copy in Lua.
- Keep the TOC version and the version in the `README.md` heading aligned with the latest release. Ordinary feature and fix merges do not increment the version; it remains at the latest released version until release preparation.
- Release notes are prepared in `release-notes.md` from user-visible changes since the previous release. Use commit and PR titles to find changes, then verify each note against the actual code or PR. Describe what changed for addon users, not a list of commits. Exclude internal-only changes such as CI/release automation, agent instructions, tests, refactors, and documentation unless they cause a user-visible effect or require user action. Use a heading exactly like `## [2.7.0]`, followed by concise `Added`, `Changed`, `Fixed`, or `Known issues` sections as appropriate. Do not claim behavior that is not implemented.
- When preparing a release, update the TOC version, README heading, and release notes together in a release commit or PR. Merge that commit before creating and pushing the matching annotated tag (for example, `v2.7.0`).
- The tag-triggered workflow validates the tag type and checks that the tag, TOC, README, and release-notes heading agree before uploading to CurseForge. It does not update these files or choose the next version automatically. A mismatch must be corrected in source and the release tag re-created only if it has not already been published.
- When asked to prepare the next release without a specified version, infer the smallest suitable SemVer bump from changes since the previous tag: breaking changes are major, new backwards-compatible features are minor, and backwards-compatible fixes are patch. Do not release for documentation-only or internal-only changes unless requested. State the proposed version and note summary before creating or pushing a tag.
- Preparing files, notes, and validation can be done as one task. Creating/pushing a tag or triggering the CurseForge deployment requires an explicit user request.
- Follow [the release procedure](.github/RELEASING.md) when preparing a release.
- When the user invokes `/release-addon`, treat that as an explicit request to follow the end-to-end release workflow in `.github/skills/release-addon/SKILL.md`.

## Commit and pull request messages

- Write commit subjects and PR titles in Conventional Commit style: `<type>(<scope>): <clear change>`, for example `feat(mail): add account-wide item rules` or `fix(bank): refresh totals after a scan`.
- Use `feat` for user-facing capabilities, `fix` for user-visible bug fixes, and `docs`, `test`, `refactor`, or `chore` for work that should not normally appear in user release notes. Use imperative, specific wording; avoid vague subjects such as `update`, `continue`, or `agent added`.
- Mark breaking changes with `!` (for example, `feat!: change saved-data format`) and explain the impact in the commit body with a `BREAKING CHANGE:` paragraph.
- Keep merge commit subjects or squash-merge PR titles meaningful and in the same format. When creating a commit, include the required Copilot co-author trailer.
