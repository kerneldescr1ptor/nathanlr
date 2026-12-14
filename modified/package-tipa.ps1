# Package the Theos-built NathanLR.app into a TrollStore-installable .tipa.
#
# The upstream build.sh did:
#   codesign -f -s - Payload/NathanLR.app/NathanLR \
#       --entitlements usprebooter/usprebooter.entitlements \
#       --identifier com.nathan.nathanlr
#   zip -vr nathanlr.tipa Payload/
#
# Windows has no codesign, so we use rcodesign (apple-platform-rs) for the
# ad-hoc signature. Pass its path explicitly:
#
#   .\package-tipa.ps1 -Rcodesign C:\path\to\rcodesign.exe
#
# If -Rcodesign is omitted the script still packages, but the binary keeps
# whatever signature it already had (Theos' ldid stub on Windows is a no-op).

param(
    [string]$AppPath = ".theos/obj/debug/NathanLR.app",
    [string]$OutFile = "packages/nathanlr-modified.tipa",
    [string]$Entitlements = "usprebooter/usprebooter.entitlements",
    [string]$Rcodesign = "",
    [string]$BinaryIdentifier = "com.nathan.nathanlr.modified",
    [string]$ExecutableName = "NathanLR"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$app = (Resolve-Path $AppPath).Path
$exe = Join-Path $app $ExecutableName
if (-not (Test-Path $exe)) { throw "Missing app binary: $exe" }

if ($Rcodesign -ne "") {
    $rc = (Resolve-Path $Rcodesign).Path
    & $rc sign --entitlements-xml-file $Entitlements --binary-identifier $BinaryIdentifier $exe
    if ($LASTEXITCODE -ne 0) { throw "rcodesign failed with exit code $LASTEXITCODE" }
}

$outPath = if ([System.IO.Path]::IsPathRooted($OutFile)) {
    $OutFile
} else {
    Join-Path (Get-Location) $OutFile
}
$outDir = Split-Path -Parent $outPath
if ($outDir -ne "") { New-Item -ItemType Directory -Force -Path $outDir | Out-Null }
if (Test-Path $outPath) { Remove-Item -Force $outPath }

# Build the zip manually: Windows' ZipFile.CreateFromDirectory writes
# backslash separators, which iOS unzip implementations do not treat as
# directories. Also set Unix mode bits so the executable stays executable.
$zip = [System.IO.Compression.ZipFile]::Open(
    $outPath,
    [System.IO.Compression.ZipArchiveMode]::Create)

function Add-Directory([string]$Name) {
    $entry = $zip.CreateEntry($Name, [System.IO.Compression.CompressionLevel]::NoCompression)
    $entry.ExternalAttributes = 0x41ED -shl 16   # 040755
}

Add-Directory "Payload/"
Add-Directory "Payload/NathanLR.app/"

Get-ChildItem $app -Recurse -File | ForEach-Object {
    $relative = $_.FullName.Substring($app.Length + 1).Replace('\', '/')
    $entry = $zip.CreateEntry(
        "Payload/NathanLR.app/$relative",
        [System.IO.Compression.CompressionLevel]::Optimal)
    $mode = if ($relative -eq $ExecutableName) { 0x81ED } else { 0x81A4 }  # 0100755 / 0100644
    $entry.ExternalAttributes = $mode -shl 16
    $source = [System.IO.File]::OpenRead($_.FullName)
    $target = $entry.Open()
    try { $source.CopyTo($target) } finally { $target.Dispose(); $source.Dispose() }
}

$zip.Dispose()
$info = Get-Item $outPath
Write-Host ("Wrote {0} ({1:N0} bytes)" -f $info.FullName, $info.Length)
