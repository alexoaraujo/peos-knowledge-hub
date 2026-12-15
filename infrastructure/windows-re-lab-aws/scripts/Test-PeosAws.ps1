#requires -Version 5.1
[CmdletBinding()]
param()
$ErrorActionPreference = 'Stop'
if ($env:OS -ne 'Windows_NT') { throw 'Windows required.' }
$profileName = 'peos-winre'
$region = 'us-east-2'
$serviceRegion = 'us-east-1'
$report = [ordered]@{profile=$profileName; region=$region; mode='FREE_ONLY/PLAN_ONLY'; sts='PENDING'; plan='UNKNOWN'; usage='UNKNOWN'; catalog='PENDING'; mcp='UNVERIFIED'; deploy=$false}
$file = Join-Path $env:LOCALAPPDATA ('PEOS-AWS-' + [guid]::NewGuid().ToString() + '.json')
function Invoke-PeosRead([string[]]$CommandLine) {
    $result = & $aws @CommandLine --profile $profileName --output json --no-cli-pager 2>$null
    if ($LASTEXITCODE -ne 0 -or !$result) { throw "AWS read failed: $($CommandLine[1])" }
    return ($result -join "\n" | ConvertFrom-Json)
}
try {
    foreach ($item in Get-ChildItem Env:) {
        if ($item.Name -match '^AWS_(ACCESS_KEY_ID|SECRET_ACCESS_KEY|SESSION_TOKEN|ENDPOINT_URL.*|WEB_IDENTITY_TOKEN_FILE|ROLE_ARN|CONFIG_FILE|SHARED_CREDENTIALS_FILE)$') {
            throw "Use a clean shell without $($item.Name)."
        }
    }
    $env:AWS_IGNORE_CONFIGURED_ENDPOINT_URLS='true'
    $env:AWS_EC2_METADATA_DISABLED='true'
    $env:AWS_CLI_AUTO_PROMPT='off'
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    $null = Invoke-WebRequest -UseBasicParsing -Method Head -Uri 'https://awscli.amazonaws.com/AWSCLIV2.msi'
    if (!(Get-Command uv.exe -ErrorAction SilentlyContinue)) {
        $install = Invoke-RestMethod 'https://astral.sh/uv/install.ps1'
        & ([scriptblock]::Create($install))
        $env:Path = "$HOME\.local\bin;$env:Path"
    }
    uv.exe --version
    if ($LASTEXITCODE) { throw 'uv failed' }
    $cli = Get-Command aws.exe -ErrorAction SilentlyContinue
    if (!$cli -or (& $cli.Source --version) -notmatch '^aws-cli/2\.') {
        $msi = Join-Path $env:TEMP ("AWS-" + [guid]::NewGuid().ToString() + ".msi")
        try {
            Invoke-WebRequest -UseBasicParsing -Uri 'https://awscli.amazonaws.com/AWSCLIV2.msi' -OutFile $msi
            $sig = Get-AuthenticodeSignature $msi
            if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'Amazon Web Services') { throw 'Invalid AWS MSI signature' }
            $proc = Start-Process msiexec.exe -ArgumentList "/i ""$msi"" /passive /norestart" -Wait -PassThru
            if ($proc.ExitCode) { throw "MSI exit $($proc.ExitCode)" }
        } finally { Remove-Item -LiteralPath $msi -ErrorAction SilentlyContinue }
        $env:Path = "$env:ProgramFiles\Amazon\AWSCLIV2;$env:Path"
    }
    $aws = (Get-Command aws.exe).Source
    $report.cli = & $aws --version
    if ($report.cli -notmatch '^aws-cli/2\.') { throw 'AWS CLI v2 required' }
    foreach ($key in 'aws_access_key_id','credential_process','role_arn','sso_session','sso_start_url','endpoint_url','services') {
        $existing = & $aws configure get $key --profile $profileName
        if ($existing -or $LASTEXITCODE -gt 1) { throw "Profile conflict: $key" }
    }
    & $aws configure set region $region --profile $profileName
    if ($LASTEXITCODE) { throw 'Region configuration failed' }
    & $aws login --region $region --profile $profileName
    if ($LASTEXITCODE) { throw 'Login failed' }
    $identity = Invoke-PeosRead @('sts','get-caller-identity','--region',$region)
    if (!$identity.Account -or !$identity.Arn -or !$identity.UserId) { throw 'Incomplete identity' }
    $report.sts = 'PASS'
    $plan = Invoke-PeosRead @('freetier','get-account-plan-state','--region',$serviceRegion)
    if ($plan.accountPlanType -ne 'FREE' -or $plan.accountPlanStatus -ne 'ACTIVE') {
        $report.plan = 'BLOCKED'
        throw 'Active FREE plan not confirmed'
    }
    $report.plan = 'FREE_ACTIVE'
    $plan | Select-Object accountPlanExpirationDate,accountPlanRemainingCredits | Out-Host
    $usage = Invoke-PeosRead @('freetier','get-free-tier-usage','--region',$serviceRegion)
    if ($null -eq $usage.freeTierUsages) { throw 'Missing usage data' }
    $report.usage = $usage.freeTierUsages.Count
    $usage.freeTierUsages | Format-Table service,region,actualUsageAmount,forecastedUsageAmount,limit,unit | Out-Host
    $catalog = Invoke-PeosRead @('agent-toolkit','list-available-skills','--region',$serviceRegion)
    if (!$catalog) { throw 'Empty catalog response' }
    $report.catalog = 'API_OK'
    Write-Host 'Remote catalog reachable. ChatGPT Work OAuth and installed skills remain unverified.'
} finally {
    $report.utc = [datetime]::UtcNow.ToString('o')
    $report | ConvertTo-Json | Set-Content -LiteralPath $file -Encoding UTF8
    Write-Host "Local checkpoint: $file"
}
