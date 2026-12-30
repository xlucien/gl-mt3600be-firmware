# GL.iNet GL-MT3600BE 固件

MINI 使用 [chasey-dev/immortalwrt-mt798x-rebase](https://github.com/chasey-dev/immortalwrt-mt798x-rebase/tree/25.12-dev-wifi7) 的 `25.12-dev-wifi7` 分支及其 MT7987 / MT7993 设备默认配置，并开启内核 BTF。默认应用及闭源 Wi-Fi 7 驱动随上游设备配置。

Actions 每月 1 日北京时间 10:17 检查上游，也可以手动触发。上游提交尚未发布时，编译 MINI 并检查内核 BTF、镜像设备标识和无线软件包，通过后发布 ZIP 和 SHA256SUMS。

[下载固件](../../releases/latest)。ZIP 内含升级镜像和软件包清单，适用于 GL-MT3600BE 对应的上游 sysupgrade 布局。
