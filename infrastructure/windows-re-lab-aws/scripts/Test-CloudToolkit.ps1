$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
if ($env:GITHUB_ACTIONS -ne 'true' -or -not $env:RUNNER_TEMP) { throw 'Run only in the hosted cloud validation workflow.' }
foreach ($name in @('AWS_ACCESS_KEY_ID','AWS_SECRET_ACCESS_KEY','AWS_SESSION_TOKEN','AWS_WEB_IDENTITY_TOKEN_FILE','AWS_ROLE_ARN','AWS_CONTAINER_CREDENTIALS_FULL_URI','AWS_CONTAINER_CREDENTIALS_RELATIVE_URI')) {
    if ([Environment]::GetEnvironmentVariable($name)) { throw "Unexpected AWS credential source: $name" }
}
$work = Join-Path $env:RUNNER_TEMP 'peos-aws-toolkit'
New-Item -ItemType Directory -Path $work -Force | Out-Null
$env:AWS_CONFIG_FILE = Join-Path $work 'config'
$env:AWS_SHARED_CREDENTIALS_FILE = Join-Path $work 'credentials'
$env:AWS_EC2_METADATA_DISABLED = 'true'
$env:AWS_PAGER = ''
$env:AWS_CLI_AUTO_PROMPT = 'off'
$env:AWS_PROFILE = 'peos-winre'
$env:AWS_MCP_PROXY_PROFILES = 'peos-winre'
New-Item -ItemType File -Path $env:AWS_SHARED_CREDENTIALS_FILE -Force | Out-Null
function Invoke-Checked([string]$Command, [string[]]$Arguments) {
    & $Command @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Command failed: exit $LASTEXITCODE" }
}
$cli = Get-Command aws.exe -ErrorAction SilentlyContinue
$usable = $false
if ($cli) {
    & $cli.Source --version
    if ($LASTEXITCODE -eq 0) {
        & $cli.Source agent-toolkit list-available-skills --generate-cli-skeleton input --region us-east-1 --no-sign-request --no-cli-pager
        $usable = $LASTEXITCODE -eq 0
    }
}
if (-not $usable) {
    $msi = Join-Path $work 'AWSCLIV2.msi'
    Invoke-WebRequest -Uri 'https://awscli.amazonaws.com/AWSCLIV2.msi' -OutFile $msi
    $signature = Get-AuthenticodeSignature -LiteralPath $msi
    if ($signature.Status -ne 'Valid' -or $signature.SignerCertificate.Subject -notmatch 'Amazon Web Services') { throw 'AWS CLI MSI signature verification failed.' }
    $args = '/i "' + $msi + '" /qn /norestart'
    $proc = Start-Process msiexec.exe -ArgumentList $args -Wait -PassThru
    if ($proc.ExitCode -notin @(0,3010)) { throw "MSI exit $($proc.ExitCode)" }
    $cliPath = Join-Path $env:ProgramFiles 'Amazon\AWSCLIV2\aws.exe'
} else {
    $cliPath = $cli.Source
}
Invoke-Checked $cliPath @('--version')
Invoke-Checked $cliPath @('configure','set','region','us-east-2','--profile','peos-winre')
Invoke-Checked $cliPath @('agent-toolkit','list-available-skills','--generate-cli-skeleton','input','--region','us-east-1','--profile','peos-winre','--no-sign-request','--no-cli-pager')
if (Get-Content -LiteralPath $env:AWS_SHARED_CREDENTIALS_FILE -Raw) { throw 'Unexpected credential file content.' }

$uvx = Get-Command uvx.exe -ErrorAction SilentlyContinue
if (-not $uvx) {
    Invoke-Checked 'python' @('-m','pip','install','--disable-pip-version-check','uv==0.9.18')
    $uvx = Get-Command uvx.exe -ErrorAction Stop
}
Invoke-Checked $uvx.Source @('--version')
# No endpoint is contacted by the help command; no authenticated session is opened.
Invoke-Checked $uvx.Source @('mcp-proxy-for-aws-cli@2.0.1','--help')

$root = Split-Path -Parent $PSScriptRoot
$lock = Get-Content (Join-Path $root 'config/toolkit-source-lock.json') -Raw | ConvertFrom-Json
if ($lock.repository -ne 'aws/agent-toolkit-for-aws' -or $lock.commit -notmatch '^[a-f0-9]{40}$') { throw 'Invalid upstream lock.' }
foreach ($entry in $lock.files.PSObject.Properties) {
    if ($entry.Name -notmatch '^[a-zA-Z0-9_./-]+$' -or $entry.Name -match '\.\.') { throw 'Unsafe source path.' }
    $dest = Join-Path $work ($entry.Name.Replace('/','_'))
    $url = "https://raw.githubusercontent.com/$($lock.repository)/$($lock.commit)/$($entry.Name)"
    Invoke-WebRequest -Uri $url -OutFile $dest
    $actual = (& git hash-object --no-filters $dest).Trim()
    if ($LASTEXITCODE -ne 0 -or $actual -ne $entry.Value) { throw "Upstream source hash mismatch: $($entry.Name)" }
    Write-Output "PASS source $($entry.Name): $actual"
}
Write-Output 'PASS_CLOUD_TOOLKIT_PREFLIGHT: CLI command schema, named credential-free profile, proxy help, upstream source custody.'
Write-Output 'BLOCKED_AUTH: no STS, authenticated catalog, MCP session, AWS provisioning or local computer access.'
