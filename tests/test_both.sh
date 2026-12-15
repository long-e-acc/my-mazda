#!/bin/bash
# Test both installer folders against fake CMU roots on a development machine.
# The installers never touch the real system: every CMU path points into a
# temporary folder, and mount, reboot and jci-dialog are stubs.
#
# Usage: bash tests/test_both.sh
# Set KEEP=1 to keep the temporary folder for inspection.
REPO=$(cd "$(dirname "$0")/.." && pwd)
T=$(mktemp -d "${TMPDIR:-/tmp}/mazda-test.XXXXXX")
[ "${KEEP:-0}" = 1 ] && echo "Test folder: $T" || trap 'rm -rf "$T"' EXIT
mkdir -p "$T/bin"
export SIMLOG=$T/sim.log
PASS=0; FAIL=0
ok()   { echo "  PASS: $1"; PASS=$((PASS+1)); }
bad()  { echo "  FAIL: $1"; FAIL=$((FAIL+1)); }
check(){ if eval "$2"; then ok "$1"; else bad "$1"; fi; }

# Stubs for system commands
for c in hwclock mount umount reboot killall sleep; do
  printf '#!/bin/sh\necho "STUB %s $*" >> "$SIMLOG"\n' "$c" > "$T/bin/$c"; chmod +x "$T/bin/$c"
done
printf '#!/bin/sh\n[ "$1" = -u ] && { echo 0; exit 0; }; exec /usr/bin/id "$@"\n' > "$T/bin/id"; chmod +x "$T/bin/id"
REAL_SED=$(command -v sed)
export REAL_SED
# BusyBox-style sed -i (macOS sed needs an argument after -i)
cat > "$T/bin/sed" <<'X'
#!/bin/sh
if [ "$1" = "-i" ]; then "$REAL_SED" "$2" "$3" > "$3.sedtmp" && cat "$3.sedtmp" > "$3" && rm "$3.sedtmp"; else exec "$REAL_SED" "$@"; fi
X
chmod +x "$T/bin/sed"
export PATH=$T/bin:$PATH

R=$T/root
STOCK_WCP='<sm>
    <service type="process" name="jciLDS" path="/jci/lds/lds" args="-x GPS=UBLOX" reset_board="yes">
    </service>
    <service type="process" name="jcinavi" path="/jci/navi/svcjcinavi" args="wcp" reset_board="yes">
    </service>
    <service type="process" name="jciCARPLAY" path="/jci/carplay/blmjcicarplay" autorun="yes" reset_board="no">
        <dependency type="service" value="devmgr"/>
    </service>
</sm>'

make_root() {
  rm -rf "$R"; mkdir -p "$R/tmp/mnt/data_persist" "$R/jci/sm" "$R/jci/tools" "$R/jci/scripts" "$R/etc" "$R/proc" "$R/gpio" "$R/sys/class/gpio/Watchdog Disable"
  ln -s tmp/mnt/data_persist "$R/data_persist"
  echo 0 > "$R/sys/class/gpio/Watchdog Disable/value"
  echo 'rootfs / ext4 ro,relatime 0 0' > "$R/proc/mounts"
  echo 'JCI_SW_VER=74.00.210_NA' > "$R/jci/version.ini"
  echo 0 > "$R/gpio/a"; echo 0 > "$R/gpio/b"
  printf '#!/bin/sh\nexit 1\n' > "$R/jci/scripts/get_board_type.sh"; chmod 755 "$R/jci/scripts/get_board_type.sh"
  printf '%s\n' "$STOCK_WCP" > "$R/jci/sm/sm_WCP.conf"
  printf '%s\n' '<sm>' '    <service type="process" name="jciCARPLAY" path="/jci/carplay/blmjcicarplay" autorun="yes" reset_board="no">' '        <dependency type="service" value="devmgr"/>' '    </service>' '</sm>' > "$R/jci/sm/sm.conf"
  printf '%s\n' '<cfg><item><name>NaviSupported</name><value>FALSE</value></item>' '<item><name>NaviCompId</name><value>0x5555</value></item></cfg>' > "$R/etc/devmgr_config_master.xml"
  printf '#!/bin/sh\necho "DIALOG $*" >> "$SIMLOG"; exit ${DIALOG_RC:-0}\n' > "$R/jci/tools/jci-dialog"; chmod +x "$R/jci/tools/jci-dialog"
}

# USB copies of each folder, with paths pointed at the fake root
WUSB=$T/usb-wireless; HUSB=$T/usb-hud
mkdir -p "$WUSB" "$HUSB"
cp -R "$REPO/wireless-carplay/." "$WUSB/"; cp -R "$REPO/hud-carplay/." "$HUSB/"
$REAL_SED -e "s#/jci/#$R/jci/#g" -e "s#/data_persist/#$R/data_persist/#g" \
    -e "s#/sys/class/gpio/DI_TP1056/value#$R/gpio/a#; s#/sys/class/gpio/DI_TP1029/value#$R/gpio/b#" \
    -e "s#/sys/class/gpio/Watchdog\\\\ Disable/value#$R/wd#" "$REPO/wireless-carplay/run.sh" > "$WUSB/run.sh"
$REAL_SED -e "s#^root=\$#root=$R#" -e "s#^PATH=/usr/sbin#PATH=$T/bin:/usr/sbin#" "$REPO/hud-carplay/run.sh" > "$HUSB/run.sh"
wrun() { : > "$SIMLOG"; DIALOG_RC=$1 sh "$WUSB/run.sh" >/dev/null 2>&1; }
hrun() { : > "$SIMLOG"; DIALOG_RC=$1 sh "$HUSB/run.sh" >/dev/null 2>&1; }

echo "== Folder contents"
for d in wireless-carplay hud-carplay; do
  check "$d has run.sh and both triggers" "[ -f $REPO/$d/run.sh ] && [ -f $REPO/$d/jci-autoupdate ] && ls $REPO/$d | grep -q '^\\\$(S=.*\\.up\$'"
  check "$d/run.sh passes sh -n" "sh -n $REPO/$d/run.sh"
  if command -v dash >/dev/null; then
    check "$d/run.sh passes dash -n" "dash -n $REPO/$d/run.sh"
  fi
done
check "hud-carplay has the CarPlay library" "[ -s $REPO/hud-carplay/cp-hud-mod/libpatch-blmjcicarplay.so ]"

echo "== wireless-carplay"
make_root
wrun 2; check "Cancel changes nothing" "! grep -q 'remount /\$' $SIMLOG && [ ! -e $R/wd ] && [ ! -e $R/jci/sm/sm_WCP.conf.orig ]"
wrun 0; check "Enable completes" "grep -q 'Enable complete' $WUSB/logs/wcp_enable.log && grep -q 'STUB reboot' $SIMLOG"
check "Enable patches get_board_type.sh" "grep -q 'Smart Board Type' $R/jci/scripts/get_board_type.sh && [ -f $R/jci/scripts/get_board_type.sh.orig ]"
check "Enable patches sm_WCP.conf" "! grep -q GPS=UBLOX $R/jci/sm/sm_WCP.conf && ! grep -q 'args=\"wcp\"' $R/jci/sm/sm_WCP.conf && ! grep -q 'reset_board=\"yes\"' $R/jci/sm/sm_WCP.conf"
cp "$R/jci/sm/sm_WCP.conf" "$T/wcp_patched.conf"; cp "$R/jci/scripts/get_board_type.sh" "$T/gbt_patched.sh"

echo "== hud-carplay (after wireless-carplay)"
DIALOG_RC=0 sh "$HUSB/run.sh" --check > "$T/check.out" 2>&1
check "Preflight plans 4 files and writes nothing" "[ \$(grep -c 'Install or update' $T/check.out) = 4 ] && cmp -s $T/wcp_patched.conf $R/jci/sm/sm_WCP.conf"
hrun 2; check "Cancel changes nothing" "! grep -q remount $SIMLOG && [ ! -e $R/tmp/mnt/data_persist/mazda-map-hud.active ]"
hrun 0; check "Install completes" "grep -q 'Installed CarPlay HUD' $SIMLOG && grep -q 'STUB reboot' $SIMLOG"
check "Install adds LD_PRELOAD to sm.conf and sm_WCP.conf" "grep -q libpatch-blmjcicarplay $R/jci/sm/sm.conf && grep -q libpatch-blmjcicarplay $R/jci/sm/sm_WCP.conf"
check "Install sets NaviSupported TRUE" "grep -q '<name>NaviSupported</name><value>TRUE</value>' $R/etc/devmgr_config_master.xml"
check "Install keeps the wireless patch" "! grep -q GPS=UBLOX $R/jci/sm/sm_WCP.conf && cmp -s $T/gbt_patched.sh $R/jci/scripts/get_board_type.sh"
check "Install makes the library readable by other users" "[ \"\$(ls -ld $R/tmp/mnt/data_persist/cp-hud-mod | cut -c1-10)\" = drwxr-xr-x ] && [ \"\$(ls -l $R/tmp/mnt/data_persist/cp-hud-mod/libpatch-blmjcicarplay.so | cut -c1-10)\" = -rw-r--r-- ]"
check "Install restores watchdog to 0" "[ \"\$(cat '$R/sys/class/gpio/Watchdog Disable/value')\" = 0 ]"
hrun 1; check "Uninstall restores the wireless sm_WCP.conf byte for byte" "cmp -s $T/wcp_patched.conf $R/jci/sm/sm_WCP.conf"
check "Uninstall leaves get_board_type.sh untouched" "cmp -s $T/gbt_patched.sh $R/jci/scripts/get_board_type.sh"
check "Uninstall removes the library and the record" "[ ! -e $R/tmp/mnt/data_persist/cp-hud-mod/libpatch-blmjcicarplay.so ] && [ ! -e $R/tmp/mnt/data_persist/mazda-map-hud.active ]"

echo "== wireless-carplay Disable (after HUD uninstall)"
wrun 1; check "Disable completes" "grep -q 'Disable complete' $WUSB/logs/wcp_disable.log"
check "Disable restores stock files" "grep -q GPS=UBLOX $R/jci/sm/sm_WCP.conf && ! grep -q 'Smart Board Type' $R/jci/scripts/get_board_type.sh && [ ! -e $R/jci/sm/sm_WCP.conf.orig ]"

echo "== Safety cases"
make_root; rm "$R/gpio/b"
wrun 0; check "wireless: missing GPIO aborts without writing" "! grep -q 'remount /\$' $SIMLOG && [ ! -e $R/jci/sm/sm_WCP.conf.orig ]"
make_root; echo 'JCI_SW_VER=70.00.100' > "$R/jci/version.ini"
wrun 0; check "wireless: firmware 70 aborts without writing" "[ ! -e $R/wd ] && [ ! -e $R/jci/sm/sm_WCP.conf.orig ]"
make_root; wrun 0; cp "$R/jci/sm/sm_WCP.conf" "$T/b.conf"
hrun 0
sed -i 's/args="-x"/args="-x GPS=UBLOX"/' "$R/jci/sm/sm_WCP.conf"   # simulate a non-wireless file to restore
bk=$R/tmp/mnt/data_persist/$(cat "$R/tmp/mnt/data_persist/mazda-map-hud.active")
cp "$R/jci/sm/sm_WCP.conf" "$bk/jci/sm/sm_WCP.conf"; sed -i 's/args="-x GPS=UBLOX"/args="-x"/' "$R/jci/sm/sm_WCP.conf"
fp=$(cksum < "$R/jci/sm/sm_WCP.conf" | awk '{print $1" "$2}'); sed -i "s#^jci/sm/sm_WCP.conf|.*#jci/sm/sm_WCP.conf|$fp#" "$bk/changes"
cp "$R/jci/sm/sm_WCP.conf" "$T/before_guard.conf"
hrun 1; check "hud: uninstall refuses to drop the wireless patch" "grep -q 'remove the wireless CarPlay patch' $HUSB/logs/* && cmp -s $T/before_guard.conf $R/jci/sm/sm_WCP.conf && ! grep -q remount $SIMLOG"

echo; echo "RESULT: $PASS passed, $FAIL failed"
[ "$FAIL" = 0 ]
