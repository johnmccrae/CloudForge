#Requires -Version 7.3

[CmdletBinding()]
param (
    [Parameter()]
    [string]$Image,

    [Parameter()]
    [string]$ExpectedVersion = '0.1.0',

    [Parameter()]
    [int]$StartupTimeoutSeconds = 30
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true

$root = Split-Path $PSScriptRoot
$container = $null
$ownsImage = [string]::IsNullOrWhiteSpace($Image)

$script:passed = 0
$script:failed = 0

if ($ownsImage) {
    $Image = "cloudforge-smoke:$([guid]::NewGuid().ToString('N'))"
}

function Assert-Condition {
    param (
        [Parameter(Mandatory)]
        [bool]$Condition,

        [Parameter(Mandatory)]
        [string]$Description
    )

    if (-not $Condition) {
        $script:failed++
        Write-Host "[FAIL] $Description" -ForegroundColor Red
        throw "Assertion failed: $Description"
    }

    $script:passed++
    Write-Host "[PASS] $Description" -ForegroundColor Green
}

function Get-ApiResponse {
    param (
        [Parameter(Mandatory)]
        [string]$Path
    )

    $response = Invoke-WebRequest `
        -Uri "$base$Path" `
        -TimeoutSec 3 `
        -MaximumRedirection 0 `
        -NoProxy

    if ($response.StatusCode -ne 200) {
        throw "Expected HTTP 200 for $Path"
    }

    return ($response.Content | ConvertFrom-Json)
}

function Test-ContainerPermission {
    param (
        [Parameter(Mandatory)]
        [string]$Command
    )

    # A nonzero exit code is a valid test result here,
    # rather than an unexpected native command failure.
    $PSNativeCommandUseErrorActionPreference = $false

    docker exec $container sh -c $Command | Out-Null

    return ($LASTEXITCODE -eq 0)
}

function Invoke-BestEffort {
    param (
        [Parameter(Mandatory)]
        [scriptblock]$Action,

        [Parameter(Mandatory)]
        [string]$Description
    )

    try {
        & $Action
    }
    catch {
        Write-Warning "${Description}: $($_.Exception.Message)"
    }
}

Write-Host ''
Write-Host '========================================' -ForegroundColor Cyan
Write-Host ' CloudForge Container Smoke Tests' -ForegroundColor Cyan
Write-Host '========================================' -ForegroundColor Cyan
Write-Host "Image:            $Image"
Write-Host "Expected version: $ExpectedVersion"
Write-Host "Startup timeout:  $StartupTimeoutSeconds seconds"
Write-Host "Build image:      $ownsImage"
Write-Host ''

try {

    # --------------------------------------------------
    # Build or validate the supplied image
    # --------------------------------------------------

    if ($ownsImage) {
        Write-Host '--- Building container image ---' -ForegroundColor Cyan

        docker build `
            --file "$root/dockerfile" `
            --tag $Image `
            $root

        Assert-Condition `
            -Condition ($LASTEXITCODE -eq 0) `
            -Description 'Container image built successfully'
    }
    else {
        Write-Host '--- Validating existing image ---' -ForegroundColor Cyan

        docker image inspect $Image | Out-Null

        Assert-Condition `
            -Condition ($LASTEXITCODE -eq 0) `
            -Description 'Supplied container image exists locally'
    }

    # --------------------------------------------------
    # Start the container
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Container startup ---' -ForegroundColor Cyan

    $container = docker run `
        --detach `
        --publish 127.0.0.1::8080 `
        $Image

    Assert-Condition `
        -Condition (-not [string]::IsNullOrWhiteSpace($container)) `
        -Description 'Container created successfully'

    $address = docker port $container 8080/tcp
    $base = "http://$address"

    Write-Host "Container ID: $container"
    Write-Host "Base URL:     $base"

    # --------------------------------------------------
    # Wait for application readiness
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Application readiness ---' -ForegroundColor Cyan

    $deadline = [datetime]::UtcNow.AddSeconds($StartupTimeoutSeconds)

    while ($true) {
        try {
            $health = Get-ApiResponse '/health'
            break
        }
        catch {
            $running = docker inspect `
                --format '{{.State.Running}}' `
                $container

            if ($running -ne 'true') {
                throw 'Container stopped before becoming ready'
            }

            if ([datetime]::UtcNow -ge $deadline) {
                throw "Application failed to become ready within $StartupTimeoutSeconds seconds"
            }

            Start-Sleep -Milliseconds 500
        }
    }

    Assert-Condition `
        -Condition ($true) `
        -Description 'Application became ready before timeout'

    # --------------------------------------------------
    # Security validation
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Container security ---' -ForegroundColor Cyan

    $uid = docker exec $container id -u
    $gid = docker exec $container id -g

    Assert-Condition `
        -Condition ($uid -eq '10001') `
        -Description "Container UID is 10001 (actual: $uid)"

    Assert-Condition `
        -Condition ($gid -eq '10001') `
        -Description "Container GID is 10001 (actual: $gid)"

    $owner = docker exec $container stat -c '%u:%g' /app

    Assert-Condition `
        -Condition ($owner -eq '0:10001') `
        -Description "Application directory ownership is root:appgroup (actual: $owner)"

    $directoryMode = docker exec $container stat -c '%a' /app

    Assert-Condition `
        -Condition ($directoryMode -eq '750') `
        -Description "Application directory permissions are 750 (actual: $directoryMode)"

    $dllMode = docker exec $container stat -c '%a' /app/CloudForge.Api.dll

    Assert-Condition `
        -Condition ($dllMode -eq '640') `
        -Description "Application DLL permissions are 640 (actual: $dllMode)"

    Assert-Condition `
        -Condition (Test-ContainerPermission 'test -r /app/CloudForge.Api.dll') `
        -Description 'Application DLL is readable'

    Assert-Condition `
        -Condition (Test-ContainerPermission 'test ! -w /app') `
        -Description 'Application directory is not writable'

    Assert-Condition `
        -Condition (Test-ContainerPermission 'test ! -w /app/CloudForge.Api.dll') `
        -Description 'Application DLL is not writable'

    # --------------------------------------------------
    # Health endpoint
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Health endpoint ---' -ForegroundColor Cyan

    $health = Get-ApiResponse '/health'

    Assert-Condition `
        -Condition ($true) `
        -Description 'GET /health returned HTTP 200'

    Assert-Condition `
        -Condition ($health.status -ceq 'healthy') `
        -Description "Application health status is healthy (actual: $($health.status))"

    # --------------------------------------------------
    # Discovery endpoint
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Discovery endpoint ---' -ForegroundColor Cyan

    $discovery = Get-ApiResponse '/'

    Assert-Condition `
        -Condition ($true) `
        -Description 'GET / returned HTTP 200'

    Assert-Condition `
        -Condition ($discovery.application -ceq 'CloudForge') `
        -Description 'Application identity is CloudForge'

    Assert-Condition `
        -Condition (-not [string]::IsNullOrWhiteSpace($discovery.description)) `
        -Description 'Application description is present'

    Assert-Condition `
        -Condition ($discovery.endpoints.health -ceq '/health') `
        -Description 'Health endpoint mapping is correct'

    Assert-Condition `
        -Condition ($discovery.endpoints.version -ceq '/version') `
        -Description 'Version endpoint mapping is correct'

    # --------------------------------------------------
    # Version endpoint
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Version endpoint ---' -ForegroundColor Cyan

    $version = Get-ApiResponse '/version'

    Assert-Condition `
        -Condition ($true) `
        -Description 'GET /version returned HTTP 200'

    Assert-Condition `
        -Condition ($version.application -ceq 'CloudForge') `
        -Description 'Version endpoint identifies CloudForge'

    Assert-Condition `
        -Condition ($version.version -ceq $ExpectedVersion) `
        -Description "Application version matches $ExpectedVersion (actual: $($version.version))"

    # --------------------------------------------------
    # Successful completion
    # --------------------------------------------------

    Write-Host ''
    Write-Host "Container checks passed for CloudForge $($version.version)" `
        -ForegroundColor Green
}
catch {
    if ($script:failed -eq 0) {
        $script:failed++
    }

    Write-Host ''
    Write-Host '--- Smoke test failure ---' -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red

    if ($container) {
        Write-Host ''
        Write-Host '--- Container diagnostic logs ---' -ForegroundColor Yellow

        Invoke-BestEffort `
            -Action { docker logs --tail 50 $container } `
            -Description 'Unable to retrieve container logs'
    }

    throw
}
finally {

    # --------------------------------------------------
    # Cleanup
    # --------------------------------------------------

    Write-Host ''
    Write-Host '--- Cleanup ---' -ForegroundColor Cyan

    if ($container) {
        Invoke-BestEffort `
            -Action {
                docker container rm --force $container | Out-Null
                Write-Host "Removed test container: $container"
            } `
            -Description 'Unable to remove test container'
    }

    if ($ownsImage) {
        Invoke-BestEffort `
            -Action {
                docker image rm $Image | Out-Null
                Write-Host "Removed temporary image: $Image"
            } `
            -Description 'Unable to remove temporary image'
    }
    else {
        Write-Host "Retained supplied image: $Image"
    }

    # --------------------------------------------------
    # Test summary
    # --------------------------------------------------

    Write-Host ''
    Write-Host '========================================' -ForegroundColor Cyan
    Write-Host ' Smoke Test Summary' -ForegroundColor Cyan
    Write-Host '========================================' -ForegroundColor Cyan

    Write-Host "Passed: $script:passed" -ForegroundColor Green

    if ($script:failed -gt 0) {
        Write-Host "Failed: $script:failed" -ForegroundColor Red
    }
    else {
        Write-Host "Failed: $script:failed" -ForegroundColor Green
    }

    Write-Host "Total executed: $($script:passed + $script:failed)"
    Write-Host '========================================' -ForegroundColor Cyan
}