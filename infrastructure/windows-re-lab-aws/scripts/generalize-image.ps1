$ErrorActionPreference = 'Stop'
$agent = Join-Path $env:ProgramFiles 'Amazon\EC2Launch\EC2Launch.exe'
if (-not (Test-Path $agent)) { throw 'EC2Launch v2 is required.' }
# No Windows credentials or binaries are added to the image.
# The temporary firewall exception is removed before generalization.
Get-NetFirewallRule -Name 'WinRELabBuildWinRM' -ErrorAction SilentlyContinue | Disable-NetFirewallRule
& $agent sysprep --shutdown=true
if ($LASTEXITCODE -ne 0) { throw "EC2Launch Sysprep failed: $LASTEXITCODE" }
