#!/bin/bash
#
# https://github.com/P3TERX/Actions-OpenWrt
# File name: diy-part2.sh
# Description: OpenWrt DIY script part 2 (After Update feeds)
#
# Copyright (c) 2019-2024 P3TERX <https://p3terx.com>
#
# This is free software, licensed under the MIT License.
# See /LICENSE for more information.
#

# Modify default IP
#sed -i 's/192.168.1.1/192.168.50.5/g' package/base-files/files/bin/config_generate

# Modify default theme
#sed -i 's/luci-theme-bootstrap/luci-theme-argon/g' feeds/luci/collections/luci/Makefile

# Modify hostname
#sed -i 's/OpenWrt/P3TERX-Router/g' package/base-files/files/bin/config_generate
# ============================================================
# 用 hzdrro 的 FXS 分支替换上游子模块
# 该分支含 PR#1 的 SIP 守护进程（commit 7af6754）
# ============================================================
rm -rf feeds/rtl9617c/rtl9617c-fxs
git clone --depth 1 https://github.com/hzdrro/rtl9617c-fxs feeds/rtl9617c/rtl9617c-fxs

# 为该 feed 里新增的 SIP 包建立菜单软链接（少了这步 menuconfig 里看不到它）
./scripts/feeds install -p rtl9617c rtl9617c-fxs-sip

# ============================================================
# 把 SIP 电话 + FXS 管理页勾进固件
# 必须在 make defconfig 之前写入 .config，脚本顺序已保证这一点
# ============================================================
{
  echo 'CONFIG_PACKAGE_rtl9617c-fxs-sip=y'
  echo 'CONFIG_PACKAGE_luci-app-rtl9617c-fxs=y'
  echo 'CONFIG_PACKAGE_luci-i18n-rtl9617c-fxs-zh-cn=y'
} >> .config
