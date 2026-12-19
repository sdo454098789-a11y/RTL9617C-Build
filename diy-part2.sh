#!/bin/bash
#
# OpenWrt DIY script part 2 (After Update feeds)
# 用 hzdrro 的 rtl9617c-fxs（含 SIP 语音）替换 feed 中默认的 crysister 子模块
set -euo pipefail

FXS_REPO="https://github.com/hzdrro/rtl9617c-fxs.git"
# 固定到 2026-12-19 的提交（add lightweight SIP daemon and share H.248 media engine）
# 以后想追新：改成 main 分支，或在 GitHub 上查新 commit 替换这一行
FXS_COMMIT="7af6754ac82d7d6ac6450b0649eced6e354dc89e"
FXS_DIR="feeds/rtl9617c/rtl9617c-fxs"

# 1) 删除旧的 fxs 子模块目录，换成 hzdrro 仓库（保持同级目录结构，SIP 包要引用 ../rtl9617c-fxs-h248/src）
rm -rf "$FXS_DIR"
git init -q "$FXS_DIR"
git -C "$FXS_DIR" remote add origin "$FXS_REPO"
git -C "$FXS_DIR" fetch --depth 1 origin "$FXS_COMMIT"
git -C "$FXS_DIR" checkout -q FETCH_HEAD

# 2) 只重建 rtl9617c 这个 feed 的索引（让新增的 rtl9617c-fxs-sip 被扫描到）
./scripts/feeds update -i rtl9617c

# 3) 重新安装该 feed 的包（已有的会跳过，新增的会创建符号链接）
./scripts/feeds install -a -p rtl9617c

# 4) 自检：没准备好就直接失败，避免白跑一两个小时的编译
test -f feeds/rtl9617c/rtl9617c-fxs/rtl9617c-fxs-sip/Makefile
test -L package/feeds/rtl9617c/rtl9617c-fxs-sip
echo "== FXS + SIP feed is ready =="
