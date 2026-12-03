# Copyright (c) Microsoft Corporation.
# Licensed under the MIT License.

# Import the built module
Import-Module "$env:PIPELINE_WORKSPACE/ModuleBuild/Microsoft.PowerShell.Archive.psd1"

Get-ChildItem "$env:PIPELINE_WORKSPACE/ModuleBuild" | Write-Verbose -Verbose

$pesterVersion = "6.2.0"

# If Pester 6.2.0 is not installed, install it
$pesterModule = Get-InstalledModule -Name "Pester" -RequiredVersion $pesterVersion -ErrorAction SilentlyContinue
if ($null -eq $pesterModule) {
    Install-Module -Name "Pester" -RequiredVersion $pesterVersion -Force
}

# Load Pester
Import-Module -Name "Pester" -RequiredVersion $pesterVersion

# Run tests
# Pester 6 removed the Pester 4 parameters this script used, -Script, -OutputFile, -OutputFormat and
# -Show. The same run is described by a configuration object. Detailed is what
# -Show Failed, Context, Describe, Fails already mapped to in Pester 5.
$OutputFile = "$PWD/build-unit-tests.xml"
$configuration = New-PesterConfiguration
$configuration.Run.Path = './Tests/Compress-Archive.Tests.ps1'
$configuration.Run.PassThru = $true
$configuration.Output.Verbosity = 'Detailed'
$configuration.TestResult.Enabled = $true
$configuration.TestResult.OutputFormat = 'NUnitXml'
$configuration.TestResult.OutputPath = $OutputFile

$results = $null
$results = Invoke-Pester -Configuration $configuration
Write-Host "##vso[artifact.upload containerfolder=testResults;artifactname=testResults]$OutputFile"

# Result covers failed tests, failed blocks and failed containers. FailedCount counts failed tests
# only, so a BeforeAll or AfterAll that throws, or a test file that cannot load, left it at 0.
if(!$results -or $results.Result -ne 'Passed' -or !$results.TotalCount)
{
    throw "Build or tests failed.  Result: $($results.Result) Passed: $($results.PassedCount) Failed: $($results.FailedCount) Total: $($results.TotalCount)"
}