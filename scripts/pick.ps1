# Shows the Windows dialog to choose a folder and prints the choice as one line of JSON.
param([int]$ParentId = 0)
[Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false
Add-Type -AssemblyName System.Windows.Forms
[System.Windows.Forms.Application]::EnableVisualStyles()
# An invisible window that is always on top, so the dialog is not hidden behind WhiteCell.
$owner = New-Object System.Windows.Forms.Form -Property @{ TopMost = $true; ShowInTaskbar = $false; Opacity = 0; StartPosition = 'CenterScreen'; Width = 1; Height = 1 }
$owner.Show()
# When WhiteCell closes, this dialog closes with it.
$watch = New-Object System.Windows.Forms.Timer -Property @{ Interval = 1000 }
$watch.add_Tick({ if ($ParentId -and -not (Get-Process -Id $ParentId -ErrorAction SilentlyContinue)) { [Environment]::Exit(0) } })
$watch.Start()
$dialog = New-Object System.Windows.Forms.FolderBrowserDialog
$dialog.Description = 'Choose the folder to check'
$dialog.ShowNewFolderButton = $false
$chosen = if ($dialog.ShowDialog($owner) -eq 'OK') { $dialog.SelectedPath }
$owner.Close()
if ($chosen) { [Console]::Out.WriteLine((ConvertTo-Json -Compress ([ordered]@{ path = $chosen }))) }
