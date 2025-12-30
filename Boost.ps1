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
# KeyAuth Config - เปลี่ยนค่าตรงนี้ให้ตรงกับของคุณ
# =========================
$app = "Punpunn2524's Application"
$owner = "cnnleFSDC6"
$secret = "c57ae7ae06958426c9e907e953a796a236915b4b4b0422f3219843feb2541286"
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

# =========================
# Menu Options (Install / Cleaner)
# =========================
Write-Host "`nChoose an option:"
Write-Host "1. Install"
Write-Host "2. Cleaner"
$choice = Read-Host ">"

if ($choice -eq "1") {
    # — (ใส่โค้ด Install ของคุณเหมือนเดิม) —
    Write-Host "Install completed. Restart to apply changes." -ForegroundColor Green
    exit
}

if ($choice -eq "2") {
    # — (ใส่โค้ด Cleaner ของคุณเหมือนเดิม) —
    Write-Host "Cleaner completed. Restart to apply changes." -ForegroundColor Green
    exit
}

Write-Host "Invalid choice." -ForegroundColor Red
exit
