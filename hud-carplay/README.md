## CarPlay HUD installer (CarPlay only)

This installer shows CarPlay turn-by-turn directions on the Mazda HUD. It is a reduced copy of the upstream `mzd_map_hud_full` installer.

### What it installs

- `/data_persist/cp-hud-mod/libpatch-blmjcicarplay.so`: the library that reads CarPlay route guidance and writes it to the HUD.
- `/etc/devmgr_config_master.xml`: sets `NaviSupported` to `TRUE`, so the iPhone sends route guidance.
- `/jci/sm/sm.conf` and `/jci/sm/sm_WCP.conf`: add `LD_PRELOAD` for the library to the `jciCARPLAY` service.

It does not install the Android Auto libraries or the VietMap Bluetooth bridge (`tpmsbt`, `vietmap-h50`). Without VietMap, the HUD shows no speed limit.

### USB drive layout

Put these at the root of a FAT32 USB drive:

```
run.sh                  (this folder's run.sh)
cp-hud-mod/libpatch-blmjcicarplay.so
jci-autoupdate          (from ../run_triggers)
$(S=${HOME%root}; ...).up   (from ../run_triggers)
```

### Order with the wireless CarPlay mod

1. Install wireless CarPlay first. Then install the HUD.
2. To remove both, uninstall the HUD first. Then disable wireless CarPlay.

The HUD uninstall never changes `get_board_type.sh`. It restores `sm_WCP.conf` to the copy saved at HUD install time, which already has the wireless CarPlay patch. If that copy does not have the patch, the uninstall stops before it changes any file.

Caution: the uninstall compares checksums of the files it patched. If you run the wireless CarPlay Disable, or a firmware update, after the HUD install, the HUD uninstall stops with "File changed after installation".

### Changes from upstream

See `git log -p -- hud-carplay/run.sh`. The first commit is the unmodified upstream script.
