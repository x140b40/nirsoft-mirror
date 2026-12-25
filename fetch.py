#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fetch.py — GitHub Actions 镜像抓取器（在 GitHub 基础设施上跑，GFW 无关）
抓取内容：
  1) utils/<tool>.zip      全部 291 个官方工具包（清单来自 tools.csv）
  2) pad/<tool>.xml        官方版本 XML（权威版本号）
  3) lang/<tool>_lng.ini   官方最新中文语言文件（工具页 trans/<id>_schinese*.zip 解出）
  4) index.html            首页 + utils.html 工具总览页
  5) pw/<tool>.txt         加密 zip 口令（工具页 "Zip File Password"，仅加密工具有）
用法（Actions 内）：python3 fetch.py
"""
import csv
import os
import re
import subprocess
import sys
import zipfile

ROOT = os.path.dirname(os.path.abspath(__file__))
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 nirsoft-mirror"


def curl(url, out=None, timeout=120, referer=None):
    cmd = ["curl", "-fsSL", "--retry", "3", "--retry-delay", "2",
           "-m", str(timeout), "-A", UA, url]
    if referer:
        cmd[1:1] = ["-e", referer]
    if out:
        cmd[1:1] = ["-o", out]
        r = subprocess.run(cmd, capture_output=True)
        return r.returncode == 0, os.path.getsize(out) if os.path.exists(out) else 0
    r = subprocess.run(cmd, capture_output=True)
    return r.returncode == 0, r.stdout


def main():
    os.chdir(ROOT)
    for d in ("utils", "pad", "lang", "site", "pw"):
        os.makedirs(d, exist_ok=True)
    tools = list(csv.DictReader(open("tools.csv", encoding="utf-8-sig")))
    ok = fail = 0

    # 1+2) 官方 zip + 版本 XML
    for t in tools:
        tid = t["id"]
        zurl = t["zip_url"]
        if not zurl.startswith("http"):
            zurl = "https://www.nirsoft.net/" + zurl.lstrip("/")
        zf = os.path.join("utils", tid + ".zip")
        home = t.get("homepage") or ""
        if not home.startswith("http"):
            home = "https://www.nirsoft.net/"
        good, size = curl(zurl, zf, referer=home)
        if not good:
            fail += 1
            print("ZIP FAIL", zurl, flush=True)
        else:
            ok += 1
        curl(t["checkver_url"], os.path.join("pad", tid + ".xml"))

    # 3) 语言文件：工具页 trans/<id>_schinese*.zip（官方最新中文；简体优先，繁体兜底）
    lng_seen = set()
    for t in tools:
        tid = t["id"]
        home = t.get("homepage") or ""
        if not home.startswith("http"):
            continue
        good, html = curl(home)
        if not good:
            continue
        txt = html.decode("utf-8", "replace")
        m = re.search(r"Zip File Password.{0,300}?copyTextToClipboard\('([^']+)'\)",
                      txt, re.S)
        if not m:
            m = re.search(r"Zip File Password:\s*<span[^>]*>([^<]+)</span>", txt, re.S)
        if m:
            with open(os.path.join("pw", tid + ".txt"), "w",
                      encoding="utf-8") as fh:
                fh.write(m.group(1).strip())
        tr = re.findall(r'href="([^"]*trans/%s_\w+\.zip)"' % re.escape(tid), txt)

        def langkey(u):
            b = u.rsplit("/", 1)[-1]
            s = b[len(tid) + 1:-4]
            if s == "schinese":
                return 0
            if s.startswith("schinese"):
                return 1
            if s.startswith("tchinese"):
                return 2
            return 9

        tr = [u for u in tr if langkey(u) < 9]
        if not tr:
            continue
        u = sorted(tr, key=langkey)[0]
        if u.startswith("//"):
            u = "https:" + u
        elif u.startswith("/"):
            u = "https://www.nirsoft.net" + u
        elif not u.startswith("http"):
            u = home.rsplit("/", 1)[0] + "/" + u
        name = "%s_lng.ini" % tid
        tmpz = os.path.join("lang", "_t.zip")
        good2, size = curl(u, tmpz, referer=home)
        if not good2:
            print("LNG ZIP FAIL", u, flush=True)
            continue
        try:
            with zipfile.ZipFile(tmpz) as zf:
                inis = [n for n in zf.namelist() if n.lower().endswith(".ini")]
                pri = [n for n in inis if n.lower().endswith("_lng.ini")] or inis
                if pri:
                    with open(os.path.join("lang", name), "wb") as fh:
                        fh.write(zf.read(pri[0]))
                    lng_seen.add(tid)
        except Exception as e:
            print("LNG EXTRACT FAIL", tid, repr(e)[:80], flush=True)
        finally:
            try:
                os.remove(tmpz)
            except OSError:
                pass
        print("LNG", tid, good2, size, flush=True)

    # 4) 首页 / 总览页快照（总览页真实路径 = /utils/index.html，/utils.html 为 404）
    for u, n in (("https://www.nirsoft.net/", "index.html"),
                 ("https://www.nirsoft.net/utils/index.html", "utils_index.html")):
        curl(u, os.path.join("site", n))

    print("zips ok=%d fail=%d lng=%d" % (ok, fail, len(lng_seen)), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())