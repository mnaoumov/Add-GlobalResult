# Add-GlobalResult
A helper which adds PowerShell's auto variable $Global:LastResult

This an extended version which works in all cases: it captures arrays, returns immediately and works with Format-* cmdlets

## See also

| Tool | Features | How `Add-GlobalResult` differs |
| --- | --- | --- |
| [`HistoryPx`](https://github.com/KirkMunro/HistoryPx) | `$__` holds the last captured output, under a configurable name; by default skips `$null`, single value types, strings and some other types; keeps its value while you use it in a command; `Get-History` also shows duration, success, errors and output | Same goal as the `$__` of `HistoryPx`; captures every output, single values and `$null` included; has no filters; leaves `Get-History` unchanged |
| [`IsePackV2`](https://www.powershellgallery.com/packages/IsePackV2) | Add-on for Windows PowerShell ISE; `$lastOutput` holds the output of every command; shows the last output in a side pane | Covers part of `IsePackV2`: shares the variable; needs no ISE; omits the side pane |
| [`PowerHistory`](https://github.com/StartAutomating/PowerHistory) | Adds properties to history entries; `Trace-PowerHistory` stores the output piped to it in a history entry; filters history by module, command or variable | Covers part of `PowerHistory`: captures output without an extra command; keeps only the last result; leaves history unchanged |
| [`PowerShell`](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_parameters_default_values) `$PSDefaultParameterValues['Out-Default:OutVariable']` | Built in since PowerShell 3.0; one line in the profile names the variable; always holds an `ArrayList`; keeps the previous value after `Format-*` or `$null` output | Same goal as the built-in setting; captures the objects behind `Format-*`; records `$null`; keeps a single result as itself instead of a list |
| [`PowerShellCookbook`](https://www.powershellgallery.com/packages/PowerShellCookbook) | Script collection; `Add-ObjectCollector` stores up to 500 elements of the previous command in `$ll` | Same goal as its `Add-ObjectCollector`; one standalone script; has no element limit |

Last searched for similar tools on 2026-12-03.

## Filing an issue (for AI agents and humans)

Open issues through the [issue forms](https://github.com/mnaoumov/Add-GlobalResult/issues/new/choose), not as blank issues.

Filing from the CLI or the API (`gh issue create --body`, or an AI agent filing for you) skips the form, and `gh issue create --template` cannot load an issue form. In that case, open the matching form in [`.github/ISSUE_TEMPLATE/`](https://github.com/mnaoumov/Add-GlobalResult/tree/HEAD/.github/ISSUE_TEMPLATE), copy every field as a `### <label>` heading in the form's order, and fill in each one. Always state the version you used and your operating system.
