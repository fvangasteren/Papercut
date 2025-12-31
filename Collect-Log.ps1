
#Check Script is running with Elevated Privileges
#Check-RunAsAdministrator

## Run Powershell as Admin
Function Check-RunAsAdministrator()
{
  #Get current user context
  $CurrentUser = New-Object Security.Principal.WindowsPrincipal $([Security.Principal.WindowsIdentity]::GetCurrent())
  
  #Check user is running the script is member of Administrator Group
  if($CurrentUser.IsInRole([Security.Principal.WindowsBuiltinRole]::Administrator))
  {
       Write-host "Script is running with Administrator privileges!"
  }
  else
    {
       #Create a new Elevated process to Start PowerShell
       $ElevatedProcess = New-Object System.Diagnostics.ProcessStartInfo "PowerShell";
 
       # Specify the current script path and name as a parameter
       $ElevatedProcess.Arguments = "& '" + $script:MyInvocation.MyCommand.Path + "'"
 
       #Set the Process to elevated
       $ElevatedProcess.Verb = "runas"
 
       #Start the new elevated process
       [System.Diagnostics.Process]::Start($ElevatedProcess)
 
       #Exit from the current, unelevated, process
       Exit
 
    }
}
 
#Check Script is running with Elevated Privileges
Check-RunAsAdministrator

##set security
#Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
#Set-ExecutionPolicy -ExecutionPolicy AllSigned
#Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope LocalMachine

## Basics
# Check if Papercut hive is installed on this device
If (get-service -Name pc-edgenode-service) {

## Make directory c:\Papercut-Hive
$DateString = (Get-Date).ToString('dd-MMM-yyyy') # Get the Current Date Formatted
$FolderPath = "c:\Papercut-Hive\$DateString" # Frame the Folder Name
$FolderPath2 = "c:\Papercut-Hive\$DateString\PrintClient"
$FolderPath1 = "c:\Papercut-Hive\$DateString\EdgeNode"
$FolderPath3 = "c:\Papercut-Hive\$DateString\WindowsEvent"
$FolderPath4 = "c:\Papercut-Hive\$DateString\Registration"
$FolderPath5 = "c:\Papercut-Hive\$DateString\Others"
$FolderPath6 = "c:\Papercut-Hive\$DateString\DRF"
# Check Folder Exists
If (Test-Path -Path $FolderPath) {
    #$Folder = Get-Item -Path $FolderPath
    #Write-Host "Folder already exists." -f Yellow
} Else {
    #Create a New Folder  
    $Folder = New-Item -ItemType Directory -Path $FolderPath
    $Folder = New-Item -ItemType Directory -Path $FolderPath1
    $Folder = New-Item -ItemType Directory -Path $FolderPath2
    $Folder = New-Item -ItemType Directory -Path $FolderPath3
    $Folder = New-Item -ItemType Directory -Path $FolderPath4
    $Folder = New-Item -ItemType Directory -Path $FolderPath5
    $Folder = New-Item -ItemType Directory -Path $FolderPath6
    New-Item -Path $FolderPath5\others.txt -ItemType File -Verbose
    
}

$Status = Get-Service -DisplayName "*PaperCut*"
if ($Status.Status -eq "Running") {
    $pcstatus = "Service is running"
} else {
    $pcstatus = "Service is not running"
}

## Basic GUI
Add-Type -assembly System.Windows.Forms
$main_form = New-Object System.Windows.Forms.Form
$main_form.Text ='ITS BeNeLux | Get Hive log files | V1.19'
$main_form.Width = 620
$main_form.Height = 700
$main_form.minimumSize = New-Object System.Drawing.Size(660,800) 
$main_form.maximumSize = New-Object System.Drawing.Size(660,800) 
$main_form.AutoSize = $false

#Check If Visual C++ is installed
$VC = Get-ItemPropertyValue -LiteralPath 'HKLM:SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\X64' -Name Version
Add-Content -Path $FolderPath5\others.txt -Value "Visual C++ - "
Add-Content -Path $FolderPath5\others.txt -Value $VC

#Check If GhostTrap is installed
$GR = Get-ItemPropertyValue -LiteralPath 'HKLM:SOFTWARE\GhostTrap' -Name Version
Add-Content -Path $FolderPath5\others.txt -Value "GhostTrap - "
Add-Content -Path $FolderPath5\others.txt -Value $GR

#Check Edge node & User version
$FilePath = "C:\Program Files\PaperCut Hive\.Version"
$NodeVersion = Get-Content -Path $FilePath
$FilePath = "$env:LOCALAPPDATA\Programs\PaperCut Hive\.Version"
$UserVersion = Get-Content -Path $FilePath

#Check Computer name
$DeviceName = "$env:COMPUTERNAME"
Add-Content -Path $FolderPath5\others.txt -Value "DeviceName - "
Add-Content -Path $FolderPath5\others.txt -Value $DeviceName
if ($DeviceName.Length -gt 15) {
    Write-Host "Warning: Computername is longer than 15 characters!" -ForegroundColor Red
    Write-Host "https://www.papercut.com/kb/PaperCutPocketHive/PaperCutPropertiesError/" -ForegroundColor Red
    Write-Host " "
}

#Check Windows version
$OSversion = Get-CimInstance -ClassName Win32_OperatingSystem | Select-Object Caption, Version, BuildNumber
Add-Content -Path $FolderPath5\others.txt -Value "Windows OS - "
Add-Content -Path $FolderPath5\others.txt -Value $OSversion
$OSversion2 = (Get-WmiObject Win32_OperatingSystem).caption

#check if user registration is done
$userreg = "C:\Users\$env:USERNAME\AppData\Local\Programs\PaperCut Hive\data\config\*.ident"
$userreginfo = Get-ChildItem -Path $filePath -ErrorAction SilentlyContinue


if (Test-Path $userreg) {
    $userregoutput= "Registration is made"
} else {
    $userregoutput=  "No registration"
}

# Run dsregcmd and capture AzureJoined
$dsreg = dsregcmd.exe /status

# Check for AzureADJoined status and store in variable
if ($dsreg | Select-String "AzureADJoined\s*:\s*YES") {
    $AzureJoined = "Yes"
} else {
    $AzureJoined = "No"
}

# Try to get UPN using whoami
$upn = whoami /upn 2>$null

# Output result or "none" if empty
if ([string]::IsNullOrWhiteSpace($upn)) {
    $upn = "None"
} else {
    $upn
}

# Run dsregcmd and capture MDM
$dsreg = dsregcmd.exe /status

# Intune Enrollment status
$IntuneEnrolled = if ($dsreg | Select-String "MDMEnrollment\s*:\s*YES") { "Yes" } else { "No" }

# Tenant Name ophalen
$tenantLine = $dsreg | Select-String "TenantName\s*:\s*(.+)"
$TenantName = if ($tenantLine) { $tenantLine.Matches[0].Groups[1].Value.Trim() } else { "unknown" }

# Get the network adapter that is currently connected
$adapter = Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway -ne $null }

if ($adapter -eq $null) {
    Write-Host "No active network adapter found." -ForegroundColor Yellow
} else {
    $dhcpEnabled = $adapter.IPv4Address[0].PrefixOrigin -eq 'Dhcp'

    if ($dhcpEnabled) {    
    Write-Host "❗ DHCP is been used for this connected networkcard!" -ForegroundColor Red
    Write-Host " *** Please use a static IP address for Supernodes ***" -ForegroundColor Red
    $dhcp = "DCHP is active "

    } else {
        Write-Host "Static IP is configured for the connected network." -ForegroundColor Green
    }
}

# Add Dialog

$lbl_line34 = New-Object System.Windows.Forms.label
$lbl_line34.Text = "Networkcard"
$lbl_line34.Location  = New-Object System.Drawing.Point(50,10)
$lbl_line34.AutoSize = $true
$main_form.Controls.Add($lbl_line34)
$lbl_line34 = New-Object System.Windows.Forms.label
$lbl_line34.Text = "$dhcp"
$lbl_line34.Location  = New-Object System.Drawing.Point(400,10)
$lbl_line34.AutoSize = $true
$main_form.Controls.Add($lbl_line34)
#
$lbl_line35 = New-Object System.Windows.Forms.label
$lbl_line35.Text = "DeviceName"
$lbl_line35.Location  = New-Object System.Drawing.Point(50,30)
$lbl_line35.AutoSize = $true
$main_form.Controls.Add($lbl_line35)
$lbl_line36 = New-Object System.Windows.Forms.label
$lbl_line36.Text = "$DeviceName"
$lbl_line36.Location  = New-Object System.Drawing.Point(400,30)
$lbl_line36.AutoSize = $true
#
$main_form.Controls.Add($lbl_line36)
$lbl_line23 = New-Object System.Windows.Forms.label
$lbl_line23.Text = "Window version"
$lbl_line23.Location  = New-Object System.Drawing.Point(50,50)
$lbl_line23.AutoSize = $true
$main_form.Controls.Add($lbl_line23)
$lbl_line24 = New-Object System.Windows.Forms.label
$lbl_line24.Text = $OSversion2
$lbl_line24.Location  = New-Object System.Drawing.Point(400,50)
$lbl_line24.AutoSize = $true
$main_form.Controls.Add($lbl_line24)
#
$lbl_line28 = New-Object System.Windows.Forms.label
$lbl_line28.Text = "Device is Azure Joined"
$lbl_line28.Location  = New-Object System.Drawing.Point(50,70)
$lbl_line28.AutoSize = $true
$main_form.Controls.Add($lbl_line28)
$lbl_line30 = New-Object System.Windows.Forms.label
$lbl_line30.Text = "$AzureJoined"
$lbl_line30.Location  = New-Object System.Drawing.Point(400,70)
$lbl_line30.AutoSize = $true
$main_form.Controls.Add($lbl_line30)
#
$lbl_line29 = New-Object System.Windows.Forms.label
$lbl_line29.Text = "User /upn"
$lbl_line29.Location  = New-Object System.Drawing.Point(50,90)
$lbl_line29.AutoSize = $true
$main_form.Controls.Add($lbl_line29)
$lbl_line30 = New-Object System.Windows.Forms.label
$lbl_line30.Text = "$upn"
$lbl_line30.Location  = New-Object System.Drawing.Point(400,90)
$lbl_line30.AutoSize = $true
$main_form.Controls.Add($lbl_line30)
#
$lbl_line31 = New-Object System.Windows.Forms.label
$lbl_line31.Text = "MDMEnrollement"
$lbl_line31.Location  = New-Object System.Drawing.Point(50,110)
$lbl_line31.AutoSize = $true
$main_form.Controls.Add($lbl_line31)
$lbl_line33 = New-Object System.Windows.Forms.label
$lbl_line33.Text = "$IntuneEnrolled"
$lbl_line33.Location  = New-Object System.Drawing.Point(400,110)
$lbl_line33.AutoSize = $true
$main_form.Controls.Add($lbl_line33)
#
$lbl_line33 = New-Object System.Windows.Forms.label
$lbl_line33.Text = "-"
$lbl_line33.Location  = New-Object System.Drawing.Point(50,130)
$lbl_line33.AutoSize = $true
$main_form.Controls.Add($lbl_line33)
$lbl_line33 = New-Object System.Windows.Forms.label
$lbl_line33.Text = "-"
$lbl_line33.Location  = New-Object System.Drawing.Point(400,130)
$lbl_line33.AutoSize = $true
$main_form.Controls.Add($lbl_line33)
#
$lbl_line13 = New-Object System.Windows.Forms.label
$lbl_line13.Text = "Visual C++ version"
$lbl_line13.Location  = New-Object System.Drawing.Point(50,150)
$lbl_line13.AutoSize = $true
$main_form.Controls.Add($lbl_line13)
$lbl_line16 = New-Object System.Windows.Forms.label
$lbl_line16.Text = $VC 
$lbl_line16.Location  = New-Object System.Drawing.Point(400,150)
$lbl_line16.AutoSize = $true
$main_form.Controls.Add($lbl_line16)
#
$lbl_line21 = New-Object System.Windows.Forms.label
$lbl_line21.Text = "GhostTrap version"
$lbl_line21.Location  = New-Object System.Drawing.Point(50,170)
$lbl_line21.AutoSize = $true
$main_form.Controls.Add($lbl_line21)
$lbl_line16 = New-Object System.Windows.Forms.label
$lbl_line16.Text = $GR
$lbl_line16.Location  = New-Object System.Drawing.Point(400,170)
$lbl_line16.AutoSize = $true
$main_form.Controls.Add($lbl_line16)
#
$lbl_line18 = New-Object System.Windows.Forms.label
$lbl_line18.Text = "Current Edge Node version"
$lbl_line18.Location  = New-Object System.Drawing.Point(50,190)
$lbl_line18.AutoSize = $true
$main_form.Controls.Add($lbl_line18)
$lbl_line19 = New-Object System.Windows.Forms.label
$lbl_line19.Text = $NodeVersion 
$lbl_line19.Location  = New-Object System.Drawing.Point(400,190)
$lbl_line19.AutoSize = $true
$main_form.Controls.Add($lbl_line19)
#
$lbl_line20 = New-Object System.Windows.Forms.label
$lbl_line20.Text = "Current User Client version"
$lbl_line20.Location  = New-Object System.Drawing.Point(50,210)
$lbl_line20.AutoSize = $true
$main_form.Controls.Add($lbl_line20)
$lbl_line20 = New-Object System.Windows.Forms.label
$lbl_line20.Text = $UserVersion 
$lbl_line20.Location  = New-Object System.Drawing.Point(400,210)
$lbl_line20.AutoSize = $true
$main_form.Controls.Add($lbl_line20)
#
$lbl_line24 = New-Object System.Windows.Forms.label
$lbl_line24.Text = "pc-client-service"
$lbl_line24.Location  = New-Object System.Drawing.Point(50,230)
$lbl_line24.AutoSize = $true
$main_form.Controls.Add($lbl_line24)
$lbl_line25 = New-Object System.Windows.Forms.label
$lbl_line25.Text = "$pcstatus"
$lbl_line25.Location  = New-Object System.Drawing.Point(400,230)
$lbl_line25.AutoSize = $true
$main_form.Controls.Add($lbl_line25)
#
$lbl_line26 = New-Object System.Windows.Forms.label
$lbl_line26.Text = "User registration complete"
$lbl_line26.Location  = New-Object System.Drawing.Point(50,250)
$lbl_line26.AutoSize = $true
$main_form.Controls.Add($lbl_line26)
$lbl_line27 = New-Object System.Windows.Forms.label
$lbl_line27.Text = "$userregoutput"
$lbl_line27.Location  = New-Object System.Drawing.Point(400,250)
$lbl_line27.AutoSize = $true
$main_form.Controls.Add($lbl_line27)
#
$lbl_line14 = New-Object System.Windows.Forms.label
$lbl_line14.Text = "Windows Eventviewer-PrintService/Operational"
$lbl_line14.Location  = New-Object System.Drawing.Point(50,270)
$lbl_line14.AutoSize = $true
$main_form.Controls.Add($lbl_line14)
#
$main_form.Controls.Add($lbl_line18)
$lbl_line1 = New-Object System.Windows.Forms.label
$lbl_line1.Text = "-- Get Info"
$lbl_line1.Location  = New-Object System.Drawing.Point(50,310)
$lbl_line1.AutoSize = $true
$main_form.Controls.Add($lbl_line1)
$lbl1 = New-Object System.Windows.Forms.label
$lbl1.Text = "Create folderstructure"
$lbl1.Location  = New-Object System.Drawing.Point(50,330)
$lbl1.AutoSize = $true
$main_form.Controls.Add($lbl1)
$lbl2 = New-Object System.Windows.Forms.label
$lbl2.Text = "Get Usere log file"
$lbl2.Location  = New-Object System.Drawing.Point(50,350)
$lbl2.AutoSize = $true
$main_form.Controls.Add($lbl2)
$lbl3 = New-Object System.Windows.Forms.label
$lbl3.Text = "Get Node log files"
$lbl3.Location  = New-Object System.Drawing.Point(50,370)
$lbl3.AutoSize = $true
$main_form.Controls.Add($lbl3)
$lbl4 = New-Object System.Windows.Forms.label
$lbl4.Text = "Get Windows Event files"
$lbl4.Location  = New-Object System.Drawing.Point(50,390)
$lbl4.AutoSize = $true
$main_form.Controls.Add($lbl4)
$lbl12 = New-Object System.Windows.Forms.label
$lbl12.Text = "Get Papercut registration files"
$lbl12.Location  = New-Object System.Drawing.Point(50,410)
$lbl12.AutoSize = $true
$main_form.Controls.Add($lbl12)
$lbl_line17 = New-Object System.Windows.Forms.label
$lbl_line17.Text = "Get DRF files"
$lbl_line17.Location  = New-Object System.Drawing.Point(50,430)
$lbl_line17.AutoSize = $true
$main_form.Controls.Add($lbl_line17)


#




#
$lbl_line15 = New-Object System.Windows.Forms.label
$lbl_line15.Text = "Windows Eventviewer-PrintService/Operational"
$lbl_line15.Location  = New-Object System.Drawing.Point(50,460)
$lbl_line15.AutoSize = $true
$main_form.Controls.Add($lbl_line15)
#
## section Extra
$lbl_line15 = New-Object System.Windows.Forms.label
$lbl_line15.Text = "--Extra"
$lbl_line15.Location  = New-Object System.Drawing.Point(50,500)
$lbl_line15.AutoSize = $true
$main_form.Controls.Add($lbl_line15)
$lbl_line15 = New-Object System.Windows.Forms.label
$lbl_line15.Text = "Show running processes"
$lbl_line15.Location  = New-Object System.Drawing.Point(50,520)
$lbl_line15.AutoSize = $true
$main_form.Controls.Add($lbl_line15)
$lbl_16 = New-Object System.Windows.Forms.label
$lbl_16.Text = "Test open ports to Papercut"
$lbl_16.Location  = New-Object System.Drawing.Point(50,550)
$lbl_16.AutoSize = $true
$main_form.Controls.Add($lbl_16)
$lbl_17 = New-Object System.Windows.Forms.label
$lbl_17.Text = "Test open ports to MFD"
$lbl_17.Location  = New-Object System.Drawing.Point(50,580)
$lbl_17.AutoSize = $true
$main_form.Controls.Add($lbl_17)
$lbl_line17 = New-Object System.Windows.Forms.label
$lbl_line17.Text = "Create zip file"
$lbl_line17.Location  = New-Object System.Drawing.Point(50,610)
$lbl_line17.AutoSize = $true
$main_form.Controls.Add($lbl_line17)
#
## section Cleanup
$lbl_line5 = New-Object System.Windows.Forms.label
$lbl_line5.Text = "-- Clean-up"
$lbl_line5.Location  = New-Object System.Drawing.Point(50,660)
$lbl_line5.AutoSize = $true
$main_form.Controls.Add($lbl_line5)

#Add buttons

# Button Enable printservice in eventviewer
$Button_ena = New-Object System.Windows.Forms.Button
$Button_ena.Location = New-Object System.Drawing.Size(400,270)
$Button_ena.Size = New-Object System.Drawing.Size(120,26)
$Button_ena.Text = "Enable"
$main_form.Controls.Add($Button_ena)

# Button Get Files
$Button = New-Object System.Windows.Forms.Button
$Button.Location = New-Object System.Drawing.Size(400,607)
$Button.Size = New-Object System.Drawing.Size(120,26)
$Button.Text = "Get Log files"
$main_form.Controls.Add($Button)

# Button Open explorer
$Button_ep = New-Object System.Windows.Forms.Button
$Button_ep.Location = New-Object System.Drawing.Size(400,657)
$Button_ep.Size = New-Object System.Drawing.Size(120,26)
$Button_ep.Text = "Show zip file"
$main_form.Controls.Add($Button_ep)

# Button Clear logdirectory
$Button_del = New-Object System.Windows.Forms.Button
$Button_del.Location = New-Object System.Drawing.Size(400,687)
$Button_del.Size = New-Object System.Drawing.Size(120,26)
$Button_del.Text = "Delete Logs"
$main_form.Controls.Add($Button_del)

# Button Disable printservice in eventviewer
$Button_dis = New-Object System.Windows.Forms.Button
$Button_dis.Location = New-Object System.Drawing.Size(400,457)
$Button_dis.Size = New-Object System.Drawing.Size(120,26)
$Button_dis.Text = "Disable"
$main_form.Controls.Add($Button_dis)

#Button open new screen and show running process
$Button_rp = New-Object System.Windows.Forms.Button
$Button_rp.Location = New-Object System.Drawing.Size(400,517)
$Button_rp.Size = New-Object System.Drawing.Size(120,26)
$Button_rp.Text = "Show"
$main_form.Controls.Add($Button_rp)

#Button open new screen and show open ports to papercut
$Button_op = New-Object System.Windows.Forms.Button
$Button_op.Location = New-Object System.Drawing.Size(400,547)
$Button_op.Size = New-Object System.Drawing.Size(120,26)
$Button_op.Text = "Show"
$main_form.Controls.Add($Button_op)

#Button open new screen and show open ports to MFD
$Button_opm = New-Object System.Windows.Forms.Button
$Button_opm.Location = New-Object System.Drawing.Size(400,577)
$Button_opm.Size = New-Object System.Drawing.Size(120,26)
$Button_opm.Text = "Show"
$main_form.Controls.Add($Button_opm)

# Actie

$Button.Add_Click(
{
#Copy files from Client
Copy-Item "C:\Program Files\PaperCut Hive\data\logs\" "$FolderPath1\"  -Force -Recurse
Copy-Item "C:\Program Files\PaperCut Hive\data\config\coordinator.ident" "$FolderPath4\" -Recurse
Copy-Item "$env:LOCALAPPDATA\Programs\PaperCut Hive\data\logs\" "$FolderPath2\" -Recurse
Copy-Item "$env:LOCALAPPDATA\Programs\PaperCut Hive\.Version" "$FolderPath5\.Version-User" -Recurse
Copy-Item "$env:LOCALAPPDATA\Programs\PaperCut Hive\data\config\" "$FolderPath4\" -Recurse
Copy-Item "C:\Program Files\PaperCut Hive\.Version" "$FolderPath5\" -Recurse
Copy-Item "C:\Program Files\PaperCut Hive\data\drf\" "$FolderPath6\" -Recurse

$folder = "Done - Folder structure created."
##$file = "Done - File exists."

$lbl8 = New-Object System.Windows.Forms.label
$lbl8.Text = $folder 
$lbl8.Location  = New-Object System.Drawing.Point(400,330)
$lbl8.AutoSize = $true
$main_form.Controls.Add($lbl8)
$lbl9 = New-Object System.Windows.Forms.label
$lbl9.Text = "Done" 
$lbl9.Location  = New-Object System.Drawing.Point(400,350)
$lbl9.AutoSize = $true
$main_form.Controls.Add($lbl9)
$lbl10 = New-Object System.Windows.Forms.label
$lbl10.Text = "Done" 
$lbl10.Location  = New-Object System.Drawing.Point(400,370)
$lbl10.AutoSize = $true
$main_form.Controls.Add($lbl10)
$lbl11 = New-Object System.Windows.Forms.label
$lbl11.Text = "Done" 
$lbl11.Location  = New-Object System.Drawing.Point(400,390)
$lbl11.AutoSize = $true
$main_form.Controls.Add($lbl11)
$lbl12 = New-Object System.Windows.Forms.label
$lbl12.Text = "Done" 
$lbl12.Location  = New-Object System.Drawing.Point(400,410)
$lbl12.AutoSize = $true
$main_form.Controls.Add($lbl12)
$lbl13 = New-Object System.Windows.Forms.label
$lbl13.Text = "Done" 
$lbl13.Location  = New-Object System.Drawing.Point(400,430)
$lbl13.AutoSize = $true
$main_form.Controls.Add($lbl13)


wevtutil epl Microsoft-Windows-PrintService/Operational c:\Papercut-Hive\$DateString\WindowsEvent\Operational.evtx /ow:true
wevtutil epl Microsoft-Windows-PrintService/Admin c:\Papercut-Hive\$DateString\WindowsEvent\Admin.evtx /ow:true 


# Compress to zip
Compress-Archive -Path C:\Papercut-Hive -DestinationPath C:\Papercut-Hive\logs.zip -Force
 }
 )

$Button_del.Add_Click({ 
Remove-Item 'C:\Papercut-Hive'-Recurse 2>$null
})

$Button_ena.Add_Click({ 
$LogName = 'Microsoft-Windows-PrintService/Operational'
wevtutil.exe sl $LogName /enabled:true})

$Button_dis.Add_Click({ 
$LogName = 'Microsoft-Windows-PrintService/Operational'
wevtutil.exe sl $LogName /enabled:false})

$Button_ep.Add_Click({ 
Invoke-Item C:\Papercut-Hive\ 2>$null})


## open new window with command
$Button_rp.Add_Click({

$rawScript = @"
`$connections = Get-NetTCPConnection | Select-Object LocalPort, OwningProcess
`$processTable = @()
foreach (`$proc in Get-Process) {
    `$procId = `$proc.Id
    `$ports = (`$connections | Where-Object { `$_.OwningProcess -eq `$procId }).LocalPort
    if (`$ports.Count -gt 0) {
        `$obj = [PSCustomObject]@{
            Id = `$procId
            ProcessName = `$proc.ProcessName
            DisplayName = `$proc.Description
            Ports = `$ports -join ', '
        }
        `$processTable += `$obj
    }
}
`$processTable | Out-String -Width 600 | Set-Content "C:\Papercut-Hive\running-process.txt"
`$processTable | Out-String -Width 500
Read-Host 'Press Enter to exit'
"@

# Encode the cleaned-up script
$bytes = [System.Text.Encoding]::Unicode.GetBytes($rawScript)
$encodedCommand = [Convert]::ToBase64String($bytes)

# Launch it in a new PowerShell window

Start-Process powershell.exe -ArgumentList "-NoExit", "-EncodedCommand $encodedCommand"
})

# Open new window with port check to papercut

$Button_op.Add_Click({

$scriptContent = @'
$logfilepath = "C:\Papercut-Hive\Open-ports-Papercut.txt"

# Create the directory if it doesn't exist
if (-not (Test-Path -Path (Split-Path $logfilepath))) {
    New-Item -Path (Split-Path $logfilepath) -ItemType Directory -Force
}

(Get-Date).ToString() | Out-File -FilePath $logfilepath -Encoding UTF8 -Append

# Port tests
$hosts = @(
    "eu.pocket.papercut.com",
    "eu.hive.papercut.com",
    "eu.pmitc.papercut.com",
    "update.pmitc.papercut.com",
    "cloudnode.eu.pmitc.papercut.com",
    "regions.pmitc.papercut.com",
    "eu.send.papercut.com",
    "mobile.pcut.app",
    "login.papercut.com",
    "mqtt.googleapis.com",
    "storage.googleapis.com",
    "securetoken.googleapis.com",
    "identitytoolkit.googleapis.com",
    "googleapis.com",
    "mqtt.notifications.cloud.papercut.com",
    "mqtt2.notifications.cloud.papercut.com",
    "mqtt3.notifications.cloud.papercut.com"
         )


$maxAttempts = 2
$delaySeconds = 3

foreach ($targetHost in $hosts) {
    Write-Host "`nTesting $targetHost..." -ForegroundColor Cyan
    $success = $false

    for ($i = 1; $i -le $maxAttempts; $i++) {
        $result = Test-NetConnection $targetHost -Port 443

        if ($result.TcpTestSucceeded) {
            Write-Host "✔ SUCCESS: Port 443 open on $targetHost (attempt $i)" -ForegroundColor Green
            $success = $true
            break
        }
        else {
            Write-Host "⚠ Attempt $i failed for $targetHost" -ForegroundColor Yellow
            Start-Sleep -Seconds $delaySeconds
        }
    }

    if (-not $success) {
        Write-Host "✖ FAIL: Port 443 NOT reachable on $targetHost after $maxAttempts attempts" -ForegroundColor Red
    }

    # Log everything regardless
Add-Content -Path $logfilepath -Value "`n--- Testing $targetHost ---"


# Log minimal result
if ($result.TcpTestSucceeded) {
    Add-Content -Path $logfilepath -Value "Result: SUCCESS"
} else {
    Add-Content -Path $logfilepath -Value "Result: FAILURE"
}

Add-Content -Path $logfilepath -Value "Remote Address: $($result.RemoteAddress)"

"------------------------------`n" | Out-File -FilePath $logfilepath -Append


}



Read-Host 'Press Enter to exit'
'@

# Save to temp script file
$tempScriptPath = "$env:TEMP\run-port-check.ps1"
$scriptContent | Set-Content -Path $tempScriptPath -Encoding UTF8

# Execute in new PowerShell window
Start-Process powershell.exe -ArgumentList "-NoExit", "-ExecutionPolicy Bypass", "-File `"$tempScriptPath`""


})


$Button_opm.Add_Click({ 
$scriptContent = @'
$logfilepath = "C:\papercut-hive\hive-check-MFD.txt"

# Create the directory if it doesn't exist
if (-not (Test-Path -Path (Split-Path $logfilepath))) {
    New-Item -Path (Split-Path $logfilepath) -ItemType Directory -Force
}

(Get-Date).ToString() | Out-File -FilePath $logfilepath -Encoding UTF8 -Append

$MFP = Read-Host "Please enter IP address MFD"
# Ask second question
$deviceType = Read-Host "Enter vendor (e.g., '(1)HP','(2)KM','(3)Sharp OSA', '(4)Toshiba', '(5)Others')"

# Define port sets
$portSets = @{
    "1" = @(80, 443, 631, 515, 7627, 9100)
    "2" = @(80, 443, 50003, 515, 631, 9100)
    "3" = @(80, 443, 6080, 6081, 6082, 6083, 6084, 6085, 6085, 6086, 6087, 6088, 6089, 515, 631, 9100)
    "4" = @(80, 443, 49630, 50083, 49630, 515, 631, 9100)
    "5" = @(80, 443, 515, 631, 9100)
}

# Use selected port set or default to 'all'
if ($portSets.ContainsKey($deviceType.ToLower())) {
    $Port = $portSets[$deviceType.ToLower()]
} else {
    Write-Host "Unknown device type. Defaulting to 'all' ports." -ForegroundColor Yellow
    $Port = $portSets["all"]
}

$maxAttempts = 2
$delaySeconds = 3

foreach ($TargetPort in $Port) {
    Write-Host "`nTesting $targetPort..." -ForegroundColor Cyan
    $success = $false

    for ($i = 1; $i -le $maxAttempts; $i++) {
        $result = Test-NetConnection $MFP -Port $targetPort

        if ($result.TcpTestSucceeded) {
            Write-Host "✔ SUCCESS: Port $targetPort open on $MFP (attempt $i)" -ForegroundColor Green
            $success = $true
            break
        }
        else {
            Write-Host "⚠ Attempt $i failed for $MFP" -ForegroundColor Yellow
            Start-Sleep -Seconds $delaySeconds
        }
    }

    if (-not $success) {
        Write-Host "✖ FAIL: Port $targetPort NOT reachable on $MFP after $maxAttempts attempts" -ForegroundColor Red
    }

    # Log everything regardless

Add-Content -Path $logfilepath -Value "`n--- Testing $MFP ---"


# Log minimal result
if ($result.TcpTestSucceeded) {
    Add-Content -Path $logfilepath -Value "Result: SUCCESS"
} else {
    Add-Content -Path $logfilepath -Value "Result: FAILURE"
}

Add-Content -Path $logfilepath -Value "Port : $targetPort"

"------------------------------`n" | Out-File -FilePath $logfilepath -Append

}


Read-Host 'Press Enter to exit'
'@

# Save to temp script file
$tempScriptPath = "$env:TEMP\run-port-check.ps1"
$scriptContent | Set-Content -Path $tempScriptPath -Encoding UTF8

# Execute in new PowerShell window
Start-Process powershell.exe -ArgumentList "-NoExit", "-ExecutionPolicy Bypass", "-File `"$tempScriptPath`""
})

# Button close form
$close = New-Object 'System.Windows.Forms.Button'
#$close.Font = 'Calibri, 12.25pt'
$close.DialogResult = 'OK'
$close.Location = '530,720'
$close.Margin = '5, 5, 5, 5'
$close.Name = 'buttonOK'
$close.Size = '100, 25'
$close.BackColor ="white"
$close.ForeColor ="black"
$close.Text = 'Exit'
$close.UseCompatibleTextRendering = $True
$close.UseVisualStyleBackColor = $False
$close.Add_Click({$main_form.Close()})    
$close.Show()#$button.Hide()
$main_form.Controls.Add($close)

# Disable other types of close/exit
#$form.add_FormClosing({$_.Cancel=$true})
#[void] $form.ShowDialog()

$main_form.ShowDialog()
}
#Close if Papercut Hive is not running
Else {
powershell -WindowStyle hidden -Command "& {[System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms'); [System.Windows.Forms.MessageBox]::Show('Papercut Hive EdgeNode service is not running on this device !!','WARNING')}"
}