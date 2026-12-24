#Requires -Version 7.3
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $true
$root = Split-Path $PSScriptRoot
$image = "cloudforge-smoke:$([guid]::NewGuid().ToString('N'))"
$container = $null

docker build --file "$root/dockerfile" --tag $image $root
try {
    $container = docker run --detach --publish 127.0.0.1::8080 $image
    $address = docker port $container 8080/tcp
    $base = "http://$address"

    $identity = docker exec $container sh -ec 'id -u; id -g; test -r /app/CloudForge.Api.dll && test ! -w /app && test ! -w /app/CloudForge.Api.dll'
    if (($identity -join ':') -ne '10001:10001') {
        throw "Unexpected container UID and GID: $identity"
    }

    function Get-ApiResponse([string]$Path) {
        $response = Invoke-WebRequest "$base$Path" -TimeoutSec 3 -MaximumRedirection 0 -NoProxy
        if ($response.StatusCode -ne 200) { throw "Expected HTTP 200 for $Path" }
        $response.Content | ConvertFrom-Json
    }

    $deadline = [datetime]::UtcNow.AddSeconds(30)
    while ($true) {
        try {
            $health = Get-ApiResponse '/health'
            break
        } catch {
            if ([datetime]::UtcNow -ge $deadline -or
                (docker inspect --format '{{.State.Running}}' $container) -ne 'true') { throw }
            Start-Sleep -Milliseconds 500
        }
    }
    if ($health.status -cne 'healthy') { throw 'Expected healthy status from /health' }
    $discovery = Get-ApiResponse '/'
    if ($discovery.application -cne 'CloudForge' -or
        $discovery.endpoints.health -cne '/health' -or
        $discovery.endpoints.version -cne '/version') { throw 'Unexpected API discovery response' }
    $version = Get-ApiResponse '/version'
    if ($version.application -cne 'CloudForge' -or [string]::IsNullOrWhiteSpace($version.version)) {
        throw 'Expected CloudForge and a nonempty version from /version'
    }
    Write-Host "Container checks passed for CloudForge $($version.version)"
} catch {
    if ($container) { docker logs --tail 50 $container }
    throw
} finally {
    if ($container) { docker container rm --force $container | Out-Null }
    docker image rm $image | Out-Null
}
