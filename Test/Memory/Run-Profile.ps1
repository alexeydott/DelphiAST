param(
    [string]$DelphiRoot = 'D:\Embarcadero RAD Studio\23.0',
    [ValidateSet('Win32','Win64')][string]$Platform = 'Win64',
    [ValidateRange(1,100000)][int]$Declarations = 1200,
    [ValidateRange(1,16)][int]$Workers = 1,
    [ValidateRange(0,16)][int]$RetainedTrees = 2,
    [ValidateSet('repeated','unique')][string]$Identifiers = 'repeated',
    [ValidateRange(0,2147483647)][int]$StringPoolBudget = 262144,
    [ValidateRange(1,1000)][int]$SampleIntervalMilliseconds = 50,
    [string]$SourceList,
    [string]$IndexContext,
    [string]$OutputDir = (Join-Path $env:LOCALAPPDATA ('DelphiAST\memory-profile\' + (Get-Date -Format 'yyyyMMdd-HHmmss')))
)
$ErrorActionPreference='Stop'
$repo = Split-Path (Split-Path $PSScriptRoot)
$output = [IO.Path]::GetFullPath($OutputDir)
New-Item -ItemType Directory -Force $output | Out-Null
if ($SourceList -and -not $IndexContext) { throw 'A source manifest requires an explicit resolved compiler context.' }
if (-not $SourceList -and $RetainedTrees -eq 0) { throw 'Generated corpus needs at least one retained tree.' }
$resolvedSourceList = if ($SourceList) { [IO.Path]::GetFullPath($SourceList) } else { '' }
$resolvedContext = if ($IndexContext) { [IO.Path]::GetFullPath($IndexContext) } else { '' }
$compiler = if ($Platform -eq 'Win32') { 'dcc32' } else { 'dcc64' }
Push-Location $repo
try {
    $command = '"{0}\bin\rsvars.bat" && {1} -B --codepage:65001 -NSSystem;System.Win;Winapi -ISource\SimpleParser -USource;Source\SimpleParser;Test\Memory "-E{2}" "-N0{2}" Test\Memory\MemoryProfile.dpr' -f $DelphiRoot,$compiler,$output
    & cmd.exe /d /c $command *> "$output\build.log"
    if ($LASTEXITCODE) { throw "Profile build failed: $output\build.log" }
    $inputArg = if ($SourceList) { '@' + $resolvedSourceList } else { "$Declarations" }
    $contextArg = if ($IndexContext) { $resolvedContext } else { '' }
    $profileArgs = @($inputArg,$Workers,$RetainedTrees,$Identifiers,$StringPoolBudget,"--sample-interval=$SampleIntervalMilliseconds")
    if ($SourceList) { $profileArgs += @("--context=$contextArg",("--progress=" + (Join-Path $output 'progress'))) }
    & "$output\MemoryProfile.exe" @profileArgs > "$output\profile.json" 2> "$output\profile-error.log"
    if ($LASTEXITCODE) { throw "Profiling failed: $output\profile-error.log" }
    Write-Output "Profile: $output\profile.json"
} finally { Pop-Location }
