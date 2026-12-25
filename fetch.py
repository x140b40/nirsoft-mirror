#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""fetch.py — GitHub Actions 镜像抓取器（在 GitHub 基础设施上跑，GFW 无关）
抓取内容：
  1) utils/<tool>.zip      全部 291 个官方工具包（清单来自 tools.csv）
  2) pad/<tool>.xml        官方版本 XML（权威版本号）
  3) lang/<tool>_lng.ini   从各工具页 HTML 发现的官方语言文件（含中文）
  4) index.html            首页 + utils.html 工具总览页
用法（Actions 内）：python3 fetch.py
"""
import csv
import os
import re
import subprocess
import sys

ROOT = os.path.dirname(os.path.abspath(__file__))
UA = "Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 nirsoft-mirror"


def curl(url, out=None, timeout=120):
    cmd = ["curl", "-fsSL", "--retry", "3", "--retry-delay", "2",
           "-m", str(timeout), "-A", UA, url]
    if out:
        cmd[1:1] = ["-o", out]
        r = subprocess.run(cmd, capture_output=True)
        return r.returncode == 0, os.path.getsize(out) if os.path.exists(out) else 0
    r = subprocess.run(cmd, capture_output=True)
    return r.returncode == 0, r.stdout


def main():
    os.chdir(ROOT)
    for d in ("utils", "pad", "lang", "site"):
        os.makedirs(d, exist_ok=True)
    tools = list(csv.DictReader(open("tools.csv", encoding="utf-8-sig")))
    ok = fail = 0

    # 1+2) 官方 zip + 版本 XML；zip 内解出 *_lng.ini（官方最新中文语言文件在包内）
    import zipfile
    for t in tools:
        tid = t["id"]
        zf = os.path.join("utils", tid + ".zip")
        good, size = curl(t["zip_url"], zf)
        if not good:
            fail += 1
            print("ZIP FAIL", t["zip_url"], flush=True)
        else:
            ok += 1
            try:
                with zipfile.ZipFile(zf) as z:
                    for n in z.namelist():
                        if n.lower().endswith("_lng.ini"):
                            with open(os.path.join("lang", os.path.basename(n)), "wb") as fh:
                                fh.write(z.read(n))
            except Exception as e:
                print("LNG EXTRACT FAIL", tid, repr(e)[:80], flush=True)
        curl(t["checkver_url"], os.path.join("pad", tid + ".xml"))

    # 3) 语言文件：工具页 HTML 里形如 xxx_lng.ini 的链接
    lng_seen = set()
    for t in tools:
        good, html = curl(t["homepage"])
        if not good:
            continue
        for m in re.finditer(r'href="([^"]*_lng\.ini)"', html.decode("utf-8", "replace")):
            u = m.group(1)
            if u.startswith("//"):
                u = "https:" + u
            elif u.startswith("/"):
                u = "https://www.nirsoft.net" + u
            name = u.rsplit("/", 1)[-1]
            if name in lng_seen:
                continue
            lng_seen.add(name)
            good2, size = curl(u, os.path.join("lang", name))
            print("LNG", name, good2, size, flush=True)

    # 4) 首页 / 总览页快照
    for u, n in (("https://www.nirsoft.net/", "index.html"),
                 ("https://www.nirsoft.net/utils.html", "utils.html")):
        curl(u, os.path.join("site", n))

    print("zips ok=%d fail=%d lng=%d" % (ok, fail, len(lng_seen)), flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())