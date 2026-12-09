[CmdletBinding()]
param(
    [switch]$Deploy
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$drive = $repoRoot.Substring(0, 1).ToLowerInvariant()
$repoRelativePath = $repoRoot.Substring(3).Replace('\', '/')
$repoWsl = "/mnt/$drive/$repoRelativePath"
$repoWin = $repoRoot.Replace('\', '/')
$playbookWsl = "$repoWsl/ansible/local/deploy.yml"

$arguments = @($playbookWsl, '--extra-vars', "repo_wsl=$repoWsl repo_win=$repoWin")
if ($Deploy) {
    $arguments += @('--extra-vars', 'deploy_local=true')
}

& wsl.exe -d Ubuntu -- ansible-playbook @arguments
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
