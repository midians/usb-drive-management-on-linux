# 6. Troubleshooting

Find the first row that matches, from top to bottom.

| What you see | Check | Likely cause and fix |
|---|---|---|
| Not in `lsusb` | Run `sudo journalctl -kf` while plugging it in | Port, cable, power or a dead drive. Plug it straight into the computer, not a hub, and try another cable |
| In `lsusb`, not in `lsblk` | `sudo journalctl -k` and read the last lines | Linux could not start the drive. Try another port. If it fails on a second computer, the drive is faulty |
| In `lsblk` with size `0B` | Is there a card in the reader? | An empty card reader, or a flash drive whose memory has failed |
| In `lsblk`, `FSTYPE` empty | `sudo wipefs -n /dev/sdX` and `sudo wipefs -n /dev/sdX1` | No file system, or a damaged one. [Format it](03-wipe-and-format.md), which erases it |
| `FSTYPE` is `BitLocker` or `crypto_LUKS` | `lsblk -f` | The drive is encrypted. Open it from the file manager with its password or recovery key. Don't format it |
| `FSTYPE` filled in, not mounted | `udisksctl mount -b /dev/sdX1` | Usually opens it. If not, the error says why: see [Mount and open](02-mount-and-open.md) |
| "Wrong fs type" or "bad superblock" | `sudo blkid /dev/sdX1` | Needs repair: see [2.4](02-mount-and-open.md#24-it-refuses-to-mount) |
| NTFS drive refuses to mount after use in Windows | `sudo journalctl -k` mentions "dirty" | Windows did not close it properly. Eject it in Windows, or run `sudo ntfsfix /dev/sdX1` |
| Opens but is read-only | `findmnt /dev/sdX1` shows `ro` | Damaged file system, or a lock switch on the drive |
| "Permission denied" when copying to it | `ls -ld /mnt/usb`, or the folder it is open in | It belongs to another user: see the ownership options in [2.2](02-mount-and-open.md#22-the-manual-way) |
| Won't accept a file over 4 GB | `lsblk -f` shows `vfat` | FAT32 can't hold it. Reformat as exFAT |
| Works on Linux, no letter in Windows | `sudo parted /dev/sdX print` | Wrong partition type, or ext4. Recreate it with [step 5](03-wipe-and-format.md#step-5-create-one-partition), which erases it |
| Very slow | `lsusb -t` shows `480M` | Running at USB 2 speed. Use another port or cable |
| Read errors or "I/O error" | `sudo journalctl -k` mentions "medium error" | The drive is failing. Copy off what you can and replace it |

## Two useful commands

The last messages from Linux about hardware:

```bash
sudo journalctl -k -n 40
```

Everything about your drives in one view:

```bash
lsblk -f
```
