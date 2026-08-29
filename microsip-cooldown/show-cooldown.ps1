$ErrorActionPreference = 'Stop'

$seconds  = 45
$dir      = 'C:\Users\Administrator\AppData\Local\MicroSIP-Cooldown'
$lockFile = Join-Path $dir 'cooldown.lock'
$logFile  = Join-Path $dir 'log.txt'

function Write-Log($msg) {
    "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') - $msg" | Out-File -FilePath $logFile -Append -Encoding utf8
}

try {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -AssemblyName System.Drawing

    $form = New-Object System.Windows.Forms.Form
    $form.TopMost = $true
    $form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
    $form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
    $form.Size = New-Object System.Drawing.Size(440, 170)
    $form.Text = 'Пауза после звонка'
    $form.MaximizeBox = $false
    $form.MinimizeBox = $false
    $form.ControlBox = $false
    $form.BackColor = [System.Drawing.Color]::FromArgb(45, 45, 48)

    $label = New-Object System.Windows.Forms.Label
    $label.Dock = 'Fill'
    $label.TextAlign = 'MiddleCenter'
    $label.ForeColor = [System.Drawing.Color]::White
    $label.Font = New-Object System.Drawing.Font('Segoe UI', 16)
    $form.Controls.Add($label)

    Write-Log 'cooldown window opened'

    $form.Add_Shown({ $form.Activate() })
    $form.Show()

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $seconds) {
        $left = [math]::Ceiling($seconds - $sw.Elapsed.TotalSeconds)
        $label.Text = "Подождите $left сек`r`nНабор номера заблокирован"
        [System.Windows.Forms.Application]::DoEvents()
        Start-Sleep -Milliseconds 200
    }

    $form.Close()
    Write-Log 'cooldown finished'
}
catch {
    Write-Log "cooldown error: $_"
    Start-Process mshta.exe -ArgumentList @(
        'about:<html><head><meta charset=utf-8><script>',
        'var s=45;function t(){',
        'document.body.innerHTML="<h2 style=font-family:Segoe UI;text-align:center;margin-top:60px>Подождите "+s+" сек<br>Набор заблокирован</h2>";',
        'if(s--<=0)close();else setTimeout(t,1000);}',
        't();</script></head><body></body></html>'
    ) -Wait
}
finally {
    if (Test-Path $lockFile) {
        Remove-Item $lockFile -Force
    }
}
