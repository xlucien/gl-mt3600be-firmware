import hashlib
import os
from pathlib import Path
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import zipfile

device = "glinet_gl-mt3600be"
variant = os.environ.get("VARIANT", "MINI")
image, = Path("bin/targets/mediatek/filogic").glob(f"*{device}-squashfs-sysupgrade.bin")
vmlinux, = Path("build_dir").glob("target-*/linux-mediatek_filogic/linux-*/vmlinux")
sections = subprocess.check_output(["readelf", "-SW", vmlinux], text=True)
if not re.search(r"\s\.BTF\s+PROGBITS\s+[0-9a-f]+\s+[0-9a-f]+\s+0*[1-9a-f][0-9a-f]*\s", sections):
    raise SystemExit("Kernel has no nonempty BTF section")

if image.stat().st_size > 483328 * 1024:
    raise SystemExit("Sysupgrade image exceeds the upstream device size limit")

prefix = f"sysupgrade-{device}/"
with tarfile.open(image) as archive, tempfile.NamedTemporaryFile() as filesystem:
    with archive.extractfile(prefix + "CONTROL") as control:
        if f"BOARD={device}".encode() not in control.read().splitlines():
            raise SystemExit("Unexpected sysupgrade target")
    with archive.extractfile(prefix + "kernel") as kernel_image:
        magic, size = struct.unpack(">II", kernel_image.read(8))
        if magic != 0xD00DFEED or size > archive.getmember(prefix + "kernel").size:
            raise SystemExit("Invalid FIT kernel")
    with archive.extractfile(prefix + "root") as root:
        if root.read(4) != b"hsqs":
            raise SystemExit("Invalid squashfs root filesystem")
        root.seek(0)
        shutil.copyfileobj(root, filesystem)
    filesystem.flush()
    db = subprocess.check_output(["unsquashfs", "-cat", filesystem.name, "lib/apk/db/installed"], text=True)
    if variant != "MINI":
        for path in ("usr/share/luci/menu.d/luci-app-fancontrol.json",
                     "usr/share/luci/menu.d/toggle-switch.json",
                     "www/luci-static/resources/mt3600be-toggle/toggle.js"):
            subprocess.check_call(["unsquashfs", "-cat", filesystem.name, path], stdout=subprocess.DEVNULL)

entries = dict(re.findall(r"^P:(.+)\nV:(.+)$", db, re.M))
required = {"kernel", "kmod-mt_wifi7", "kmod-mt7993", "luci-app-mtwifi-cfg"}
required.update(("kmod-nft-queue", "kmod-sched-bpf", "kmod-veth"))
proxy = {
    "HONK": {"honk", "luci-app-honk"},
    "PW": {"luci-app-passwall", "sing-box"},
    "OPENCLASH": {"luci-app-openclash", "openclash-meta-core"},
    "DAED": {"daed", "luci-app-daede"},
}
if variant != "MINI":
    required.update(("luci-app-store", "luci-app-fancontrol", "toggle-switch"))
    required.update(proxy.get(variant, ()))
forbidden = set().union(*(packages for label, packages in proxy.items() if label != variant))
if variant == "MINI":
    forbidden.update(("luci-app-fancontrol", "toggle-switch", "luci-app-store"))
if unexpected := forbidden & entries.keys():
    raise SystemExit(f"Unexpected packages in {variant}: {sorted(unexpected)}")
if missing := required - entries.keys():
    raise SystemExit(f"Missing image packages: {sorted(missing)}")
kernel = re.match(r"\d+\.\d+\.\d+", entries["kernel"]).group()
if vmlinux.parent.name != f"linux-{kernel}":
    raise SystemExit("BTF verification and installed kernel versions differ")

name = f'ImmortalWrt-25.12-GL-MT3600BE-{variant}-{os.environ["STAMP"]}'
output = Path(sys.argv[1])
bundle = output / f"{name}.zip"
with zipfile.ZipFile(bundle, "w", zipfile.ZIP_DEFLATED, compresslevel=5) as archive:
    archive.write(image, f"{name}-squashfs-sysupgrade.bin")
    archive.writestr(f"{name}.manifest", "".join(f"{pkg} - {version}\n" for pkg, version in sorted(entries.items())))
with zipfile.ZipFile(bundle) as archive:
    if archive.testzip() is not None:
        raise SystemExit("Invalid release ZIP")
(output / "kernel.txt").write_text(kernel + "\n")
with image.open("rb") as stream:
    print(f"Verified Linux {kernel} BTF, target and image packages. Image SHA256: {hashlib.file_digest(stream, 'sha256').hexdigest()}")
