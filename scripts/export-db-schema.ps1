#requires -Version 7.0
<#
Exports the live RAS PostgreSQL schema (no table rows) and pushes that snapshot
to a dedicated Git branch. Full database contents are deliberately never
written to GitHub. Use RAS_DATABASE_URL from a secure environment variable.
#>
[CmdletBinding()]
param(
    [string]$DatabaseUrl = $env:RAS_DATABASE_URL,
    [string]$Branch = ("chore/db-schema-snapshot-" + (Get-Date -Format "yyyyMMdd-HHmmss"))
)

$ErrorActionPreference = "Stop"
Set-StrictMode -Version Latest

function Require-Command([string]$Name) {
    if (-not (Get-Command $Name -ErrorAction SilentlyContinue)) {
        throw "Required command '$Name' was not found. Install it and retry."
    }
}

if ([string]::IsNullOrWhiteSpace($DatabaseUrl)) {
    throw "Set RAS_DATABASE_URL in this PowerShell session. Do not put credentials in the script or command history."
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

$status = (& git status --porcelain)
if ($status) {
    throw "Working tree is not clean. Commit or stash existing changes before running this script."
}

$schemaDir = Join-Path $repoRoot "database/schema-snapshot"
New-Item -ItemType Directory -Force -Path $schemaDir | Out-Null
$schemaFile = Join-Path $schemaDir "restaurant_db_schema.sql"
$tempFile = "$schemaFile.tmp"

try {
    & pg_dump --dbname="$DatabaseUrl" --schema-only --no-owner --no-privileges --format=plain --file="$tempFile"
    if ($LASTEXITCODE -ne 0) { throw "pg_dump failed; no Git changes were made." }
    if (-not (Test-Path $tempFile) -or (Get-Item $tempFile).Length -lt 100) {
        throw "Schema export is empty or unexpectedly small."
    }
    Move-Item -Force $tempFile $schemaFile

    # The snapshot is structure-only. Ensure no common data-dump markers are present.
    $sample = Get-Content -Path $schemaFile -TotalCount 30 -Raw
    if ($sample -match "COPY public\.|INSERT INTO public\.") {
        throw "Unexpected row-data statements found. Refusing to commit."
    }

    & git switch -c $Branch
    if ($LASTEXITCODE -ne 0) { throw "Could not create branch '$Branch'." }

    & git add -- "database/schema-snapshot/restaurant_db_schema.sql"
    if ($LASTEXITCODE -ne 0) { throw "git add failed." }

    & git commit -m "chore(database): add live PostgreSQL schema snapshot"
    if ($LASTEXITCODE -ne 0) { throw "git commit failed." }

    & git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "Push failed. The local commit is preserved on branch '$Branch'." }

    Write-Host ""
    Write-Host "Schema-only snapshot pushed successfully." -ForegroundColor Green
    Write-Host "Branch: $Branch"
    Write-Host "File: database/schema-snapshot/restaurant_db_schema.sql"
    Write-Host "No table rows, passwords, Terraform state, or database backups were committed."
    Write-Host "Open a pull request to merge this branch."
}
finally {
    if (Test-Path $tempFile) { Remove-Item -Force $tempFile }
}
