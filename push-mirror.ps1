# push-mirror.ps1 — 一次性：创建 nirsoft-mirror 仓库并推送脚手架
# 前提：GCM 弹窗授权过一次 github.com（或已有 token）
$ErrorActionPreference = 'Stop'
Set-Location D:\WorkSpace\Project\NirSoft\mirror

if (-not (Test-Path .git)) {
    git init -b main | Out-Null
}
git config user.name "nirsoft-mirror" | Out-Null
git config user.email "mirror@users.noreply.github.com" | Out-Null
git add -A
git commit -q -m "init: nirsoft mirror scaffold (fetch.py + workflow + tools.csv)" 2>$null
if ($LASTEXITCODE -ne 0) { git commit -q --allow-empty -m "mirror: touch" }

if ($env:GH_PAT) {
    $tok = $env:GH_PAT
    $me = Invoke-RestMethod -Headers @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' } -Uri "https://api.github.com/user"
    $user = $me.login
} else {
    $cred = "protocol=https`nhost=github.com`n`n" | git credential fill
    $user = ($cred | Select-String '^username=').Line.Substring(9)
    $tok = ($cred | Select-String '^password=').Line.Substring(9)
}
"authenticated as: $user"

$repos = Invoke-RestMethod -Headers @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' } `
    -Uri "https://api.github.com/repos/$user/nirsoft-mirror" -ErrorAction SilentlyContinue
if (-not $repos) {
    Invoke-RestMethod -Headers @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' } `
        -Uri "https://api.github.com/user/repos" -Method Post -ContentType 'application/json' `
        -Body (@{ name = 'nirsoft-mirror'; auto_init = $false; has_pages = $true } | ConvertTo-Json) | Out-Null
    "repo created"
}
git remote remove origin 2>$null | Out-Null
git remote add origin "https://${user}:$tok@github.com/$user/nirsoft-mirror.git"
git push -u origin main 2>&1 | Select-Object -Last 4
"https://github.com/$user/nirsoft-mirror  (Actions: mirror-nirsoft)"