#!/usr/bin/env bash
# Drags an app out of a three-page folder in a private, headless GNOME Shell (its
# own D-Bus, settings and Wayland socket; nothing touches your session), opens the
# folder again and checks that its pages still work.
#
#   tests/drag.sh          with the extension
#   tests/drag.sh --bug    without it, to see whether GNOME still has the bug
#
# Needs gnome-shell, dbus-run-session, gsettings and gdbus.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
uuid=app-folder-fix@kalenig.github.io
helper=app-folder-fix-test-helper@kalenig.github.io

if [[ -z ${FOLDER_TEST_INNER:-} ]]; then
  tmp=$(mktemp -d)
  export HOME=$tmp/home XDG_CONFIG_HOME=$tmp/config XDG_DATA_HOME=$tmp/data
  export XDG_CACHE_HOME=$tmp/cache XDG_RUNTIME_DIR=$tmp/run
  mkdir -p "$HOME" "$XDG_CONFIG_HOME" "$XDG_DATA_HOME/applications" "$XDG_CACHE_HOME"
  mkdir -m700 "$XDG_RUNTIME_DIR"
  export FOLDER_TEST_INNER=1 FOLDER_TEST_LOG=$tmp/shell.log
  status=0
  dbus-run-session -- "$0" "$@" 2>/dev/null || status=$?
  rm -rf "$tmp" 2>/dev/null || true
  exit "$status"
fi

exts=$XDG_DATA_HOME/gnome-shell/extensions
mkdir -p "$exts"
cp -r "$here/helper" "$exts/$helper"
enabled="'$helper'"
if [[ ${1:-} != --bug ]]; then
  cp -r "$here/../extension" "$exts/$uuid"
  enabled+=", '$uuid'"
fi
chmod -R u+w "$exts"

apps=
for i in $(seq -w 1 23); do
  printf '[Desktop Entry]\nType=Application\nName=Fake %s\nExec=true\nIcon=folder\n' "$i" \
    >"$XDG_DATA_HOME/applications/fake$i.desktop"
  apps+="'fake$i.desktop',"
done
folder=org.gnome.desktop.app-folders.folder:/org/gnome/desktop/app-folders/folders/Test/
gsettings set org.gnome.shell disable-user-extensions false
gsettings set org.gnome.shell enabled-extensions "[$enabled]"
gsettings set org.gnome.shell welcome-dialog-last-shown-version 999
gsettings set org.gnome.desktop.app-folders folder-children "['Test']"
gsettings set "$folder" name Test
gsettings set "$folder" apps "[${apps%,}]"

unset WAYLAND_DISPLAY DISPLAY
export XDG_SESSION_TYPE=wayland
gnome-shell --headless --no-x11 --virtual-monitor 1600x900 --wayland-display foldertest-0 \
  --force-animations >"$FOLDER_TEST_LOG" 2>&1 &
trap 'kill $(jobs -p) 2>/dev/null || true' EXIT

# Evaluate JS in the shell; prints "(true, 'result')".
ev() {
  gdbus call --session --dest org.gnome.Shell --object-path /org/gnome/Shell \
    --method org.gnome.Shell.Eval "$1" || true
}
wait_for() {
  for _ in $(seq 150); do
    [[ $(ev "$1") == *true\'* ]] && return 0
    sleep 0.3
  done
  echo "timed out waiting for: $1"
  exit 1
}
input='const {Clutter, GLib} = imports.gi;
  globalThis._ptr ??= global.stage.context.get_backend().get_default_seat()
    .create_virtual_device(Clutter.InputDeviceType.POINTER_DEVICE);
  const ptr = globalThis._ptr, now = GLib.get_monotonic_time();'
move() { ev "$input ptr.notify_absolute_motion(now, $1, $2);" >/dev/null; sleep 0.04; }
button() { ev "$input ptr.notify_button(now, 1, Clutter.ButtonState.$1);" >/dev/null; }
test_folder='const icon = Main.overview._overview.controls.appDisplay._folderIcons
  .find(f => f._id === "Test"); const view = icon.view;'

wait_for 'Main.layoutManager._startingUp === false'
sleep 2
ev 'Main.overview.show();' >/dev/null
sleep 1
ev 'Main.overview._overview.controls._stateAdjustment.value = 2;
  Main.overview.dash.showAppsButton.checked = true;' >/dev/null
wait_for 'Main.overview._overview.controls.appDisplay._folderIcons?.length > 0'
sleep 1.5

for _ in 1 2 3 4 5; do move 5 5; done
ev "$test_folder icon.open();" >/dev/null
sleep 1
read -r x y < <(ev "$test_folder const app = view.getAllItems()[0];
  const [x, y] = app.get_transformed_position();
  [x + app.width / 2, y + app.height / 2].map(Math.round).join(' ')" | grep -oE '[0-9]+ [0-9]+')

# Out of the folder to the right, and dropped on the app grid once it has closed.
move "$x" "$y"
button PRESSED
sleep 0.05
for i in $(seq 24); do move $((x + (1540 - x) * i / 24)) "$y"; done
sleep 2
for i in $(seq 6); do move $((1400 - i * 30)) $((400 + i * 15)); done
sleep 1
button RELEASED
sleep 2

failed=0
check() {
  if [[ $(ev "$test_folder $2") == *true\'* ]]; then echo "ok      $1"; else echo "FAILED  $1"; failed=1; fi
}
ev "$test_folder icon.open();" >/dev/null
sleep 1
ev "$test_folder view.goToPage(0);" >/dev/null
sleep 1.5
ev "$test_folder view.goToPage(1);" >/dev/null
sleep 2.5
check "the app left the folder" 'view.getAllItems().length === 22'
check "the folder stays on the page you go to" 'view._grid.currentPage === 1'
check "nothing keeps turning pages" '!view._dragPageSwitchRepeatTimeoutId'
check "no other page shows beside it" '!view._appGridLayout._showIndicators && view._grid.clipToView'
check "no icons are out of place" 'view.getAllItems().every(i => i.translationX === 0)'
exit "$failed"
