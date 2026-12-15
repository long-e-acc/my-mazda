## Tool to Enable Wireless CarPlay on Older Mazda Vehicles

This tool enables wireless Apple CarPlay on older vehicles that already support wired CarPlay but require a USB cable to connect.

### How It Works

- **Newer vehicle models:** The infotainment system (CMU) in newer models has a minor hardware upgrade to support wireless CarPlay. This tool essentially changes a small configuration parameter so that the CMU in older models recognizes the hardware configuration as compatible with wireless CarPlay, allowing the feature to work without a cable.

- **Wi-Fi limitations on older CMUs:** Older CMUs that only support 2.4 GHz Wi-Fi, without 5 GHz capability, may not provide the smoothest wireless CarPlay experience. This is because 2.4 GHz Wi-Fi offers less bandwidth and is more susceptible to interference than 5 GHz Wi-Fi. However, wireless CarPlay is generally usable in practice. Since usage requirements vary, each user can evaluate the performance based on their own needs and expectations.

- **Compatibility with firmware version 74:** Users running firmware version 74 who have installed certain hacks, such as enabling SSH or removing the startup disclaimer (“No More Disclaimer”), will not be able to use this tool successfully. Even newer vehicles may lose wireless CarPlay functionality if these modifications are installed.

  The reason is that these hacks use system files from older firmware versions (70 or earlier), which do not include wireless CarPlay support.

  **How to fix this:** If you are affected, you must first undo the modifications that caused the issue. The appropriate fix depends on which hacks have been installed. Alternatively, you can reinstall firmware version **74.00.324A**.

### Requirements

- CMU firmware V74.x (tested on 74.00.210 and 74.00.324).
- A USB flash drive of 32 GB or smaller, formatted as FAT32.

### Before you start

- Park the car. Do not drive during the install.
- Do not change the power state during the install. Do not start or stop the engine between the dialog and the reboot.
- If the car has i-stop, turn i-stop off or use accessory mode.

### Installation / Uninstallation

1. Copy all files in this folder (`run.sh`, `jci-autoupdate` and the `$(S=...).up` file) to the root of the USB drive. Do not put them in a folder.
2. Safely eject the drive. Turn on the power of the car (accessory mode or a running engine), wait until the screen is fully loaded, and plug in the drive.
3. Wait a few seconds. The installer dialog shows on the screen.
4. Select Enable or Disable. The head unit reboots by itself after 5 seconds.
5. Remove the drive while the unit reboots. If the drive stays in, the dialog shows again. Select Cancel.
6. Read `logs/wcp_enable.log` or `logs/wcp_disable.log` on the drive. It must end with "complete".

The installer stops without changes on other firmware versions, on newer CMU hardware, and when it cannot read the hardware type.
