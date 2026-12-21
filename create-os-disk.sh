#!/usr/bin/env bash
set -euo pipefail

usage() {
    cat <<'HELP'
Usage: ./create-os-disk.sh [--local] {qcow2|raw} [IMAGE]
  qcow2   Build a virt-manager disk using config.toml
  raw     Build a whole-disk image using config-raw.toml
  --local Use an image already in rootful Podman storage, skipping source pull
Default IMAGE is ghcr.io/rdunne2020/ember-os:latest.
Output goes into a new directory under output/ in this checkout.
HELP
}

local_only=false
if [[ ${1:-} == --local ]]; then
    local_only=true
    shift
fi
case "${1:-}" in
    -h|--help) usage; exit 0 ;;
    qcow2) config=config.toml; artifact=qcow2/disk.qcow2 ;;
    raw) config=config-raw.toml; artifact=image/disk.raw ;;
    *) usage >&2; exit 2 ;;
esac
format=$1
image=${2-ghcr.io/rdunne2020/ember-os:latest}
if [[ $# -gt 2 || -z "$image" || "$image" == -* ]]; then
    usage >&2
    exit 2
fi

cd "$(dirname "$0")"
if [[ "$local_only" == true ]]; then
    sudo podman image exists "$image" || {
        echo "Image missing from rootful Podman storage: $image" >&2
        exit 1
    }
else
    sudo podman pull "$image"
fi

mkdir -p output
out=$(mktemp -d "$PWD/output/$format.XXXXXXXX")
echo "Building in $out"
sudo podman run --rm --privileged --security-opt label=type:unconfined_t \
    -v /var/lib/containers/storage:/var/lib/containers/storage \
    -v "$PWD/$config:/config.toml:ro" \
    -v "$out:/output" \
    quay.io/centos-bootc/bootc-image-builder:latest \
    --local --type "$format" --rootfs ext4 "$image"

if ! sudo test -s "$out/$artifact"; then
    echo "Expected disk missing or empty. Inspect $out" >&2
    exit 1
fi
echo "Created $out/$artifact"
