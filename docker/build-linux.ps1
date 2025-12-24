Param(
  [string]$OutDir = "./_out_linux"
)

$ErrorActionPreference = "Stop"

$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outPath = (Resolve-Path (Join-Path $repoRoot $OutDir) -ErrorAction SilentlyContinue)
if (-not $outPath) {
  New-Item -ItemType Directory -Force -Path (Join-Path $repoRoot $OutDir) | Out-Null
  $outPath = (Resolve-Path (Join-Path $repoRoot $OutDir)).Path
}

# Clean confusing leftovers from prior runs.
Get-ChildItem -LiteralPath $outPath -Filter "Linux_EmptyEpsilon_EE-*.deb" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
Get-ChildItem -LiteralPath $outPath -Filter "EmptyEpsilon.deb" -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue

$image = "emptyepsilon-linux:local"

Write-Host "Building builder image $image ..."
docker build -f (Join-Path $repoRoot "docker\Dockerfile.linux") -t $image $repoRoot

Write-Host "Running build container (outputs -> $outPath) ..."
docker run --rm `
  -v "${repoRoot}:/src" `
  -v "${outPath}:/out" `
  $image

Write-Host "Done. Check: $outPath"
