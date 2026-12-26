# Releasing ForeverBankTracker

1. Prepare a release commit or PR. Update `## Version` in `ForeverBankTracker.toc` and the version in the `README.md` heading to the new `MAJOR.MINOR.PATCH` version. Keep the README body current and suitable to copy in full into the CurseForge project Overview; describe features in evergreen sections rather than historical "New in" sections.
2. Write user-facing notes for that version in `release-notes.md`. Its heading must be `## [VERSION]`; focus on features, fixes, behavior changes, and important limitations rather than commit summaries.
3. Merge the release commit before creating an **annotated** tag for the same version, such as `v2.7.0`.
4. Push the tag. The release workflow checks the tag, metadata, notes, and tag type before uploading to CurseForge.
5. After the workflow confirms the upload, manually copy the complete `README.md` into the CurseForge project Overview. The workflow does not update the Overview; treat this step as pending until it is updated manually.

Normal feature and fix merges do not bump the version; it stays at the latest released version until release preparation. Use Conventional Commit subjects and PR titles (for example, `feat(mail): add account-wide item rules`) so changes are easier to summarize. Release notes are drafted from those messages, then checked against the actual changes; they are not copied as a raw commit list. Exclude internal-only CI, packaging, documentation, test, and refactoring work unless users are affected or need to take action.

The tag, TOC, README heading, and release-notes heading must all identify the same version. A failed validation does not upload anything. The full Git history is fetched so the packager can resolve release versions and tags.
