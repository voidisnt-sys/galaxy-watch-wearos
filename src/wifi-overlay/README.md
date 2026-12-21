# Wi-Fi RRO overlay

A Runtime Resource Overlay for `com.android.wifi.resources` that disables the
automatic WPA2 -> SAE/PMF upgrade, so the watch can join WPA2/WPA3 transition
networks as plain WPA2.

Why: Android 11 upgrades a saved WPA2 config to SAE with PMF required when the
AP advertises WPA3. The vendor supplicant HAL (1.1) does not accept the SAE key
management and fails with `FAILURE_ARGS_INVALID`, so the connection never
starts. `config_wifiSaeUpgradeEnabled` is declared overlayable with a
product/system/vendor policy, so a self-signed overlay is enough - no Google
signature is needed.

The overlay must be **enabled and then followed by a reboot**: the Wi-Fi stack
reads the value at startup. It is harmless to leave enabled (WPA2-only
networks are unaffected), and it does not add WPA3 support - the driver does
not advertise SAE.

## Files

- `AndroidManifest.xml`, `res/values/*.xml`, `apktool.yml` - the overlay source
- `WifiOverlay-aligned.apk` - the built, signed and aligned APK (install this)

## Build

Requires `apktool`, a JDK and `zipalign`.

```sh
apktool b . -o WifiOverlay-unsigned.apk

# sign (v1 signature is enough on Android 11; any key works for an RRO)
keytool -genkeypair -keystore overlay.keystore -alias overlay \
  -keyalg RSA -keysize 2048 -validity 10000 -storepass overlay -keypass overlay \
  -dname "CN=overlay"
jarsigner -keystore overlay.keystore -storepass overlay \
  WifiOverlay-unsigned.apk overlay

# targetSdk 30 requires resources.arsc stored uncompressed and 4-byte aligned
zipalign -f 4 WifiOverlay-unsigned.apk WifiOverlay-aligned.apk
```

If `zipalign` is not available, rewrite the zip with `resources.arsc` first,
stored, with padding in its local extra field so the data starts on a 4-byte
boundary. A v1 signature stays valid because entry contents do not change.

## Install

The overlay lives on p17 and is bind-mounted over `/product/overlay`:

```sh
adb push WifiOverlay-aligned.apk /data/local/tmp/
# root shell on the watch:
O=/oem/r800dev/android/product_overlay/WifiOverlay/WifiOverlay.apk
[ -f $O.bak ] || cp $O $O.bak
cp /data/local/tmp/WifiOverlay-aligned.apk $O
sync
# reboot, then:
cmd overlay enable com.android.wifi.resources.r11
cmd overlay lookup com.android.wifi.resources \
  com.android.wifi.resources:bool/config_wifiSaeUpgradeEnabled   # -> false
# reboot once more if it was enabled after boot
```

To undo: copy `WifiOverlay.apk.bak` back (or disable the overlay with
`cmd overlay disable com.android.wifi.resources.r11`).
