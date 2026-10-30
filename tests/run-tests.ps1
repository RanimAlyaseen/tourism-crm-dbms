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

if (-not (Get-Command $MySqlPath -ErrorAction SilentlyContinue)) {
    throw "MySQL client not found: $MySqlPath"
}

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

function Invoke-MySqlFile {
    param(
        [Parameter(Mandatory)]
        [string]$RelativePath
    )

    $sourcePath = $RelativePath.Replace('\', '/')
    $output = & $MySqlPath @connectionArgs --show-warnings --table `
        --execute="source $sourcePath" 2>&1

    return [pscustomobject]@{
        ExitCode = $LASTEXITCODE
        Output = ($output -join [Environment]::NewLine)
    }
}

Push-Location $repoRoot
try {
    Write-Host 'Installing a clean tourism_crm database...'
    Write-Host 'WARNING: sql/install.sql drops and recreates only tourism_crm.'

    $install = Invoke-MySqlFile -RelativePath 'sql/install.sql'
    Write-Host $install.Output
    if ($install.ExitCode -ne 0) {
        throw "Clean installation failed with exit code $($install.ExitCode)."
    }

    Write-Host 'Running positive smoke checks...'
    $positive = Invoke-MySqlFile -RelativePath 'tests/positive_checks.sql'
    Write-Host $positive.Output
    if ($positive.ExitCode -ne 0 -or $positive.Output -match 'FAIL') {
        throw 'One or more positive smoke checks failed.'
    }

    $negativeTests = @(
        [pscustomobject]@{
            Path = 'tests/negative_overpayment_insert.sql'
            Expected = 'Payment rejected: amount exceeds remaining balance.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_overpayment_update.sql'
            Expected = 'Payment rejected: amount exceeds remaining balance.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_zero_amount.sql'
            Expected = 'Payment rejected: amount must be positive.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_negative_amount.sql'
            Expected = 'Payment rejected: amount must be positive.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_foreign_key.sql'
            Expected = 'fk_payment_booking'
        },
        [pscustomobject]@{
            Path = 'tests/negative_review_mismatch.sql'
            Expected = 'fk_review_booking_customer'
        },
        [pscustomobject]@{
            Path = 'tests/negative_currency.sql'
            Expected = 'Payment rejected: booking totals are denominated in TRY.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_rating.sql'
            Expected = 'chk_review_rating'
        },
        [pscustomobject]@{
            Path = 'tests/negative_duplicate_reference.sql'
            Expected = 'uq_payment_reference'
        },
        [pscustomobject]@{
            Path = 'tests/negative_payment_reassignment.sql'
            Expected = 'Payment rejected: booking_id is immutable.'
        },
        [pscustomobject]@{
            Path = 'tests/negative_app_user_mapping.sql'
            Expected = 'chk_app_user_agent_mapping'
        },
        [pscustomobject]@{
            Path = 'tests/negative_booking_total_below_paid.sql'
            Expected = 'Booking update rejected: total cannot be below recorded payments.'
        }
    )

    $negativeFailures = @()
    foreach ($test in $negativeTests) {
        Write-Host "Running expected-failure check: $($test.Path)"
        $result = Invoke-MySqlFile -RelativePath $test.Path
        if ($result.ExitCode -eq 0) {
            $negativeFailures += "$($test.Path): invalid operation was accepted"
            Write-Host 'FAIL: invalid operation was accepted.'
        }
        elseif ($result.Output -notmatch [regex]::Escape($test.Expected)) {
            $negativeFailures += "$($test.Path): expected error not observed"
            Write-Host "FAIL: expected error text was not observed: $($test.Expected)"
            Write-Host $result.Output
        }
        else {
            Write-Host "PASS: rejected by the intended rule: $($test.Expected)"
            Write-Host $result.Output
        }
    }

    if ($negativeFailures.Count -gt 0) {
        throw "Expected-failure checks failed: $($negativeFailures -join '; ')"
    }

    Write-Host 'Verifying rollback and post-failure database state...'
    $postNegative = Invoke-MySqlFile -RelativePath 'tests/post_negative_state_checks.sql'
    Write-Host $postNegative.Output
    if ($postNegative.ExitCode -ne 0 -or $postNegative.Output -match 'FAIL') {
        throw 'Database state changed after one or more expected-failure tests.'
    }

    Write-Host 'All smoke tests passed.'
}
finally {
    Pop-Location
}
