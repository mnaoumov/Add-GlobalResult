# Add-GlobalResult

A PowerShell module, `LastResult`, that keeps the output of your last commands, so that you can use it again without running the command a second time.

```powershell
PS> Get-ChildItem -Path C:\Windows -Filter *.log
PS> $0 | Remove-Item -WhatIf      # $0 is the newest result
PS> $LastResult.Count            # $LastResult is the same object under its full name
```

It captures every kind of output: a single object, an array, `$null`, and the objects behind `Format-Table`, `Format-List` and the other `Format-*` cmdlets. The output still appears at once, as it streams.

## What it does

1. `$LastResult` holds the output of the last command that had output. A single object is kept as itself, several as an array.
2. Short names hold the last results too. By default `$0` is the newest result and `$1` to `$4` are the older ones; they shift after each command. The short names hold the same objects as `$LastResult`, not copies.
3. A command with no output, such as an assignment (`$files = $0`), leaves every result as it was, so you can use `$0` several times in a row.
4. `Set-LastResultOption` picks other names, with a preset or a list of your own.
5. `Remove-Module LastResult` removes the variables and puts back the `Out-Default` and `Format-*` commands that were there before.

## Presets

```powershell
Set-LastResultOption -Preset Numbered
```

`-Preset` completes with Tab.

| Preset | Names | Behaviour | Borrowed from |
| --- | --- | --- | --- |
| `ChromeDevTools` (default) | `$0` newest, `$1` to `$4` older | Shifting | The names and order of the Chrome DevTools console's `$0` to `$4` |
| `Numbered` | `$1` newest, `$2` to `$9` older | Shifting | |
| `Matlab` | `$ans` | The newest result only | `ans` in MATLAB, Octave and Julia |
| `IPython` | `$_1`, `$_2`, `$_3`, ... | Fixed numbers: each result keeps its number, which is shown after the output | IPython's `_1`, `_2` (`Out[1]`, `Out[2]`) |
| `FixedNumbers` | `$1`, `$2`, `$3`, ... | Fixed numbers, shown after the output | `jshell` (`$1 ==> 42`) and `gdb` (`$1 = 42`) |

Notes on the presets:

1. In Chrome DevTools, `$0` to `$4` are the last selected elements, not results; the console's last result there is `$_`, which PowerShell already owns as the pipeline variable. The preset borrows only the names and their order.
2. IPython's `_`, `__` and `___` are not offered: `$_` belongs to PowerShell, so `$__` and `$___` could not mean what they mean in IPython.
3. Clojure's `*1`, `*2`, `*3` are not offered either: in PowerShell they need braces on every use (`${*1}`).
4. With fixed numbers, a command with no output takes no number, and only the last 100 numbered results are kept (`-Keep` changes that).

## Your own names

```powershell
# Shifting names: the first is the newest
Set-LastResultOption -VariableName ans, ans2, ans3

# Fixed numbers with a prefix: $r1, $r2, ...; only the last 20 are kept
Set-LastResultOption -VariableName @() -FixedPrefix r -Keep 20

# Both at once
Set-LastResultOption -VariableName ans -FixedPrefix r

# Back to shifting names only
Set-LastResultOption -NoFixedNumbers

# What is set now
Get-LastResultOption
```

`-VariableName` checks every name. It refuses:

1. A name that needs braces, such as `a b` or `*1`: only letters, digits and `_`.
2. A variable PowerShell owns, such as `$_`, `$PSItem`, `$args` or `$Matches`, and `$LastResult` itself.
3. A name given twice.
4. A global variable that already exists and was not made by `LastResult`. Pass `-Force` to take it over.

A name that is no longer in use, after a change of names or preset, drops its saved result.

## Things to know

1. A double-quoted string expands the short names: `'abc' -replace '(b)', "[$1]"` now inserts your stored `$1`, not the regex group. Use single quotes, `'[$1]'`, for a regex group, as you would without this module.
2. A script that assigns `$0` or `$1` in its own scope does not change the stored results; only the prompt sees them.
3. The results are captured in `Out-Default`, which the console calls after each command. A command whose output goes elsewhere, such as `Out-File` or an assignment, is not captured.
4. A native command at the prompt, such as `git status` or `cmd /c dir`, writes straight to the console, so its output never reaches `Out-Default` and is not captured. Pipe it to `Out-Default` to capture it: `git status | Out-Default` still shows each line as it arrives and stores the lines as strings. The output is then redirected, so a program that colours its output or needs the console, such as an editor or `ssh`, behaves as it does when piped. [`Invoke-NativeApplication`](https://github.com/mnaoumov/Invoke-NativeApplication) does the same with no pipe: `exec { git status }` streams each line and stores them as its `OutputLine` objects, which behave like strings.
5. Each stored result stays in memory until it shifts out or its number is dropped, so a large output kept in `$4` is freed four commands later.

## Installation

Requires Windows PowerShell 5.1 or PowerShell 7. Install it from the [PowerShell Gallery](https://www.powershellgallery.com/packages/LastResult), then add `Import-Module -Name LastResult` to `$PROFILE`:

```powershell
Install-Module -Name LastResult -Scope CurrentUser
```

Or install it from a clone:

```powershell
git clone https://github.com/mnaoumov/Add-GlobalResult.git
.\Add-GlobalResult\install-last-result.ps1
```

`install-last-result.ps1` copies the `LastResult` folder into the `Modules` folder next to your `$PROFILE` and adds `Import-Module -Name LastResult` to `$PROFILE`. To try it without installing, run `Import-Module -Name .\Add-GlobalResult\LastResult` in a console.

Version 1 was a script, `Add-GlobalLast.ps1`, dot-sourced from `$PROFILE`. To move to the module, remove that line from `$PROFILE` and run `install-last-result.ps1`.

## Tests

```powershell
pwsh -NoProfile -File .\test-last-result.ps1
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\test-last-result.ps1
```

## See also

| Tool | Features | How `Add-GlobalResult` differs |
| --- | --- | --- |
| [`HistoryPx`](https://github.com/KirkMunro/HistoryPx) | `$__` holds the last captured output, under a configurable name; by default skips `$null`, single value types, strings and some other types; keeps its value while you use it in a command; `Get-History` also shows duration, success, errors and output | Same goal as the `$__` of `HistoryPx`; also captures single values and `$null`; keeps several results under short names; has no filters; leaves `Get-History` unchanged |
| [`IsePackV2`](https://www.powershellgallery.com/packages/IsePackV2) | Add-on for Windows PowerShell ISE; `$lastOutput` holds the output of every command; shows the last output in a side pane | Covers part of `IsePackV2`: keeps the last output in a variable; needs no ISE; omits the side pane |
| [`PowerHistory`](https://github.com/StartAutomating/PowerHistory) | Adds properties to history entries; `Trace-PowerHistory` stores the output piped to it in a history entry; filters history by module, command or variable | Covers part of `PowerHistory`: captures output without an extra command; keeps a few results under short names rather than in history entries; leaves history unchanged |
| [`PowerShell`](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_parameters_default_values) `$PSDefaultParameterValues['Out-Default:OutVariable']` | Built in since PowerShell 3.0; one line in the profile names the variable; always holds an `ArrayList`; keeps the previous value after `Format-*` or `$null` output | Same goal as the built-in setting; captures the objects behind `Format-*`; records `$null`; keeps a single result as itself instead of a list; keeps several results |
| [`PowerShellCookbook`](https://www.powershellgallery.com/packages/PowerShellCookbook) | Script collection; `Add-ObjectCollector` stores up to 500 elements of the previous command in `$ll` | Same goal as its `Add-ObjectCollector`; one small module; has no element limit; keeps several results |

Last searched for similar tools on 2026-12-03.

## Changelog

All notable changes to this project will be documented in the [CHANGELOG](./CHANGELOG.md).

## Filing an issue (for AI agents and humans)

Open issues through the [issue forms](https://github.com/mnaoumov/Add-GlobalResult/issues/new/choose), not as blank issues.

Filing from the CLI or the API (`gh issue create --body`, or an AI agent filing for you) skips the form, and `gh issue create --template` cannot load an issue form. In that case, open the matching form in [`.github/ISSUE_TEMPLATE/`](https://github.com/mnaoumov/Add-GlobalResult/tree/HEAD/.github/ISSUE_TEMPLATE), copy every field as a `### <label>` heading in the form's order, and fill in each one. Always state the version you used and your operating system.

## License

[MIT](LICENSE)
