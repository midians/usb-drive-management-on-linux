# USB Drive Management on Linux

You plug in a USB drive and nothing appears in the file manager. This guide gets that drive found, mounted, repaired or formatted from the command line, in plain steps with sample output so you can tell whether each one worked.

It covers USB flash drives, external hard drives and SSDs. The install commands are for Debian, Ubuntu and distributions based on them (Linux Mint, Zorin OS, Pop!_OS). The other commands are the same on any distribution.

## Drive not showing up?

Before a drive appears on the desktop, the computer must see the hardware, Linux must give it a name, and it must hold a file system. Two commands check all three.

**1. Does the computer see the hardware?**

```bash
lsusb
```

Your drive should be in the list. If it isn't, the problem is the port, cable, power or the drive itself: see [Troubleshooting](docs/06-troubleshooting.md).

**2. Did Linux give it a name, and does it hold a file system?**

```bash
lsblk -o NAME,SIZE,TYPE,TRAN,MODEL,FSTYPE,LABEL,MOUNTPOINTS
```

Find the row with `usb` under `TRAN` and the right size.

| What you see | What it means | Go to |
|---|---|---|
| No `usb` row of the right size | Linux sees a USB device but no usable disk | [Troubleshooting](docs/06-troubleshooting.md) |
| The drive is there, `FSTYPE` is empty on every line | It is blank or its format isn't recognised | [Wipe and format](docs/03-wipe-and-format.md) (erases it) |
| `FSTYPE` is filled in, `MOUNTPOINTS` is empty | It is fine but not opened yet | [Mount and open](docs/02-mount-and-open.md) |
| `MOUNTPOINTS` is filled in | It is already open at that folder | Open that folder in the file manager |

> [!CAUTION]
> An empty `FSTYPE` on a drive that should have files on it can mean damage. Formatting erases what is left. If you need those files, stop and try data recovery first.

## The guides

1. [Find the drive](docs/01-find-the-drive.md)
2. [Mount and open](docs/02-mount-and-open.md)
3. [Wipe and format](docs/03-wipe-and-format.md)
4. [Test a drive](docs/04-test-a-drive.md)
5. [Remove safely](docs/05-remove-safely.md)
6. [Troubleshooting](docs/06-troubleshooting.md)
7. [Command index](docs/07-command-index.md)
8. [Example test report](docs/08-example-test-report.md)

There is also a [menu-driven script](scripts/README.md) that does the same jobs and asks before it erases anything.

## Before you copy a command

- **`sdX` is a placeholder.** Replace `X` with your drive's letter from `lsblk`, for example `sdb`. The letter can change each time you plug the drive in, so check it every time.
- **`sdX1` is the first partition** on that drive. On names that end in a number, such as `nvme0n1` or `mmcblk0`, the first partition is `nvme0n1p1` or `mmcblk0p1`.
- **Commands that erase have a red warning.** Pasted without changing `sdX`, they fail instead of erasing something.
- **Sample output** marked *real output* came from a real drive, with names, IDs and drive letters changed. The rest is marked *typical example*. Numbers such as ① match the notes underneath.

## Read it offline

The whole guide is also available as one file, with a copy button on every command:

- [HTML version](downloads/usb-drive-management-guide.html) (choose **Download raw file**, then open it in a browser)
- [PDF version](downloads/usb-drive-management-guide.pdf)

In the PDF, a copy button opens a small box with the command already selected: press Ctrl+C, then Esc. This works in Chrome and Brave. Some viewers, such as GNOME Document Viewer, ignore the buttons; select the text and copy it instead.

## License

[MIT](LICENSE). Formatting and testing commands can destroy data. You use them at your own risk.
