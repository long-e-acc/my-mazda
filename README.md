## Mazda CMU mods

Each folder is one mod. Copy the contents of one folder to the root of a FAT32 USB drive. A drive can hold only one mod at a time, because both use `run.sh` at the drive root.

| Folder | What it does |
|---|---|
| [`wireless-carplay/`](wireless-carplay/README.md) | Enables wireless CarPlay on older CMU hardware with firmware V74, with the DTC B119F fix. |
| [`hud-carplay/`](hud-carplay/README.md) | Shows CarPlay turn-by-turn directions on the HUD (CarPlay only, no VietMap). |

### Order

1. Install `wireless-carplay` first. Then install `hud-carplay`.
2. To remove both, uninstall `hud-carplay` first. Then disable `wireless-carplay`.
