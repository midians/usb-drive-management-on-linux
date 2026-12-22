#!/usr/bin/env bash
# usb-manager.sh - guided USB storage drive manager for Debian, Ubuntu and distributions based on them.
#   1) Access an existing drive   (mount, browse, safely unmount)
#   2) Wipe and reformat a drive  (DESTRUCTIVE: exFAT, FAT32, NTFS or ext4)
#   3) Test a drive               (speed, bad-sector read scan, health, fake-capacity check)
# Every long activity shows a progress bar (or a spinner with elapsed time when the
# tool cannot report progress).
# Settings (put them after sudo):
#   sudo USBMGR_DRYRUN=1 ./usb-manager.sh       print the commands that change a drive, don't run them
#   sudo USBMGR_ALLOW_LOOP=1 ./usb-manager.sh   also list loop devices (practice disk images)
# License: MIT
set -u
set -o pipefail

# ---------- appearance ----------
if [[ -t 1 ]]; then B=$'\e[1m'; G=$'\e[32m'; R=$'\e[31m'; Y=$'\e[33m'; C=$'\e[36m'; N=$'\e[0m'; else B=''; G=''; R=''; Y=''; C=''; N=''; fi
info()  { printf '%s\n' "${C}[i]${N} $*"; }
ok()    { printf '%s\n' "${G}[ok]${N} $*"; }
warn()  { printf '%s\n' "${Y}[!]${N} $*"; }
err()   { printf '%s\n' "${R}[x]${N} $*" >&2; }
die()   { err "$*"; exit 1; }
DRY=${USBMGR_DRYRUN:-0}
SELF=$(readlink -f "$0")
SCRATCH=$(mktemp -d)
trap 'rm -rf "$SCRATCH"' EXIT

# ---------- progress display ----------
# draw_bar <percent 0-100> <label> [extra text]   (redraws one line)
draw_bar() {
  local pct=$1 label=$2 extra=${3:-} width=40 fill bar
  (( pct < 0 )) && pct=0; (( pct > 100 )) && pct=100
  fill=$(( pct * width / 100 ))
  bar=$(printf '%*s' "$fill" '' | tr ' ' '#')$(printf '%*s' $(( width - fill )) '' | tr ' ' '-')
  printf '\r\e[K%s [%s] %3d%%  %s' "$label" "$bar" "$pct" "$extra" >&2   # stderr: never mixes into data pipes
}
# spin_until_done <pid> <label>: spinner + elapsed time for tools without progress output
spin_until_done() {
  local pid=$1 label=$2 s=0 i=0 f='|/-\'
  while kill -0 "$pid" 2>/dev/null; do
    printf '\r\e[K%s %s  elapsed %02d:%02d  (this tool cannot report percent)' "$label" "${f:i++%4:1}" $((s/60)) $((s%60))
    sleep 0.25; s=$(( i / 4 ))
  done
  printf '\r\e[K'
}
# run_spin <label> <cmd...>: run a command with spinner; shows its output only on failure
run_spin() {
  local label=$1; shift
  if [[ $DRY == 1 ]]; then info "DRY RUN: $*"; return 0; fi
  "$@" >"$SCRATCH/out" 2>&1 & local pid=$!
  spin_until_done "$pid" "$label"
  if wait "$pid"; then ok "$label"; else err "$label failed:"; cat "$SCRATCH/out" >&2; return 1; fi
}

# ---------- helpers ----------
ask() { local a; read -r -p "$1" a || exit 1; printf '%s' "$a"; }
need_root() { [[ $EUID -eq 0 ]] || { info "Administrator rights are needed; re-running with sudo..."; 
  # Passed on by name through env: some sudo versions ignore -E, which would silently turn practice mode off.
  exec sudo env USBMGR_DRYRUN="$DRY" USBMGR_ALLOW_LOOP="${USBMGR_ALLOW_LOOP:-0}" bash "$SELF" "$@"; }; }
have() { command -v "$1" >/dev/null 2>&1; }
now_ms() { date +%s%3N; }
# mbps <bytes> <milliseconds>
mbps() { local ms=$2; (( ms < 1 )) && ms=1; echo $(( $1 / ms / 1000 )); }
# lsblk and findmnt write a space in a name as \x20 (raw mode); turn that back into the real character
decode() { local l; while IFS= read -r l; do printf '%b\n' "$l"; done; }
# mount_points <disk>: every place the disk or its partitions are mounted, one per line
mount_points() { { lsblk -nro MOUNTPOINTS "$1" 2>/dev/null || lsblk -nro MOUNTPOINT "$1" 2>/dev/null; } | decode | grep -v '^$'; }
mounted_at() { findmnt -nro TARGET "$1" | head -1 | decode; }
# drive_log: kernel messages about $DEV since it was last plugged in (an earlier drive may have had the same letter)
drive_log() {
  dmesg 2>/dev/null | awk -v d="$(basename "$DEV")" 'index($0, "[" d "] Attached SCSI") { buf = ""; next }
    $0 ~ ("(^|[^a-z0-9])" d "([^a-z]|$)") { buf = buf $0 "\n" } END { printf "%s", buf }'
}
human() { numfmt --to=iec --round=nearest --suffix=B "$1" 2>/dev/null || echo "$1 B"; }

check_tools() {
  local missing=() t
  for t in lsblk wipefs parted blkid mount umount; do have "$t" || missing+=("$t"); done
  if (( ${#missing[@]} )); then die "Missing core tools: ${missing[*]}. Install: sudo apt install util-linux parted"; fi
  have pv        || warn "pv not found: some bars become spinners.      sudo apt install pv"
  have mkfs.exfat|| warn "exFAT unavailable.                            sudo apt install exfatprogs"
  have mkfs.vfat || warn "FAT32 unavailable.                            sudo apt install dosfstools"
  have mkfs.ntfs || warn "NTFS unavailable.                             sudo apt install ntfs-3g"
  have fio       || warn "fio not found (speed test uses dd instead).   sudo apt install fio"
  have f3probe   || warn "f3 not found (fake-capacity test disabled).   sudo apt install f3"
  have smartctl  || warn "smartctl not found (health check reduced).    sudo apt install smartmontools"
}

# ---------- device selection ----------
# Only USB-attached disks are offered, and never one that holds the running system.
list_usb_disks() {
  lsblk -dpno NAME,TRAN,SIZE,MODEL,VENDOR 2>/dev/null | awk -v loop="${USBMGR_ALLOW_LOOP:-0}" '$2=="usb" || (loop==1 && $1 ~ /loop/) {print}'
}
is_system_disk() {
  local m
  while IFS= read -r m; do
    case $m in /|/boot|/boot/*|/home|/usr|/var|/snap/*|"[SWAP]") return 0 ;; esac
  done < <(mount_points "$1")
  return 1
}
DEV=""
choose_device() {
  local lines=() l n i
  while IFS= read -r l; do [[ -n $l ]] && lines+=("$l"); done < <(list_usb_disks)
  (( ${#lines[@]} )) || { err "No USB storage drive found. Plug one in, wait 5 seconds, try again."; err "Check with:  lsusb   and   lsblk -o NAME,TRAN,SIZE,MODEL"; return 1; }
  echo; echo "${B}USB drives found:${N}"
  i=1; for l in "${lines[@]}"; do printf '  %d) %s\n' "$i" "$l"; (( i++ )); done
  n=$(ask "Choose a drive number (or q to go back): ")
  [[ $n == q ]] && return 1
  [[ $n =~ ^[0-9]+$ ]] && (( n >= 1 && n <= ${#lines[@]} )) || { err "Not a valid choice."; return 1; }
  DEV=${lines[n-1]%% *}
  if is_system_disk "$DEV"; then err "$DEV holds your running system. Refusing."; DEV=""; return 1; fi
  ok "Selected $DEV"
}
unmount_all() {
  local p
  while IFS= read -r p; do [[ -n $p ]] && { info "Unmounting $p"; [[ $DRY == 1 ]] || umount -- "$p" || { err "Could not unmount $p (close files/terminals using it)"; return 1; }; }; done < <(mount_points "$DEV" | sort -r)
  return 0
}
show_device() { echo; lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS,MODEL "$DEV"; echo; }

# ---------- option 1: access an existing drive ----------
do_access() {
  choose_device || return
  show_device
  local parts=() l n i part fstype label mnt via_ud=0 uout
  while IFS= read -r l; do parts+=("$l"); done < <(lsblk -lpno NAME,TYPE,FSTYPE "$DEV" | awk '$2=="part" && $3!="" {print $1" "$3}')
  if (( ${#parts[@]} == 0 )); then
    if blkid -p "$DEV" 2>/dev/null | grep -q TYPE=; then parts=("$DEV $(blkid -po value -s TYPE "$DEV")"); else
      err "No file system found on $DEV. This is why the desktop would not show it."
      warn "The drive is empty or unformatted. Use option 2 to format it."; return; fi
  fi
  i=1; for l in "${parts[@]}"; do printf '  %d) %s\n' "$i" "$l"; (( i++ )); done
  n=1; (( ${#parts[@]} > 1 )) && n=$(ask "Which partition? ")
  [[ $n =~ ^[0-9]+$ ]] && (( n >= 1 && n <= ${#parts[@]} )) || { err "Not a valid choice."; return; }
  part=${parts[n-1]%% *}; fstype=${parts[n-1]##* }
  label=$(blkid -po value -s LABEL "$part" 2>/dev/null); label=${label:-usb}
  mnt=$(mounted_at "$part"); [[ -z $mnt ]] && mnt="/mnt/usb-${label//[^A-Za-z0-9_-]/_}"
  if findmnt -rn "$part" >/dev/null; then ok "$part is already mounted at $mnt"; else
    local opts="rw"; [[ $fstype == ntfs ]] && fstype=ntfs3
    # Prefer the desktop's own mount service (udisks) as the logged-in user: the drive then shows up in the file manager.
    if [[ $DRY != 1 ]] && have udisksctl && [[ -n ${SUDO_USER:-} ]]; then
      if uout=$(runuser -u "$SUDO_USER" -- udisksctl mount -b "$part" 2>&1); then
        mnt=${uout#* at }; mnt=${mnt%.}; via_ud=1
        ok "Mounted $part at $mnt (desktop-style: it also appears in your file manager)"
      else warn "Desktop-style mount unavailable (${uout:0:90}); mounting manually (it will NOT appear in the file manager)."; fi
    fi
    if (( via_ud == 0 )); then
      [[ $DRY == 1 ]] || mkdir -p "$mnt"
      if [[ $DRY == 1 ]]; then info "DRY RUN: mount -t $fstype -o $opts $part $mnt"; else
        mount -t "$fstype" -o "$opts,uid=${SUDO_UID:-0},gid=${SUDO_GID:-0}" "$part" "$mnt" 2>/dev/null \
          || mount -t "$fstype" -o "$opts" "$part" "$mnt" || { err "Mount failed. Try:  sudo dmesg | tail   and   sudo fsck -n $part"; return; }
      fi
      [[ $DRY == 1 ]] || ok "Mounted $part at $mnt"
    fi
  fi
  df -h "$mnt" 2>/dev/null | sed 's/^/  /'
  echo; ls -la "$mnt" 2>/dev/null | head -20
  echo; ask "Press Enter when finished to safely unmount (type k to keep it mounted): " > "$SCRATCH/k"
  if [[ $(cat "$SCRATCH/k") != k ]]; then
    [[ $DRY == 1 ]] || { sync; }
    if (( via_ud == 1 )); then run_spin "Flushing and unmounting $part" runuser -u "$SUDO_USER" -- udisksctl unmount -b "$part" && ok "Safe to unplug $DEV"
    else run_spin "Flushing and unmounting $part" umount "$part" && ok "Safe to unplug $DEV"; fi
  fi
}

# ---------- option 2: wipe and reformat ----------
# zero_fill <bytes>: overwrite the whole of $DEV; returns 1 if any write fails
zero_fill() {
  local size=$1 rc
  if have pv; then
    pv -S -n -s "$size" /dev/zero 2> >(while read -r p; do draw_bar "${p%%.*}" "Zero-filling"; done) | dd of="$DEV" bs=4M iflag=fullblock oflag=direct conv=fsync status=none
    rc=${PIPESTATUS[1]}; echo
  else
    dd if=/dev/zero of="$DEV" bs=4M count="$size" iflag=count_bytes oflag=direct conv=fsync status=none & local pid=$!
    spin_until_done "$pid" "Zero-filling"; wait "$pid"; rc=$?
  fi
  (( rc == 0 ))
}
do_format() {
  choose_device || return
  show_device
  warn "EVERYTHING on $DEV will be permanently erased."
  local mounted; mounted=$(mount_points "$DEV" | tr '\n' ' ')
  [[ -n $mounted ]] && warn "This drive is IN USE right now: $mounted  <- its files will be unmounted and erased. Is this really the drive you mean?"
  local conf; conf=$(ask "Type the device path (${DEV}) to confirm: ")
  [[ $conf == "$DEV" ]] || { err "Does not match. Nothing was changed."; return; }
  echo; echo "File system:"
  echo "  1) exFAT  - Windows/Mac/Linux, files over 4 GB (recommended for flash drives)"
  echo "  2) FAT32  - widest compatibility (TVs, consoles); 4 GB file limit"
  echo "  3) NTFS   - Windows native; permissions not enforced on Linux"
  echo "  4) ext4   - Linux only, best for Linux backups"
  # hint: the partition type. Without it parted marks the partition as Linux and Windows may not open it.
  # parted has no name for exFAT; it shares its type with NTFS.
  local fs tool hint max label table wipe
  case $(ask "Choose 1-4: ") in
    1) fs=exfat; tool=mkfs.exfat; hint=ntfs; max=15 ;; 2) fs=vfat; tool=mkfs.vfat; hint=fat32; max=11 ;;
    3) fs=ntfs; tool=mkfs.ntfs; hint=ntfs; max=32 ;; 4) fs=ext4; tool=mkfs.ext4; hint=ext4; max=16 ;;
    *) err "Not a valid choice."; return ;;
  esac
  have "$tool" || { err "$tool is not installed. Install the package shown at startup and retry."; return; }
  label=$(ask "Drive name/label (up to $max characters) [USBDRIVE]: "); label=${label:-USBDRIVE}
  label=${label:0:max}; [[ $fs == vfat ]] && label=${label^^}
  table=gpt; [[ $(ask "Partition table: 1) GPT (modern, default)  2) MBR (old devices) : ") == 2 ]] && table=msdos
  wipe=quick; [[ $(ask "Erase mode: 1) Quick (clear signatures, default)  2) Full zero-fill with progress (slow) : ") == 2 ]] && wipe=full
  echo; info "Plan: $DEV -> $table table, 1 partition, $fs, label '$label', $wipe erase"
  [[ $(ask "Proceed? (yes/no): ") == yes ]] || { err "Cancelled. Nothing was changed."; return; }
  unmount_all || return
  if [[ $DRY == 1 ]]; then info "DRY RUN: wipefs -a $DEV"; else run_spin "Clearing old signatures" wipefs -a -f "$DEV" || return; fi
  if [[ $wipe == full ]]; then
    local size; size=$(blockdev --getsize64 "$DEV")
    if [[ $DRY == 1 ]]; then info "DRY RUN: zero-fill $DEV ($(human "$size"))"
    else zero_fill "$size" || { err "The full erase FAILED. The drive was not formatted. It may be faulty: run the read scan (option 3)."; return; }
    fi
  fi
  if [[ $DRY == 1 ]]; then info "DRY RUN: parted mklabel $table; mkpart primary $hint 1MiB 100%"; else
    run_spin "Creating $table partition table and partition" bash -c "parted -s '$DEV' mklabel $table && parted -s -a optimal '$DEV' mkpart primary $hint 1MiB 100% && partprobe '$DEV'; sleep 2" || return
  fi
  local part="${DEV}1"; [[ $DEV =~ [0-9]$ ]] && part="${DEV}p1"
  case $fs in
    exfat) run_spin "Formatting exFAT"  mkfs.exfat -L "$label" "$part" ;;
    vfat)  run_spin "Formatting FAT32"  mkfs.vfat -F 32 -n "$label" "$part" ;;
    ntfs)  run_spin "Formatting NTFS"   mkfs.ntfs -f -L "$label" "$part" ;;
    ext4)  run_spin "Formatting ext4"   mkfs.ext4 -F -L "$label" "$part" ;;
  esac || return
  [[ $DRY == 1 ]] || { sync; echo; lsblk -o NAME,SIZE,FSTYPE,LABEL "$DEV"; }
  ok "Done. Unplug and replug the drive, or use option 1 to mount it."
}

# ---------- option 3: tests ----------
# read_scan: full read of the device with a progress bar and error count (non-destructive)
read_scan() {
  local size ioerr0 ioerr1 sys bad0 bad1 bad='critical medium error|I/O error'
  sys="/sys/block/$(basename "$DEV")/device/ioerr_cnt"
  size=$(blockdev --getsize64 "$DEV"); ioerr0=$(cat "$sys" 2>/dev/null || echo 0); bad0=$(drive_log | grep -cE "$bad")
  info "Reading all $(human "$size") of $DEV (nothing is written)."
  local t0=$SECONDS m0; m0=$(now_ms)
  if have pv; then
    pv -E -n -s "$size" "$DEV" 2> >(while read -r p; do draw_bar "${p%%.*}" "Read scan" "$(( SECONDS - t0 ))s elapsed"; done) >/dev/null
    echo
  else
    dd if="$DEV" of=/dev/null bs=4M iflag=direct conv=noerror status=none & spin_until_done $! "Read scan"
  fi
  info "Average read speed: $(mbps "$size" $(( $(now_ms) - m0 ))) MB/s"
  ioerr1=$(cat "$sys" 2>/dev/null || echo 0); bad1=$(drive_log | grep -cE "$bad")
  if (( ioerr1 > ioerr0 || bad1 > bad0 )); then
    err "The drive reported read errors (error counter $((ioerr1)) vs $((ioerr0)) before). It has bad areas: do not trust it with important data."
    drive_log | grep -E "$bad" | tail -3
  else ok "No read errors reported by the drive."; fi
}
# speed_test: non-destructive; writes a 256 MiB temp file on a mounted file system
speed_test() {
  local part mnt f size=$((256*1024*1024)) t t0
  part=$(lsblk -lpno NAME,TYPE,FSTYPE "$DEV" | awk '$2=="part" && $3!="" {print $1; exit}')
  [[ -n $part ]] || part=$DEV
  mnt=$(mounted_at "$part")
  if [[ -z $mnt ]]; then err "Mount the drive first (option 1, keep it mounted) to run the speed test."; return; fi
  f="$mnt/.usbmgr-speedtest.tmp"
  info "Write test: 256 MiB to $mnt (temp file, removed afterwards)"
  t0=$(now_ms)
  if have pv; then pv -S -n -s "$size" /dev/zero 2> >(while read -r p; do draw_bar "${p%%.*}" "Write  "; done) | dd of="$f" bs=1M oflag=direct status=none; echo
  else dd if=/dev/zero of="$f" bs=1M count=256 oflag=direct status=none & spin_until_done $! "Write"; fi
  t=$(( $(now_ms) - t0 ))
  if [[ $(stat -c %s "$f" 2>/dev/null) != "$size" ]]; then
    err "Could not write the test file: the drive may be full, read-only or faulty."; rm -f "$f"; return
  fi
  ok "Sequential write: $(mbps "$size" "$t") MB/s"
  sync; { echo 3 > /proc/sys/vm/drop_caches; } 2>/dev/null || true
  t0=$(now_ms)
  if have pv; then pv -n -s "$size" "$f" 2> >(while read -r p; do draw_bar "${p%%.*}" "Read   "; done) >/dev/null; echo
  else dd if="$f" of=/dev/null bs=1M iflag=direct status=none & spin_until_done $! "Read"; fi
  t=$(( $(now_ms) - t0 )); ok "Sequential read:  $(mbps "$size" "$t") MB/s"
  rm -f "$f"
  if have fio; then
    info "Random 4K test (15 s each, bar shows time)"
    local r
    for r in randwrite randread; do
      fio --name=t --filename="$f" --size=32M --rw=$r --bs=4k --direct=1 --runtime=15 --time_based --output-format=normal >"$SCRATCH/fio" 2>&1 & local pid=$! s=0
      while kill -0 $pid 2>/dev/null; do draw_bar $(( s * 100 / 15 )) "4K $r" ; sleep 1; (( s++ )); done; echo
      grep -oE 'IOPS=[^,]+, BW=[^ ]+ \([^)]*\)' "$SCRATCH/fio" | head -1 | sed "s/^/  $r: /"
    done; rm -f "$f"
  fi
}
health_check() {
  local sys
  sys="/sys/block/$(basename "$DEV")"
  echo; echo "${B}Health summary for $DEV${N}"
  lsblk -dno MODEL,SIZE,TRAN "$DEV" | sed 's/^/  Device: /'
  for d in /sys/bus/usb/devices/*; do
    [[ -r $d/idVendor && $(sed 's/^ *//' "$d/product" 2>/dev/null) == "$(lsblk -dno MODEL "$DEV" | sed 's/^ *//')" ]] && echo "  USB link speed: $(cat "$d/speed") Mbit/s (USB $(cat "$d/version" | tr -d ' '))  [5000 = USB 3.x, 480 = USB 2.0 fallback]"
  done
  echo "  Kernel I/O error counter: $(( $(cat "$sys/device/ioerr_cnt" 2>/dev/null || echo 0) ))  (resets at replug)"
  if have smartctl; then
    # smartctl also exits non-zero when the drive FAILS its health check, so read the text, not the exit code
    smartctl -H -d sat "$DEV" >"$SCRATCH/smart" 2>&1
    if grep -qE 'overall-health|SMART Health Status' "$SCRATCH/smart"; then
      grep -E 'overall-health|SMART Health Status' "$SCRATCH/smart" | sed 's/^/  /'
      grep -q 'FAILED' "$SCRATCH/smart" && err "This drive reports that it is failing. Copy your data off it now."
    else warn "SMART not supported by this drive's USB controller (normal for most flash drives)."; fi
  fi
  local n; n=$(drive_log | grep -cE 'I/O error|critical medium error|reset' || true)
  (( n )) && warn "$n error or reset line(s) for this drive in the kernel log since it was plugged in." || ok "No errors in the kernel log for this drive."
}
fake_check() {
  have f3probe || { err "f3 not installed: sudo apt install f3"; return; }
  warn "The fake-capacity test ERASES $DEV."
  [[ $(ask "Type the device path (${DEV}) to confirm: ") == "$DEV" ]] || { err "Cancelled."; return; }
  unmount_all || return
  [[ $DRY == 1 ]] && { info "DRY RUN: f3probe --destructive $DEV"; return; }
  # f3probe exits non-zero for a fake drive, so its text decides, not its exit code
  f3probe --destructive "$DEV" >"$SCRATCH/f3" 2>&1 & local pid=$!
  spin_until_done "$pid" "Probing real capacity (can take 15 minutes or more)"; wait "$pid"
  grep -E 'Usable|Announced' "$SCRATCH/f3" | sed 's/^[[:space:]]*/  /'
  if grep -q 'real thing' "$SCRATCH/f3"; then ok "The capacity is genuine. The drive is now erased: use option 2 to format it."
  elif grep -q 'Bad news' "$SCRATCH/f3"; then err "This drive is NOT what it claims to be (counterfeit or damaged). Do not store data on it."; grep 'Bad news' "$SCRATCH/f3" | sed 's/^/  /'
  else err "The test did not finish:"; cat "$SCRATCH/f3" >&2; fi
}
do_test() {
  local c
  choose_device || return
  show_device
  while true; do
    echo "${B}Tests for $DEV${N}"
    echo "  1) Read scan for bad sectors  (safe, full drive, slow)"
    echo "  2) Speed test                 (safe, drive must be mounted; 256 MiB temp file)"
    echo "  3) Health summary             (safe, instant)"
    echo "  4) Fake-capacity + integrity  (ERASES drive)"
    echo "  5) Run 1, 2 and 3"
    echo "  b) Back"
    c=$(ask "Choose: ") || return
    case $c in
      1) read_scan ;; 2) speed_test ;; 3) health_check ;; 4) fake_check ;;
      5) read_scan; speed_test; health_check ;; b) return ;; *) err "Not a valid choice." ;;
    esac
    echo
  done
}

# ---------- main ----------
main() {
  local c
  need_root "$@"
  check_tools
  while true; do
    echo; echo "${B}=== USB Drive Manager ===${N}"
    [[ $DRY == 1 ]] && echo "${Y}${B}  DRY RUN MODE: nothing will be changed; commands are only printed.${N}"
    echo "  1) Access an existing drive (mount and browse)"
    echo "  2) Wipe and reformat a drive (DESTRUCTIVE)"
    echo "  3) Test a drive (speed, bad sectors, health)"
    echo "  q) Quit"
    c=$(ask "Choose: ") || exit 0
    case $c in
      1) do_access ;; 2) do_format ;; 3) do_test ;; q|Q) exit 0 ;; *) err "Not a valid choice." ;;
    esac
  done
}
if [[ ${BASH_SOURCE[0]} == "$0" ]]; then main "$@"; fi
