#requires -Version 5.1

# Copies the LastResult module into the current user's module folder and imports it from $PROFILE.

[CmdletBinding()]
param
(
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
trap {
    if ($Error.Count -gt 0 -and $Error[0] -is [System.Management.Automation.ErrorRecord] -and [object]::ReferenceEquals($Error[0].Exception, $_.Exception)) {
        throw $Error[0]
    }
    throw $_
}

$userModules = Join-Path -Path ($PROFILE | Split-Path) -ChildPath 'Modules'
$target = Join-Path -Path $userModules -ChildPath 'LastResult'

New-Item -Path $target -ItemType Directory -Force | Out-Null
Copy-Item -Path (Join-Path -Path $PSScriptRoot -ChildPath 'LastResult\*') -Destination $target -Force

if (-not (Test-Path -LiteralPath $PROFILE))
{
    New-Item -Path $PROFILE -ItemType File -Force | Out-Null
}

$importLine = 'Import-Module -Name LastResult'
if (-not (Get-Content -LiteralPath $PROFILE | Where-Object -FilterScript { $_ -eq $importLine }))
{
    Add-Content -LiteralPath $PROFILE -Value "`r`n$importLine"
}

Write-Host -Object "Installed to $target and added '$importLine' to $PROFILE. Open a new PowerShell window to use it."
