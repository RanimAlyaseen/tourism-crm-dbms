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
$sessionB = $null
$databaseInstalled = $false

Push-Location $repoRoot
try {
    Write-Host 'Installing a clean database for the stale-snapshot test...'
    Write-Host 'WARNING: sql/install.sql drops and recreates only tourism_crm.'
    $install = Invoke-MySqlFile -RelativePath 'sql/install.sql'
    if ($install.ExitCode -ne 0) {
        throw "Clean installation failed: $($install.Output)"
    }
    $databaseInstalled = $true

    $sessionBSql = [IO.Path]::GetTempFileName()
    $sessionBOut = [IO.Path]::GetTempFileName()
    $sessionBErr = [IO.Path]::GetTempFileName()
    $temporaryFiles += @($sessionBSql, $sessionBOut, $sessionBErr)

    @'
USE tourism_crm;
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;
SELECT COUNT(*) FROM Payment WHERE booking_id = 4;
SELECT GET_LOCK('tourism_crm_stale_snapshot_ready', 0);
DO SLEEP(5);
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-11', 10000.00, 'TRY', 'Stale Snapshot Test', 'STALE-B');
COMMIT;
SELECT RELEASE_LOCK('tourism_crm_stale_snapshot_ready');
'@ | Set-Content -LiteralPath $sessionBSql -Encoding utf8

    $sessionBPath = $sessionBSql.Replace('\', '/')
    $sessionBArguments = ($connectionArgs + @(
        '--batch',
        '--skip-column-names',
        '"--execute=source ' + $sessionBPath + '"'
    )) -join ' '

    $sessionB = Start-Process -FilePath $mysqlExe `
        -ArgumentList $sessionBArguments `
        -RedirectStandardOutput $sessionBOut `
        -RedirectStandardError $sessionBErr `
        -WindowStyle Hidden `
        -PassThru

    $sessionBReady = $false
    for ($attempt = 0; $attempt -lt 30; $attempt++) {
        Start-Sleep -Milliseconds 200
        $lockOwner = Invoke-MySqlCommand -Sql `
            "SELECT IS_USED_LOCK('tourism_crm_stale_snapshot_ready');"
        if ($lockOwner.ExitCode -eq 0 -and $lockOwner.Output -match '^\d+$') {
            $sessionBReady = $true
            break
        }
        if ($sessionB.HasExited) {
            break
        }
    }

    if (-not $sessionBReady) {
        $bError = Get-Content -LiteralPath $sessionBErr -Raw
        throw "Session B did not establish its snapshot. $bError"
    }

    $sessionA = Invoke-MySqlCommand -Sql @'
USE tourism_crm;
INSERT INTO Payment
  (booking_id, payment_date, amount, currency, method, reference)
VALUES
  (4, '2025-03-11', 12000.00, 'TRY', 'Stale Snapshot Test', 'STALE-A');
'@

    if ($sessionA.ExitCode -ne 0) {
        throw "Session A failed unexpectedly. $($sessionA.Output)"
    }

    if (-not $sessionB.WaitForExit(15000)) {
        throw 'Session B timed out.'
    }

    $bStdout = Get-Content -LiteralPath $sessionBOut -Raw
    $bStderr = Get-Content -LiteralPath $sessionBErr -Raw

    if ($bStdout -notmatch '(?m)^0\r?$') {
        throw "Session B did not establish an empty pre-commit snapshot. $bStdout"
    }
    if ($sessionB.ExitCode -eq 0) {
        throw "Session B unexpectedly succeeded. $bStdout"
    }
    if ($bStderr -notmatch [regex]::Escape(
        'Payment rejected: amount exceeds remaining balance.'
    )) {
        throw "Session B failed for the wrong reason. $bStderr"
    }

    $state = Invoke-MySqlCommand -Sql @'
SELECT
  (SELECT COUNT(*) FROM tourism_crm.Payment WHERE booking_id = 4),
  (SELECT COALESCE(SUM(amount), 0) FROM tourism_crm.Payment WHERE booking_id = 4),
  (SELECT paid_amount_try FROM tourism_crm.Booking WHERE booking_id = 4),
  tourism_crm.fn_remaining_balance(4),
  (SELECT payment_status FROM tourism_crm.Booking WHERE booking_id = 4);
'@

    if ($state.ExitCode -ne 0 -or
        $state.Output -ne "1`t12000.00`t12000.00`t7400.00`tPartially Paid") {
        throw "Unexpected post-test state: $($state.Output)"
    }

    Write-Host 'PASS: Session B established a zero-payment REPEATABLE READ snapshot.'
    Write-Host 'PASS: Session A then committed a TRY 12,000.00 payment.'
    Write-Host 'PASS: Session B read the current locked booking balance and rejected TRY 10,000.00.'
    Write-Host 'PASS: Payment rows and the booking accumulator both equal TRY 12,000.00.'
}
finally {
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
