# Moves every figure in figures/working to figures/past. See scripts/README.md.

$ErrorActionPreference = 'Stop'

$figuresRoot = Join-Path $PSScriptRoot '..\figures'
$working = Join-Path $figuresRoot 'working'
$past = Join-Path $figuresRoot 'past'

if (-not (Test-Path $working)) {
    Write-Host 'Nothing to do: figures/working does not exist.'
    exit 0
}

$figures = @(Get-ChildItem -Path $working -File)

if ($figures.Count -eq 0) {
    Write-Host 'Nothing to do: figures/working is empty.'
    exit 0
}

if (-not (Test-Path $past)) {
    New-Item -ItemType Directory -Path $past | Out-Null
}

$moved = 0
$skipped = 0

foreach ($figure in $figures) {
    $destination = Join-Path $past $figure.Name

    # Figure names are timestamped, so a collision means the same file is
    # already archived. Keep the archived copy rather than overwriting it.
    if (Test-Path $destination) {
        Write-Host "  skipped $($figure.Name) (already in figures/past)"
        $skipped++
        continue
    }

    Move-Item -Path $figure.FullName -Destination $destination
    Write-Host "  moved $($figure.Name)"
    $moved++
}

Write-Host "Moved $moved figure(s) to figures/past, skipped $skipped."
