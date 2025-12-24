Param(
  [string]$OutDir = "./_out_win32"
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outPath = (Resolve-Path (Join-Path $repoRoot $OutDir) -ErrorAction SilentlyContinue)
if (-not $outPath) {
  New-Item -ItemType Directory -Force -Path (Join-Path $repoRoot $OutDir) | Out-Null
  $outPath = (Resolve-Path (Join-Path $repoRoot $OutDir)).Path
}

$image = "emptyepsilon-win-cross:local"

# Clean confusing leftovers from prior runs.
Get-ChildItem -LiteralPath $outPath -Filter "EmptyEpsilon.exe" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $outPath -Filter "EmptyEpsilon.zip" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $outPath -Filter "Win32_EmptyEpsilon_EE-*.zip" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue

Write-Host "Building builder image $image ..."
docker build -f (Join-Path $repoRoot "docker\Dockerfile.win-cross") -t $image $repoRoot

Write-Host "Running build container (outputs -> $outPath) ..."
docker run --rm `
  -v "${repoRoot}:/src" `
  -v "${outPath}:/out" `
  $image

Write-Host "Done. Check: $outPath"
