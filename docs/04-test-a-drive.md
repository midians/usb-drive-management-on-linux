# 4. Test a drive

Run the safe tests first. Two of these tests erase the drive.

| Test | Erases? | Answers |
|---|---|---|
| [4.1 Read scan](#41-read-scan) | no | Can every part of the drive be read? |
| [4.2 Speed](#42-speed) | no | How fast is it? |
| [4.3 Write and verify](#43-write-and-verify) | no | Does everything written come back correctly? |
| [4.4 Health and error counters](#44-health-and-error-counters) | no | Has the drive reported problems? |
| [4.5 Quick fake-capacity test](#45-quick-fake-capacity-test) | **yes** | Is the drive really as big as it says? |
| [4.6 Bad block scan](#46-bad-block-scan) | only with `-w` | Which blocks are bad? |

You need these packages:

```bash
sudo apt install -y pv fio f3 smartmontools
```

## 4.1 Read scan

Reads the whole drive and shows a progress bar. Nothing is written. `-E` keeps going past parts that can't be read.

```bash
sudo pv -E /dev/sdX > /dev/null
```

**✅ Expected output** *(typical example)*

```text
57.3GiB 0:47:00 [20.8MiB/s①] [==============================>] 100%
```

- ① Average speed. This scan took 47 minutes on a slow 64 GB drive.

Then look for read errors:

```bash
sudo journalctl -k --since "2 hours ago" | grep -iE "medium error|I/O error"
```

No output is good. If the scan took longer than two hours, use a larger number.

**❌ Problem found: a bad area on the drive** *(real output)*

```text
kernel: sd 3:0:0:0: [sdX] tag#0 Sense Key : Medium Error① [current]
kernel: sd 3:0:0:0: [sdX] tag#0 Add. Sense: Unrecovered read error
kernel: critical medium error, dev sdX, sector 113324032② op 0x0:(READ)
```

- ① The memory itself failed, not the cable. Copy your files off and don't trust the drive with your only copy.
- ② Where on the drive it happened. Check that the name after `dev` is your drive.

## 4.2 Speed

This writes a 1 GB test file on the mounted drive. First make sure the drive is mounted at `/mnt/usb` ([page 2](02-mount-and-open.md)):

```bash
findmnt /mnt/usb
```

> [!WARNING]
> No output means the drive is not mounted there. Stop, because the tests in 4.2 and 4.3 would fill your system disk instead.

Write speed:

```bash
sudo fio --name=write --filename=/mnt/usb/fio.tmp --size=1G --rw=write --bs=1M --direct=1
```

**✅ Expected output: the line to read** *(typical example, speeds from a real test)*

```text
  WRITE: bw=18.6MiB/s (19.5MB/s①), io=1024MiB (1074MB), run=55090-55090msec
```

- ① The write speed.

Read speed:

```bash
sudo fio --name=read --filename=/mnt/usb/fio.tmp --size=1G --rw=read --bs=1M --direct=1
```

**✅ Expected output: the line to read** *(typical example, speeds from a real test)*

```text
   READ: bw=150MiB/s (158MB/s①), io=1024MiB (1074MB), run=6809-6809msec
```

- ① The read speed.

Many small writes, which is what slows down running programs from a drive:

```bash
sudo fio --name=small --filename=/mnt/usb/fio.tmp --size=512M --rw=randwrite --bs=4k --direct=1 --runtime=20 --time_based
```

Delete the test file:

```bash
sudo rm /mnt/usb/fio.tmp
```

**How to judge it:** USB 2 tops out at roughly 35 to 40 MB/s. A USB 3 flash drive should read at 100 MB/s or more. Writing is often much slower, and small writes of 1 to 5 MB/s are common on flash drives.

## 4.3 Write and verify

Fills the free space with test files, then reads every byte back. Your existing files are kept. This is the most convincing test of a drive you intend to rely on, but it is slow.

Check again that the drive is mounted:

```bash
findmnt /mnt/usb
```

Write the test files:

```bash
sudo f3write /mnt/usb
```

Read them back:

```bash
sudo f3read /mnt/usb
```

**✅ Expected output** *(real output)*

```text
  Data OK: 57.29 GB (120153344 sectors)
Data LOST: 0.00 Byte (0 sectors)①
	       Corrupted: 0.00 Byte (0 sectors)
	Slightly changed: 0.00 Byte (0 sectors)
	     Overwritten: 0.00 Byte (0 sectors)
Average reading speed: 69.15 MB/s
```

- ① This must be zero. Anything else means the drive loses data.

Delete the test files:

```bash
sudo rm /mnt/usb/*.h2w
```

For a quick look at 1 GB only, add `--end-at=1` to both commands.

## 4.4 Health and error counters

```bash
sudo smartctl -a -d sat /dev/sdX
```

External hard drives and SSDs usually answer with a health report. Look for `PASSED` or `FAILED`.

**❌ Usual result on a flash drive** *(real output, shortened)*

```text
Read Device Identity failed: scsi error unsupported scsi opcode①
A mandatory SMART command failed: exiting.
```

- ① Not a fault. Most flash drives don't support health reports. Rely on 4.1 and 4.3 instead.

**❌ Common error: forgetting sudo** *(real output)*

```text
Read Device Identity failed: Operation not permitted①
```

- ① Run it again with `sudo`.

Linux also counts commands that the drive failed to carry out since it was plugged in:

```bash
cat /sys/block/sdX/device/ioerr_cnt
```

The number is hexadecimal, such as `0x2`. A small number is normal, because some harmless questions to the drive count too. A number that keeps rising while you copy files is a bad sign.

## 4.5 Quick fake-capacity test

Fake drives claim more space than they have and silently lose files. This test finds them in minutes.

> [!CAUTION]
> This erases the drive. Run `lsblk` and check the letter first. To test without erasing, use [4.3](#43-write-and-verify).

Unmount the drive:

```bash
sudo umount /dev/sdX?*
```

Test it:

```bash
sudo f3probe --destructive --time-ops /dev/sdX
```

**✅ Expected output: a genuine drive** *(real output, shortened)*

```text
Good news: The device `/dev/sdX' is the real thing①

Device geometry:
	         *Usable* size: 57.30 GB (120164352 blocks)②
	        Announced size: 57.30 GB (120164352 blocks)②

Probe time: 1'50"
```

- ① The capacity is real.
- ② The two sizes match.

**❌ Problem found: a fake drive** *(typical example)*

```text
Bad news: The device `/dev/sdX' is a counterfeit of type limbo①

Device geometry:
	         *Usable* size: 7.42 GB② (15564800 blocks)
	        Announced size: 64.00 GB (134217728 blocks)
```

- ① The drive lies about its size. Return it.
- ② What it can really hold.

The drive is now blank. [Format it](03-wipe-and-format.md) before using it.

## 4.6 Bad block scan

Lists the damaged blocks. Without `-w` it only reads:

```bash
sudo badblocks -sv -b 4096 /dev/sdX
```

**✅ Expected output** *(real output)*

```text
Checking for bad blocks (read-only test): done
Pass completed, 0 bad blocks found.① (0/0/0 errors)
```

- ① Clean. If block numbers are listed, the drive is damaged.

> [!CAUTION]
> The next command tests by writing. It erases the drive and can take many hours.

```bash
sudo badblocks -wsv -b 4096 /dev/sdX
```

See the [example test report](08-example-test-report.md) for how these results fit together.
