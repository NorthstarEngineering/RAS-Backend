#requires -Version 7.0
<#
Creates a FULL local PostgreSQL backup outside the repository, exports a
schema-only SQL snapshot into the repository, and pushes only that schema
snapshot to a dedicated branch. Database rows and secrets are never committed.
Set RAS_DATABASE_URL securely before running.
#>
[CmdletBinding()]
param(
    [string]$DatabaseUrl = $env:RAS_DATABASE_URL,
    [string]$Branch = ("chore/db-schema-snapshot-" + (Get-Date -Format "yyyyMMdd-HHmmss")),
    [string]$BackupDirectory = (Join-Path $env:USERPROFILE "Documents\RAS-Database-Backups")
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Require-Command([string]$Name) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' was not found. Install PostgreSQL client tools and Git."
    }
}

if ([string]::IsNullOrWhiteSpace($DatabaseUrl)) {
    throw "Set RAS_DATABASE_URL in this PowerShell session. Do not put credentials in this script or Git."
}
Require-Command "pg_dump"
Require-Command "git"

$repoRoot = (& git rev-parse --show-toplevel 2>$null)
if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($repoRoot)) {
    throw "Run this script from inside the RAS-Backend Git repository."
}
Set-Location $repoRoot

$remote = (& git remote get-url origin 2>$null)
if ($LASTEXITCODE -ne 0 -or $remote -notmatch "github\.com[:/]NorthstarEngineering/RAS-Backend(\.git)?$") {
    throw "The origin remote is not NorthstarEngineering/RAS-Backend. Refusing to push."
}
if (& git status --porcelain) {
    throw "Working tree is not clean. Commit or stash existing changes first."
}

New-Item -ItemType Directory -Force -Path $BackupDirectory | Out-Null
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$fullBackup = Join-Path $BackupDirectory "restaurant_db-$stamp.dump"
$schemaDir = Join-Path $repoRoot "database/schema-snapshot"
$schemaFile = Join-Path $schemaDir "restaurant_db_schema.sql"
$tempSchema = "$schemaFile.tmp"

try {
    # Full database backup is stored in Documents, never inside the Git repository.
    & pg_dump --dbname="$DatabaseUrl" --format=custom --no-owner --no-privileges --file="$fullBackup"
    if ($LASTEXITCODE -ne 0) { throw "Full database backup failed." }
    if (-not (Test-Path $fullBackup) -or (Get-Item $fullBackup).Length -lt 100) {
        throw "Full backup is empty or unexpectedly small."
    }

    # Only this schema-only file is eligible for Git.
    New-Item -ItemType Directory -Force -Path $schemaDir | Out-Null
    & pg_dump --dbname="$DatabaseUrl" --schema-only --no-owner --no-privileges --format=plain --file="$tempSchema"
    if ($LASTEXITCODE -ne 0) { throw "Schema export failed." }
    if (-not (Test-Path $tempSchema) -or (Get-Item $tempSchema).Length -lt 100) {
        throw "Schema export is empty or unexpectedly small."
    }
    Move-Item -Force $tempSchema $schemaFile

    # Defensive check: a schema-only dump should contain no table-data statements.
    $dumpText = Get-Content -Path $schemaFile -Raw
    if ($dumpText -match "(?im)^COPY\s+.+\s+FROM\s+stdin;|^INSERT\s+INTO\s+") {
        throw "Row-data statements detected in schema export. Refusing to commit."
    }

    & git switch -c $Branch
    if ($LASTEXITCODE -ne 0) { throw "Could not create branch '$Branch'." }
    & git add -- "database/schema-snapshot/restaurant_db_schema.sql"
    if ($LASTEXITCODE -ne 0) { throw "git add failed." }
    & git commit -m "chore(database): add live PostgreSQL schema snapshot"
    if ($LASTEXITCODE -ne 0) { throw "git commit failed." }
    & git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "Push failed. Local branch '$Branch' and backup are preserved." }

    Write-Host ""
    Write-Host "Database backup created locally; schema snapshot pushed." -ForegroundColor Green
    Write-Host "Full backup (NOT committed): $fullBackup"
    Write-Host "Schema snapshot (committed): database/schema-snapshot/restaurant_db_schema.sql"
    Write-Host "Branch: $Branch"
    Write-Host "Open a pull request to merge the schema snapshot."
}
finally {
    if (Test-Path $tempSchema) { Remove-Item -Force $tempSchema }
}
