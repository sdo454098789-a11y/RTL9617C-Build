#!/bin/bash
#
# OpenWrt DIY script part 2 (After Update feeds)
# 用 hzdrro 的 rtl9617c-fxs（含 SIP 语音）替换 feed 中默认的 crysister 子模块
set -euo pipefail

FXS_REPO="https://github.com/hzdrro/rtl9617c-fxs.git"
# 固定到 2026-12-19 的提交（add lightweight SIP daemon and share H.248 media engine）
FXS_COMMIT="7af6754ac82d7d6ac6450b0649eced6e354dc89e"
FXS_DIR="feeds/rtl9617c/rtl9617c-fxs"

# 1) 删除旧的 fxs 子模块目录，换成 hzdrro 仓库
rm -rf "$FXS_DIR"
git init -q "$FXS_DIR"
git -C "$FXS_DIR" remote add origin "$FXS_REPO"
git -C "$FXS_DIR" fetch --depth 1 origin "$FXS_COMMIT"
git -C "$FXS_DIR" checkout -q FETCH_HEAD

# 2) 修正电信 IMS 外呼号码：补 +86 并带 user=phone，避免呼出提示空号
python3 - <<'PY'
from pathlib import Path
p = Path("feeds/rtl9617c/rtl9617c-fxs/rtl9617c-fxs-sip/src/ua.c")
s = p.read_text()
old = 'snprintf(d->remote, sizeof(d->remote), "sip:%s@%s", u->digits, u->cfg.domain);'
new = '''char e164[SIP_DIGITS + 8];
\tif (!strncmp(u->digits, "00", 2))
\t\tsnprintf(e164, sizeof(e164), "+%s", u->digits + 2);
\telse if (u->digits[0] == '0')
\t\tsnprintf(e164, sizeof(e164), "+86%s", u->digits + 1);
\telse
\t\tsnprintf(e164, sizeof(e164), "+86%s", u->digits);
\tsnprintf(d->remote, sizeof(d->remote), "sip:%s@%s;user=phone", e164, u->cfg.domain);'''
if s.count(old) != 1:
    raise SystemExit("ua.c patch failed: target line not found")
p.write_text(s.replace(old, new))
PY

# 3) 自检补丁确实写进去了
test -f "$FXS_DIR/rtl9617c-fxs-sip/src/ua.c"
grep -q 'user=phone' "$FXS_DIR/rtl9617c-fxs-sip/src/ua.c"

# 4) 只重建 rtl9617c 这个 feed 的索引，让新增的 rtl9617c-fxs-sip 被扫描到
./scripts/feeds update -i rtl9617c

# 5) 重新安装该 feed 的包
./scripts/feeds install -a -p rtl9617c

# 6) 自检：没准备好就直接失败
test -f feeds/rtl9617c/rtl9617c-fxs/rtl9617c-fxs-sip/Makefile
test -L package/feeds/rtl9617c/rtl9617c-fxs-sip
echo "== FXS + SIP feed is ready (E.164 dial patch applied) =="
