$ErrorActionPreference = 'Stop'
Push-Location (Split-Path $PSScriptRoot -Parent)
try {
    foreach ($file in @('README.md','SECURITY.md','docs/control-mapping.md','reports/incident-template.md')) {
        if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing $file" }
    }
    foreach ($sample in @('terraform/test.tfstate','terraform/backend.hcl','private/test.txt','evidence/raw/test.json','.env')) {
        git check-ignore -q -- $sample
        if ($LASTEXITCODE -ne 0) { throw "Unprotected path $sample" }
    }
    git diff --cached --check
    if ($LASTEXITCODE -ne 0) { throw 'Staged whitespace issues' }
    Write-Output 'Foundation checks passed'
} finally { Pop-Location }
