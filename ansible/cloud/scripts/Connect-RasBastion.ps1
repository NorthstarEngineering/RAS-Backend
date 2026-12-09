[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^i-[0-9a-f]{8,17}$')]
    [string]$BastionInstanceId,

    [string]$Region = 'eu-west-3'
)

$ErrorActionPreference = 'Stop'
$awsCommand = Get-Command aws -ErrorAction Stop
$pluginCommand = Get-Command session-manager-plugin -ErrorAction SilentlyContinue
if (-not $pluginCommand) {
    throw 'AWS Session Manager plugin is required locally. Install it using the official AWS Windows installer before connecting.'
}

& $awsCommand.Source ssm start-session --target $BastionInstanceId --region $Region
exit $LASTEXITCODE
