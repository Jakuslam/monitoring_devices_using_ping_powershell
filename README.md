# Overview

This script monitors a list of IP addresses by pinging each address twice and then sending an email if any addresses remain unreachable.

# Configuration

Edit the top of `monitor_using_ping.ps1`. Put these values under the configuration block:

- `$SMTPServer` : SMTP server hostname, for example `your.smtp.server.com`
- `$SMTPPort` : SMTP port number, for example `587`
- `$EmailFrom` : sender email address
- `$EmailTo` : recipient email address
- `$SMTPUsername` : login username for SMTP authentication
- `$SMTPPassword` : SMTP password for user
- `$EmailSubjectTemplate` : email subject text
- `$EmailBodyTemplate` : email body text; use `{devices}` and `{time}` placeholders
- `$IPAddresses` : array of IP addresses to monitor

Example configuration block in `monitor_using_ping.ps1`:

```powershell
$SMTPServer = "your.smtp.server.com"
$SMTPPort = 587
$EmailFrom = "sender@example.com"
$EmailTo = "receiver@ictenergo.com"
$SMTPUsername = "sender@example.com"
$SMTPPassword = "your_password"
$EmailSubjectTemplate = "Network Alert: Unreachable Devices"
$EmailBodyTemplate = "The following IP addresses are unreachable:`n`n{devices}`n`nTime: {time}"
$IPAddresses = @(
    "10.0.0.1",
    "10.0.0.2",
    "10.0.0.3"
)
```

# How the script works

1. The script pings every IP in `$IPAddresses` with `Test-Connection`.
2. It records any addresses that fail the first attempt.
3. After a delay, it re-pings only the failed addresses.
4. If any addresses are still unreachable, it builds an email using the configured templates and sends it.

# Run manually

First verify the script works directly in PowerShell. Replace the path if needed:

```powershell
& "C:\your_path_to_file\monitor_using_ping.ps1"
```

# Schedule as a Windows Task

Use these commands in PowerShell. Update the path if your script location is different.

```powershell
Unregister-ScheduledTask -TaskName "Monitor_IP_Addresses" -Confirm:$false -ErrorAction SilentlyContinue
```
Removes any existing scheduled task with the same name (no confirmation; ignores errors).

```powershell
$scriptPath = "C:\path_to_script\monitor_using_ping.ps1"
```
Defines the full path to the script that the scheduled task will run; change this if needed.

```powershell
$actionArgs = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$scriptPath`""
```
Arguments passed to PowerShell to run the script without profile, hidden window, and bypass execution policy.

```powershell
$action = New-ScheduledTaskAction -Execute "PowerShell.exe" -Argument $actionArgs
```
Creates the scheduled task action that runs PowerShell with the specified arguments.

```powershell
$trigger = New-ScheduledTaskTrigger -Once -At (Get-Date) -RepetitionInterval (New-TimeSpan -Minutes 20)
```
Sets a trigger that starts immediately and repeats every 20 minutes.

```powershell
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
```
Runs the task as the `SYSTEM` account with highest privileges (no interactive logon required).

```powershell
Register-ScheduledTask -TaskName "Monitor_IP_Addresses" -Action $action -Trigger $trigger -Principal $principal -Description "Check IP addresses availability every X minutes"
```
Registers the scheduled task with the specified name, action, trigger, principal, and description.

```powershell
(Get-ScheduledTask -TaskName "Monitor_IP_Addresses" | Get-ScheduledTaskInfo).NextRunTime
```
Displays the next run time for the newly registered scheduled task to verify scheduling.


# Firewall and scheduling warnings

- A firewall can block the scheduled task from reaching the network.
- A firewall can also block ICMP (ping) traffic, making the script report a bad address even if the device is online.
- A firewall can block SMTP email delivery, especially outbound port 587 or 25.
- If the scheduled task runs but no email arrives, check both the task and network firewall rules.

# Troubleshooting

Test SMTP reachability in PowerShell:

```powershell
Test-NetConnection -ComputerName your.smtp.server.com -Port 587
```

Test ping reachability manually:

```powershell
Test-Connection -ComputerName 10.0.0.1 -Count 3
```

If email fails, confirm that `$EmailFrom` matches the authenticated SMTP user and that the SMTP server allows sending from that account.
