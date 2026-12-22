# 7. Command index

## Index A: install commands

Always refresh the package list first. This installs everything the guides and the script use:

```bash
sudo apt update
```

```bash
sudo apt install -y exfatprogs dosfstools ntfs-3g e2fsprogs parted usbutils udisks2 smartmontools f3 fio pv
```

**❌ Common error: forgetting sudo** *(typical example)*

```text
E: Could not open lock file /var/lib/dpkg/lock-frontend - open (13: Permission denied)①
```

- ① Installing needs administrator rights. Put `sudo` in front.

Or install only what you need:

| Command | What you get | Go to |
|---|---|---|
| `sudo apt install -y exfatprogs` | Format and repair exFAT | [Wipe and format](03-wipe-and-format.md) |
| `sudo apt install -y dosfstools` | Format and repair FAT32 | [Wipe and format](03-wipe-and-format.md) |
| `sudo apt install -y ntfs-3g` | Format and repair NTFS | [Wipe and format](03-wipe-and-format.md) |
| `sudo apt install -y e2fsprogs` | Format and repair ext4, `badblocks` (usually installed) | [Wipe and format](03-wipe-and-format.md) |
| `sudo apt install -y parted` | Create partitions | [Wipe and format](03-wipe-and-format.md) |
| `sudo apt install -y usbutils` | `lsusb` (usually installed) | [Find the drive](01-find-the-drive.md) |
| `sudo apt install -y udisks2` | `udisksctl` (usually installed) | [Mount and open](02-mount-and-open.md) |
| `sudo apt install -y pv` | Progress bars | [Read scan](04-test-a-drive.md#41-read-scan) |
| `sudo apt install -y fio` | Speed tests | [Speed](04-test-a-drive.md#42-speed) |
| `sudo apt install -y f3` | Fake-capacity and data checks | [Write and verify](04-test-a-drive.md#43-write-and-verify) |
| `sudo apt install -y smartmontools` | Health reports | [Health](04-test-a-drive.md#44-health-and-error-counters) |

## Index B: every other command

Replace `sdX` with your drive's letter from `lsblk`. Commands marked **erases** destroy data.

| Command | What it does | Go to |
|---|---|---|
| `lsusb` | List USB devices | [Find the drive](01-find-the-drive.md) |
| `lsusb -t` | Show connection speeds | [Find the drive](01-find-the-drive.md) |
| `lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,FSTYPE,LABEL,MOUNTPOINTS` | List drives with their letters | [Find the drive](01-find-the-drive.md) |
| `lsblk -f` | List file systems and names | [Troubleshooting](06-troubleshooting.md) |
| `ls -l /dev/disk/by-id/ \| grep -i usb` | Names that don't change | [Find the drive](01-find-the-drive.md) |
| `sudo journalctl -kf` | Watch messages while you plug in | [Find the drive](01-find-the-drive.md) |
| `sudo journalctl -k -n 40` | Last 40 hardware messages | [Troubleshooting](06-troubleshooting.md) |
| `sudo fdisk -l /dev/sdX` | Show the partition table | [Find the drive](01-find-the-drive.md) |
| `sudo wipefs -n /dev/sdX` | Look for file systems, change nothing | [Find the drive](01-find-the-drive.md) |
| `udisksctl info -b /dev/sdX` | What the desktop sees | [Find the drive](01-find-the-drive.md) |
| `sudo blkid /dev/sdX1` | File system, name and ID | [Mount and open](02-mount-and-open.md) |
| `udisksctl mount -b /dev/sdX1` | Mount without sudo | [Mount and open](02-mount-and-open.md) |
| `sudo mkdir -p /mnt/usb` | Make a folder to mount on | [Mount and open](02-mount-and-open.md) |
| `sudo mount -o uid=$(id -u),gid=$(id -g) /dev/sdX1 /mnt/usb` | Mount exFAT, FAT32 or NTFS as your own | [Mount and open](02-mount-and-open.md) |
| `sudo mount /dev/sdX1 /mnt/usb` | Mount ext4 | [Mount and open](02-mount-and-open.md) |
| `sudo chown $USER: /mnt/usb` | Take ownership of a new ext4 drive | [Mount and open](02-mount-and-open.md) |
| `findmnt /dev/sdX1` | Is it mounted, and where? | [Mount and open](02-mount-and-open.md) |
| `findmnt /mnt/usb` | Is anything mounted at this folder? | [Speed](04-test-a-drive.md#42-speed) |
| `df -h /mnt/usb` | Free space | [Mount and open](02-mount-and-open.md) |
| `ls -la /mnt/usb` | List the files | [Mount and open](02-mount-and-open.md) |
| `sudo fsck.exfat /dev/sdX1` | Repair exFAT | [Mount and open](02-mount-and-open.md#24-it-refuses-to-mount) |
| `sudo fsck.vfat /dev/sdX1` | Repair FAT32 | [Mount and open](02-mount-and-open.md#24-it-refuses-to-mount) |
| `sudo ntfsfix /dev/sdX1` | Basic NTFS repair | [Mount and open](02-mount-and-open.md#24-it-refuses-to-mount) |
| `sudo fsck.ext4 /dev/sdX1` | Repair ext4 | [Mount and open](02-mount-and-open.md#24-it-refuses-to-mount) |
| `lsblk -o NAME,SIZE,TRAN,MODEL,MOUNTPOINTS` | Confirm the drive before erasing | [Wipe and format](03-wipe-and-format.md) |
| `sudo umount /dev/sdX?*` | Unmount every partition | [Wipe and format](03-wipe-and-format.md) |
| `sudo wipefs -a /dev/sdX` | Clear old formatting: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo parted -s /dev/sdX mklabel gpt` | New GPT partition table: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo parted -s /dev/sdX mklabel msdos` | New MBR partition table: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo parted -s -a optimal /dev/sdX mkpart primary ntfs 1MiB 100%` | Partition for exFAT or NTFS | [Wipe and format](03-wipe-and-format.md) |
| `sudo parted -s -a optimal /dev/sdX mkpart primary fat32 1MiB 100%` | Partition for FAT32 | [Wipe and format](03-wipe-and-format.md) |
| `sudo parted -s -a optimal /dev/sdX mkpart primary ext4 1MiB 100%` | Partition for ext4 | [Wipe and format](03-wipe-and-format.md) |
| `lsblk -o NAME,SIZE,TYPE /dev/sdX` | Check the new partition | [Wipe and format](03-wipe-and-format.md) |
| `sudo mkfs.exfat -L MYUSB /dev/sdX1` | Format as exFAT: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo mkfs.vfat -F 32 -n MYUSB /dev/sdX1` | Format as FAT32: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo mkfs.ntfs -f -L MYUSB /dev/sdX1` | Format as NTFS: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `sudo mkfs.ext4 -L MYUSB /dev/sdX1` | Format as ext4: **erases** | [Wipe and format](03-wipe-and-format.md) |
| `lsblk -f /dev/sdX` | Check the result | [Wipe and format](03-wipe-and-format.md) |
| `sudo dd if=/dev/zero of=/dev/sdX bs=4M oflag=direct conv=nocreat status=progress` | Overwrite the whole drive: **erases** | [Wipe and format](03-wipe-and-format.md#33-erase-everything-before-giving-a-drive-away) |
| `sudo pv -E /dev/sdX > /dev/null` | Read the whole drive with a progress bar | [Read scan](04-test-a-drive.md#41-read-scan) |
| `sudo journalctl -k --since "2 hours ago" \| grep -iE "medium error\|I/O error"` | Look for read errors | [Read scan](04-test-a-drive.md#41-read-scan) |
| `sudo fio --name=write --filename=/mnt/usb/fio.tmp --size=1G --rw=write --bs=1M --direct=1` | Write speed | [Speed](04-test-a-drive.md#42-speed) |
| `sudo fio --name=read --filename=/mnt/usb/fio.tmp --size=1G --rw=read --bs=1M --direct=1` | Read speed | [Speed](04-test-a-drive.md#42-speed) |
| `sudo fio --name=small --filename=/mnt/usb/fio.tmp --size=512M --rw=randwrite --bs=4k --direct=1 --runtime=20 --time_based` | Small-write speed | [Speed](04-test-a-drive.md#42-speed) |
| `sudo rm /mnt/usb/fio.tmp` | Delete the speed test file | [Speed](04-test-a-drive.md#42-speed) |
| `sudo f3write /mnt/usb` | Fill free space with test files | [Write and verify](04-test-a-drive.md#43-write-and-verify) |
| `sudo f3read /mnt/usb` | Check the test files | [Write and verify](04-test-a-drive.md#43-write-and-verify) |
| `sudo rm /mnt/usb/*.h2w` | Delete the test files | [Write and verify](04-test-a-drive.md#43-write-and-verify) |
| `sudo smartctl -a -d sat /dev/sdX` | Health report | [Health](04-test-a-drive.md#44-health-and-error-counters) |
| `cat /sys/block/sdX/device/ioerr_cnt` | Count of failed commands | [Health](04-test-a-drive.md#44-health-and-error-counters) |
| `sudo f3probe --destructive --time-ops /dev/sdX` | Fake-capacity test: **erases** | [Fake capacity](04-test-a-drive.md#45-quick-fake-capacity-test) |
| `sudo badblocks -sv -b 4096 /dev/sdX` | List bad blocks, read only | [Bad blocks](04-test-a-drive.md#46-bad-block-scan) |
| `sudo badblocks -wsv -b 4096 /dev/sdX` | Test by writing: **erases** | [Bad blocks](04-test-a-drive.md#46-bad-block-scan) |
| `udisksctl unmount -b /dev/sdX1` | Unmount without sudo | [Remove safely](05-remove-safely.md) |
| `sudo umount /mnt/usb` | Unmount a manual mount | [Remove safely](05-remove-safely.md) |
| `sudo lsof +f -- /dev/sdX1` | What is using the drive? | [Remove safely](05-remove-safely.md) |
| `udisksctl power-off -b /dev/sdX` | Switch the drive off | [Remove safely](05-remove-safely.md) |
| `chmod +x usb-manager.sh` | Allow the script to run | [The script](../scripts/README.md) |
| `sudo ./usb-manager.sh` | Start the script | [The script](../scripts/README.md) |
| `sudo USBMGR_DRYRUN=1 ./usb-manager.sh` | Start the script in practice mode | [The script](../scripts/README.md) |
