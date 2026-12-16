#!/usr/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for script in files/scripts/*.sh files/system/usr/libexec/* files/system/usr/bin/*; do
    bash -n "$script"
done

export HOME
HOME=$(mktemp -d)
trap 'rm -rf "$HOME"' EXIT
export library="$HOME/Desktop/Offline Library"
id() { echo reader; }
xdg-mime() {
    [[ $1 == default && $2 == org.kiwix.desktop.desktop &&
       $3 == application/org.kiwix.desktop.x-zim ]]
}
thunar() { [[ $# == 1 && $1 == "$library" && $(readlink "$1") == /run/emberlib ]]; }
export -f id xdg-mime thunar
files/system/usr/libexec/ember-library
files/system/usr/libexec/ember-library
unlink "$library"
mkdir "$library"
echo sample > "$library/Knots guide.zim"
library="$HOME/Desktop/EMBERLIB (read-only)"
files/system/usr/libexec/ember-library
grep -qx sample "$HOME/Desktop/Offline Library/Knots guide.zim"
[[ $(readlink "$HOME/Desktop/Library maintenance.txt") == /usr/share/emberos/maintenance.txt ]]
bash tests/maintenance.sh
