# ============================================================
#  PC Inventory Script
#  Collects this PC's specs and appends one row to inventory.csv
#  (inventory.csv lives in the same folder as this script: USB or network share)
#  Compatible with Windows PowerShell 5.1 (Windows 10/11)
# ============================================================

$ErrorActionPreference = 'SilentlyContinue'
$here    = $PSScriptRoot
$csvPath = Join-Path $here 'inventory.csv'
$tmpPath    = Join-Path $here 'inventory.tmp.csv'
$backupPath = Join-Path $here 'inventory.backup.csv'
$lastCenterFile = Join-Path $here 'last_center.txt'

function Ask-Choice($title, $options) {
    Write-Host ""
    Write-Host $title -ForegroundColor Cyan
    for ($i = 0; $i -lt $options.Count; $i++) { Write-Host ("  {0}) {1}" -f ($i + 1), $options[$i].en) }
    while ($true) {
        $c = Read-Host "Choose number"
        $n = 0
        if ([int]::TryParse($c, [ref]$n) -and $n -ge 1 -and $n -le $options.Count) { return $options[$n - 1] }
        Write-Host "Invalid choice, try again." -ForegroundColor Yellow
    }
}

Clear-Host
Write-Host "=============================================" -ForegroundColor Green
Write-Host "          PC INVENTORY - Collecting..."        -ForegroundColor Green
Write-Host "=============================================" -ForegroundColor Green

# ---------------- 1) Collect hardware / OS info ----------------
$cs   = Get-CimInstance Win32_ComputerSystem
$csp  = Get-CimInstance Win32_ComputerSystemProduct
$bios = Get-CimInstance Win32_BIOS
$os   = Get-CimInstance Win32_OperatingSystem
$cpu  = Get-CimInstance Win32_Processor | Select-Object -First 1

$pcName = $env:COMPUTERNAME
$manufacturer = ($cs.Manufacturer -replace '\s+', ' ').Trim()
# Lenovo keeps the friendly model name in "Version"
$model = $cs.Model
if ($manufacturer -match 'LENOVO' -and $csp.Version) { $model = "$($csp.Version) ($($cs.Model))" }
$serial = "$($bios.SerialNumber)".Trim()
# Generic/empty serials (custom-built PCs) must not count as duplicates
if ($serial -match '^(|0+|Default.*|To be filled.*|System Serial.*|None|N/A)$') { $serial = '' }

# Arabic Windows adds hidden direction marks (U+200E/U+200F...) - remove them
$osName = ($os.Caption -replace '[\u200E\u200F\u202A-\u202E\u2066-\u2069]', '' -replace 'Microsoft ', '').Trim()
$displayVer = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').DisplayVersion
if ($displayVer) { $osName = "$osName $displayVer" }

$cpuName = ($cpu.Name -replace '\(R\)|\(TM\)|CPU', '' -replace '\s+', ' ').Trim()
$ramGB = [math]::Round(((Get-CimInstance Win32_PhysicalMemory | Measure-Object Capacity -Sum).Sum) / 1GB)

# Disk (physical) type + size
$disks = Get-PhysicalDisk | Where-Object { $_.BusType -ne 'USB' }
$diskInfo = ($disks | ForEach-Object {
    $t = "$($_.MediaType)"
    if ($t -eq 'Unspecified' -or -not $t) { $t = 'Unknown' }
    "{0} {1}GB" -f $t, [math]::Round($_.Size / 1GB)
}) -join ' + '
if (-not $diskInfo) {
    # Fallback when Get-PhysicalDisk is not available
    $diskInfo = (Get-CimInstance Win32_DiskDrive | Where-Object { $_.InterfaceType -ne 'USB' } |
                 ForEach-Object { "{0}GB" -f [math]::Round($_.Size / 1GB) }) -join ' + '
}

# C: drive free space
$c = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$cFree  = [math]::Round($c.FreeSpace / 1GB, 1)
$cTotal = [math]::Round($c.Size / 1GB, 1)

# Windows activation (takes a few seconds)
Write-Host "Checking Windows activation, please wait..." -ForegroundColor DarkGray
$lic = Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL" |
       Where-Object { $_.Name -like 'Windows*' } | Select-Object -First 1
if ($lic -and $lic.LicenseStatus -eq 1) { $activation = 'مفعّل' } else { $activation = 'غير مفعّل' }

# Network (first active adapter)
$net = Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled = TRUE" |
       Where-Object { $_.DefaultIPGateway } | Select-Object -First 1
$ip  = ($net.IPAddress | Where-Object { $_ -match '^\d+\.\d+\.\d+\.\d+$' } | Select-Object -First 1)
$mac = $net.MACAddress
$connType = 'Ethernet'
$adapter = Get-CimInstance Win32_NetworkAdapter -Filter "Index = $($net.Index)"
if ($adapter.Name -match 'Wi-?Fi|Wireless|802\.11|WLAN') { $connType = 'Wi-Fi' }


# ---------------- 2) Show summary ----------------
Write-Host ""
Write-Host "Name        : $pcName"
Write-Host "Maker/Model : $manufacturer / $model"
Write-Host "Serial      : $serial"
Write-Host "OS          : $osName"
Write-Host "CPU         : $cpuName"
Write-Host "RAM         : $ramGB GB"
Write-Host "Disk        : $diskInfo   (C: free $cFree of $cTotal GB)"
Write-Host "Network     : $connType  $ip"
if ($activation -eq 'مفعّل') { Write-Host "Windows     : Activated" -ForegroundColor Green }
else { Write-Host "Windows     : NOT activated" -ForegroundColor Red }

# ---------------- 3) Ask the human parts ----------------
# Sites list comes from centers.txt (same folder), one per line:  EnglishName|ArabicName
# Keep centers.txt on your USB only - do not upload your real site names.
$centers = @()
$centersFile = Join-Path $here 'centers.txt'
if (Test-Path $centersFile) {
    Get-Content $centersFile -Encoding UTF8 | Where-Object { $_ -match '\|' } | ForEach-Object {
        $p = $_ -split '\|', 2
        $centers += @{ en = $p[0].Trim(); ar = $p[1].Trim() }
    }
}
$centers += @{ en = 'Other (type name)'; ar = '' }
# The Windows console cannot show Arabic right-to-left, so the screen shows
# English names while the CSV file keeps the Arabic names.
# last_center.txt stores:  EnglishName|ArabicName
$lastEn = ''; $lastAr = ''
if (Test-Path $lastCenterFile) {
    $parts = (Get-Content $lastCenterFile -Encoding UTF8 -Raw).Trim() -split '\|', 2
    if ($parts.Count -eq 2) { $lastEn = $parts[0]; $lastAr = $parts[1] }
}

$center = ''; $centerEn = ''
if ($lastAr) {
    Write-Host ""
    Write-Host "Last site used: $lastEn" -ForegroundColor Cyan
    $same = Read-Host "Same site? (Enter = yes / n = no)"
    if ($same -ne 'n') { $center = $lastAr; $centerEn = $lastEn }
}
if (-not $center) {
    $pick = Ask-Choice "Site:" $centers
    if ($pick.ar) { $center = $pick.ar; $centerEn = $pick.en }
    else {
        Write-Host "(Arabic may look reversed on screen, but it is saved correctly in the file)" -ForegroundColor DarkGray
        $center = Read-Host "Type site name"
        $centerEn = Read-Host "Type the same name in English (for the screen)"
        if (-not $centerEn) { $centerEn = 'Other site' }
    }
}
Set-Content -Path $lastCenterFile -Value "$centerEn|$center" -Encoding UTF8

$perfOptions = @(
    @{ en = 'Excellent'; ar = 'ممتاز' },
    @{ en = 'Very good'; ar = 'جيد جدا' },
    @{ en = 'Good';      ar = 'جيد' },
    @{ en = 'Fair';      ar = 'مقبول' },
    @{ en = 'Slow';      ar = 'بطيء' }
)
$perf = (Ask-Choice "Performance:" $perfOptions).ar

Write-Host ""
Write-Host "(Arabic may look reversed on screen, but it is saved correctly in the file)" -ForegroundColor DarkGray
$notes = Read-Host "Notes (optional, press Enter to skip)"

# ---------------- 4) Duplicate checks ----------------
$autoNotes = @()
if ($activation -ne 'مفعّل') { $autoNotes += 'الويندوز يحتاج تنشيط' }
if ($ramGB -lt 8)  { $autoNotes += 'رام أقل من 8 جيجا' }
if ($cFree -lt 15) { $autoNotes += 'مساحة C قليلة' }

$rows = @()
if (Test-Path $csvPath) {
    # Never continue with an empty list if the read fails: saving would erase the old rows
    try { $rows = @(Import-Csv $csvPath -Encoding UTF8 -ErrorAction Stop) }
    catch {
        Write-Host "Could not read inventory.csv (is it open in another program?). Nothing saved." -ForegroundColor Red
        Write-Host "Close it and run the script again." -ForegroundColor Red
        return
    }
}

$sameSerial = $rows | Where-Object { $_.'الرقم التسلسلي' -eq $serial -and $serial }
if ($sameSerial) {
    Write-Host ""
    Write-Host "This PC (same serial) is ALREADY in the file." -ForegroundColor Yellow
    $ans = Read-Host "Replace the old row? (y = replace / n = cancel)"
    if ($ans -ne 'y') { Write-Host "Cancelled. Nothing saved."; return }
    $rows = @($rows | Where-Object { $_.'الرقم التسلسلي' -ne $serial })
}
$sameName = $rows | Where-Object { $_.'اسم الجهاز' -eq $pcName }
if ($sameName) {
    Write-Host "WARNING: another PC with the same name exists!" -ForegroundColor Red
    $autoNotes += 'اسم الجهاز مكرر مع جهاز آخر'
}

if ($notes) { $autoNotes += $notes }
$allNotes = $autoNotes -join ' | '

# ---------------- 5) Save ----------------
$row = [PSCustomObject][ordered]@{
    'المركز'            = $center
    'اسم الجهاز'        = $pcName
    'الشركة'            = $manufacturer
    'الموديل'           = $model
    'الرقم التسلسلي'    = $serial
    'نظام التشغيل'      = $osName
    'تفعيل الويندوز'    = $activation
    'المعالج'           = $cpuName
    'الرام (GB)'        = $ramGB
    'القرص'             = $diskInfo
    'المساحة الفاضية C (GB)' = $cFree
    'الاتصال'           = $connType
    'IP'                = $ip
    'MAC'               = $mac
    'الأداء'            = $perf
    'الملاحظات'         = $allNotes
    'تاريخ الجرد'       = (Get-Date -Format 'yyyy-MM-dd HH:mm')
}

# Remove hidden Unicode format characters (direction marks etc.) from every value
foreach ($prop in $row.PSObject.Properties) {
    if ($prop.Value -is [string]) { $prop.Value = ($prop.Value -replace '\p{Cf}', '').Trim() }
}

$rows += $row
$saved = $false
for ($try = 1; $try -le 3 -and -not $saved; $try++) {
    try {
        # Write a temp file first, so unplugging the USB mid-write cannot damage inventory.csv
        $rows | Export-Csv -Path $tmpPath -NoTypeInformation -Encoding UTF8 -ErrorAction Stop
        if (Test-Path $csvPath) { Copy-Item $csvPath $backupPath -Force -ErrorAction Stop }
        Move-Item $tmpPath $csvPath -Force -ErrorAction Stop
        $saved = $true
    } catch {
        Write-Host "Could not write inventory.csv (is it open in Excel?). Close it and press Enter..." -ForegroundColor Red
        Read-Host | Out-Null
    }
}

if ($saved) {
    Write-Host ""
    Write-Host "=============================================" -ForegroundColor Green
    Write-Host ("  SAVED.  Total PCs in file: {0}" -f $rows.Count) -ForegroundColor Green
    Write-Host "  Move the USB to the next PC." -ForegroundColor Green
    Write-Host "=============================================" -ForegroundColor Green
} else {
    Write-Host "NOT saved." -ForegroundColor Red
}
