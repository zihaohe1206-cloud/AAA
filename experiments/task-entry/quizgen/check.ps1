$ok = (Test-Path quiz.md) -and (Test-Path key.md)
if ($ok) { $n = (Select-String -Path quiz.md -Pattern '^\s*(Q|\d+[.)])').Count; if ($n -lt 12) { $ok = $false } }
if ($ok) { exit 0 } else { exit 1 }
