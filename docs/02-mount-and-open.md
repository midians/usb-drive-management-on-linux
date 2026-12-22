# 2. Mount and open

Mounting connects a drive's file system to a folder so you can use it. Desktops normally do this for you. This page is for when yours doesn't.

You need the partition name (`sdX1`), not the drive name (`sdX`). Get it from `lsblk`: see [Find the drive](01-find-the-drive.md).

## 2.1 The easy way, without sudo

```bash
udisksctl mount -b /dev/sdX1
```

**✅ Expected output** *(real output)*

```text
Mounted /dev/sdX1 at /media/<user>/MYUSB①
```

- ① The drive is open in this folder, the same place the file manager uses. It should now appear there too.

**❌ Common error: nothing to mount** *(real output)*

```text
Error looking up object for device /dev/sdX1①
```

- ① That partition doesn't exist. Check the name with `lsblk -f`. If the drive has no partition at all, it needs [formatting](03-wipe-and-format.md).

## 2.2 The manual way

Use this on a system without a desktop, or when 2.1 fails and you want to see the reason.

Make a folder to use as the mount point:

```bash
sudo mkdir -p /mnt/usb
```

For exFAT, FAT32 or NTFS, mount it so that you own the files:

```bash
sudo mount -o uid=$(id -u),gid=$(id -g) /dev/sdX1 /mnt/usb
```

For ext4, which stores its own owners, use this instead:

```bash
sudo mount /dev/sdX1 /mnt/usb
```

If an ext4 drive is new and you can't write to it, take ownership once:

```bash
sudo chown $USER: /mnt/usb
```

**❌ Common error: forgetting sudo** *(real output)*

```text
mount: /mnt/usb: must be superuser to use mount.①
```

- ① Put `sudo` in front, or use `udisksctl` from 2.1.

**❌ Common error: no readable file system** *(typical example)*

```text
mount: /mnt/usb: wrong fs type, bad option, bad superblock on /dev/sdX1①, missing codepage or helper program, or other error.
```

- ① The partition is blank, damaged, or a type this system can't read. Section 2.4 shows what to do.

## 2.3 Check that it worked

```bash
findmnt /dev/sdX1
```

**✅ Expected output** *(typical example)*

```text
TARGET    SOURCE    FSTYPE OPTIONS
/mnt/usb① /dev/sdX1 exfat② rw,relatime,...③
```

- ① The folder where the drive is open. No output at all means it is not mounted.
- ② The file system.
- ③ `rw` means you can write to it. `ro` means read-only: see [Troubleshooting](06-troubleshooting.md).

Free space:

```bash
df -h /mnt/usb
```

**✅ Expected output** *(real output)*

```text
Filesystem      Size  Used Avail Use% Mounted on
/dev/sdX1        58G  384K   58G①  1% /mnt/usb
```

- ① Space left on the drive.

The files:

```bash
ls -la /mnt/usb
```

> [!IMPORTANT]
> If `df` shows your system disk instead of `/dev/sdX1`, the drive is not mounted and `/mnt/usb` is just an ordinary folder. Anything you copy there goes on your system disk.

## 2.4 It refuses to mount

See what is on the partition:

```bash
sudo blkid /dev/sdX1
```

**✅ Expected output** *(typical example)*

```text
/dev/sdX1: LABEL="MYUSB" UUID="1234-ABCD" TYPE="exfat"①
```

- ① The file system. No output means none was found.

If there is a file system, it may have been left untidy when the drive was pulled out without ejecting. Repair it while it is **not** mounted, with the command for its type.

exFAT:

```bash
sudo fsck.exfat /dev/sdX1
```

FAT32:

```bash
sudo fsck.vfat /dev/sdX1
```

NTFS (basic repair only; Windows' own `chkdsk` does more):

```bash
sudo ntfsfix /dev/sdX1
```

ext4:

```bash
sudo fsck.ext4 /dev/sdX1
```

> [!WARNING]
> Repairs change the drive. If it holds the only copy of something important, copy the drive or use recovery tools before you repair it.

When you're finished with the drive, [remove it safely](05-remove-safely.md).
