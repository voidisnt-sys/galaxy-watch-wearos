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
Exynos tree - it came from a separate "exynos-modules" tree that no longer
exists at its old URL. The R800's Wi-Fi chip is a BCM43012 (its nvram says
`43012B0 optimized NVRAM`), and Broadcom's bcmdhd driver is one shared code
base across chips. Tizen's public kernel mirror has it:

- <https://git.tizen.org/cgit/platform/kernel/linux-exynos.git> branch `tizen_4.0`
- path: `drivers/net/wireless/bcmdhd4358`
- no anonymous git clone is available; the files can be fetched with cgit's
  `plain/` view (see `cgit_mirror.py` in the working notes) or per file.

After copying it into the tree as `drivers/net/wireless/bcmdhd`, the patch's
bcmdhd hunks have to be applied by hand (they touch `Makefile`, `bcmsdh.c`,
`bcmsdh_sdmmc.c`, `dhd_custom_exynos.c`, `dhd_linux.c`, `dhd_linux_platdev.c`,
`dhd_sdio.c`, `include/bcmsdh.h`, `wl_cfg_btcoex.c`).

## Build environment

Host tools for a 4.19 kernel on macOS are painful; a Linux container is much
easier (colima + docker on the Mac):

```sh
docker run --rm -v <tree>:/build -w /build ubuntu:24.04 bash -c '
  apt-get update && apt-get install -y clang lld llvm make gcc bc bison flex \
    libssl-dev libelf-dev python3 kmod cpio gzip xz-utils
  cp r800.config .config
  ./scripts/config --file .config --set-str INITRAMFS_SOURCE ""
  make ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip olddefconfig
  make ARCH=arm64 CC=clang LD=ld.lld AR=llvm-ar NM=llvm-nm \
    OBJCOPY=llvm-objcopy OBJDUMP=llvm-objdump STRIP=llvm-strip Image -j4'
```

Notes:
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
