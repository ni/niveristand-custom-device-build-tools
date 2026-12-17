param(
    [Parameter(Mandatory)]
    [string]$sourceBuildPath,

    [Parameter(Mandatory)]
    [string]$archiveLocation,

    [Parameter(Mandatory)]
    [string]$repoName,

    [Parameter(Mandatory)]
    [string]$releaseVersion,

    [Parameter(Mandatory)]
    [string]$labviewVersion,

    [Parameter(Mandatory)]
    [ValidateSet('32bit', '64bit')]
    [string]$bitness,

    [Parameter(Mandatory)]
    [string]$exportFolder,

    [Parameter(Mandatory)]
    [ValidatePattern('^\d{14}$')]
    [string]$timestamp
)

$ErrorActionPreference = 'Stop'

$architecture = if ($bitness -eq '64bit') { 'x64' } else { 'x86' }
$sourcePath = Join-Path $sourceBuildPath "$labviewVersion\$architecture\$exportFolder\Linux_x64"

if (-not (Test-Path -LiteralPath $sourcePath -PathType Container)) {
    throw "Linux export source folder does not exist: $sourcePath"
}

$addonsRoot = Split-Path -Path (Split-Path -Path $archiveLocation -Parent) -Parent
$destinationParent = Join-Path $addonsRoot "Linux\$repoName\$releaseVersion\Release\$timestamp\$labviewVersion\$exportFolder"
New-Item -Path $destinationParent -ItemType Directory -Force | Out-Null
Copy-Item -LiteralPath $sourcePath -Destination $destinationParent -Recurse -Force

$destinationPath = Join-Path $destinationParent 'Linux_x64'
if (-not (Test-Path -LiteralPath $destinationPath -PathType Container)) {
    throw "Linux export copy did not create the expected destination: $destinationPath"
}

Write-Output "Published Linux export: $sourcePath -> $destinationPath"
