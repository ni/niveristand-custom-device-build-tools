$scriptPath = Join-Path (Split-Path $PSScriptRoot -Parent) 'publish-linux-export.ps1'

Describe 'Linux export publishing' {
    BeforeEach {
        $root = Join-Path $TestDrive ([guid]::NewGuid().ToString())
        $archiveLocation = Join-Path $root 'netcore\device'
        $sourceBuildPath = Join-Path $archiveLocation 'NI\export\main\build'
        $sourceArchivePath = Join-Path $sourceBuildPath '2027\x64'
        $arguments = @{
            sourceBuildPath = $sourceBuildPath
            archiveLocation = $archiveLocation
            repoName = 'device'
            releaseVersion = '27.0.0'
            labviewVersion = '2027'
            bitness = '64bit'
            exportFolder = 'Telemetry'
            timestamp = '20261223010203'
        }
        $destination = Join-Path $root 'Linux\device\27.0.0\Release\20261223010203\2027\Telemetry'
    }

    It 'copies the configured XML next to the Linux export' {
        $sourceFolder = Join-Path $sourceArchivePath 'Telemetry'
        New-Item -ItemType Directory -Path (Join-Path $sourceFolder 'Linux_x64') -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $sourceFolder 'Linux_x64\engine.llb') -Value 'engine'
        Set-Content -LiteralPath (Join-Path $sourceFolder 'Custom Device Telemetry.xml') -Value '<device />'
        $arguments.xmlFile = 'Custom Device Telemetry.xml'

        & $scriptPath @arguments

        Test-Path -LiteralPath (Join-Path $destination 'Linux_x64\engine.llb') | Should Be $true
        Get-Content -LiteralPath (Join-Path $destination 'Custom Device Telemetry.xml') | Should Be '<device />'
    }

    It 'preserves existing folder publishing when no XML is configured' {
        New-Item -ItemType Directory -Path (Join-Path $sourceArchivePath 'Telemetry\Linux_x64') -Force | Out-Null
        $arguments.xmlFile = ''

        & $scriptPath @arguments

        Test-Path -LiteralPath (Join-Path $destination 'Linux_x64') | Should Be $true
    }

    It 'fails before publishing if the configured XML is missing' {
        New-Item -ItemType Directory -Path (Join-Path $sourceArchivePath 'Telemetry\Linux_x64') -Force | Out-Null
        $arguments.xmlFile = 'missing.xml'

        { & $scriptPath @arguments } | Should Throw 'Linux export XML does not exist:'
        Test-Path -LiteralPath $destination | Should Be $false
    }

    It 'copies the ECUMC XML next to the workaround LLB' {
        $sourceFolder = Join-Path $sourceArchivePath 'Custom Device'
        New-Item -ItemType Directory -Path $sourceFolder -Force | Out-Null
        Set-Content -LiteralPath (Join-Path $sourceFolder 'XCP and CCP Master Engine (Linux_x64).llb') -Value 'engine'
        Set-Content -LiteralPath (Join-Path $sourceFolder 'Custom Device XCP and CCP Master.xml') -Value '<ecumc />'
        $arguments.Remove('exportFolder')
        $arguments.repoName = 'niveristand-ecumc-custom-device'
        $arguments.archiveWorkaround = $true
        $arguments.xmlFile = 'Custom Device XCP and CCP Master.xml'
        $destination = Join-Path $root 'Linux\device\27.0.0\Release\20261223010203\2027\Custom Device'

        & $scriptPath @arguments

        Test-Path -LiteralPath (Join-Path $destination 'XCP and CCP Master Engine (Linux_x64).llb') | Should Be $true
        Get-Content -LiteralPath (Join-Path $destination 'Custom Device XCP and CCP Master.xml') | Should Be '<ecumc />'
    }

    It 'preserves the plugins workaround without an XML mapping' {
        New-Item -ItemType Directory -Path (Join-Path $sourceArchivePath 'Plugins\Linux_x64') -Force | Out-Null
        $arguments.Remove('exportFolder')
        $arguments.repoName = 'niveristand-data-sharing-framework-custom-device-plugins'
        $arguments.archiveWorkaround = $true
        $arguments.xmlFile = ''
        $destination = Join-Path $root 'Linux\device\27.0.0\Release\20261223010203\2027\Plugins'

        & $scriptPath @arguments

        Test-Path -LiteralPath (Join-Path $destination 'Linux_x64') | Should Be $true
    }
}
