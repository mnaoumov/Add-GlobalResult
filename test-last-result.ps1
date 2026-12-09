#requires -Version 5.1

# Runs the LastResult tests in the current PowerShell. Run it with both pwsh and powershell.exe.
# Each test pipes its output to Out-Default by hand, which is what the console host does after every command.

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

$script:Failures = New-Object -TypeName System.Collections.Generic.List[string]
$script:Count = 0

function Assert-True
{
    param ([bool] $Condition, [string] $Message)

    $script:Count++
    if (-not $Condition)
    {
        $script:Failures.Add($Message)
        Write-Host -Object "FAIL: $Message" -ForegroundColor Red
    }
}

function Assert-Same
{
    param ([object] $Expected, [object] $Actual, [string] $Message)

    $equal = $true
    if ($null -eq $Expected -or $null -eq $Actual)
    {
        $equal = ($null -eq $Expected) -and ($null -eq $Actual)
    }
    elseif (($Expected -is [array]) -or ($Actual -is [array]))
    {
        $equal = ($Expected -is [array]) -and ($Actual -is [array]) -and ($Expected.Count -eq $Actual.Count) -and -not (Compare-Object -ReferenceObject $Expected -DifferenceObject $Actual -SyncWindow 0)
    }
    else
    {
        $equal = $Expected -eq $Actual
    }

    Assert-True -Condition $equal -Message "$Message - expected [$Expected], actual [$Actual]"
}

function Test-GlobalVariable
{
    param ([string] $Name)

    Test-Path -LiteralPath "Variable:Global:$Name"
}

function Get-GlobalValue
{
    param ([string] $Name)

    (Get-Variable -Name $Name -Scope Global).Value
}

function Invoke-Quietly
{
    param ([scriptblock] $ScriptBlock)

    # Drops the fixed-number lines that Out-Default writes after the output.
    $null = & $ScriptBlock 6>&1
}

$modulePath = Join-Path -Path $PSScriptRoot -ChildPath 'LastResult\LastResult.psd1'

# A global function of the same name must survive Import-Module and come back after Remove-Module.
function Global:Out-Default { 'previous Out-Default' }

Import-Module -Name $modulePath -Force

Assert-Same -Expected 'ChromeDevTools' -Actual (Get-LastResultOption).Preset -Message 'default preset'

# $LastResult keeps the same values as before.
Invoke-Quietly { 42 | Out-Default }
Assert-Same -Expected 42 -Actual $Global:LastResult -Message 'single value'
Assert-Same -Expected 42 -Actual (Get-GlobalValue -Name '0') -Message '$0 is the newest result'

Invoke-Quietly { 1..10 | Out-Default }
Assert-Same -Expected (1..10) -Actual $Global:LastResult -Message 'array'
Assert-Same -Expected 42 -Actual (Get-GlobalValue -Name '1') -Message '$1 is the result before'

Invoke-Quietly { @(@(1, 2), @(3, 4)) | Out-Default }
Assert-True -Condition ($Global:LastResult.Count -eq 2 -and $Global:LastResult[0].Count -eq 2) -Message 'nested arrays stay nested'

Invoke-Quietly { Get-Process -Id $PID | Out-Default }
Assert-True -Condition ($Global:LastResult -is [System.Diagnostics.Process]) -Message 'object'

Invoke-Quietly { $null | Out-Default }
Assert-Same -Expected $null -Actual $Global:LastResult -Message '$null is recorded'

Invoke-Quietly { Get-Process -Id $PID | Format-List | Out-Default }
Assert-True -Condition ($Global:LastResult -is [System.Diagnostics.Process]) -Message 'Format-List keeps the object, not the format data'

Invoke-Quietly { Get-Process | Select-Object -First 2 | Format-Table | Out-Default }
Assert-True -Condition (($Global:LastResult -is [array]) -and ($Global:LastResult[0] -is [System.Diagnostics.Process])) -Message 'Format-Table keeps the objects'

# A native command's output is captured when it is piped to Out-Default; at statement level it goes straight to the console.
$nativeExe = (Get-Process -Id $PID).Path
Invoke-Quietly { & $nativeExe -NoProfile -NonInteractive -Command "'n1'; 'n2'" | Out-Default }
Assert-Same -Expected @('n1', 'n2') -Actual $Global:LastResult -Message 'native command output piped to Out-Default'

# A command with no output, such as an assignment, changes nothing.
$before = $Global:LastResult
Invoke-Quietly { @() | Out-Default }
Assert-True -Condition ([object]::ReferenceEquals($before, $Global:LastResult)) -Message 'no output leaves $LastResult as it was'

# The short names are the same objects as $LastResult, not copies.
Invoke-Quietly { [pscustomobject]@{ A = 1 } | Out-Default }
Assert-True -Condition ([object]::ReferenceEquals($Global:LastResult, (Get-GlobalValue -Name '0'))) -Message '$0 and $LastResult are the same object'

# Shifting: $0 to $4, the oldest drops.
foreach ($value in 'a', 'b', 'c', 'd', 'e', 'f')
{
    Invoke-Quietly { $value | Out-Default }
}
Assert-Same -Expected 'f' -Actual (Get-GlobalValue -Name '0') -Message 'shift $0'
Assert-Same -Expected 'b' -Actual (Get-GlobalValue -Name '4') -Message 'shift $4'
Assert-True -Condition (-not (Test-GlobalVariable -Name '5')) -Message 'no $5 in ChromeDevTools'

# Preset Numbered: $1 to $9; the history carries over, $0 is dropped.
Set-LastResultOption -Preset Numbered
Assert-True -Condition (-not (Test-GlobalVariable -Name '0')) -Message 'Numbered drops $0'
Assert-Same -Expected 'f' -Actual (Get-GlobalValue -Name '1') -Message 'Numbered $1 is the newest'
Invoke-Quietly { 'g' | Out-Default }
Assert-Same -Expected 'g' -Actual (Get-GlobalValue -Name '1') -Message 'Numbered shifts'
Assert-Same -Expected 'f' -Actual (Get-GlobalValue -Name '2') -Message 'Numbered $2'

# Preset Matlab: one name, ans.
Set-LastResultOption -Preset Matlab
Assert-True -Condition (-not (Test-GlobalVariable -Name '1')) -Message 'Matlab drops $1'
Invoke-Quietly { 'h' | Out-Default }
Assert-Same -Expected 'h' -Actual (Get-GlobalValue -Name 'ans') -Message 'Matlab ans'
Assert-Same -Expected 'h' -Actual $Global:LastResult -Message '$LastResult stays with any preset'

# Preset IPython: fixed numbers $_1, $_2, never shifting.
Set-LastResultOption -Preset IPython
Assert-True -Condition (-not (Test-GlobalVariable -Name 'ans')) -Message 'IPython drops ans'
$shown = @(& { 'i' | Out-Default } 6>&1 | ForEach-Object -Process { "$_" })
Assert-Same -Expected 'i' -Actual (Get-GlobalValue -Name '_1') -Message 'IPython $_1'
Assert-True -Condition ($shown -contains '$_1') -Message 'IPython shows the name after the output'
Invoke-Quietly { 'j' | Out-Default }
Invoke-Quietly { @() | Out-Default }
Assert-Same -Expected 'i' -Actual (Get-GlobalValue -Name '_1') -Message 'IPython $_1 does not shift'
Assert-Same -Expected 'j' -Actual (Get-GlobalValue -Name '_2') -Message 'IPython $_2'
Assert-True -Condition (-not (Test-GlobalVariable -Name '_3')) -Message 'no output takes no number'

# Preset FixedNumbers with a limit: $1, $2, ... only the last -Keep kept.
Set-LastResultOption -Preset FixedNumbers -Keep 2
Assert-True -Condition (-not (Test-GlobalVariable -Name '_1')) -Message 'FixedNumbers drops $_1'
foreach ($value in 'k', 'l', 'm')
{
    Invoke-Quietly { $value | Out-Default }
}
Assert-True -Condition (-not (Test-GlobalVariable -Name '1')) -Message 'Keep 2 drops $1'
Assert-Same -Expected 'l' -Actual (Get-GlobalValue -Name '2') -Message 'FixedNumbers $2'
Assert-Same -Expected 'm' -Actual (Get-GlobalValue -Name '3') -Message 'FixedNumbers $3'
Assert-Same -Expected '3' -Actual (Get-LastResultOption).LastFixed -Message 'LastFixed'

# Custom: shifting names and fixed numbers together.
Set-LastResultOption -VariableName ans, ans2 -FixedPrefix r -Keep 100
Assert-Same -Expected $null -Actual (Get-LastResultOption).Preset -Message 'custom has no preset'
Invoke-Quietly { 'n' | Out-Default }
Invoke-Quietly { 'o' | Out-Default }
Assert-Same -Expected 'o' -Actual (Get-GlobalValue -Name 'ans') -Message 'custom ans'
Assert-Same -Expected 'n' -Actual (Get-GlobalValue -Name 'ans2') -Message 'custom ans2'
Assert-Same -Expected 'n' -Actual (Get-GlobalValue -Name 'r1') -Message 'custom r1'
Assert-Same -Expected 'o' -Actual (Get-GlobalValue -Name 'r2') -Message 'custom r2'
Set-LastResultOption -NoFixedNumbers
Assert-True -Condition (-not (Test-GlobalVariable -Name 'r1')) -Message '-NoFixedNumbers drops r1'

# Names are checked.
$refused = @{
    '_'          = 'PowerShell owns'
    'PSItem'     = 'PowerShell owns'
    'LastResult' = 'PowerShell owns'
    'a b'        = 'letters, digits'
    '*1'         = 'letters, digits'
    'Taken'      = 'already exists'
}
$Global:Taken = 'mine'
foreach ($name in $refused.Keys)
{
    $message = $null
    try
    {
        Set-LastResultOption -VariableName $name
    }
    catch
    {
        $message = $_.Exception.Message
    }

    Assert-True -Condition ($null -ne $message -and $message -like "*$($refused[$name])*") -Message "name '$name' is refused: $message"
}

$message = $null
try { Set-LastResultOption -VariableName x, X } catch { $message = $_.Exception.Message }
Assert-True -Condition ($message -like '*twice*') -Message 'a name given twice is refused'

Set-LastResultOption -VariableName Taken -Force
Invoke-Quietly { 'p' | Out-Default }
Assert-Same -Expected 'p' -Actual $Global:Taken -Message '-Force takes over an existing variable'

$message = $null
try { Set-LastResultOption -Preset ChromeDevTools -VariableName x } catch { $message = $_.Exception.Message }
Assert-True -Condition ($null -ne $message) -Message '-Preset and -VariableName are separate parameter sets'

# Remove-Module puts everything back.
Remove-Module -Name LastResult
Assert-Same -Expected 'previous Out-Default' -Actual (Out-Default) -Message 'the previous Out-Default function is back'
Assert-Same -Expected 'Cmdlet' -Actual "$((Get-Command -Name Format-List).CommandType)" -Message 'Format-List is the cmdlet again'
Assert-True -Condition (-not (Test-GlobalVariable -Name 'LastResult')) -Message 'Remove-Module drops $LastResult'
Assert-True -Condition (-not (Test-GlobalVariable -Name 'Taken')) -Message 'Remove-Module drops the short names'
Remove-Item -LiteralPath Function:Global:Out-Default

Write-Host -Object "$($script:Count - $script:Failures.Count) of $script:Count passed on PowerShell $($PSVersionTable.PSVersion)."
if ($script:Failures.Count -gt 0)
{
    exit 1
}
