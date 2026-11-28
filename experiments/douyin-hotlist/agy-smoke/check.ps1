$f = Get-ChildItem out -Filter *.json -ErrorAction SilentlyContinue | Select-Object -First 1; if ($f -and ((Get-Content -Raw $f.FullName) -match 'nectarlink')) { 'PASS'; exit 0 }; 'FAIL'; exit 1
