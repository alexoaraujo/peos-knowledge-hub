$ErrorActionPreference = "Stop"
$requiredServices = @("RdAgent", "WindowsAzureTelemetryService", "WindowsAzureGuestAgent")

foreach ($serviceName in $requiredServices) {
    $service = Get-Service -Name $serviceName -ErrorAction SilentlyContinue
    if ($null -ne $service) {
        $deadline = (Get-Date).AddMinutes(10)
        do {
            $service = Get-Service -Name $serviceName
            if ($service.Status -eq "Running") { break }
            Start-Sleep -Seconds 5
        } while ((Get-Date) -lt $deadline)
        if ($service.Status -ne "Running") { throw "Azure Guest Agent $serviceName did not reach Running state." }
    }
}

$sysprep = Join-Path $env:SystemRoot "System32\Sysprep\Sysprep.exe"
& $sysprep /oobe /generalize /quiet /quit /mode:vm
while ($true) {
    $state = (Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Setup\State").ImageState
    if ($state -eq "IMAGE_STATE_GENERALIZE_RESEAL_TO_OOBE") { break }
    Start-Sleep -Seconds 10
}
