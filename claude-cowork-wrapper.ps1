param(
    [switch]$RepairOnly,
    [switch]$StatusOnly,
    [switch]$ElevatedFix
)

$ErrorActionPreference = "Stop"

$appId = "Claude_pzs8sxrjxfjjc!Claude"
$serviceName = "CoworkVMService"

function Get-CoworkState {
    $service = Get-CimInstance Win32_Service -Filter "Name='$serviceName'"
    $process = Get-Process -Name "cowork-svc" -ErrorAction SilentlyContinue | Select-Object -First 1
    $claudeProcesses = @(Get-Process -Name "claude" -ErrorAction SilentlyContinue)

    [pscustomobject]@{
        ServiceState = $service.State
        ServiceStatus = $service.Status
        ServiceExitCode = $service.ExitCode
        ServiceProcessId = $service.ProcessId
        CoworkPid = if ($process) { $process.Id } else { $null }
        ClaudeCount = $claudeProcesses.Count
        PipeLikelyStuck = ($service.State -ne "Running" -and $null -ne $process)
    }
}

function Test-IsAdmin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Show-State($state) {
    Write-Host "Cowork service state : $($state.ServiceState)"
    Write-Host "Cowork service code  : $($state.ServiceExitCode)"
    Write-Host "Cowork service pid   : $($state.ServiceProcessId)"
    Write-Host "cowork-svc pid       : $($state.CoworkPid)"
    Write-Host "claude.exe count     : $($state.ClaudeCount)"
    Write-Host "pipe likely stuck    : $($state.PipeLikelyStuck)"
}

function Stop-ClaudeProcesses {
    Get-Process -Name "claude" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
}

function Repair-Cowork {
    Write-Host "Stopping Claude processes..."
    Stop-ClaudeProcesses
    Start-Sleep -Seconds 1

    $process = Get-Process -Name "cowork-svc" -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($process) {
        Write-Host "Killing cowork-svc.exe (PID $($process.Id))..."
        Stop-Process -Id $process.Id -Force
        Start-Sleep -Seconds 1
    }

    Write-Host "Starting $serviceName..."
    Start-Service -Name $serviceName
    Start-Sleep -Seconds 2

    $state = Get-CoworkState
    if ($state.ServiceState -ne "Running") {
        throw "Cowork service did not reach Running state."
    }
}

function Start-ClaudeDesktop {
    Write-Host "Launching Claude Desktop..."
    Start-Process "explorer.exe" "shell:AppsFolder\$appId"
}

$state = Get-CoworkState

if ($StatusOnly) {
    Show-State $state
    exit 0
}

if ($state.PipeLikelyStuck -or $ElevatedFix) {
    if (-not (Test-IsAdmin)) {
        Write-Host "Cowork looks stuck; relaunching this wrapper elevated for repair..."
        $args = @(
            "-NoProfile"
            "-ExecutionPolicy", "Bypass"
            "-File", ('"{0}"' -f $PSCommandPath)
            "-ElevatedFix"
        )
        if ($RepairOnly) {
            $args += "-RepairOnly"
        }
        Start-Process powershell.exe -Verb RunAs -ArgumentList $args
        exit 0
    }

    Repair-Cowork
    $state = Get-CoworkState
}

Show-State $state

if (-not $RepairOnly) {
    Start-ClaudeDesktop
}
