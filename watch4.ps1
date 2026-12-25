# watch4.ps1 — 等 referer 修复后的新 run 完成 → codeload 拉回 → 终验
$ErrorActionPreference = 'Stop'
$tok = $env:GH_PAT
$H = @{ Authorization = "Bearer $tok"; Accept = 'application/vnd.github+json' }
$repo = 'x140b40/nirsoft-mirror'
$start = (Get-Date).ToUniversalTime()
$deadline = (Get-Date).AddMinutes(22)
$new = $null
while ((Get-Date) -lt $deadline) {
    $r = Invoke-RestMethod -Headers $H -Uri "https://api.github.com/repos/$repo/actions/runs?per_page=3"
    $run = $r.workflow_runs | Select-Object -First 1
    if ($run) {
        $cr = [datetime]($run.created_at -replace 'Z$', '')
        if ($cr -gt $start.AddSeconds(-30)) {
            "$(Get-Date -Format 'HH:mm:ss') NEW run head=$($run.head_sha.Substring(0,7)) $($run.status)/$($run.conclusion) created=$($run.created_at)"
            if ($run.status -eq 'completed') { $new = $run; break }
        }
        else { "$(Get-Date -Format 'HH:mm:ss') waiting for new run..." }
    }
    Start-Sleep 25
}
if (-not $new) { "no new run within budget"; exit 1 }
$env:NIRSOFT_MIRROR_REPO = $repo
& powershell -NoProfile -ExecutionPolicy Bypass -File D:\WorkSpace\Project\NirSoft\mirror\pull-mirror.ps1
python -X utf8 D:\WorkSpace\Project\NirSoft\verify_official.py 2>&1 | Select-Object -First 8
"LANG files: " + (Get-ChildItem D:\WorkSpace\Project\NirSoft\downloads\official\lang -File -ErrorAction SilentlyContinue).Count