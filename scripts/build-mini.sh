#!/usr/bin/env bash
set -euo pipefail
project=$(pwd)
export FORCE_UNSAFE_CONFIGURE=1
export STAMP="$(TZ=Asia/Shanghai date +%Y%m%d)"
mkdir -p output
git init openwrt
cd openwrt
git remote add upstream https://github.com/chasey-dev/immortalwrt-mt798x-rebase.git
git fetch --depth 1 upstream "$SOURCE"
git checkout --detach FETCH_HEAD
[[ $(git rev-parse HEAD) == "$SOURCE" ]]
git apply "$project/lua.patch"
cp "$project/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a
for path in package/feeds/*/{dnsdist,luci-app-weechat,snort3,knot-resolver,openappid}; do
  if [[ -L "$path" ]]; then rm -- "$path"; fi
done
cp defconfig/low-mem-512m/mt7987-mt7993-be3600.config .config
grep -Fx CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_glinet_gl-mt3600be=y .config
sed -i -E '/^(# )?CONFIG_KERNEL_(DEBUG_INFO(_BTF(_MODULES)?|_REDUCED)?|MODULE_ALLOW_BTF_MISMATCH)(=| is not set)/d' .config
cat >> .config <<'EOF'
CONFIG_KERNEL_DEBUG_INFO=y
CONFIG_KERNEL_DEBUG_INFO_BTF=y
CONFIG_KERNEL_DEBUG_INFO_BTF_MODULES=y
CONFIG_KERNEL_MODULE_ALLOW_BTF_MISMATCH=y
# CONFIG_KERNEL_DEBUG_INFO_REDUCED is not set
EOF
for module in kmod-nft-queue kmod-sched-bpf kmod-veth; do
  sed -i -e "/^CONFIG_PACKAGE_${module}=/d" -e "/^# CONFIG_PACKAGE_${module} is not set$/d" .config
  printf 'CONFIG_PACKAGE_%s=y\n' "$module" >> .config
done
make defconfig
grep -Fx CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_glinet_gl-mt3600be=y .config
grep -Fx CONFIG_KERNEL_DEBUG_INFO_BTF=y .config
grep -Fx CONFIG_PACKAGE_kmod-mt_wifi7=y .config
grep -Fx CONFIG_PACKAGE_kmod-mt7993=y .config
make -j"$(nproc)" || make -j1 V=s
python3 "$project/scripts/package-mini.py" "$project/output"
