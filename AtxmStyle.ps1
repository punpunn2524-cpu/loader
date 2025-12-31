# =========================
# Admin check
# =========================
$w = [Security.Principal.WindowsIdentity]::GetCurrent()
$p = New-Object Security.Principal.WindowsPrincipal($w)
if (-not $p.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator)) {
    Write-Host "Please run this script as Administrator." -ForegroundColor Red
    exit
}

# =========================
# KeyAuth Config
# =========================
$app = "AtxmStyle2"
$owner = "PEt1tRvOJU"
$secret = "b830ef6390ecacad66f89a78a1342cb4f0f092390df5db810dd4f57327f196d4"
$version = "1.0"
$api_url = "https://keyauth.win/api/1.3/"

function Invoke-KeyAuth {
    param($body)
    try {
        return Invoke-RestMethod -Uri $api_url -Method Post -Body $body
    } catch {
        Write-Host "Failed to connect to KeyAuth server." -ForegroundColor Red
        return $null
    }
}

# =========================
# STEP 1: Initialize session
# =========================
$responseInit = Invoke-KeyAuth @{
    type    = "init"
    name    = $app
    ownerid = $owner
    secret  = $secret
    version = $version
}

if ($responseInit -eq $null -or -not $responseInit.success) {
    Write-Host "Failed to start session with KeyAuth." -ForegroundColor Red
    exit
}

$sessionid = $responseInit.sessionid
Write-Host "Session initialized." -ForegroundColor Green

# =========================
# STEP 2: Ask License Key and validate
# =========================
do {
    $key = Read-Host "Enter License Key"
    $key = $key.Trim()

    if ([string]::IsNullOrEmpty($key)) {
        Write-Host "License Key cannot be empty." -ForegroundColor Red
        continue
    }

    $response = Invoke-KeyAuth @{
        type      = "license"
        sessionid = $sessionid
        key       = $key
        name      = $app
        ownerid   = $owner
        version   = $version
    }

    if ($response -eq $null) {
        Write-Host "No response from KeyAuth." -ForegroundColor Red
        continue
    }

    if ($response.success -eq $true) {
        Write-Host "✅ License Authorized!" -ForegroundColor Green
        break
    } else {
        Write-Host "❌ License invalid or expired." -ForegroundColor Red
        if ($response.message) {
            Write-Host "Server says: $($response.message)" -ForegroundColor Yellow
        }
    }
} while ($true)

# ===== 1) POWER PLAN / CPU =====
Write-Host "Setting Ultimate Performance & CPU tweaks..."
$Ultimate = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"
powercfg /duplicatescheme $Ultimate
powercfg /setactive $Ultimate
powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR CPMINCORES 100
powercfg -setacvalueindex SCHEME_CURRENT SUB_PROCESSOR CPMAXCORES 100
powercfg -setactive SCHEME_CURRENT

# ===== 2) VISUAL EFFECTS / GPU =====
Write-Host "Disabling visual effects & optimizing GPU..."
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 2 -ErrorAction SilentlyContinue
Set-ItemProperty -Path "HKCU:\Control Panel\Desktop" -Name "VisualFXSetting" -Value 2 -ErrorAction SilentlyContinue
Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize" -Name "EnableTransparency" -Value 0
Set-ItemProperty -Path "HKCU:\Software\Microsoft\DirectX" -Name "FullscreenExclusive" -Value 1 -Force -ErrorAction SilentlyContinue

# ===== 3) DISABLE NON-ESSENTIAL SERVICES =====
Write-Host "Stopping non-essential background services..."
$servicesToDisable = @("DiagTrack","WSearch","SysMain","WMPNetworkSvc","XblAuthManager","XboxGipSvc","XboxNetApiSvc")
foreach ($svc in $servicesToDisable) {
    Stop-Service $svc -Force -ErrorAction SilentlyContinue
    Set-Service $svc -StartupType Disabled -ErrorAction SilentlyContinue
}

# ===== 4) NETWORK / INPUT LAG =====
Write-Host "Optimizing network & input..."
$interfaces = Get-NetAdapter | Where-Object {$_.Status -eq "Up"}
foreach ($iface in $interfaces) {
    Set-NetAdapterAdvancedProperty -Name $iface.Name -DisplayName "Jumbo Packet" -DisplayValue "9014 Bytes" -NoRestart -ErrorAction SilentlyContinue
}
$tcpInterfaces = Get-ChildItem "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces"
foreach ($iface in $tcpInterfaces) {
    New-ItemProperty -Path $iface.PSPath -Name "TcpAckFrequency" -PropertyType DWord -Value 1 -Force -ErrorAction SilentlyContinue
    New-ItemProperty -Path $iface.PSPath -Name "TCPNoDelay" -PropertyType DWord -Value 1 -Force -ErrorAction SilentlyContinue
}

# ===== 5) MOUSE POLLING RATE BOOST =====
Write-Host "Boosting mouse polling rate..."
$mouseRegPath = "HKLM:\SYSTEM\CurrentControlSet\Enum\HID"
Get-ChildItem $mouseRegPath -Recurse | Where-Object { $_.Name -match "VID" } | ForEach-Object {
    New-ItemProperty -Path $_.PSPath -Name "PollingRate" -Value 1000 -PropertyType DWord -Force -ErrorAction SilentlyContinue
}

# ===== 6) GAME MODE / DVR =====
Write-Host "Enabling Game Mode & disabling DVR..."
Set-ItemProperty -Path "HKCU:\Software\Microsoft\GameBar" -Name "AllowAutoGameMode" -Value 1 -ErrorAction SilentlyContinue
Set-ItemProperty -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_FSEBehaviorMode" -Value 2 -ErrorAction SilentlyContinue

# ===== 7) WINDOWS UPDATE / NOTIFICATIONS =====
Write-Host "Disabling Windows Update & notifications..."
Set-Service -Name "wuauserv" -StartupType Disabled -ErrorAction SilentlyContinue
Stop-Service -Name "wuauserv" -ErrorAction SilentlyContinue
New-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\PushNotifications" -Name "NoToastApplicationNotification" -Value 1 -Force -ErrorAction SilentlyContinue

Write-Host "`n✅ All FiveM Ultimate Tweaks applied with KeyAuth lock!"
