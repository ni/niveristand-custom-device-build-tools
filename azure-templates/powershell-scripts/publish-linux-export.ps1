[CmdletBinding(DefaultParameterSetName = 'ExportFolder')]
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

    [Parameter(Mandatory, ParameterSetName = 'ExportFolder')]
    [string]$exportFolder,

    [Parameter(Mandatory, ParameterSetName = 'ArchiveWorkaround')]
    [switch]$archiveWorkaround,

    [string]$xmlFile,

    [ValidatePattern('^\d{14}$')]
    [string]$timestamp = (Get-Date -Format 'yyyyMMddHHmmss')
)

$ErrorActionPreference = 'Stop'

$architecture = if ($bitness -eq '64bit') { 'x64' } else { 'x86' }
$sourceArchivePath = Join-Path $sourceBuildPath "$labviewVersion\$architecture"
$archiveRoot = $archiveLocation.TrimEnd('\')
$deviceName = $repoName
$copyLlb = $false
# The scan engine Linux stage runs first and creates the export folder.
$useLatestExport = $repoName -eq 'niveristand-scan-engine-ethercat-custom-device'

if ($archiveWorkaround) {
    $deviceName = Split-Path -Path $archiveRoot -Leaf
    switch ($repoName) {
        'niveristand-ecumc-custom-device' {
            $exportFolder = 'Custom Device'
            $copyLlb = $true
        }
        'niveristand-data-sharing-framework-custom-device-plugins' {
            $exportFolder = 'Plugins'
        }
        default {
            throw "No Linux archive workaround is defined for repository: $repoName"
        }
    }
}

if ($copyLlb) {
    $llbName = 'XCP and CCP Master Engine (Linux_x64).llb'
    if (-not (Test-Path -LiteralPath $sourceArchivePath -PathType Container)) {
        throw "ECUMC archive source folder does not exist: $sourceArchivePath"
    }

    $sourceFiles = @(Get-ChildItem -LiteralPath $sourceArchivePath -Filter $llbName -File -Recurse)
    if ($sourceFiles.Count -ne 1) {
        throw "Expected exactly one '$llbName' in '$sourceArchivePath'; found $($sourceFiles.Count)."
    }
    $sourcePath = $sourceFiles[0].FullName
}
else {
    $sourcePath = Join-Path $sourceArchivePath "$exportFolder\Linux_x64"
    if (-not (Test-Path -LiteralPath $sourcePath -PathType Container)) {
        throw "Linux export source folder does not exist: $sourcePath"
    }
}

if ($xmlFile) {
    $sourceXmlPath = Join-Path $sourceArchivePath "$exportFolder\$xmlFile"
    if (-not (Test-Path -LiteralPath $sourceXmlPath -PathType Leaf)) {
        throw "Linux export XML does not exist: $sourceXmlPath"
    }
}

$addonsRoot = Split-Path -Path (Split-Path -Path $archiveRoot -Parent) -Parent
$releaseRoot = Join-Path $addonsRoot "Linux\$deviceName\$releaseVersion\Release"
if ($useLatestExport) {
    $latestExport = Get-ChildItem -LiteralPath $releaseRoot -Directory |
        Where-Object { $_.Name -match '^\d{14}$' } |
        Sort-Object -Property Name |
        Select-Object -Last 1
    if (-not $latestExport) {
        throw "No existing Linux export folder found in: $releaseRoot"
    }
    $timestamp = $latestExport.Name
}

$destinationParent = Join-Path $releaseRoot "$timestamp\$labviewVersion\$exportFolder"
New-Item -Path $destinationParent -ItemType Directory -Force | Out-Null
Copy-Item -LiteralPath $sourcePath -Destination $destinationParent -Recurse -Force

$destinationPath = Join-Path $destinationParent (Split-Path -Path $sourcePath -Leaf)
$destinationType = if ($copyLlb) { 'Leaf' } else { 'Container' }
if (-not (Test-Path -LiteralPath $destinationPath -PathType $destinationType)) {
    throw "Linux export copy did not create the expected destination: $destinationPath"
}

Write-Output "Published Linux export: $sourcePath -> $destinationPath"

if ($xmlFile) {
    $destinationXmlPath = Join-Path $destinationParent $xmlFile
    Copy-Item -LiteralPath $sourceXmlPath -Destination $destinationXmlPath -Force
    if (-not (Test-Path -LiteralPath $destinationXmlPath -PathType Leaf)) {
        throw "Linux export copy did not create the expected XML: $destinationXmlPath"
    }
    Write-Output "Published Linux export XML: $sourceXmlPath -> $destinationXmlPath"
}
