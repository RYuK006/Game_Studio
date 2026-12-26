<#
.SYNOPSIS
  Batch export Material Maker .ptex graphs to Godot 4 ORM textures (AO=R, Roughness=G, Metallic=B).
.EXAMPLE
  .\export_orm.ps1 -MaterialMakerExe "C:\Tools\MaterialMaker\material_maker.exe" -Size 1024
#>
param(
  [string]$MaterialMakerExe = "C:\Tools\MaterialMaker\material_maker_1_8_windows\material_maker.exe",
  [string]$SourceDir = "$PSScriptRoot\..\..\assets_src\materials",
  [string]$OutDir = "$PSScriptRoot\..\..\assets\art\materials",
  [int]$Size = 1024
)

if (-not (Test-Path $MaterialMakerExe)) {
  Write-Error "Material Maker exe not found at: $MaterialMakerExe"
  exit 1
}
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$graphs = Get-ChildItem -Path $SourceDir -Filter "*.ptex" -ErrorAction SilentlyContinue
if (-not $graphs) {
  Write-Output "No .ptex files found in $SourceDir yet."
  exit 0
}
foreach ($g in $graphs) {
  & $MaterialMakerExe --export-material -t "Godot/Godot 4 ORM" --size $Size -o $OutDir --output-file "%f" $g.FullName
  if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}
Write-Output ("ORM_EXPORT_OK count=" + $graphs.Count)
