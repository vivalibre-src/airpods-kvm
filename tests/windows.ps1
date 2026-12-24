# Hardware-free tests for Windows PowerShell 5.1 and pwsh.
$ErrorActionPreference='Stop'
$dir=Join-Path (Split-Path $PSScriptRoot -Parent) Windows
foreach ($file in Get-ChildItem $dir -Filter '*.ps1') {
    $err=$null
    [void][System.Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$null,[ref]$err)
    if ($err.Count) {throw $err[0]}
}
if ($env:OS -eq 'Windows_NT' -and !('AirPodsKvm.Events' -as [type])) {
    Add-Type -AssemblyName System.Windows.Forms
    Add-Type -ReferencedAssemblies System.Windows.Forms -Path "$dir/Native.cs"
}
. "$dir/Common.ps1"
function Check($condition,$message) { if (!$condition) {throw $message} }
function Must-Fail([scriptblock]$body) {
    try { &$body } catch {return}
    throw "Unexpected success $body"
}
foreach ($arch in 'x64','arm64') {
    foreach ($package in Get-PodsPackages $arch) {
        Check ($package.ExeHash -match '^[a-f0-9]{64}$' -and $package.ArchiveHash -match '^[a-f0-9]{64}$') 'Hash length'
    }
}
Must-Fail {Assert-Pin "$dir/Common.ps1" ('0'*64)}
$usb=@(Get-UsbIds @('USB\VID_AB12&PID_0006\demo','USB\VID_AB12&PID_0006&MI_00\demo'))
Check ($usb.Count -eq 1) 'Composite device duplicated'
Check ((Get-NewMarker @() $usb) -eq 'AB12:0006') 'Learn'
Must-Fail {Get-NewMarker $usb $usb}
Must-Fail {Get-NewMarker @() ($usb+$usb)}
Check ((Get-MarkerState ($usb+$usb) $usb[0]) -eq 'Ambiguous') 'Duplicate'
Check ((Get-MarkerState @() $usb[0]) -eq 'Absent') 'Hold'
Check (Test-Trigger Absent Present $false $false) 'Arrival'
Check (Test-Trigger Present Present $true $false) 'Retry'
Check (!(Test-Trigger Present Present $false $false)) 'Duplicate event'
Check (!(Test-Trigger Absent Present $true $true)) 'Wake'
Check (!(Test-Trigger Present Absent $true $false)) 'Removal'
Check (!(Test-Trigger Ambiguous Present $false $false)) 'Ambiguity'
$pair="Alex's AirPods Pro  Connected  Audio"
$name="Alex's AirPods Pro"
Assert-Pair @($pair) $name -Connected
Must-Fail {Assert-Pair @($pair,$pair) $name}
Must-Fail {Assert-Pair @($pair) 'AirPods'}
Must-Fail {Assert-Name 'AirPods"invalid'}
Must-Fail {Assert-Pair @("$name  Disconnected  Audio") $name -Connected}
$id='{0.0.0.00000000}.{11111111-1111-1111-1111-111111111111}'
$sample=[pscustomobject]@{Direction='Render';Type='Device';'Device State'='Active';Name='Headphones';'Device Name'="$name Stereo";'Item ID'=$id;Default='Render';'Default Multimedia'='Render'}
$handsFree=$sample.PSObject.Copy();$handsFree.Name='Hands-Free AG Audio'
$mic=$sample.PSObject.Copy();$mic.Direction='Capture'
$fake=@($sample,$mic,$handsFree)
Check (@(Get-Stereo $fake $name $id).Count -eq 1) 'Stereo'
Check (@(Get-Stereo $fake 'AirPods Pro' $id).Count -eq 0) 'Partial name'
Assert-TimeBudget 9.99
Must-Fail {Assert-TimeBudget 10}
Check (@(Get-Stereo $fake 'Other AirPods' $id).Count -eq 0) 'Mismatched device'
Check (@(Get-Stereo $fake $name 'other').Count -eq 0) 'Wrong endpoint'
$bt='bt';$sv='sv';$config=[pscustomobject]@{Name=$name;Endpoint=$id}
function Read-Playback { $fake }
function Assert-Current {if($script:lost){throw 'USB lost'}}
function Invoke-Utility($tool,$command) {
    if ($command -eq 'list') {return $pair}
    $script:writes+=$command
}
$script:writes=@()
Request-Audio
Check (($writes -join '|') -eq ('connect "'+$name+'"|/SetDefault "'+$id+'" 0|/SetDefault "'+$id+'" 1')) 'Incorrect output changes'
$script:lost=$true;$script:writes=@()
Must-Fail {Request-Audio}
Check ($writes.Count -eq 1) 'Stale request changed playback'
'Windows fixtures passed'
