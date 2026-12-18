# Changelog

All notable changes to this project are documented in this file.

## 2.0.0 - 2026-12-07

The script becomes the `LastResult` module, published to the PowerShell Gallery, and keeps several recent results under short names such as `$0` to `$4`.

### Breaking changes

1. `Add-GlobalLast.ps1` is gone. Install the `LastResult` module instead (`Install-Module -Name LastResult -Scope CurrentUser`, or `install-last-result.ps1` from a clone) and remove the dot-sourcing line from `$PROFILE`.
2. Double-quoted strings now expand the short names, so `"[$1]"` inserts the stored `$1` rather than a regex group. Use single quotes, `'[$1]'`, for a regex group.

### New

1. Short names hold the last results: by default `$0` is the newest and `$1` to `$4` are older, shifting after each command. `$LastResult` still holds the newest result.
2. A command with no output, such as an assignment, leaves every stored result as it was, so `$0` can be used several times in a row.
3. `Set-LastResultOption` picks other names: the presets `ChromeDevTools` (default), `Numbered`, `Matlab`, `IPython` and `FixedNumbers`, or a list of your own names, fixed numbers with a prefix (`-FixedPrefix`) and a limit on kept results (`-Keep`). It refuses names that need braces, variables PowerShell owns, duplicates and existing globals unless `-Force` is given.
4. `Get-LastResultOption` shows the names in use.
5. `Remove-Module LastResult` removes the variables and restores the previous `Out-Default` and `Format-*` commands.
6. Published to the [PowerShell Gallery](https://www.powershellgallery.com/packages/LastResult), and tested on Windows PowerShell 5.1 and PowerShell 7.

### Fixed

1. `Format-Hex` and the other `Format-*` cmdlets keep working on Windows PowerShell 5.0 and later while their output is captured.
