[CmdletBinding()]
param(
    [Parameter(Position=0)][string]$Etape = 'bilan',
    [string]$Campagne = 'orcl19'
)
$ErrorActionPreference = 'Stop'
Push-Location -LiteralPath $PSScriptRoot
try {
    python -X utf8 tests/campagne.py $Etape --campagne $Campagne
    if ($LASTEXITCODE -ne 0) { throw "Etape non validee. Consulter le bilan." }
} finally {
    Pop-Location
}
