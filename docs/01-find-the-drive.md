# 1. Find the drive

Everything on this page only reads information. Nothing here can change a drive.

## 1.1 Is it on the USB bus?

```bash
lsusb
```

**✅ Expected output: the drive is listed** *(real output, other devices removed)*

```text
Bus 004② Device 010: ID 0781:55a9① SanDisk Corp. SanDisk 3.2Gen1
```

- ① The maker and model numbers. `0781` is SanDisk.
- ② The bus it is connected to. Section 1.2 shows how fast that bus is.

If your drive is not listed, go to [Troubleshooting](06-troubleshooting.md).

## 1.2 How fast is the connection?

```bash
lsusb -t
```

**✅ Expected output: a USB 3 connection** *(real output, other devices removed)*

```text
/:  Bus 004.Port 001: Dev 001, Class=root_hub, Driver=xhci_hcd/4p, 10000M
    |__ Port 003: Dev 010, If 0, Class=Mass Storage, Driver=usb-storage②, 5000M①
```

- ① `5000M` means USB 3. If a USB 3 drive shows `480M`, it is running at the slower USB 2 speed: try another port or cable.
- ② `Class=Mass Storage` with a driver means Linux recognises it as a storage device. The driver may also be `uas`.

## 1.3 What is it called?

```bash
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,FSTYPE,LABEL,MOUNTPOINTS
```

**✅ Expected output: a blank drive next to the system disk** *(real output, names changed)*

```text
NAME     SIZE TYPE TRAN MODEL            FSTYPE LABEL MOUNTPOINTS
sda②   476.9G disk sata Internal SSD
├─sda1   512M part                       vfat         /boot/efi
└─sda2 476.4G part                       ext4         /
sdb①    57.3G disk usb  SanDisk 3.2Gen1③
```

- ① This is the USB drive: `usb` under `TRAN`, and the size matches. Here you would replace `sdX` with `sdb` in every command.
- ② The system disk. It holds `/`. Never erase this one.
- ③ There is no line under `sdb` and `FSTYPE` is empty, so there is no partition and no file system. That is why the desktop shows nothing.

> [!IMPORTANT]
> The letter is not fixed. The same drive can be `sdb` today and `sdc` tomorrow. Run `lsblk` again before every command that writes to a drive, and check the size and model.

**❌ Common error: wrong or out-of-date letter** *(real output)*

```text
$ lsblk /dev/sdX
lsblk: /dev/sdX: not a block device①
```

- ① Nothing has that name now. Run `lsblk` with no name and use the letter it shows.

## 1.4 A name that doesn't change

```bash
ls -l /dev/disk/by-id/ | grep -i usb
```

**✅ Expected output** *(real output, serial number removed)*

```text
lrwxrwxrwx 1 root root 9 Jan  1 12:00 usb-USB_SanDisk_3.2Gen1_<serial>-0:0① -> ../../sdb②
```

- ① Built from the model and serial number, so it stays the same. Use it in your own scripts instead of the letter.
- ② The letter it has right now.

## 1.5 What did Linux say when you plugged it in?

Start this, plug the drive in, watch the messages, then press Ctrl+C.

```bash
sudo journalctl -kf
```

**✅ Expected output: the drive was accepted** *(typical example)*

```text
kernel: usb 4-3: new SuperSpeed USB device number 10 using xhci_hcd①
kernel: usb-storage 4-3:1.0: USB Mass Storage device detected
kernel: sd 3:0:0:0: [sdb] 120164352 512-byte logical blocks: (61.5 GB/57.3 GiB)
kernel: sd 3:0:0:0: [sdb] Write Protect is off②
kernel: sd 3:0:0:0: [sdb] Attached SCSI removable disk③
```

- ① `SuperSpeed` means USB 3. `high-speed` means USB 2.
- ② If this says `on`, the drive is read-only. Look for a small lock switch on it.
- ③ The drive is ready and its name is `sdb`.

**❌ Common error: the drive or cable is faulty** *(typical example)*

```text
kernel: usb 1-5: device descriptor read/64, error -71①
kernel: usb usb1-port5: unable to enumerate USB device
```

- ① The computer noticed something but could not talk to it. Try another port and cable, without a hub.

## 1.6 What is on it?

Partition table and size:

```bash
sudo fdisk -l /dev/sdX
```

**✅ Expected output: a partition table with no partitions** *(real output, ID removed)*

```text
The backup GPT table is corrupt, but the primary appears OK, so that will be used.③
Disk /dev/sdX: 57.3 GiB, 61524148224 bytes, 120164352 sectors
Disk model:  SanDisk 3.2Gen1
Units: sectors of 1 * 512 = 512 bytes
Disklabel type: gpt①
Disk identifier: <disk-id>②
```

- ① A partition table exists.
- ② Partitions would be listed below this line. There are none, so there is nothing to open.
- ③ You may see this on a drive that was erased or written incorrectly. The table is stored twice and the second copy is damaged. Formatting the drive ([page 3](03-wipe-and-format.md)) writes both again.

Traces of file systems. The `-n` means look only, change nothing:

```bash
sudo wipefs -n /dev/sdX
```

**✅ Expected output: a partition table but no file system** *(real output)*

```text
DEVICE OFFSET TYPE UUID LABEL
sdX    0x200  gpt①
sdX    0x1fe  PMBR①
```

- ① `gpt` and `PMBR` both belong to the partition table. On a whole drive like this that is normal; a file system would show on the partition, `sdX1`.

What the desktop sees:

```bash
udisksctl info -b /dev/sdX
```

**✅ Expected output, shortened** *(real output)*

```text
org.freedesktop.UDisks2.Block:
    Device:                     /dev/sdX
    HintAuto:                   true①
    IdType:                     ②
    ReadOnly:                   false
    Size:                       61524148224
org.freedesktop.UDisks2.PartitionTable:
    Partitions:                 []
    Type:                       gpt
```

- ① The desktop is willing to open this drive by itself.
- ② Empty: it found no file system, so there is nothing to open.

Next: [Mount and open](02-mount-and-open.md) if it has a file system, or [Wipe and format](03-wipe-and-format.md) if it is blank.
