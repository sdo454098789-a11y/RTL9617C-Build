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
# v2：把 hzdrro 的 FXS 源（含 SIP）真正接进固件
# ============================================================
# 1) 用含 SIP 的分支替换上游 FXS 子模块
rm -rf feeds/rtl9617c/rtl9617c-fxs
git clone --depth 1 https://github.com/hzdrro/rtl9617c-fxs feeds/rtl9617c/rtl9617c-fxs \
	|| { echo "!! 克隆 hzdrro 源失败"; exit 1; }

# 2) 直接建软链把新包挂进来（不用 feeds install，它对新增目录不可靠）
mkdir -p package/feeds/rtl9617c
ln -sfn ../../../feeds/rtl9617c/rtl9617c-fxs/rtl9617c-fxs-sip \
	package/feeds/rtl9617c/rtl9617c-fxs-sip
ls -l package/feeds/rtl9617c/rtl9617c-fxs-sip/Makefile \
	|| { echo "!! SIP 包没挂上"; exit 1; }

# 3) 写进 .config
{
	echo 'CONFIG_PACKAGE_rtl9617c-fxs-sip=y'
	echo 'CONFIG_PACKAGE_luci-app-rtl9617c-fxs=y'
	echo 'CONFIG_PACKAGE_luci-i18n-rtl9617c-fxs-zh-cn=y'
} >> .config

# 4) 兜底：把两个包追加进 FXS 机型默认包列表，保证真的装进 rootfs
sed -i 's#audio-support kmod-rtl9617c-fxs rtl9617c-fxs-tools#audio-support kmod-rtl9617c-fxs rtl9617c-fxs-tools rtl9617c-fxs-sip luci-app-rtl9617c-fxs#' \
	target/linux/rtl9617c/image/Makefile
grep -n "RTL9617C_FXS_PACKAGES" -A2 target/linux/rtl9617c/image/Makefile

# 5) 立即 defconfig 自检：没生效就让构建当场失败，不用等一个半小时
make defconfig >/dev/null 2>&1 || true
for s in CONFIG_PACKAGE_rtl9617c-fxs-sip CONFIG_PACKAGE_luci-app-rtl9617c-fxs; do
	if grep -q "^$s=[ym]" .config; then
		echo "OK: $s"
	else
		echo "!! 失败: $s 未生效"; exit 1
	fi
done
