# 8. Example test report

This is what the tests on [page 4](04-test-a-drive.md) showed for one real drive, and how to read results that don't all agree.

**Drive:** SanDisk 3.2Gen1, sold as 64 GB (57.3 GiB), with both USB-A and USB-C plugs.

## 8.1 Verdict

**Usable for moving files, but not as the only copy of anything.** The capacity is genuine, and a full write and verify lost nothing. But the first full read found one area that could not be read, and large copies are slow.

## 8.2 Results

| Check | USB-A plug | USB-C plug | Result |
|---|---|---|---|
| Connection speed | 5000M | 5000M | Good: USB 3 on both |
| Real capacity (`f3probe`) | 57.30 GB, as announced | not run | Genuine |
| Full read scan | 47 min, 21.8 MB/s, **1 unreadable area** | 46 min, 22.2 MB/s, no errors | Failed once, then clean |
| Write and verify, whole drive | not run | 57.29 GB correct, 0 lost | Good |
| Write speed, 1 GB file | 19.5 MB/s | 19.6 MB/s | Slow |
| Write speed, whole drive (`f3write`) | not run | 12.05 MB/s | Slow: about 80 minutes to fill |
| Read speed, 1 GB file | 157.7 MB/s | 157.5 MB/s | Good |
| Small writes / reads | 2.0 / 5.1 MB/s | 2.0 / 5.2 MB/s | Poor, but common for flash |
| Health report | not supported | not supported | Normal for a flash drive |

## 8.3 How to read this

- **The error came from the memory, not the plug.** The log said "Medium Error" and "Unrecovered read error", and the connection never dropped.
- **The clean second scan does not prove the USB-C plug is better.** Other tests had rewritten parts of the drive in between. Rewriting lets a flash drive replace a weak area with a spare one.
- **Short speed tests flatter a drive.** One 1 GB file wrote at 19.6 MB/s, but filling the drive averaged about 12 MB/s.
- **Both plugs performed the same.** The limit is the drive's memory, not the connector.

## 8.4 What to do with a drive like this

- Use it to carry files, and keep another copy of anything important.
- Repeat the [read scan](04-test-a-drive.md#41-read-scan) now and then.
- If another "Medium Error" appears, stop using it.
