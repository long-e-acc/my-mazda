## CarPlay HUD installer (CarPlay only)

This installer shows CarPlay turn-by-turn directions on the Mazda HUD. It is a reduced copy of the upstream `mzd_map_hud_full` installer.

### What it installs

- `/data_persist/cp-hud-mod/libpatch-blmjcicarplay.so`: the library that reads CarPlay route guidance and writes it to the HUD.
- `/etc/devmgr_config_master.xml`: sets `NaviSupported` to `TRUE`, so the iPhone sends route guidance.
- `/jci/sm/sm.conf` and `/jci/sm/sm_WCP.conf`: add `LD_PRELOAD` for the library to the `jciCARPLAY` service.

It does not install the Android Auto libraries or the VietMap Bluetooth bridge (`tpmsbt`, `vietmap-h50`). Without VietMap, the HUD shows no speed limit.

### USB drive layout

Copy all files in this folder to the root of a FAT32 USB drive. Do not put them in a folder. Do not copy `README.md`.

```
run.sh
cp-hud-mod/libpatch-blmjcicarplay.so
jci-autoupdate
$(S=${HOME%root}; ...).up
```

### Before you start

- Park the car. Do not drive during the install.
- Do not change the power state during the install. Do not start or stop the engine between the dialog and the reboot. A power drop during a write can leave the files half changed.
- If the car has i-stop, turn i-stop off or use accessory mode.
- If you use the wireless CarPlay mod, install it first. See the order section below.

### Installation

1. Turn on the power. Accessory mode or a running engine are both fine.
2. Wait until the infotainment screen is fully loaded.
3. Put the USB drive in a USB port of the car.
4. Wait a few seconds. The "Mazda Map HUD" dialog shows.
5. Select Install.
6. Wait for the message "Installed CarPlay HUD. Rebooting in 5 seconds." The unit reboots by itself.
7. Remove the drive while the unit reboots. If the drive stays in, the dialog shows again. Select Cancel.
8. Connect CarPlay and start a route in a navigation app. The HUD shows the turn arrow, the distance and the street.

If you run Install again with the same version, the dialog says "CarPlay HUD is already up to date" and the unit does not reboot.

### Uninstallation

1. Do the "Before you start" steps.
2. Put in the same USB drive and wait for the dialog.
3. Select Uninstall.
4. Wait for the message "Restored the pre-install configuration. Rebooting in 5 seconds."
5. Remove the drive while the unit reboots.

### Logs

The installer writes one log file for each run to `logs/mazda-map-hud.*` on the USB drive. If the dialog shows an error, the installer tries to put back the files it changed. Read the newest log to find the cause. If the log has a line that starts with "Could not restore" or "Could not undo", that file was not put back.

### If something goes wrong

| Symptom | Action |
|---|---|
| No dialog shows | Make sure `run.sh` and the two trigger files are at the drive root, and the drive is FAT32. Try another USB port. |
| The dialog shows an error | Read the newest log on the drive. Look for lines that start with "Could not". If there are none, no change stays on the unit. |
| CarPlay does not start after the install | Run Uninstall. |
| The unit reboots when the phone connects | Disconnect the phone, wait for the unit to load, then run Uninstall. |
| The HUD shows nothing, but CarPlay works | Make sure a route is active. Some apps and some iPhones do not send turn data to the car. |
| Uninstall stops with "File changed after installation" | Another tool or a firmware update changed a patched file after the install. The uninstall made no change. Running it again gives the same result. Read the log to see which file, and restore that file by hand. |

### Order with the wireless CarPlay mod

1. Install wireless CarPlay first. Then install the HUD.
2. To remove both, uninstall the HUD first. Then disable wireless CarPlay.

The HUD uninstall never changes `get_board_type.sh`. It restores `sm_WCP.conf` to the copy saved at HUD install time, which already has the wireless CarPlay patch. If that copy does not have the patch, the uninstall stops before it changes any file.

Caution: the uninstall compares checksums of the files it patched. If you run the wireless CarPlay Disable, or a firmware update, after the HUD install, the HUD uninstall stops with "File changed after installation".

### Changes from upstream

See `git log -p -- hud-carplay/run.sh`. The first commit is the unmodified upstream script.
