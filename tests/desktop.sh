#!/usr/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
for script in files/scripts/*.sh files/system/usr/libexec/*; do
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
thunar() { [[ $# == 1 && $1 == "$library" && -d $1 ]]; }
export -f id xdg-mime thunar
files/system/usr/libexec/ember-library
grep -q Kiwix "$library/Start here.txt"
echo sample > "$library/Knots guide.zim"
files/system/usr/libexec/ember-library
grep -qx sample "$library/Knots guide.zim"
