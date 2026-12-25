# watch3.ps1 — 等 rebase 后 push 触发的新 run 完成 → codeload 拉回 → 终验
$ErrorActionPreference = 'Stop'
$tok = $env:GH_PAT
$H = @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' }
$repo = 'x140b40/nirsoft-mirror'
$deadline = (Get-Date).AddMinutes(22)
$new = $null
while ((Get-Date) -lt $deadline) {
    $r = Invoke-RestMethod -Headers $H -Uri "https://api.github.com/repos/$repo/actions/runs?per_page=3"
    $run = $r.workflow_runs | Select-Object -First 1
    if ($run -and $run.head_sha.Substring(0, 7) -ne '8ce3b3f') {
        "$(Get-Date -Format 'HH:mm:ss') NEW run head=$($run.head_sha.Substring(0,7)) $($run.status)/$($run.conclusion)"
        if ($run.status -eq 'completed') { $new = $run; break }
    }
    else { "$(Get-Date -Format 'HH:mm:ss') waiting push/run..." }
    Start-Sleep 25
}
if (-not $new) { "no new run within budget"; exit 1 }
$env:NIRSOFT_MIRROR_REPO = $repo
& powershell -NoProfile -ExecutionPolicy Bypass -File D:\WorkSpace\Project\NirSoft\mirror\pull-mirror.ps1
python -X utf8 D:\WorkSpace\Project\NirSoft\verify_official.py 2>&1 | Select-Object -First 8
"LANG files: " + (Get-ChildItem D:\WorkSpace\Project\NirSoft\downloads\official\lang -File -ErrorAction SilentlyContinue).Count