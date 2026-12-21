# Debugging notes (SM-R800 port)

Practical commands collected while bringing this fork up on a real watch.
Everything here assumes the watch is on a Wi-Fi network the PC can reach.

## adb over Wi-Fi

- The port keeps adb on the classic TCP port once set:
  `setprop persist.adb.tcp.port 5555` (root shell), then `adb connect <watch-ip>:5555`.
- Android 11 wireless debugging (TLS, mDNS) also works: `adb pair <ip:port>` then
  `adb connect <ip:port>`. The port changes, the TCP port does not.
- `persist.adb.tcp.port` survives reboots.

## Root shell

- An empty file `/oem/r800dev/android/DEV` enables developer mode: a root telnet
  shell on port 23, Wi-Fi forced on, logs kept on p17.
- From macOS, `telnet` is gone: use `nc <watch-ip> 23` or the small `rsh.py`
  helper used during development.
- `/oem/r800dev/android` is mode 0777, so the flag files (`DEV`, `SLEEP`,
  `CPUIDLE_DEEP`, `GPU_SCALE`, `NO_PALM`, ...) can be created or removed from a
  shell without flashing.

## Flashing

- `python3 installer/netodin.py --preflight-only --ap <package>` validates the
  package offline (MD5 trailer, 12-image allowlist).
- `--preserve-data` skips `rootfs.img` (p18, Android `/data`).
- `--only user.img,csc.img` sends only those partitions; the full archive is
  still validated and the live PIT is checked against every expected partition.
- Download mode: bottom button ~10 s -> menu -> Download (Wireless) -> WPS
  screen -> double-press for AP mode. The AP-mode toggle is unreliable; retry
  quickly right after the WPS screen appears.

## Logs on the watch

Developer mode keeps logs on p17 (`/oem/r800dev/`):
- `fatal.log` - logcat warnings/errors (`*:W`) plus selected tags.
- `kmsg.log` - kernel log.
- `kdisp.log` - filtered display/panel/key messages.
- On each boot the previous files become `*-prev.log`. Read them right after a
  failed boot, before another reboot rotates them away.

## Suspend / deep sleep

- `cat /sys/power/state` -> `freeze mem`; `cat /sys/power/mem_sleep` ->
  `s2idle [deep]` (both modes exist).
- `echo s2idle > /sys/power/mem_sleep` selects suspend-to-idle for the next
  `mem` suspend.
- Test suspend phases without really sleeping:
  `echo devices > /sys/power/pm_test; echo mem > /sys/power/state`
  (`freezer`, `devices`, `platform`, `processors`, `core`, then `none`).
- `cat /sys/kernel/debug/suspend_stats` counts failures per phase.
- Wake sources: `cat /sys/kernel/debug/wakeup_sources`.
- Remote wake for tests: `echo $(( $(date +%s) + 60 )) > /sys/class/rtc/rtc0/wakealarm`
  (clear with `echo 0`).
- The dead-man watchdog is stopped by a syscore hook, which s2idle does not
  run. For s2idle tests: `echo off > /proc/r800_deadman` (it cannot be re-armed
  without a reboot).
- `pstore` is enabled in the config but no records were ever found, so a hang
  after a forced reset leaves no log; the on-watch logs help only if they were
  written before the freeze.

## Wi-Fi diagnosis

- `cmd wifi status`, `cmd wifi list-networks`, `cmd wifi list-scan-results`.
- `dumpsys wifi` shows each saved network, its `PMF` flag, `KeyMgmt`,
  `hasEverConnected` and `recentFailure`.
- `logcat -s wpa_supplicant WifiClientModeImpl SupplicantStaNetworkHal` shows
  the exact HAL call that fails (e.g. `setKeyMgmt failed: FAILURE_ARGS_INVALID`).
- The vendor supplicant is `/vendor/bin/hw/wpa_supplicant`
  (`strings ... | grep -E 'wpa_supplicant v|android.hardware.wifi.supplicant@'`
  prints its version and the HIDL interfaces it implements).

## Wi-Fi RRO overlay (WPA2/WPA3 transition networks)

The overlay APK lives on p17, bind-mounted over `/product/overlay`:
`/oem/r800dev/android/product_overlay/WifiOverlay/WifiOverlay.apk`
(keep the original as `WifiOverlay.apk.bak`). Sources: `src/wifi-overlay/`.

- `cmd overlay list | grep -A1 wifi.resources` shows `[x]` when enabled.
- `cmd overlay enable com.android.wifi.resources.r11` enables it.
- `cmd overlay lookup com.android.wifi.resources com.android.wifi.resources:bool/config_wifiSaeUpgradeEnabled`
  must print `false`.
- **Reboot after enabling.** The Wi-Fi stack reads the value at startup;
  enabling it on a running system changes the lookup but not the connect
  behavior, which still logs `PMF: true` and `setKeyMgmt failed`.
- The APK must have `resources.arsc` stored uncompressed and 4-byte aligned
  (targetSdk 30 rule). Otherwise the package manager rejects it with
  `Failure [-124: Failed parse during installPackageLI ...]`.
- The overlay is self-signed; that is enough because `config_wifiSaeUpgradeEnabled`
  is declared overlayable with a product/system/vendor policy.
