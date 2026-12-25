# nirsoft-mirror

www.nirsoft.net 全量镜像（GitHub Actions 抓取；本机 GFW 对 `nirsoft.net` 关键词 RST，GitHub 基础设施直连无障碍）。

## 内容（每次 push / 每周一 03:23 UTC cron 全量重抓）
| 路径 | 内容 | 数量 |
|---|---|---|
| `utils/<tool>.zip` | 官方工具包（带 Referer 下载；7 个加密 zip 见 `pw/`） | 291 |
| `pad/<tool>.xml` | 官方版本 XML（权威版本号） | 291 |
| `lang/<tool>_lng.ini` | 官方最新中文语言文件（工具页 `trans/<id>_schinese.zip` 解出，简体优先） | 247 |
| `pw/<tool>.txt` | 加密 zip 口令（工具页 `Zip File Password:`） | 7 |
| `site/index.html` | 首页 + 工具总览页快照 | 2 |
| `tools.csv` | 291 工具清单（id / homepage / zip_url / sha256） | — |

## 抓取器
- `fetch.py`：Actions 内运行（`mirror.yml`：push / dispatch / cron）。要点：zip 下载**必须带 Referer**（否则 200 + 3269B `Error 403: Missing HTTP referer` 页）；trans 相对链接按 homepage 目录绝对化。
- `pull-mirror.ps1`（codeload 全量）/ `pull-raw.ps1`（raw 增量，需 `GH_PAT` + `NIRSOFT_MIRROR_REPO`）。
- 本地拉回后终验：`../verify_official.py`（sha256 vs scoop 清单 + readme/exe 版本 vs pad）。

## Pages 站点
https://x140b40.github.io/nirsoft-mirror/ —— `site/index.html` + `site/utils_index.html` 快照（run12 首次部署成功，2026-12-25）。
踩坑：① deploy-pages 走 `POST /pages/deployments`，仓库须**先启用 Pages**（UI Settings→Pages→Source: GitHub Actions；PAT 无 Administration 权限 403 建不了站）；② 2026-12 新 runner（2.338.x）**不再向 run 步注入 `GITHUB_TOKEN` env**（len=0，curl/gh 报 401），步内要用须显式 `${{ github.token }}`；③ workflow `permissions` 合法 scope 无 `administration`（误加 = yml 解析失败 = run 0 job 秒挂）。

## 校验状态（2026-12-25）
zip 291/291 | sha256 对 ScoopInstaller 清单 159/159 | 版本 vs pad：ok 280 / pad 滞后 2（mspass、rdpv）/ 包 zip 9 | lang 247。