# pull-raw.ps1 — raw.githubusercontent 增量拉回：lang/* 全量 + 32 个修好的 zip
$ErrorActionPreference = 'Stop'
$repo = 'x140b40/nirsoft-mirror'
$dst = 'D:\WorkSpace\Project\NirSoft\downloads\official'
$base = "https://raw.githubusercontent.com/$repo/main"
$H = @{ Authorization = "Bearer $env:GH_PAT"; Accept = 'application/vnd.github+json' }
$r = Invoke-RestMethod -Headers $H -Uri "https://api.github.com/repos/$repo/git/trees/HEAD?recursive=1"
$want = @($r.tree | Where-Object { $_.path -like 'lang/*' -and $_.type -eq 'blob' })
New-Item -ItemType Directory -Force -Path "$dst\lang" | Out-Null
$n = 0
foreach ($f in $want) {
    $out = Join-Path "$dst\lang" ($f.path.Split('/')[-1])
    curl.exe -sSL -m 120 -o $out "$base/$($f.path)"
    $n++
    if ($n % 60 -eq 0) { "lang $n/$($want.Count)" }
}
"lang synced: $n/$($want.Count)"
$ids = @('browsertools', 'chromepass', 'credentialsfileview', 'dataprotectiondecryptor',
    'dialupass', 'domainlookuptools', 'encryptedregview', 'iepv', 'lsasecretsdump',
    'lsasecretsview', 'mailpv', 'mspass', 'netpass', 'networktools', 'operapassview',
    'outlooktools', 'passrec', 'passwordfox', 'progtools', 'pspv', 'pstpassword',
    'rdpv', 'regtools', 'routerpassview', 'sniffpass', 'systools', 'vaultpasswordview',
    'videoaudiotools', 'vncpassview', 'webbrowserpassview', 'wirelesskeyview',
    'pocketasterisk')
foreach ($id in $ids) {
    curl.exe -sSL -m 300 -o "$dst\utils\$id.zip" "$base/utils/$id.zip"
}
"utils zips synced: $($ids.Count) | pocketasterisk: $((Get-Item "$dst\utils\pocketasterisk.zip").Length)"