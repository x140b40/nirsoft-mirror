# pull-mirror.ps1 — Actions 首轮跑完后：codeload 拉回 nirsoft-mirror 全量并解包到 downloads/official
$ErrorActionPreference = 'Stop'
$repo = $env:NIRSOFT_MIRROR_REPO   # e.g. octocat/nirsoft-mirror
if (-not $repo) { throw "set NIRSOFT_MIRROR_REPO (user/repo)" }
$dst = 'D:\WorkSpace\Project\NirSoft\downloads\official'
$zip = Join-Path $env:TEMP 'mirror_pull.zip'
curl.exe -sSL -m 900 -o $zip "https://codeload.github.com/$repo/zip/refs/heads/main"
"pulled: $((Get-Item $zip).Length) bytes"
Expand-Archive -LiteralPath $zip -DestinationPath $env:TEMP -Force
$root = Get-ChildItem $env:TEMP -Directory -Filter 'nirsoft-mirror-*' | Sort-Object LastWriteTime -Descending | Select-Object -First 1
foreach ($d in 'utils', 'pad', 'lang', 'site') {
    $src = Join-Path $root.FullName $d
    if (Test-Path $src) {
        New-Item -ItemType Directory -Force -Path (Join-Path $dst $d) | Out-Null
        Copy-Item (Join-Path $src '*') (Join-Path $dst $d) -Force
        $n = (Get-ChildItem (Join-Path $dst $d) -File).Count
        "synced $d => $n files"
    } else { "MISSING in mirror: $d" }
}
