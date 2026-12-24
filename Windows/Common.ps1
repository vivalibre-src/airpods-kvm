# No device access on import. Tests also use these selectors.
function Get-PodsPackages([string]$Architecture) {
    if ($Architecture -notin 'x64','arm64') { throw 'Unsupported architecture.' }
    $arm = $Architecture -eq 'arm64'
    [pscustomobject]@{
        File='btaudio.exe'
        Url="https://github.com/chrispoulter/bluetooth-audio-switch/releases/download/v1.0.3/btaudio-1.0.3-win-$Architecture.zip"
        ArchiveHash=if ($arm) {'3bf2391602048fbbda5bc9463f402c87ce65072152c16c669b86accad7a27890'} else {'75376201b0681924ba15cb38fdec2e148359e8141d587de43b031e0635f88063'}
        ExeHash=if ($arm) {'3b8b1cc6bb6b340f53d2409dda2c77dc17c2bd1ec27c25aaf49f79b02b7c6782'} else {'8a9428a45924d591cc8fe1546f814af1be263cd193cabcc45e53b345bae8eabd'}
    }
    [pscustomobject]@{
        File='SoundVolumeView.exe'
        Url='https://www.nirsoft.net/utils/soundvolumeview-x64.zip'
        ArchiveHash='ee2c45553fb9fb31b71db88b537c18e25c1a387a4a9009d081bdb38265c68e1f'
        ExeHash='b5af5bd60f7a29af8cb4d8a566382b90f0fe07cac97228d218cb913f3382d647'
    }
}

function Get-PodsRoot {
    if ($env:OS -ne 'Windows_NT' -or ![Environment]::Is64BitProcess) { throw 'Use 64-bit Windows PowerShell.' }
    $version = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    if ([int]$version.CurrentBuildNumber -lt 19041) { throw 'Windows build 19041 or later required.' }
    if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -and [int]$version.CurrentBuildNumber -lt 22000) {
        throw 'SoundVolumeView x64 requires an x64-capable Windows installation.'
    }
    Join-Path ([Environment]::GetFolderPath('LocalApplicationData')) 'AirPodsKVM'
}

function Assert-Pin($Path,$Expected) {
    if ((Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash -ne $Expected) {
        throw "Unexpected file contents at $Path. Stop and check the upstream release."
    }
}

function Get-UsbIds($Instances) {
    foreach ($instance in $Instances) {
        if ($instance -match '^USB\\VID_([0-9A-F]{4})&PID_([0-9A-F]{4})\\') {
            "$($Matches[1]):$($Matches[2])"
        }
    }
}

function Get-NewMarker($Before,$After) {
    $new = @($After | Where-Object { $_ -notin $Before })
    if ($new.Count -ne 1) { throw 'Connect exactly one unique USB accessory and repeat Learn.' }
    $new[0]
}

function Get-MarkerState($Ids,$Marker) {
    $count = @($Ids | Where-Object { $_ -eq $Marker }).Count
    if ($count -eq 0) { return 'Absent' }
    if ($count -eq 1) { return 'Present' }
    return 'Ambiguous'
}

function Test-Trigger($Before,$After,$Retry,$Woke) {
    return !$Woke -and $After -eq 'Present' -and ($Before -eq 'Absent' -or $Retry)
}

function Assert-Name([string]$Name) {
    if ($Name -ne $Name.Trim() -or $Name -notmatch 'AirPods' -or $Name -match '["\x00-\x1f\\]' -or $Name.StartsWith('-')) {
        throw 'Use a simple Bluetooth name containing AirPods.'
    }
}

function Assert-Pair($Lines,[string]$Name,[switch]$Connected) {
    Assert-Name $Name
    $states = @(foreach ($line in $Lines) {
        if ($line -match '^\s*(.+?)\s+(Connected|Disconnected)\s+Audio\s*$' -and $Matches[1].Trim() -eq $Name) {
            $Matches[2]
        }
    })
    if ($states.Count -ne 1 -or ($Connected -and $states[0] -ne 'Connected')) {
        throw 'Expected one exact Bluetooth name. Connect the intended AirPods and repeat Setup.'
    }
}

function Get-Stereo($Rows,[string]$Name,[string]$Endpoint) {
    Assert-Name $Name
    # Windows presents stereo as either the bare name or a decorated label.
    # A substring alone could select someone else's similarly named headset.
    $pattern = '^(?:Headphones? \()?'+[regex]::Escape($Name)+'(?: Stereo)?\)?$'
    foreach ($row in $Rows) {
        $label = "$($row.'Device Name') $($row.Name)"
        if ($row.Direction -eq 'Render' -and $row.Type -eq 'Device' -and
            $row.'Device State' -eq 'Active' -and $label -notmatch 'Hands.Free|AG Audio' -and
            ($row.'Device Name' -match $pattern -or $row.Name -match $pattern) -and
            $row.'Item ID' -match '^\{0\.0\.0\.00000000\}\.\{[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}\}$' -and
            (!$Endpoint -or $row.'Item ID' -eq $Endpoint)) { $row }
    }
}

function Assert-TimeBudget([double]$Seconds) {
    if ($Seconds -ge 10) { throw 'Connection timed out. Press Retry.' }
}

function Request-Audio {
    $deadline=[Diagnostics.Stopwatch]::StartNew()
    Assert-Pair @(Invoke-Utility $bt 'list') $config.Name
    $null=Invoke-Utility $bt ('connect "' + $config.Name + '"')
    do {
        Start-Sleep -Milliseconds 250
        Assert-Current
        $row=@(Get-Stereo @(Read-Playback) $config.Name $config.Endpoint)
    } until ($row.Count -eq 1)
    # Only the matched render endpoint. Never touch the communications role.
    foreach ($role in 0,1) {
        $null=Invoke-Utility $sv ('/SetDefault "' + $row[0].'Item ID' + '" ' + $role)
    }
    $check=Get-Stereo @(Read-Playback) $config.Name $config.Endpoint
    $yes=@('Render','Yes','Playback')
    if ($check.Default -notin $yes -or $check.'Default Multimedia' -notin $yes) {
        throw 'Could not confirm stereo defaults. Check Sound.'
    }
    Write-Host ('Stereo ready in {0:N1} s' -f $deadline.Elapsed.TotalSeconds)
}
