Set-StrictMode -Version Latest

# The objects of the last results, newest first. Each short name shows one of them.
$script:History = New-Object -TypeName System.Collections.Generic.List[object]

# The global variables this module created, so that a changed name list drops only its own.
$script:OwnedNames = New-Object -TypeName 'System.Collections.Generic.HashSet[string]' -ArgumentList ([System.StringComparer]::OrdinalIgnoreCase)

$script:FixedCounter = 0
$script:FormatWasLast = $false
$script:FormatResult = $null

$script:Presets = [ordered]@{
    ChromeDevTools = @{ VariableName = [string[]]@('0', '1', '2', '3', '4'); FixedPrefix = $null }
    Numbered       = @{ VariableName = [string[]]@('1', '2', '3', '4', '5', '6', '7', '8', '9'); FixedPrefix = $null }
    Matlab         = @{ VariableName = [string[]]@('ans'); FixedPrefix = $null }
    IPython        = @{ VariableName = [string[]]@(); FixedPrefix = '_' }
    FixedNumbers   = @{ VariableName = [string[]]@(); FixedPrefix = '' }
}

$script:Settings = @{
    Preset       = 'ChromeDevTools'
    VariableName = $script:Presets.ChromeDevTools.VariableName
    FixedPrefix  = $null
    Keep         = 100
}

# Variables PowerShell sets by itself, so a stored result there would be overwritten or refused.
$script:ReservedNames = @(
    '$', '?', '^', '_', 'args', 'ConsoleFileName', 'EnabledExperimentalFeatures', 'Error', 'Event', 'EventArgs',
    'EventSubscriber', 'ExecutionContext', 'false', 'foreach', 'HOME', 'Host', 'input', 'IsCoreCLR', 'IsLinux',
    'IsMacOS', 'IsWindows', 'LASTEXITCODE', 'LastResult', 'Matches', 'MyInvocation', 'NestedPromptLevel', 'null',
    'OFS', 'PID', 'PROFILE', 'PSBoundParameters', 'PSCmdlet', 'PSCommandPath', 'PSCulture', 'PSDebugContext',
    'PSEdition', 'PSHOME', 'PSItem', 'PSScriptRoot', 'PSSenderInfo', 'PSUICulture', 'PSVersionTable', 'PWD',
    'Sender', 'ShellId', 'StackTrace', 'switch', 'this', 'true'
)

function Get-FixedName
{
    param ([int] $Number)

    "$($script:Settings.FixedPrefix)$Number"
}

function Remove-OwnedVariable
{
    param ([string] $Name)

    if (Test-Path -LiteralPath "Variable:Global:$Name")
    {
        Remove-Variable -Name $Name -Scope Global -Force
    }

    [void] $script:OwnedNames.Remove($Name)
}

function Set-OwnedVariable
{
    param ([string] $Name, [object] $Value)

    Set-Variable -Name $Name -Scope Global -Value $Value
    [void] $script:OwnedNames.Add($Name)
}

function Publish-History
{
    $names = $script:Settings.VariableName

    for ($i = 0; $i -lt $names.Count; $i++)
    {
        if ($i -lt $script:History.Count)
        {
            Set-OwnedVariable -Name $names[$i] -Value $script:History[$i]
        }
    }
}

function Save-LastResult
{
    param ([object[]] $Items)

    # A command with no output at all, such as an assignment, leaves every result as it was.
    if ($Items.Count -eq 0)
    {
        return
    }

    if ($Items.Count -eq 1)
    {
        $value = $Items[0]
    }
    else
    {
        $value = $Items
    }

    $Global:LastResult = $value

    $script:History.Insert(0, $value)
    while ($script:History.Count -gt [Math]::Max($script:Settings.VariableName.Count, 1))
    {
        $script:History.RemoveAt($script:History.Count - 1)
    }

    Publish-History

    if ($null -ne $script:Settings.FixedPrefix)
    {
        $script:FixedCounter++
        $name = Get-FixedName -Number $script:FixedCounter
        Set-OwnedVariable -Name $name -Value $value

        $dropped = $script:FixedCounter - $script:Settings.Keep
        if ($dropped -ge 1)
        {
            Remove-OwnedVariable -Name (Get-FixedName -Number $dropped)
        }

        Write-Host -Object "`$$name" -ForegroundColor DarkGray
    }
}

function Test-VariableName
{
    param ([string[]] $Name, [switch] $Force)

    $seen = New-Object -TypeName 'System.Collections.Generic.HashSet[string]' -ArgumentList ([System.StringComparer]::OrdinalIgnoreCase)

    foreach ($item in $Name)
    {
        if ($item -notmatch '^[\p{L}\p{Nd}_]+$')
        {
            throw "Variable name '$item' is not allowed: use letters, digits and _ only, so that `$$item works without braces."
        }

        if ($script:ReservedNames -contains $item)
        {
            throw "Variable name '$item' is not allowed: PowerShell owns `$$item."
        }

        if (-not $seen.Add($item))
        {
            throw "Variable name '$item' is given twice."
        }

        $existing = Get-Variable -Name $item -Scope Global -ErrorAction SilentlyContinue
        if ($existing)
        {
            if ($existing.Options -band ([System.Management.Automation.ScopedItemOptions]::Constant -bor [System.Management.Automation.ScopedItemOptions]::ReadOnly))
            {
                throw "Variable name '$item' is not allowed: `$$item is read-only."
            }

            if (-not $script:OwnedNames.Contains($item) -and -not $Force)
            {
                throw "Variable `$$item already exists and was not made by LastResult. Pass -Force to take it over."
            }
        }
    }
}

<#
.SYNOPSIS
Sets the short names that hold the last results, besides $LastResult.

.DESCRIPTION
With -Preset, picks a ready set of names. With -VariableName, the first name holds the newest result,
the next one the result before it, and so on: they shift after each command that has output.
With -FixedPrefix, each result also gets its own fixed number, such as $_1, $_2, which never shifts;
the name is shown after the output, and only the last -Keep of them are kept.

.EXAMPLE
Set-LastResultOption -Preset Numbered

$1 is the newest result, $2 the one before, up to $9.

.EXAMPLE
Set-LastResultOption -VariableName ans, ans2

.EXAMPLE
Set-LastResultOption -VariableName @() -FixedPrefix r -Keep 20

Only fixed numbers: $r1, $r2, ..., the last 20 of them.
#>
function Set-LastResultOption
{
    [CmdletBinding(DefaultParameterSetName = 'Custom')]
    param
    (
        [Parameter(Mandatory = $true, ParameterSetName = 'Preset')]
        [ValidateSet('ChromeDevTools', 'Numbered', 'Matlab', 'IPython', 'FixedNumbers')]
        [string] $Preset,

        [Parameter(ParameterSetName = 'Custom')]
        [AllowEmptyCollection()]
        [string[]] $VariableName,

        [Parameter(ParameterSetName = 'Custom')]
        [AllowEmptyString()]
        [AllowNull()]
        [string] $FixedPrefix,

        [Parameter(ParameterSetName = 'Custom')]
        [switch] $NoFixedNumbers,

        [ValidateRange(1, 100000)]
        [int] $Keep,

        [switch] $Force
    )

    $newNames = $script:Settings.VariableName
    $newPrefix = $script:Settings.FixedPrefix
    $newPresetName = $null

    if ($PSCmdlet.ParameterSetName -eq 'Preset')
    {
        $newNames = $script:Presets[$Preset].VariableName
        $newPrefix = $script:Presets[$Preset].FixedPrefix
        $newPresetName = $Preset
    }
    else
    {
        if ($PSBoundParameters.ContainsKey('VariableName'))
        {
            $newNames = [string[]]@($VariableName)
        }

        if ($PSBoundParameters.ContainsKey('FixedPrefix'))
        {
            if ($FixedPrefix -and $FixedPrefix -notmatch '^[\p{L}_][\p{L}\p{Nd}_]*$')
            {
                throw "Fixed prefix '$FixedPrefix' is not allowed: use letters, digits and _, not starting with a digit."
            }

            if ($script:ReservedNames -contains $FixedPrefix)
            {
                throw "Fixed prefix '$FixedPrefix' is not allowed: PowerShell owns `$$FixedPrefix."
            }

            $newPrefix = "$FixedPrefix"
        }

        if ($NoFixedNumbers)
        {
            $newPrefix = $null
        }
    }

    Test-VariableName -Name $newNames -Force:$Force

    # Names that are no longer used drop their saved result.
    foreach ($name in @($script:OwnedNames))
    {
        if ($newNames -notcontains $name)
        {
            Remove-OwnedVariable -Name $name
        }
    }

    if ($newPrefix -cne $script:Settings.FixedPrefix)
    {
        $script:FixedCounter = 0
    }

    $script:Settings.VariableName = $newNames
    $script:Settings.FixedPrefix = $newPrefix
    $script:Settings.Preset = $newPresetName

    if ($PSBoundParameters.ContainsKey('Keep'))
    {
        $script:Settings.Keep = $Keep
    }

    Publish-History
}

<#
.SYNOPSIS
Shows which names hold the last results.
#>
function Get-LastResultOption
{
    [CmdletBinding()]
    param ()

    [pscustomobject]@{
        Preset       = $script:Settings.Preset
        VariableName = $script:Settings.VariableName
        FixedPrefix  = $script:Settings.FixedPrefix
        Keep         = $script:Settings.Keep
        LastFixed    = if ($null -ne $script:Settings.FixedPrefix -and $script:FixedCounter -gt 0) { Get-FixedName -Number $script:FixedCounter } else { $null }
    }
}

function New-CmdletWrapperText
{
    param
    (
        [System.Management.Automation.CommandInfo] $Command,
        [ScriptBlock] $Begin,
        [ScriptBlock] $Process,
        [ScriptBlock] $End
    )

    $metadata = New-Object -TypeName System.Management.Automation.CommandMetaData -ArgumentList @($Command)

    $functionText = [System.Management.Automation.ProxyCommand]::Create($metadata)
    $functionText = $functionText -replace 'begin\s*\{\s*try\s*\{', ('$0' + "`n" + ("$Begin" -replace '\$', '$$$$'))
    $functionText = $functionText -replace 'process\s*\{\s*try\s*\{', ('$0' + "`n" + ("$Process" -replace '\$', '$$$$'))
    $functionText = $functionText -replace 'end\s*\{\s*try\s*\{', ('$0' + "`n" + ("$End" -replace '\$', '$$$$'))
    $functionText = $functionText -replace "'$($Command.Name)'", "'$($Command.ModuleName)\$($Command.Name)'"

    $functionText
}


# The wrappers are global functions bound to this module, so Remove-Module does not touch them and OnRemove puts back
# whatever was there before: the cmdlet, or another global function of the same name.
$script:PreviousFunctions = @{}
$script:WrapperNames = New-Object -TypeName System.Collections.Generic.List[string]

function Set-GlobalWrapper
{
    param ([string] $Name, [string] $Text)

    # Get-Item does not take a scope in a Function: path, so ask for the command instead.
    $previous = Get-Command -Name $Name -CommandType Function -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($previous)
    {
        $script:PreviousFunctions[$Name] = $previous.ScriptBlock
    }

    $scriptBlock = $ExecutionContext.SessionState.Module.NewBoundScriptBlock([ScriptBlock]::Create($Text))
    Set-Item -LiteralPath "Function:Global:$Name" -Value $scriptBlock
    $script:WrapperNames.Add($Name)
}
$formatCommands = @(Get-Command -Verb Format -Module Microsoft.PowerShell.Utility | Where-Object -FilterScript { $_.CommandType -eq 'Cmdlet' })
foreach ($command in $formatCommands)
{
    Set-GlobalWrapper -Name $command.Name -Text (New-CmdletWrapperText `
        -Command $command `
        -Begin { $tempLast = New-Object -TypeName System.Collections.Generic.List[object] } `
        -Process { $tempLast.Add($_) } `
        -End {
            $script:FormatResult = $tempLast.ToArray()
            $script:FormatWasLast = $true
        })
}

$outDefaultCommand = Get-Command -Name 'Out-Default' -CommandType Cmdlet | Select-Object -First 1
Set-GlobalWrapper -Name 'Out-Default' -Text (New-CmdletWrapperText `
    -Command $outDefaultCommand `
    -Begin { $tempLast = New-Object -TypeName System.Collections.Generic.List[object] } `
    -Process { $tempLast.Add($_) } `
    -End {
        if ($script:FormatWasLast)
        {
            $script:FormatWasLast = $false
            $items = $script:FormatResult
            $script:FormatResult = $null
        }
        else
        {
            $items = $tempLast.ToArray()
        }

        Save-LastResult -Items $items
    })

$ExecutionContext.SessionState.Module.OnRemove = {
    foreach ($name in @($script:OwnedNames))
    {
        Remove-OwnedVariable -Name $name
    }

    if (Test-Path -LiteralPath 'Variable:Global:LastResult')
    {
        Remove-Variable -Name LastResult -Scope Global -Force
    }

    foreach ($name in $script:WrapperNames)
    {
        if ($script:PreviousFunctions.ContainsKey($name))
        {
            Set-Item -LiteralPath "Function:Global:$name" -Value $script:PreviousFunctions[$name]
        }
        else
        {
            Remove-Item -LiteralPath "Function:Global:$name"
        }
    }
}

Export-ModuleMember -Function 'Set-LastResultOption', 'Get-LastResultOption'
