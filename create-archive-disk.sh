#!/usr/bin/env bash


test ! -e emberlib.raw &&
truncate -s 32G emberlib.raw &&
mkfs.ext4 -L EMBERLIB -d /home/scrooge/zim emberlib.raw &&
sudo cp -n --sparse=always emberlib.raw /var/lib/libvirt/images/emberlib.raw &&
sudo restorecon -v /var/lib/libvirt/images/emberlib.raw
