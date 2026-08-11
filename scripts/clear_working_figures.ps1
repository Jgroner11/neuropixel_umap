# Deletes every figure in figures/working. See scripts/README.md.

$ErrorActionPreference = 'Stop'

$working = Join-Path $PSScriptRoot '..\figures\working'

if (-not (Test-Path $working)) {
    Write-Host 'Nothing to do: figures/working does not exist.'
    exit 0
}

$figures = @(Get-ChildItem -Path $working -File)

if ($figures.Count -eq 0) {
    Write-Host 'Nothing to do: figures/working is empty.'
    exit 0
}

foreach ($figure in $figures) {
    Remove-Item -Path $figure.FullName -Force
    Write-Host "  deleted $($figure.Name)"
}

Write-Host "Deleted $($figures.Count) figure(s) from figures/working."
