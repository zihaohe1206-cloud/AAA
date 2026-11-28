if (Test-Path answer.txt) { if ((Get-Content answer.txt) -eq '42') { 'PASS'; exit 0 } }; 'FAIL'; exit 1
