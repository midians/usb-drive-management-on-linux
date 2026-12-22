# 3. Wipe and format

> [!CAUTION]
> Everything on this page destroys the data on the drive. Before each command, run `lsblk` and confirm the letter by size and model. If a drive shows `/`, `/boot` or `/home` under `MOUNTPOINTS`, it is your system disk: do not use it.

You need these packages:

```bash
sudo apt install -y parted exfatprogs dosfstools ntfs-3g
```

## 3.1 Choose a file system

| Type | Windows | macOS | Linux | Largest file | Use it for |
|---|---|---|---|---|---|
| exFAT | yes | yes | yes (kernel 5.7 or later) | no practical limit | The usual choice for flash drives |
| FAT32 | yes | yes | yes | 4 GB | TVs, cars, consoles, firmware updates |
| NTFS | yes | read only | yes | no practical limit | Drives used mostly with Windows |
| ext4 | no | no | yes | no practical limit | Linux-only drives and backups |

Choose exFAT unless a device asks for FAT32, or the drive will only ever be used with Linux.

## 3.2 Step by step

### Step 1: confirm the drive

```bash
lsblk -o NAME,SIZE,TRAN,MODEL,MOUNTPOINTS
```

### Step 2: unmount it

```bash
sudo umount /dev/sdX?*
```

"Not mounted" is fine. "Target is busy" means a window or terminal is still using the drive: close it and try again.

### Step 3: clear the old formatting

```bash
sudo wipefs -a /dev/sdX
```

**✅ Expected output** *(real output, shortened)*

```text
/dev/sdX: 8 bytes were erased at offset 0x00000200 (gpt): 45 46 49 20 50 41 52 54①
/dev/sdX: 2 bytes were erased at offset 0x000001fe (PMBR): 55 aa
```

- ① Each line is one marker that was removed. No output means there was nothing to remove.

### Step 4: create a partition table

GPT suits any modern computer:

```bash
sudo parted -s /dev/sdX mklabel gpt
```

If the drive is for an old TV, car stereo or similar device, use MBR instead:

```bash
sudo parted -s /dev/sdX mklabel msdos
```

No output means it worked.

### Step 5: create one partition

Use the line for the file system you chose. The word after `primary` sets the partition's type; it does not format anything.

exFAT or NTFS. `ntfs` is correct for both, because they share a partition type:

```bash
sudo parted -s -a optimal /dev/sdX mkpart primary ntfs 1MiB 100%
```

FAT32:

```bash
sudo parted -s -a optimal /dev/sdX mkpart primary fat32 1MiB 100%
```

ext4:

```bash
sudo parted -s -a optimal /dev/sdX mkpart primary ext4 1MiB 100%
```

> [!NOTE]
> Many guides leave that word out. The partition is then marked as a Linux one, and Windows may not give the drive a letter even though the format is right.

Check that the partition exists:

```bash
lsblk -o NAME,SIZE,TYPE /dev/sdX
```

**✅ Expected output** *(real output)*

```text
NAME    SIZE TYPE
sdX    57.3G disk
└─sdX1① 57.3G part
```

- ① The new partition. Use this name in step 6.

**❌ Common error: Linux still uses the old layout** *(real output, shortened)*

```text
Error: Partition(s) 1, 2, 3 on /dev/sdX have been written, but we have been unable to inform the kernel of the change①, probably because it/they are in use.
```

- ① Something is still using the drive. Unmount it (step 2), unplug it, plug it back in and check the letter again.

### Step 6: format the partition

Use one of these. `MYUSB` is the name you will see in the file manager.

exFAT (name up to 15 characters):

```bash
sudo mkfs.exfat -L MYUSB /dev/sdX1
```

FAT32 (name up to 11 characters, capitals):

```bash
sudo mkfs.vfat -F 32 -n MYUSB /dev/sdX1
```

NTFS (`-f` means a quick format):

```bash
sudo mkfs.ntfs -f -L MYUSB /dev/sdX1
```

ext4 (name up to 16 characters):

```bash
sudo mkfs.ext4 -L MYUSB /dev/sdX1
```

**✅ Expected output: exFAT** *(real output, shortened)*

```text
exfatprogs version : 1.2.2
Creating exFAT filesystem(/dev/sdX1, cluster size=131072)
Writing volume boot record: done
Fat table creation: done
Synchronizing...
exFAT format complete!①
```

- ① Success. For the others: NTFS ends with `mkntfs completed successfully`, ext4 ends with `done`, and FAT32 prints only its version number.

**❌ Common error: the partition doesn't exist** *(real output)*

```text
open failed : /dev/sdX1, No such file or directory①
exFAT format fail!
```

- ① Do step 5 first, then check the name with `lsblk`.

**❌ Common error: the drive is still mounted** *(real output)*

```text
open failed : /dev/sdX1, Device or resource busy①
exFAT format fail!
```

- ① The desktop may have opened it again by itself. Repeat step 2, then format.

### Step 7: check the result

```bash
lsblk -f /dev/sdX
```

**✅ Expected output** *(real output, ID changed)*

```text
NAME   FSTYPE FSVER LABEL UUID      FSAVAIL FSUSE% MOUNTPOINTS
sdX
└─sdX1 exfat① 1.0   MYUSB② 1234-ABCD
```

- ① The file system you chose.
- ② The name you gave it. Unplug the drive, plug it back in, and the desktop should show it.

## 3.3 Erase everything before giving a drive away

The steps above are a quick erase: the old files can still be recovered with special tools. To overwrite the whole drive, do this after step 2 and then continue from step 3.

> [!CAUTION]
> This overwrites the entire drive and cannot be undone or stopped halfway without losing the data.

```bash
sudo dd if=/dev/zero of=/dev/sdX bs=4M oflag=direct conv=nocreat status=progress
```

**✅ Expected output** *(typical example)*

```text
dd: error writing '/dev/sdX': No space left on device①
61524148224 bytes (62 GB, 57 GiB) copied, 4870 s, 12.6 MB/s②
```

- ① This is normal here. It means the end of the drive was reached.
- ② Compare the byte count with the drive's size from `fdisk -l`. If it is smaller, or the error is `Input/output error`, the erase did not finish.

Allow plenty of time. A slow 64 GB drive takes about 80 minutes.

Flash drives keep spare memory that this command can't reach, so for highly sensitive data destroy the drive instead.
