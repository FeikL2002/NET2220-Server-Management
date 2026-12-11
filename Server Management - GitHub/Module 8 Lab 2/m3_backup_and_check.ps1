# m3_backup_and_check.ps1
# Backs up C:\CourseLab to S3 under a dated prefix, checks the web service
# and free disk space, prints PASS or FAIL with the reason, and exits 0 or 1.
# Uses the EC2 instance role (LabInstanceProfile). No access keys in this file.

$Bucket     = 'net2220-recovery-lab-4d8b61'
$Source     = 'C:\CourseLab'
$Stamp      = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHHmmssZ')
$Prefix     = "windows/backups/$Stamp"
$Service    = 'W3SVC'
$MinFreePct = 10
$Reasons    = @()

Write-Output '== m3_backup_and_check.ps1 =='
whoami; hostname; Get-Date

# 1. Back up the course folder
try {
    Write-S3Object -BucketName $Bucket -Folder $Source -KeyPrefix $Prefix -Recurse -ErrorAction Stop
    Write-Output "Backup:  OK -> s3://$Bucket/$Prefix/"
} catch {
    Write-Output "Backup:  FAILED - $($_.Exception.Message)"
    $Reasons += 'backup to S3 failed'
}

# 2. Check the web service
$svc = Get-Service -Name $Service -ErrorAction SilentlyContinue
if ($svc -and $svc.Status -eq 'Running') {
    Write-Output "Service: $Service is Running"
} else {
    Write-Output "Service: $Service is NOT running"
    $Reasons += "$Service is not running"
}

# 3. Check free disk space on C:
$disk    = Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='C:'"
$freePct = [math]::Round(($disk.FreeSpace / $disk.Size) * 100)
Write-Output "Disk:    $freePct% free on C:"
if ($freePct -lt $MinFreePct) { $Reasons += "only $freePct% disk free" }

# 4. Result
if ($Reasons.Count -eq 0) {
    Write-Output 'RESULT: PASS'
    exit 0
} else {
    Write-Output ('RESULT: FAIL - ' + ($Reasons -join '; '))
    exit 1
}
