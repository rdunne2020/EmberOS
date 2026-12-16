#!/usr/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
state=$(mktemp -d)
export state
trap 'rm -rf "$state"' EXIT

# Substitute account and mount commands. Never change the host.
id() {
    if [[ $# == 2 ]]; then
        [[ -f "$state/$2" ]]
    else
        echo "${test_uid:-0}"
    fi
}
useradd() {
    [[ ! -e "$state/${!#}" ]] || exit 1
    case "${!#}" in
        reader) [[ "$*" != *wheel* ]] ;;
        admin) [[ "$*" == *'--groups wheel --password $6$'* ]] ;;
        *) exit 1 ;;
    esac
    touch "$state/${!#}"
}
export -f id useradd
files/system/usr/libexec/ember-reader
[[ -f $state/admin && -f $state/reader ]]
files/system/usr/libexec/ember-reader
grep -qx 'Default password: ember' files/system/usr/share/emberos/maintenance.txt

findmnt() {
    local mode
    mode=$(<"$state/mode")
    [[ $mode != absent ]] || return 1
    [[ $# == 3 ]] && return 0
    [[ $mode != foreign && $4 == -S && $5 == /dev/disk/by-label/EMBERLIB ]] || return 1
    [[ $# == 7 || ${9:-} == "$mode" ]]
}
systemctl() {
    [[ $2 == run-emberlib.mount && ! -f $state/busy ]] || return 1
    case "$1" in
        start) echo ro > "$state/mode" ;;
        stop) echo absent > "$state/mode" ;;
        *) exit 1 ;;
    esac
}
mount() {
    [[ "$*" == '-t ext4 -o rw,nodev,nosuid,noexec /dev/disk/by-label/EMBERLIB /run/emberlib' ]] || exit 1
    [[ ! -f $state/failure ]] || return 1
    echo rw > "$state/mode"
}
export -f findmnt systemctl mount
helper=files/system/usr/bin/ember-library
reject() {
    if "$helper" "$@" >/dev/null 2>&1; then exit 1; fi
}
for mode in absent foreign; do
    echo "$mode" > "$state/mode"
    reject unlock
    [[ $(<"$state/mode") == "$mode" ]]
done
echo ro > "$state/mode"
test_uid=1000 reject unlock
reject unlock extra
touch "$state/failure"
reject unlock
[[ $(<"$state/mode") == ro ]]
unlink "$state/failure"
"$helper" unlock
"$helper" unlock
touch "$state/busy"
reject lock
[[ $(<"$state/mode") == rw ]]
unlink "$state/busy"
"$helper" lock
"$helper" lock
[[ $(<"$state/mode") == ro ]]
