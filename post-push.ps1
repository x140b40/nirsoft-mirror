# post-push.ps1 — push 成功后：等 Actions 首轮完成 → 拉回镜像 → 终验
$ErrorActionPreference = 'Stop'
$tok = $env:GH_PAT
$repo = 'x140b40/nirsoft-mirror'
$H = @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' }

# 等 workflow 跑完（最多 15 分钟）
$deadline = (Get-Date).AddMinutes(15)
$run = $null
while ((Get-Date) -lt $deadline) {
    $r = Invoke-RestMethod -Headers $H -Uri "https://api.github.com/repos/$repo/actions/runs?per_page=3"
    $run = $r.workflow_runs | Select-Object -First 1
    if ($run) {
        "run: $($run.name) status=$($run.status) conclusion=$($run.conclusion) head=$($run.head_sha.Substring(0,7))"
        if ($run.status -eq 'completed') { break }
    } else { "no runs yet" }
    Start-Sleep 20
}
if (-not $run -or $run.status -ne 'completed') { "run not completed; pulling anyway"; }

# 拉回镜像
$env:NIRSOFT_MIRROR_REPO = $repo
& powershell -NoProfile -ExecutionPolicy Bypass -File D:\WorkSpace\Project\NirSoft\mirror\pull-mirror.ps1

# 终验
python -X utf8 D:\WorkSpace\Project\NirSoft\verify_official.py
