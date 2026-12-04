@{
    RootModule        = 'LastResult.psm1'
    ModuleVersion     = '2.0.0'
    GUID              = '5d0f6a3e-8a2b-4c1e-9f37-2b6d4e8c7a51'
    Author            = 'Michael Naumov'
    Copyright         = '(c) Michael Naumov. MIT License.'
    Description       = 'Keeps the output of the last commands in $LastResult and in short names such as $0 to $4, including arrays, $null and the objects behind Format-* cmdlets.'
    PowerShellVersion = '5.1'
    FunctionsToExport = @(
        'Set-LastResultOption'
        'Get-LastResultOption'
    )
    CmdletsToExport   = @()
    VariablesToExport = @()
    AliasesToExport   = @()
    PrivateData       = @{
        PSData = @{
            Tags       = @('LastResult', 'History', 'Output', 'REPL')
            LicenseUri = 'https://github.com/mnaoumov/Add-GlobalResult/blob/main/LICENSE'
            ProjectUri = 'https://github.com/mnaoumov/Add-GlobalResult'
        }
    }
}
