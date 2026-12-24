param([ValidateSet('Setup','Test','Learn','Watch','Observe')][string]$Mode='Observe')
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Common.ps1"
$root=Get-PodsRoot
$cfg=Join-Path $root 'local.json'
$arch=if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {'arm64'} else {'x64'}
$bt,$sv=Get-PodsPackages $arch
if (-not ('AirPodsKvm.Events' -as [type])) {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -ReferencedAssemblies System.Windows.Forms -Path "$PSScriptRoot\Native.cs"
}
$events=$null
$deadline=$null
function Read-Usb { Get-UsbIds ([AirPodsKvm.Events]::Usb()) }
function Read-Marker { Get-MarkerState @(Read-Usb) $config.Usb }

function Assert-Current {
    if ($deadline) { Assert-TimeBudget $deadline.Elapsed.TotalSeconds }
    if ($events) {
        [System.Windows.Forms.Application]::DoEvents()
        if ($events.Wake -or (Read-Marker) -ne 'Present') { throw 'Selection changed. Cancelled.' }
    }
}

# Keep processing events while a utility runs. Never issue another command after losing the marker.
function Invoke-Utility($Package,[string]$Arguments) {
    $path=Join-Path $root $Package.File
    Assert-Pin $path $Package.ExeHash
    $process=New-Object Diagnostics.Process
    $process.StartInfo.FileName=$path
    $process.StartInfo.WorkingDirectory=$root
    $process.StartInfo.Arguments=$Arguments
    $process.StartInfo.UseShellExecute=$false
    $process.StartInfo.RedirectStandardOutput=$true
    $process.StartInfo.CreateNoWindow=$true
    try {
        Assert-Current
        [void]$process.Start()
        try {
            $outputTask=$process.StandardOutput.ReadToEndAsync()
            $elapsed=[Diagnostics.Stopwatch]::StartNew()
            while (!$process.WaitForExit(100)) {
                Assert-Current
                if ($elapsed.Elapsed.TotalSeconds -ge 8) { throw 'Utility timeout.' }
            }
            if ($process.ExitCode -ne 0) { throw "Utility failed: $($Package.File) ($($process.ExitCode))" }
            if (!$outputTask.Wait(500)) { throw 'Failed to read utility output.' }
            $outputTask.Result -split '\r?\n'
        } finally {
            if (!$process.HasExited) { $process.Kill() }
        }
    } finally { $process.Dispose() }
}

function Read-Playback {
    $file=Join-Path $root ("pods-"+[guid]::NewGuid()+".csv")
    try {
        $columns='Name,Device Name,Direction,Type,Device State,Default,Default Multimedia,Item ID'
        $null=Invoke-Utility $sv "/scomma `"$file`" /Columns `"$columns`""
        Import-Csv -LiteralPath $file
    } finally { [IO.File]::Delete($file) }
}

function Save-Settings {
    $temp=Join-Path $root ([guid]::NewGuid().ToString())
    try {
        $config | ConvertTo-Json | Set-Content -Encoding UTF8 -LiteralPath $temp
        if (Test-Path -LiteralPath $cfg) { Move-Item -LiteralPath $temp -Destination $cfg -Force }
        else { [IO.File]::Move($temp,$cfg) }
    } finally { [IO.File]::Delete($temp) }
}

if ($Mode -eq 'Setup') {
    $pairs=@(Invoke-Utility $bt 'list')
    $pairs | Write-Host
    $name=Read-Host 'Exact name of the connected AirPods'
    Assert-Pair $pairs $name -Connected
    $rows=@(Get-Stereo @(Read-Playback) $name)
    if ($rows.Count -ne 1) { throw 'Expected one matching active stereo endpoint. Check Sound and the device name.' }
    Write-Host $rows[0].Name $rows[0].'Device Name'
    if ((Read-Host 'Type YES to save this matching stereo device and reset the USB selection') -cne 'YES') {return}
    $config=[pscustomobject]@{Name=$name;Endpoint=$rows[0].'Item ID';Usb=''}
    Save-Settings
    return
}
$config=Get-Content -Raw -LiteralPath $cfg | ConvertFrom-Json
if ($config.Name -isnot [string] -or $config.Endpoint -isnot [string] -or !$config.Endpoint) {
    throw 'Incomplete device settings. Repeat Setup.'
}
Assert-Name $config.Name
if ($Mode -eq 'Learn') {
    Read-Host 'Unplug just the marker and press Enter' | Out-Null
    $before=@(Read-Usb)
    Read-Host 'Reconnect it, wait three seconds and press Enter' | Out-Null
    $new=Get-NewMarker $before @(Read-Usb)
    if ((Read-Host "Type YES to use USB $new") -ceq 'YES') {
        $config.Usb=$new
        Save-Settings
    }
    return
}

if ($Mode -eq 'Test') { Request-Audio; return }
if ($config.Usb -isnot [string] -or $config.Usb -notmatch '^[0-9a-f]{4}:[0-9a-f]{4}$') {throw 'Run Learn first.'}

$active=$Mode -eq 'Watch'
$events=[AirPodsKvm.Events]::new($active)
try {
    $was=Read-Marker
    Write-Host "$Mode started. USB $was. Ctrl+C to stop."
    while ($true) {
        Start-Sleep -Milliseconds 250
        [System.Windows.Forms.Application]::DoEvents()
        if ($events.Wake) {
            Start-Sleep -Seconds 3
            $was=Read-Marker
            $events.Wake=$events.Retry=$false
            continue
        }
        $now=Read-Marker
        if ($now -ne $was) {Write-Host (Get-Date -Format T) "USB $now"}
        $want=$active -and (Test-Trigger $was $now $events.Retry $events.Wake)
        $was=$now
        $events.Retry=$false
        if ($want) {
            try { Request-Audio } catch { Write-Warning $_.Exception.Message }
            $events.Retry=$false
            $was=Read-Marker
        }
    }
} finally { $events.Dispose() }
