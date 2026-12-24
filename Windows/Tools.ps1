# Run once in 64-bit Windows PowerShell. No downloads on login.
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Common.ps1"
$root=Get-PodsRoot
$arch=if ($env:PROCESSOR_ARCHITECTURE -eq 'ARM64') {'arm64'} else {'x64'}
Add-Type -AssemblyName System.IO.Compression.FileSystem
[void][IO.Directory]::CreateDirectory($root)
foreach ($package in Get-PodsPackages $arch) {
    $target=Join-Path $root $package.File
    if (Test-Path -LiteralPath $target) { Assert-Pin $target $package.ExeHash; continue }
    $tmp=Join-Path $root ([guid]::NewGuid().ToString())
    $zip="$tmp.zip"
    try {
        Invoke-WebRequest -UseBasicParsing $package.Url -OutFile $zip -TimeoutSec 90
        Assert-Pin $zip $package.ArchiveHash
        $archive=[IO.Compression.ZipFile]::OpenRead($zip)
        try {
            $entry=$archive.GetEntry($package.File)
            [IO.Compression.ZipFileExtensions]::ExtractToFile($entry,$tmp)
        } finally { $archive.Dispose() }
        Assert-Pin $tmp $package.ExeHash
        [IO.File]::Move($tmp,$target)
    } finally {
        [IO.File]::Delete($zip)
        [IO.File]::Delete($tmp)
    }
}
Write-Host 'Tools verified. Connect the AirPods and run Setup.'
