####################################################
#      Monitor Network Devices using Ping          #
#                   and                            #
#  Send Email Alerts for Unreachable Devices       #
#                                                  #
#   version: 1.0          date: 2026-06-06         #
#              Jakub Slama                         #
####################################################

# --- CONFIGURATION ---
# Replace the placeholder values below with your own email and network settings.
$SMTPServer = "your.smtp.server.com"
$SMTPPort = 587
$EmailFrom = "sender@example.com"
$EmailTo = "recipient@example.com"

# SMTP Credentials
$SMTPUsername = "smtp_username"
$SMTPPassword = "smtp_password"  # Replace with actual password or use a secure credential store

# List of IP addresses to monitor
$IPAddresses = @(
    "10.0.0.1",
    "10.0.0.2",
    "10.0.0.3"
)

# Email details
$EmailSubject = "Network Alert: Unreachable Devices"
$BeginingOfEmail = "The following IP addresses are unreachable: "


# ---------------------

$failedIPs = @()

# First pass: ping all addresses
foreach ($ip in $IPAddresses) {
    $ping = Test-Connection -ComputerName $ip -Count 3 -Quiet -ErrorAction SilentlyContinue
    if (-not $ping) {
        $failedIPs += $ip
        Write-Host "FAILED: $ip" -ForegroundColor Red
    } else {
        Write-Host "OK: $ip" -ForegroundColor Green
    }
}

# Wait at least 2 minutes before re-checking failed addresses
#Start-Sleep -Seconds 120

# Second pass: re-ping failed addresses
#Write-Host "`n=== Second Ping Attempt (Re-checking Failed IPs) ===" -ForegroundColor Cyan
$stillFailedIPs = @()

foreach ($ip in $failedIPs) {
    $ping = Test-Connection -ComputerName $ip -Count 3 -Quiet -ErrorAction SilentlyContinue
    if (-not $ping) {
        $stillFailedIPs += $ip
        Write-Host "STILL FAILED: $ip" -ForegroundColor Red
    } else {
        Write-Host "NOW OK: $ip" -ForegroundColor Green
    }
}

# Send email if there are still-failed IPs
if ($stillFailedIPs.Count -gt 0) {
    
    $deviceList = $stillFailedIPs -join "`n"
    $EmailBody = $BeginingOfEmail + "`n`n$deviceList`n`nTime: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
    
    try {
        # Create SMTP client with proper TLS handling for port 587
        $smtp = New-Object System.Net.Mail.SmtpClient
        $smtp.Host = $SMTPServer
        $smtp.Port = $SMTPPort
        $smtp.EnableSsl = $true
        
        # Set credentials
        $credential = New-Object System.Net.NetworkCredential($SMTPUsername, $SMTPPassword)
        $smtp.Credentials = $credential
        
        # Create and send message
        $mailMessage = New-Object System.Net.Mail.MailMessage($EmailFrom, $EmailTo, $EmailSubject, $EmailBody)
        $smtp.Send($mailMessage)
        $mailMessage.Dispose()
        $smtp.Dispose()
        
        Write-Host "`n=== Email Sent ===" -ForegroundColor Green
        Write-Host "Email sent with list of unreachable devices."
    } catch {
        $errorMessage = "Failed to send email: $($_.Exception.Message)"
        Write-Host "`n$errorMessage" -ForegroundColor Yellow

        try {
            Add-Type -AssemblyName System.Windows.Forms -ErrorAction SilentlyContinue
            Add-Type -AssemblyName System.Drawing -ErrorAction SilentlyContinue
            $owner = New-Object System.Windows.Forms.Form
            $owner.TopMost = $true
            $owner.StartPosition = 'Manual'
            $owner.Size = New-Object System.Drawing.Size(1,1)
            $owner.ShowInTaskbar = $false
            $owner.Opacity = 0
            $owner.Show()
            [System.Windows.Forms.MessageBox]::Show($owner, $errorMessage, "Email Send Error", [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
            $owner.Close()
            $owner.Dispose()
        } catch {
            # If GUI message fails (e.g., running under SYSTEM without desktop), fall back to event log entry
            try {
                if (-not (Get-EventLog -LogName Application -ErrorAction SilentlyContinue)) {
                    New-EventLog -LogName Application -Source "monitor_using_ping" -ErrorAction SilentlyContinue
                }
                Write-EventLog -LogName Application -Source "monitor_using_ping" -EntryType Error -EventId 1000 -Message $errorMessage -ErrorAction SilentlyContinue
            } catch {
                # final fallback: do nothing
            }
        }
    }
} else {
    Write-Host "`n=== All Devices Reachable ===" -ForegroundColor Green
    Write-Host "No email needed - all IPs are responding."
}
