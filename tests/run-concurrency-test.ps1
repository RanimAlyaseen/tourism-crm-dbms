[CmdletBinding()]
param(
    [string]$MySqlPath = 'mysql',
    [string]$LoginPath,
    [string]$HostName = '127.0.0.1',
    [int]$Port = 3306,
    [string]$User = 'root'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Split-Path -Parent $PSScriptRoot
$mysqlCommand = Get-Command $MySqlPath -ErrorAction SilentlyContinue

if (-not $mysqlCommand) {
    throw "MySQL client not found: $MySqlPath"
}

$mysqlExe = $mysqlCommand.Source
$connectionArgs = @()
if ($LoginPath) {
    $connectionArgs += "--login-path=$LoginPath"
}
else {
    $connectionArgs += @(
        '--protocol=TCP',
        "--host=$HostName",
        "--port=$Port",
        "--user=$User"
    )
}

function Invoke-MySqlCommand {
    param([Parameter(Mandatory)][string]$Sql)

    $output = & $mysqlExe @connectionArgs --batch --skip-column-names `
        --execute=$Sql 2>&1

    return [pscustomobject]@{
        ExitCode = $LASTEXITCODE
        Output = ($output -join [Environment]::NewLine).Trim()
    }
}

function Invoke-MySqlFile {
    param([Parameter(Mandatory)][string]$RelativePath)

    $sourcePath = $RelativePath.Replace('\', '/')
    return Invoke-MySqlCommand -Sql "source $sourcePath"
}

$temporaryFiles = @()
$sessionA = $null
$sessionB = $null
$databaseInstalled = $false

Push-Location $repoRoot
try {
    Write-Host 'Installing a clean database for the concurrency test...'
    Write-Host 'WARNING: sql/install.sql drops and recreates only tourism_crm.'
    $install = Invoke-MySqlFile -RelativePath 'sql/install.sql'
    if ($install.ExitCode -ne 0) {
        throw "Clean installation failed: $($install.Output)"
    }
    $databaseInstalled = $true

    $sessionASql = [IO.Path]::GetTempFileName()
    $sessionBSql = [IO.Path]::GetTempFileName()
    $sessionAOut = [IO.Path]::GetTempFileName()
    $sessionAErr = [IO.Path]::GetTempFileName()
    $sessionBOut = [IO.Path]::GetTempFileName()
    $sessionBErr = [IO.Path]::GetTempFileName()
    $temporaryFiles += @(
        $sessionASql, $sessionBSql,
        $sessionAOut, $sessionAErr,
        $sessionBOut, $sessionBErr
    )

    @'
USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-10', 12000.00, 'TRY', 'Concurrency Test', 'CONCURRENT-A');
SELECT GET_LOCK('tourism_crm_concurrency_gate', 0);
DO SLEEP(5);
COMMIT;
SELECT RELEASE_LOCK('tourism_crm_concurrency_gate');
'@ | Set-Content -LiteralPath $sessionASql -Encoding utf8

    @'
USE tourism_crm;
START TRANSACTION;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-10', 12000.00, 'TRY', 'Concurrency Test', 'CONCURRENT-B');
COMMIT;
'@ | Set-Content -LiteralPath $sessionBSql -Encoding utf8

    $sessionAPath = $sessionASql.Replace('\', '/')
    $sessionBPath = $sessionBSql.Replace('\', '/')
    $sessionAArguments = ($connectionArgs + @(
        '"--execute=source ' + $sessionAPath + '"'
    )) -join ' '

    $sessionBArguments = ($connectionArgs + @(
        '"--execute=source ' + $sessionBPath + '"'
    )) -join ' '

    $sessionA = Start-Process -FilePath $mysqlExe `
        -ArgumentList $sessionAArguments `
        -RedirectStandardOutput $sessionAOut `
        -RedirectStandardError $sessionAErr `
        -WindowStyle Hidden `
        -PassThru

    $sessionAReady = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Milliseconds 200
        $lockOwner = Invoke-MySqlCommand -Sql `
            "SELECT IS_USED_LOCK('tourism_crm_concurrency_gate');"
        if ($lockOwner.ExitCode -eq 0 -and $lockOwner.Output -match '^\d+$') {
            $sessionAReady = $true
            break
        }
        if ($sessionA.HasExited) {
            break
        }
    }

    if (-not $sessionAReady) {
        $aError = Get-Content -LiteralPath $sessionAErr -Raw
        throw "Session A did not reach its controlled lock point. $aError"
    }

    $timer = [Diagnostics.Stopwatch]::StartNew()
    $sessionB = Start-Process -FilePath $mysqlExe `
        -ArgumentList $sessionBArguments `
        -RedirectStandardOutput $sessionBOut `
        -RedirectStandardError $sessionBErr `
        -WindowStyle Hidden `
        -PassThru

    if (-not $sessionA.WaitForExit(15000)) {
        throw 'Session A timed out.'
    }
    if (-not $sessionB.WaitForExit(15000)) {
        throw 'Session B timed out.'
    }
    $timer.Stop()

    $aStdout = Get-Content -LiteralPath $sessionAOut -Raw
    $aStderr = Get-Content -LiteralPath $sessionAErr -Raw
    $bStdout = Get-Content -LiteralPath $sessionBOut -Raw
    $bStderr = Get-Content -LiteralPath $sessionBErr -Raw

    if ($sessionA.ExitCode -ne 0) {
        throw "Session A failed unexpectedly. $aStdout $aStderr"
    }
    if ($sessionB.ExitCode -eq 0) {
        throw "Session B unexpectedly succeeded. $bStdout"
    }
    if ($bStderr -notmatch [regex]::Escape(
        'Payment rejected: amount exceeds remaining balance.'
    )) {
        throw "Session B failed for the wrong reason. $bStderr"
    }
    if ($timer.ElapsedMilliseconds -lt 3000) {
        throw "Session B did not wait for Session A's booking lock. Elapsed: $($timer.ElapsedMilliseconds) ms"
    }

    $state = Invoke-MySqlCommand -Sql @'
SELECT
  (SELECT COUNT(*) FROM tourism_crm.Payment WHERE booking_id = 4),
  (SELECT COALESCE(SUM(amount), 0) FROM tourism_crm.Payment WHERE booking_id = 4),
  tourism_crm.fn_remaining_balance(4),
  (SELECT payment_status FROM tourism_crm.Booking WHERE booking_id = 4);
'@

    if ($state.ExitCode -ne 0 -or
        $state.Output -ne "1`t12000.00`t7400.00`tPartially Paid") {
        throw "Unexpected post-concurrency state: $($state.Output)"
    }

    Write-Host 'PASS: Session A committed a TRY 12,000.00 payment.'
    Write-Host 'PASS: Session B waited on the booking row and was rejected as an overpayment.'
    Write-Host "PASS: Session B elapsed time was $($timer.ElapsedMilliseconds) ms."
    Write-Host 'PASS: Final balance was TRY 7,400.00 with one committed payment.'
}
finally {
    if ($sessionA -and -not $sessionA.HasExited) {
        Stop-Process -Id $sessionA.Id -Force
    }
    if ($sessionB -and -not $sessionB.HasExited) {
        Stop-Process -Id $sessionB.Id -Force
    }

    if ($databaseInstalled) {
        $restore = Invoke-MySqlFile -RelativePath 'sql/install.sql'
        if ($restore.ExitCode -ne 0) {
            Write-Warning "Could not restore clean seed state: $($restore.Output)"
        }
    }

    foreach ($file in $temporaryFiles) {
        Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue
    }

    Pop-Location
}
