[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^i-[0-9a-f]{8,17}$')]
    [string]$BastionInstanceId,

    [Parameter(Mandatory = $true)]
    [ValidateRange(1024, 65535)]
    [int]$LocalPort,

    [Parameter(Mandatory = $true)]
    [ValidateRange(1024, 65535)]
    [int]$BastionLoopbackPort,

    [string]$Region = 'eu-west-3'
)

$ErrorActionPreference = 'Stop'
$awsCommand = Get-Command aws -ErrorAction Stop
$pluginCommand = Get-Command session-manager-plugin -ErrorAction SilentlyContinue
if (-not $pluginCommand) {
    throw 'AWS Session Manager plugin is required locally. Install it using the official AWS Windows installer before forwarding.'
}

$parameters = @{
    portNumber       = @([string]$BastionLoopbackPort)
    localPortNumber  = @([string]$LocalPort)
} | ConvertTo-Json -Compress

& $awsCommand.Source ssm start-session `
    --target $BastionInstanceId `
    --document-name AWS-StartPortForwardingSession `
    --parameters $parameters `
    --region $Region
exit $LASTEXITCODE
