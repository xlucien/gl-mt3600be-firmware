from pathlib import Path
import os

variant = os.environ["VARIANT"]
common = {
    "luci-app-store", "luci-app-fancontrol", "toggle-switch", "luci-theme-argon",
    "luci-i18n-argon-config-zh-cn", "luci-i18n-base-zh-cn", "luci-i18n-mtwifi-cfg-zh-cn",
    "luci-i18n-eqos-mtk-zh-cn", "luci-i18n-turboacc-mtk-zh-cn",
    "luci-i18n-commands-zh-cn", "luci-i18n-cpufreq-zh-cn", "luci-i18n-ddns-zh-cn",
    "luci-i18n-ttyd-zh-cn", "luci-i18n-zerotier-zh-cn", "ip-full", "tar", "xz-utils",
}
extras = {
    "NOPROXY": set(),
    "HONK": {"honk", "luci-app-honk"},
    "PW": {"luci-app-passwall", "luci-i18n-passwall-zh-cn", "sing-box"},
    "OPENCLASH": {"luci-app-openclash", "openclash-meta-core"},
    "DAED": {"daed", "luci-app-daede", "kmod-xdp-sockets-diag"},
}
options = {f"CONFIG_PACKAGE_{package}" for package in common | extras[variant]}
config = Path(".config")
lines = [
    line for line in config.read_text().splitlines()
    if line.removeprefix("# ").partition("=")[0].removesuffix(" is not set")
    not in options | {"CONFIG_PACKAGE_ip-tiny"}
]
lines.extend(f"{option}=y" for option in sorted(options))
lines.append("# CONFIG_PACKAGE_ip-tiny is not set")
config.write_text("\n".join(lines) + "\n")
