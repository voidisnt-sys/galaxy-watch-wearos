# Brightness levels RRO overlay

A Runtime Resource Overlay for the Wear OS settings app
(`com.google.android.apps.wearable.settings`, ClockworkSettings) that replaces
`brightness_levels` - the steps of the brightness slider - with ten values
instead of the stock five (`255 160 110 60 10`).

The new steps are weighted toward the dark end, where fine control matters on a
watch: `255 200 160 125 100 75 55 40 25 10`.

The settings app declares no `<overlayable>` resources, so a self-signed
overlay is enough. `AdaptiveBrightnessFragment` reads the array with
`getResources().getIntArray()` and clamps the slider position, so the array
length is free.

## Install

Copy `BrightnessLevelsOverlay-aligned.apk` to the watch's overlay mirror
(`/oem/r800dev/android/product_overlay/BrightnessLevelsOverlay/`, bind-mounted
over `/product/overlay` at boot), reboot, then:

```sh
cmd overlay enable com.r800.overlay.brightness_levels
am force-stop com.google.android.apps.wearable.settings
```

To undo: `cmd overlay disable com.r800.overlay.brightness_levels`.

## Build

Same pipeline as the Wi-Fi overlay: `apktool b`, `jarsigner` (v1), then align
`resources.arsc` to a 4-byte boundary (targetSdk 30 requires it uncompressed and
aligned).
