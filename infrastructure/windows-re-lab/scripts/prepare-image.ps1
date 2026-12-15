$ErrorActionPreference = "Stop"
$logRoot = "C:\ProgramData\WindowsReLab\Logs"
New-Item -Path $logRoot -ItemType Directory -Force | Out-Null
Start-Transcript -Path (Join-Path $logRoot "prepare-image.log") -Append

try {
    $bastionCidr = $env:BASTION_SUBNET_CIDR
    if ([string]::IsNullOrWhiteSpace($bastionCidr)) { $bastionCidr = "10.42.0.0/26" }

    Set-NetFirewallProfile -Profile Domain,Private,Public -Enabled True -DefaultInboundAction Block -DefaultOutboundAction Allow

    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server" -Name "fDenyTSConnections" -Value 0
    Set-ItemProperty -Path "HKLM:\SYSTEM\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp" -Name "UserAuthentication" -Value 1
    $rule = "Windows RE Lab - RDP from Azure Bastion only"
    Get-NetFirewallRule -DisplayName $rule -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    New-NetFirewallRule -DisplayName $rule -Direction Inbound -Action Allow -Protocol TCP -LocalPort 3389 -RemoteAddress $bastionCidr -Profile Any | Out-Null

    if (Get-Command Set-SmbServerConfiguration -ErrorAction SilentlyContinue) {
        Set-SmbServerConfiguration -EnableSMB1Protocol $false -Force
    }
    if (Get-Command Set-MpPreference -ErrorAction SilentlyContinue) {
        Set-MpPreference -DisableRealtimeMonitoring $false
    }

    $scriptBlockPath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"
    New-Item -Path $scriptBlockPath -Force | Out-Null
    New-ItemProperty -Path $scriptBlockPath -Name "EnableScriptBlockLogging" -PropertyType DWord -Value 1 -Force | Out-Null

    $modulePath = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ModuleLogging"
    New-Item -Path $modulePath -Force | Out-Null
    New-ItemProperty -Path $modulePath -Name "EnableModuleLogging" -PropertyType DWord -Value 1 -Force | Out-Null
    $moduleNamesPath = Join-Path $modulePath "ModuleNames"
    New-Item -Path $moduleNamesPath -Force | Out-Null
    New-ItemProperty -Path $moduleNamesPath -Name "*" -PropertyType String -Value "*" -Force | Out-Null

    New-Item -Path "C:\WindowsRELab\Evidence" -ItemType Directory -Force | Out-Null
}
finally {
    Stop-Transcript
}
