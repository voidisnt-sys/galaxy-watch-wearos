# Kernel build notes

How to rebuild the SM-R800 kernel from `src/kernel/r800-wearos.patch`.

## Base tree

- AOSP Exynos kernel: <https://android.googlesource.com/kernel/exynos>
- Branch used: `android-exynos-r11-4.19-android11-wear-jr3` (Android 11 Wear, 4.19)
- Shallow clone: `git clone --depth 1 -b <branch> <url>`
- macOS checkout quirk: the APFS case-insensitive checkout can leave files
  deleted; run `git checkout -- .` and check `git status` before copying the
  tree.

## Applying the patch

`git apply --reject src/kernel/r800-wearos.patch` leaves four rejected files;
their hunks are simple additions, apply them by hand:

- `drivers/misc/Makefile`: append `obj-$(CONFIG_RFKILL) += r800-bt-power.o`
- `drivers/input/misc/Kconfig`: add the `INPUT_TIZEN_DETENT` entry before `endif`
- `drivers/input/misc/Makefile`: append `obj-$(CONFIG_INPUT_TIZEN_DETENT) += tizen_detent.o`
- `drivers/input/touchscreen/Makefile`: replace the ZTM620 line with
  `obj-$(CONFIG_TOUCHSCREEN_ZXT_ZTM620) += zxt_ztm620_ts.o`

## bcmdhd (Wi-Fi)

The patch expects `drivers/net/wireless/bcmdhd`, which is not in the AOSP
Exynos tree. It comes from the separate exynos-modules project, now published
as split repositories under <https://android.googlesource.com/kernel/exynos-modules/>:

- `exynos-modules/drivers` branch `android-exynos-r11-4.19-android11-wear-jr3`
  (the same branch as the kernel), path `net/wireless/bcmdhd` - the repo root
  maps to the kernel's `drivers/`.
- Sparse clone:
  `git clone --depth 1 -b <branch> --filter=blob:none --sparse <url> exynos-modules-drivers`
  then `git sparse-checkout set net/wireless/bcmdhd`.

Copy it to `drivers/net/wireless/bcmdhd`, then wire it into the tree:

- `drivers/net/wireless/Kconfig`: `source "drivers/net/wireless/bcmdhd/Kconfig"`
  before `endif # WLAN`
- `drivers/net/wireless/Makefile`: `obj-$(CONFIG_BCMDHD) += bcmdhd/`

Then the patch's nine bcmdhd hunks apply with `patch -p1` (fuzz 3); only the
`Makefile` append has to be done by hand (the file is shorter than the patch
context expects):

```
# r800: old vendor code, clang 19 rejects K&R-style () prototypes
ccflags-y += -Wno-error=strict-prototypes -Wno-strict-prototypes
```

Tizen's public mirror (`platform/kernel/linux-exynos`, branch `tizen_4.0`,
`drivers/net/wireless/bcmdhd4358`) is a dead end: that driver has no BCM43012
support (the R800's chip), and the wearable Tizen branches have no bcmdhd at all.

## Build environment

Host tools for a 4.19 kernel on macOS are painful; a Linux container is much
easier (colima + docker on the Mac):

```sh
docker run --rm -v <tree>:/build -w /build ubuntu:24.04 bash -c '
  apt-get update && apt-get install -y clang lld llvm make gcc bc bison flex \
    libssl-dev libelf-dev python3 kmod cpio gzip xz-utils
  cp r800-running.config .config
  ./scripts/config --file .config --set-str INITRAMFS_SOURCE ""
  make ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip olddefconfig
  make ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip Image -j4'
```

Notes:
- `r800-running.config` is the config of the running kernel, pulled from the
  watch (`adb shell cat /proc/config.gz | gunzip`). `src/kernel/r800.config`
  differs from it in 37 lines (e.g. `DEBUG_SNAPSHOT`), and the running config
  is known to boot.
- `r800.config` points `INITRAMFS_SOURCE` at the author's old path
  (`/root/initramfs/list.txt`); the watch boots from the separate
  `ramdisk.img`, so set it to empty.
- The output is `arch/arm64/boot/Image`.

## Packaging the boot image

`build/mkboot.sh <Image> src/dt/r800.dts <template boot image> out.img`

The template is a known-good boot image with the signature block; the
`dzImage` from a release package works:

```sh
python3 installer/nzit.py unpack <dzImage> --out-dir /tmp/nzit
# /tmp/nzit has Image, dtb.img, signature.bin
build/mkboot.sh Image src/dt/r800.dts <boot template> out.img
```

## Flashing

Only the boot partition (p11) is replaced; the rootfs (p17/p18) is untouched
and a bad kernel is recoverable from download mode with a working package.
