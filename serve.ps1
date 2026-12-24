# Build wxmd to JS ESM and launch local browser preview
$env:Path = "$env:USERPROFILE\.moon\bin;$env:Path"
moon build --target js
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

Write-Host ""
Write-Host "wxmd Playground running at: http://localhost:8080/web/" -ForegroundColor Cyan
python -m http.server 8080 --bind 127.0.0.1
