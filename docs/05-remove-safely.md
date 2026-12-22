# 5. Remove safely

Linux keeps recent writes in memory and saves them to the drive a little later. If you pull the drive out before that, files can be damaged and the drive may refuse to open next time.

In the file manager, use the **Eject** button next to the drive. On the command line, use the commands below.

## 5.1 Unmount

This finishes all pending writes first, so it can take a while after a big copy:

```bash
udisksctl unmount -b /dev/sdX1
```

**✅ Expected output** *(real output)*

```text
Unmounted /dev/sdX1.①
```

- ① Everything is saved. The drive can be unplugged.

If you mounted the drive yourself at `/mnt/usb`, use this instead:

```bash
sudo umount /mnt/usb
```

No output means it worked.

**❌ Common error: the drive is in use** *(real output, shortened)*

```text
Error unmounting /dev/sdX1: target is busy①
```

- ① A program or a terminal is still using the drive. Close file windows, and type `cd ~` in any terminal that is inside it.

To see what is using it:

```bash
sudo lsof +f -- /dev/sdX1
```

## 5.2 Switch the drive off (optional)

Recommended for external hard drives, because it lets the disk stop spinning. Unmount every partition first.

```bash
udisksctl power-off -b /dev/sdX
```

No output means it worked. The drive disappears from `lsblk`, and its light usually goes out. To use it again, unplug it and plug it back in.
