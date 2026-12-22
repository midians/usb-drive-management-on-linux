# The script: usb-manager.sh

A menu that mounts, formats and tests USB drives, using the same tools as the guides. It shows a progress bar or a timer for anything slow.

It needs Debian, Ubuntu or a distribution based on them. If a tool is missing, it tells you which package to install.

> [!NOTE]
> Mounting, formatting, the read scan and the speed test have been tested on Linux with a practice disk image. The fake-capacity test has only been checked with simulated results. Try practice mode first, and check the drive before you confirm.

## Run it

Download `usb-manager.sh`, open a terminal in that folder, and allow it to run:

```bash
chmod +x usb-manager.sh
```

Try practice mode first. It prints the commands that would change a drive instead of running them:

```bash
sudo USBMGR_DRYRUN=1 ./usb-manager.sh
```

> [!IMPORTANT]
> Look for the yellow **DRY RUN MODE** line under the menu title. If it isn't there, practice mode is off.

Then run it for real:

```bash
sudo ./usb-manager.sh
```

## The menu

| Choice | What it does |
|---|---|
| 1) Access an existing drive | Mounts it, shows its files and free space, then unmounts it safely or leaves it open |
| 2) Wipe and reformat a drive | **Erases it.** Asks for the file system, name, partition table and quick or full erase |
| 3) Test a drive | Read scan, speed, health, and a fake-capacity test that **erases** the drive |

## How it protects you

- It lists only USB drives.
- It refuses any disk that holds the running system.
- Before erasing, you must type the drive's full path. Formatting also needs `yes`.
- If a full erase fails, it stops instead of formatting a faulty drive.

These checks can't tell which USB drive you meant. Check the size and model before you confirm.

**✅ Expected output: formatting in practice mode** *(typical example)*

```text
[i] Plan: /dev/sdX -> gpt table, 1 partition, exfat, label 'MYUSB', quick erase①
[i] DRY RUN: wipefs -a /dev/sdX②
[i] DRY RUN: parted mklabel gpt; mkpart primary ntfs 1MiB 100%③
[i] DRY RUN: mkfs.exfat -L MYUSB /dev/sdX1
```

- ① What will happen, shown before the final confirmation.
- ② Each `DRY RUN` line is a command that was not run.
- ③ `ntfs` is the partition type that exFAT and NTFS share. The drive is still formatted as exFAT.
