#!/usr/bin/env bash
set -euo pipefail
project=$(pwd)
export VARIANT="${VARIANT:-MINI}"
export FORCE_UNSAFE_CONFIGURE=1
export STAMP="$(TZ=Asia/Shanghai date +%Y%m%d)"
mkdir -p output
git init openwrt
cd openwrt
git remote add upstream https://github.com/chasey-dev/immortalwrt-mt798x-rebase.git
git fetch --depth 1 upstream "$SOURCE"
git checkout --detach FETCH_HEAD
[[ $(git rev-parse HEAD) == "$SOURCE" ]]
if [[ "$VARIANT" == MINI ]]; then
  git apply "$project/lua.patch"
else
  git apply "$project/compat.patch"
  cp -a "$project/overlay/package/." package/
  mkdir -p reference package/mt3600be-controls
  tar -xzf "$RUNNER_TEMP/be12-pro-prebuilt.tar.gz" -C reference
  if [[ "$VARIANT" == OPENCLASH ]]; then
    cp "$RUNNER_TEMP/openclash-meta-arm64.tar.gz" reference/
  fi
fi
cp "$project/feeds.conf" feeds.conf
./scripts/feeds update -a
./scripts/feeds install -a
for path in package/feeds/*/{dnsdist,luci-app-weechat,snort3,knot-resolver,openappid}; do
  if [[ -L "$path" ]]; then rm -- "$path"; fi
done
if [[ "$VARIANT" != MINI ]]; then
  fan_apk=reference/luci-app-fancontrol-mt3600be-3.19-r2.apk
  curl --fail --silent --show-error --location --retry 3 \
    https://github.com/xlucien/gl-mt3600be-fan-control/releases/download/v3.19-r2/luci-app-fancontrol-mt3600be-3.19-r2.apk \
    --output "$fan_apk"
  printf '%s  %s\n' 2841ed379f977fa38a13f8d6fa3c336621c77411972275dd0094dc400e19d13d "$fan_apk" | sha256sum -c
  git clone --depth 1 --branch v1.1.0-r2 https://github.com/xlucien/gl-mt3600be-toggle-switch.git package/mt3600be-controls/toggle-switch
  for name in luci-app-store luci-lib-taskd luci-lib-xterm taskd luci-app-passwall luci-app-openclash luci-app-daed daed ruby yaml unzip sing-box chinadns-ng dns2socks ipt2socks tcping microsocks lyaml libyaml; do
    for path in package/feeds/*/"$name"; do
      if [[ -L "$path" ]]; then rm -- "$path"; fi
    done
  done
fi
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
if [[ "$VARIANT" != MINI ]]; then
  python3 "$project/scripts/config-full.py"
fi
make defconfig
grep -Fx CONFIG_TARGET_DEVICE_mediatek_filogic_DEVICE_glinet_gl-mt3600be=y .config
grep -Fx CONFIG_KERNEL_DEBUG_INFO_BTF=y .config
grep -Fx CONFIG_PACKAGE_kmod-mt_wifi7=y .config
grep -Fx CONFIG_PACKAGE_kmod-mt7993=y .config
if [[ "$VARIANT" != MINI ]]; then
  for package in luci-app-store luci-app-fancontrol toggle-switch; do
    grep -Fx "CONFIG_PACKAGE_$package=y" .config || { echo "Required package not selected: $package" >&2; exit 1; }
  done
fi
make -j"$(nproc)" || make -j1 V=s
python3 "$project/scripts/package-mini.py" "$project/output"
