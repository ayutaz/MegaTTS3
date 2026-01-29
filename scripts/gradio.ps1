param(
    [ValidateSet("start", "stop", "status", "log")]
    [string]$Action = "start"
)

$root = Resolve-Path (Join-Path $PSScriptRoot "..")
$logDir = Join-Path $root "logs"
$pidFile = Join-Path $logDir "gradio.pid"
$logFile = Join-Path $logDir "gradio.log"
$errFile = Join-Path $logDir "gradio.err.log"

if (-not (Test-Path $logDir)) {
    New-Item -ItemType Directory -Force -Path $logDir | Out-Null
}

function Get-GradioProcesses {
    $procs = @()
    if (Test-Path $pidFile) {
        $gradioPid = Get-Content $pidFile -ErrorAction SilentlyContinue
        if ($gradioPid) {
            $proc = Get-Process -Id $gradioPid -ErrorAction SilentlyContinue
            if ($proc) { $procs += $proc }
        }
    }
    $cim = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -like "*tts.gradio_api*" -or $_.CommandLine -like "*gradio_api.py*" }
    if ($cim) {
        foreach ($row in $cim) {
            $proc = Get-Process -Id $row.ProcessId -ErrorAction SilentlyContinue
            if ($proc) { $procs += $proc }
        }
    }
    if ($procs.Count -eq 0) { return $null }
    return $procs | Sort-Object -Property Id -Unique
}

switch ($Action) {
    "start" {
        $procs = Get-GradioProcesses
        if ($procs) {
            $pids = ($procs | Select-Object -ExpandProperty Id) -join " "
            Write-Host "Gradio is already running. PID=$pids"
            exit 0
        }
        $env:PYTHONPATH = $root
        $env:PYTHONUNBUFFERED = "1"
        $p = Start-Process -FilePath "uv" -ArgumentList @("run", "python", "-m", "tts.gradio_api") `
            -WorkingDirectory $root -NoNewWindow `
            -RedirectStandardOutput $logFile -RedirectStandardError $errFile `
            -PassThru
        Set-Content -Path $pidFile -Value $p.Id -Encoding ASCII
        Write-Host "Started Gradio. PID=$($p.Id)"
        Write-Host "Log: $logFile"
        Write-Host "Err: $errFile"
    }
    "stop" {
        $procs = Get-GradioProcesses
        if ($procs) {
            $pids = $procs | Select-Object -ExpandProperty Id
            foreach ($procId in $pids) {
                Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
            }
            if (Test-Path $pidFile) { Remove-Item $pidFile -Force }
            Write-Host "Stopped Gradio. PID=$($pids -join " ")"
        } else {
            Write-Host "Gradio is not running."
        }
    }
    "status" {
        $procs = Get-GradioProcesses
        if ($procs) {
            $pids = ($procs | Select-Object -ExpandProperty Id) -join " "
            Write-Host "Gradio is running. PID=$pids"
        } else {
            Write-Host "Gradio is not running."
        }
    }
    "log" {
        if (Test-Path $logFile) {
            Get-Content -Path $logFile -Tail 200
        } else {
            Write-Host "Log file not found: $logFile"
        }
    }
}
