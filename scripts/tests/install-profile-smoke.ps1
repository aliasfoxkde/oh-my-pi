param(
    [Parameter(Mandatory = $true)]
    [string]$InstallerPath
)

$ErrorActionPreference = "Stop"
$tokens = $null
$parseErrors = $null
$installer = [System.Management.Automation.Language.Parser]::ParseFile(
    (Resolve-Path $InstallerPath),
    [ref]$tokens,
    [ref]$parseErrors
)
if ($parseErrors.Count -gt 0) {
    throw "Installer parse failed: $($parseErrors -join '; ')"
}

foreach (
    $functionName in @(
        "Normalize-OmpProfileName",
        "Get-OmpProfileName",
        "Get-OmpAgentSettingsDir",
        "Configure-BashShell"
    )
) {
    $functionAst = $installer.Find(
        { param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $functionName },
        $true
    )
    if (-not $functionAst) {
        throw "Installer is missing $functionName"
    }
    Invoke-Expression $functionAst.Extent.Text
}

function Set-ProcessEnv {
    param([string]$Name, [AllowNull()][string]$Value)
    if ($null -eq $Value) {
        Remove-Item "Env:$Name" -ErrorAction SilentlyContinue
    } else {
        Set-Item "Env:$Name" $Value
    }
}

function Assert-PathEquals {
    param([string]$Actual, [string]$Expected, [string]$CaseName)
    $actualPath = [System.IO.Path]::GetFullPath($Actual)
    $expectedPath = [System.IO.Path]::GetFullPath($Expected)
    if ($actualPath -ine $expectedPath) {
        throw "$CaseName expected '$expectedPath', got '$actualPath'"
    }
}

$testHome = Join-Path $env:RUNNER_TEMP "omp-install-profile-smoke"
$env:USERPROFILE = $testHome
Set-ProcessEnv "OMP_PROFILE" $null
Set-ProcessEnv "PI_PROFILE" $null
Set-ProcessEnv "PI_CONFIG_DIR" $null
Set-ProcessEnv "PI_CODING_AGENT_DIR" $null

Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome ".omp\agent") "default profile"

$env:PI_PROFILE = "legacy"
Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome ".omp\profiles\legacy\agent") "PI_PROFILE"

$env:OMP_PROFILE = "primary"
Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome ".omp\profiles\primary\agent") "OMP_PROFILE precedence"

$env:PI_CONFIG_DIR = "omp-data"
Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome "omp-data\profiles\primary\agent") "PI_CONFIG_DIR"

$env:OMP_PROFILE = ""
$env:PI_CODING_AGENT_DIR = Join-Path $testHome "omp-data\profiles\legacy\agent"
Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome "omp-data\agent") "default profile ignores inherited profile directory"

$env:PI_PROFILE = $null
$env:PI_CODING_AGENT_DIR = Join-Path $testHome "custom-agent"
Assert-PathEquals (Get-OmpAgentSettingsDir) (Join-Path $testHome "custom-agent") "explicit agent directory"

$env:OMP_PROFILE = "../escape"
$rejectedInvalidProfile = $false
try {
    $null = Get-OmpAgentSettingsDir
} catch {
    $rejectedInvalidProfile = $true
}
if (-not $rejectedInvalidProfile) {
    throw "Invalid profile traversal was accepted"
}

Set-ProcessEnv "OMP_PROFILE" $null
Set-ProcessEnv "PI_PROFILE" $null
Set-ProcessEnv "PI_CONFIG_DIR" $null
Set-ProcessEnv "PI_CODING_AGENT_DIR" $null
$settingsDir = Get-OmpAgentSettingsDir
New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
$settingsFile = Join-Path $settingsDir "settings.json"
[System.IO.File]::WriteAllText($settingsFile, '{"shellPath":"C:\\Existing\\bash.exe","other":"preserved"}')
Configure-BashShell
$savedSettings = Get-Content $settingsFile -Raw | ConvertFrom-Json
if ($savedSettings.shellPath -cne "C:\Existing\bash.exe" -or $savedSettings.other -cne "preserved") {
    throw "Installer did not preserve existing settings"
}

Write-Output "Installer profile smoke passed"
