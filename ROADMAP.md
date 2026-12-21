# Roadmap

This fork of [Depth118/galaxy-watch-wearos](https://github.com/Depth118/galaxy-watch-wearos)
tracks upstream and merges its pull requests. `main` is where the work happens.
This page lists what is done, what is broken and what is planned.

## Done in this fork

- All upstream pull requests merged: #4 (CPU idle separate from suspend),
  #5 (installer safety), #17 (VINTF HALs), #18/#19 (kernel and perf tuning),
  #20 (Tizen-style bezel, palm cover), #22 (sensor calibration), #26/#33
  (DECON/AOD suspend).
- `installer/netodin.py`: `--preserve-data` (skip `rootfs.img`, keep Android
  `/data`) and `--only` (flash a subset of the package; the full archive is
  still validated and the live PIT check still covers every partition).
- Payload performance pack (`payload/android-helper.sh`): smaller logd buffers,
  `traced` off, eMMC I/O tuning, `noatime` on `/data`, writeback tuning,
  `fstrim` at boot, zram read-ahead 0, schedutil rate limit, always-on
  Wi-Fi/BLE scanning off, 0.5x animations, AOT compile of launch-path apps
  while charging, deeper CPU idle state enabled.
- `r800keys`: top button hold opens the app switcher (`ALL_APPS`), virtual
  rotary configured for 3x bezel speed.

## Known issues

### Wi-Fi on WPA2/WPA3 transition networks
WPA2-only networks work. Networks that advertise WPA2 and WPA3 fail with
"incorrect password": the framework upgrades the saved WPA2 config to SAE/PMF,
and the supplicant HAL (1.1) rejects the SAE key management with
`FAILURE_ARGS_INVALID`, so the connection never starts.

- Fixed with an RRO overlay that sets `config_wifiSaeUpgradeEnabled=false`
  (`com.android.wifi.resources.r11`). The resource is overlayable with a
  product/system/vendor policy, so no Google signature is needed. The overlay
  must be enabled and then the watch rebooted: the Wi-Fi stack reads the value
  at startup, so enabling it on a running system is not enough. Verified on an
  SM-R800: a WPA2/WPA3 transition AP connects as WPA2.
- WPA3 itself is still not supported: the driver does not advertise SAE and the
  BCM43012 firmware is unlikely to implement PMF. A donor `wpa_supplicant` 2.10
  was tried and abandoned (it needs a matching HAL, libraries and firmware).

### Deep sleep and battery
- Deep suspend (`mem` with `mem_sleep=deep`) hangs the watch: neither the
  button nor an RTC alarm wakes it, it needs a reset.
- `s2idle` (`mem_sleep=s2idle`) works and cycles in and out of suspend, but it
  is shallow. The dead-man watchdog is only stopped by syscore hooks, which
  s2idle does not run, so it resets the watch after ~60 s. For testing,
  `echo off > /proc/r800_deadman` disables it. The proper fix is to move the
  watchdog stop/start to a PM notifier in the kernel patch.
- `wpcd` holds a wake lock while charging, so the watch does not suspend on the
  charger.
- The kernel suspend fixes (#10 UART IRQ, #26/#33 DECON/AOD) are merged but
  need a kernel build to reach the watch.
- Measured with s2idle during a debug session: ~34 mA average versus ~48 mA
  awake. Tizen managed 3-5 days on this battery; the target here is 12-24 h.
- Re-measured 2026-12-21 (SM-R800, screen off, Wi-Fi on): awake idle ~40-56 mA,
  s2idle ~43-51 mA over ~11 min (2% battery). s2idle keeps the SoC domains
  powered (429 suspend cycles, constant Wi-Fi wakeups), so it saves nothing
  measurable. At ~40-50 mA the watch lasts ~10 h standby, so the 12-24 h target
  needs working deep suspend, which needs a kernel build.

### Call audio (HFP client)
The watch shows and controls calls from the paired phone (it is a Bluetooth
hands-free unit), but no audio is heard in either direction.

- The audio HAL engages the DSP call mode and the mixer snapshot confirms it
  (`ABOX Audio Mode` IN_CALL, `Sound Type` BTVOICE, `UAIF1 SPK` SIFS2,
  `NSRC1` UAIF1, `NSRC2` SIFS0, DAC gain 164, codec on, speech flags set) and
  opens the four DSP call PCMs.
- The phone's SCO audio link drops after about 10 s anyway, and nothing is
  heard in that window. `hw_ptr` stays 0 on all four DSP DMAs; that is not
  conclusive because the AP never touches them.
- The vendor `libbt-vendor.so` does send the BCM43012 PCM configuration
  (Broadcom vendor HCI `0xFC6D`, parameters `01 00 00 01`) at Bluetooth init.
- Open questions: whether `VOUTPUTCALL`/`VINPUTCALL` DAPM widgets power up
  during a call, whether SCO data goes to the host over HCI instead of the
  chip's PCM bridge, and which Tizen mixer values the call route is missing.
- Debugging tools built for this: `tinymix`, `tinyplay`, `tinycap` (tinyalsa,
  root needed for the mixer); the HAL is rebuildable with
  `build/mk_audio_hal.sh` and deployable from p17 (`/data/r800dev/hwc`).

### Download mode
The WPS to AP mode switch is unreliable. The download UI counts button presses
(`key pressed %d/%d`); the exact sequence is not documented yet.

### Smaller things
- Recents latency: a warm launch measured 188-217 ms. The reported 2 s was
  probably a cold start or a stall.
- adb over Bluetooth is not usable from macOS.

## Needs donor images or a kernel build
- WPA3 support (newer supplicant HAL plus firmware SAE/PMF).
- Kernel rebuild with the merged patches and the prepared config changes
  (log ring 128 KB, `DEBUG_KERNEL` off). Needs the AOSP Exynos 9110 4.19
  kernel tree and a place to build it.
- #17 VINTF HALs and the #22 sensors HAL binary if the vendor image is rebuilt.

## How to help
- Test the Wi-Fi overlay on other routers and report which security modes work.
- Add suspend logs (`pstore`) from a deep-suspend hang.
