# Upstream status

Status of the open pull requests and issues of
[Depth118/galaxy-watch-wearos](https://github.com/Depth118/galaxy-watch-wearos)
as of 2026-12-21, and what this fork does about them. Closing items on the
upstream repository needs the upstream maintainer's access; this page is the
evidence for doing so.

## Pull requests (all merged in this fork)

| PR | Title | Status here |
|---|---|---|
| #4 | Guard CPU deep idle independently from system suspend | merged |
| #5 | Fail closed on missing PIT and unsafe Odin archives | merged (+ `--only`, `--preserve-data`) |
| #17 | Restore Wi-Fi supplicant, sensors, vibrator, GNSS, OMX HALs | merged |
| #18 | bcmdhd PNO, panel DCS guard, Exynos thermal | merged |
| #19 | Perf tuning for the SM-R800 | merged |
| #20 | Tizen-style bezel, fast spins, palm cover | merged |
| #22 | Sensor factory calibration, part names | merged |
| #26 | DECON wakeup source in DOZE | merged |
| #33 | DECON wakeup balance, fewer DSIM dumps | merged |

## Issues

| # | Title | Status here |
|---|---|---|
| 3 | Investigate default cpuidle state1 vs SLEEP opt-in | addressed by #4: CPU idle is separate from suspend, `CPUIDLE_DEEP` opt-in |
| 9 | Interest from a stock SM-R800 owner | question, not a bug; answered by the README |
| 11 | Adapt to Galaxy Watch 3 (R840) | out of scope: different hardware |
| 12 | Bluetooth dropout, controller startup timeouts | #10 (UART IRQ fix) is in `main`; not in the v1.0 release |
| 13 | Recent apps button does not exist | addressed: top button hold opens recents (`r800keys`) |
| 14 | Cannot connect to Google Health app | not addressed |
| 15 | Screen dim and timeout | investigated: the light sensor works (4-6 lux indoors), but framework-res ships empty brightness nits tables, so auto mode pins the panel near black, and a framework overlay cannot reach system_server's DisplayPowerController. The payload now sets a one-time manual default (mode off, 100/255). Off-body screen-off is normal Wear behavior. |
| 16 | Reset and Disconnect does not work | not addressed |
| 21 | No storage for wireless updates, no HR/oxygen | checked 2026-12-21: `/data` is the whole p18 (1.2 GB, 467 MB free), the PPS960 HR sensor is registered and updates stream from the PC (no watch storage needed). Oxygen is not in the R800 sensor list. |
| 23 | Calls do not work (no audio) | investigated: call UI and DSP call mode work, no audio in either direction; needs deeper DSP/Bluetooth work (see ROADMAP) |
| 24 | Samsung Health compatibility | unlikely: it needs Samsung's One UI framework |
| 25 | NFC support | not supported: the kernel config has NFC off and the R800 has no NFC controller |
| 27 | AOD face skips minutes on TIME_TICK race | likely the same AOD suspend race that #26/#33 fix (kernel build needed); not verified |
| 32 | v1.0 field report (deep sleep, NFC crash loop, BT timeouts) | partly: NFC app is uninstalled, BT fixed in `main`, deep sleep still open |
| 34 | Support 42 mm LTE model | out of scope: different hardware |
| 36 | Support SM-R805F (LTE) | out of scope: different hardware |

## Still open in this fork

See [ROADMAP.md](ROADMAP.md): Wi-Fi on WPA2/WPA3 transition networks, deep
sleep, download-mode AP toggle.
