# AGENTS.md

## Filing an issue (for AI agents and humans)

Open issues through the [issue forms](https://github.com/mnaoumov/Add-GlobalResult/issues/new/choose), not as blank issues.

Filing from the CLI or the API (`gh issue create --body`, or an AI agent filing for you) skips the form, and `gh issue create --template` cannot load an issue form. In that case, open the matching form in [`.github/ISSUE_TEMPLATE/`](https://github.com/mnaoumov/Add-GlobalResult/tree/HEAD/.github/ISSUE_TEMPLATE), copy every field as a `### <label>` heading in the form's order, and fill in each one. Always state the version you used and your operating system.

## Releasing

A release is a version tag; `.github/workflows/publish.yml` tests the module, publishes it to the PowerShell Gallery and creates the GitHub release.

1. In the release commit, set `ModuleVersion` in `LastResult/LastResult.psd1` and add the version's entry at the top of `CHANGELOG.md`: a `## <version> - <yyyy-MM-dd>` heading, a one-line summary, then what is new, fixed or breaking, written for the user. Never a list of commit subjects, a compare link alone or an empty entry.
2. Check the entry before tagging: save the section to a file and run `node ~/.local/tooling/src/scripts/check-release-notes.ts --section --file <notes>`.
3. Push the commit, then the tag `v<version>`. The workflow refuses a tag whose version does not match the manifest or has no `CHANGELOG.md` entry, and uses that entry as the GitHub release body, so the two texts stay the same. It ends the body with the `**Full Changelog**` compare link.
