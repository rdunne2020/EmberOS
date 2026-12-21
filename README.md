# EmberOS

A small Fedora 45 bootc desktop for reading local ZIM archives. BlueBuild adds
Xfce, Thunar, Kiwix Desktop and Firefox to Fedora's base image. The OS is
updated as an image. ZIM files live on a read-only internal ext4 partition. User settings stay local.

**Prototype for a fresh x86-64 installation.** The recipe has been validated.
A full build and first boot still need testing. No archives ship with the OS.

## Using the reader

LightDM automatically signs in as `reader`. Thunar opens **Offline Library**
at login. Close it and double-click the folder on the desktop to return.

The internal library mounts automatically at boot. Double-click a
.zim file to open Kiwix. For split archives keep the parts together and
open the .zimaa file. Firefox is available in the Applications menu.

Kiwix saves bookmarks in `library.bookmarks.xml` in the reader's local
application data. A backup of the ZIM files alone excludes bookmarks. Back up the reader's home before reinstalling.
If an older installation has a writable Offline Library folder, it stays
intact and the new shortcut is named **EMBERLIB (read-only)**.

## Set up the internal library once

Keep the OS and library on the same internal SSD in separate partitions.
The current blueprint builds the OS only. On a 128 GB SSD, reserve 32 GiB
of unallocated space for the 14 GB collection when planning the OS layout.
Check the layout after installation before creating any partition.

1. Boot a Linux live environment and open GNOME Disks. Identify the internal
   SSD by model and capacity. Create an ext4 partition in the reserved free
   space. If there is no free space, stop and review the layout. Formatting
   an existing partition destroys its contents.
2. Mount the new partition writable in the live environment. Copy the ZIM
   files there and verify the copies. Give other users read permission on
   the archives and traversal permission on their directories.
3. Run `lsblk -o NAME,SIZE,FSTYPE,LABEL,MOUNTPOINTS` and identify the library
   partition. Substitute its actual path for the example below. Unmount it
   and set the ext4 filesystem label once.

```sh
sudo umount /dev/nvme0n1p4
sudo e2label /dev/nvme0n1p4 EMBERLIB
```

4. Boot EmberOS. During device discovery, udev recognizes the ext4 label
   and asks systemd to mount the partition read-only at `/run/emberlib`.
   Verify with `findmnt -M /run/emberlib -o SOURCE,FSTYPE,OPTIONS`. Expect
   the internal partition, ext4 and `ro`.

Use the maintenance commands below for subsequent updates. The normal
read-only mount disables ext4 journal replay to avoid writes.

### Emergency copy

Keep a separate copy on a USB drive labeled `EMBERBACKUP`. Reserve
`EMBERLIB` for the internal partition to avoid ambiguous mounts. If the
internal library is unavailable, select the backup in Thunar's sidebar and
double-click a ZIM file. The backup uses ordinary desktop mounting and may
be writable. No USB device is needed during normal use.

## Accounts and library maintenance

| Account | Access |
| --- | --- |
| `reader` | Automatic desktop login, locked password, no wheel membership |
| `admin` | Full sudo access through wheel, public initial password `ember` |

**Anyone who can use the desktop can take full control of this computer.**
The default password is printed in **Library maintenance.txt** on the
desktop. Use this image only on a trusted offline device. SSH server units
are masked. NetworkManager and Firefox remain available, so disconnect the
network if you want offline operation.

The accounts are created before LightDM starts. Reserve both names on a
fresh installation. Existing accounts are left unchanged. To retire the
public password, sign in as admin and run `passwd`. The desktop guide still
lists the original default. Booting again does not reset the password.

Close Kiwix and library windows. Open Terminal and enter each command
separately. Supply the admin password when prompted.

```sh
su - admin
sudo ember-library unlock
```

Wait for confirmation of read-write access. The reader's file permissions
are unchanged. Use an admin-readable source path and back up any archive
you intend to replace. For example, to install a new archive, run

```sh
sudo install -m 0644 "/path/to/Book.zim" /run/emberlib/
```

Always restore read-only access, even after a failed copy. Run

```sh
sudo ember-library lock
findmnt -M /run/emberlib -o SOURCE,FSTYPE,OPTIONS
exit
```

Check for `ro`. If the mount is busy, close applications and terminals
using it, then retry. Unlocking lasts until you lock again or reboot.
Neither command changes the boot configuration.

## Build and publish

Use the [BlueBuild setup guide](https://blue-build.org/how-to/setup/) to
configure signing. Check that the repository's cosign.pub matches the private
key in the GitHub Actions secret SIGNING_SECRET. If you no longer have that
key, generate a fresh pair and commit only the public key.

Run Actions > bluebuild > Run workflow on the default branch, or push the
changes there. The workflow also runs daily. Check the package page for the
published tag and visibility. The example below assumes a public GHCR image.
For a fork, change the owner. Archives belong on the device, outside Git.

To check changes locally with Bash and the BlueBuild CLI installed, run

```sh
bash tests/desktop.sh
bash tests/os-disk.sh
bluebuild validate recipes/recipe.yml
bluebuild build recipes/recipe.yml
```

The shell tests simulate desktop, account and mount commands. They check
shortcut creation, existing accounts, mount transitions and failure recovery.

## Build OS disks locally

GitHub Actions publishes the bootc container. Run the helper from a Linux
checkout with Podman and sudo. It pulls the source into rootful Podman
storage and runs [bootc-image-builder](https://github.com/osbuild/bootc-image-builder)
privileged. Use trusted images only. Choose one command per build.

```sh
# virt-manager, default published image
./create-os-disk.sh qcow2

# Whole disk for an x86-64 PC
./create-os-disk.sh raw

# Use a specific local image listed by sudo podman images
./create-os-disk.sh --local raw localhost/ember-os:latest
```

Supply a registry reference as the last argument to select another tag.
With `--local`, the source must already exist in root's storage. The builder
itself and some build dependencies may still require network access.
Each run prints a new path under `output/`. No disk is flashed or uploaded.
The shell test uses a mock builder to exercise both formats.

The raw blueprint requests a 32 GiB minimum root filesystem. Check the
actual image size and free space on the target before planning the separate
EMBERLIB partition. The raw file includes its own partition table and is
intended for a whole disk. It does not include the archives or Raspberry Pi
boot support. A standalone emberlib.raw filesystem is a separate VM disk
and must never be written over the whole OS disk.

## Try it in virt-manager

On an x86-64 Fedora host with hardware virtualization enabled, install the
tools and start the system virtualization service.

```sh
sudo dnf install podman virt-manager libvirt-daemon-kvm qemu-kvm edk2-ovmf
sudo systemctl enable --now virtqemud.socket
```

Build the QCOW2 image above. Its blueprint requests a 48 GiB minimum root
filesystem. Substitute the printed disk path for the example below.

```sh
disk=output/qcow2.EXAMPLE/qcow2/disk.qcow2
sudo mkdir -p /var/lib/libvirt/images
sudo cp -n --sparse=always "$disk" /var/lib/libvirt/images/ember-os.qcow2
sudo restorecon -v /var/lib/libvirt/images/ember-os.qcow2
```

The copy skips an existing disk. Choose a new filename for a second VM.

1. Open Virtual Machine Manager and connect to **QEMU/KVM system**.
   Choose **New VM > Import existing disk image**. Browse to
   `/var/lib/libvirt/images/ember-os.qcow2`. Select Fedora 45 or generic Linux.
2. Start with 2 virtual CPUs and 4096 MiB RAM. Check **Customize configuration
   before install**. Choose UEFI, VirtIO disk, SPICE display and Virtio video
   without 3D acceleration. Remove the network interface for an offline test.
3. Model the internal library with a persistent second VirtIO disk. On
   the host, replace the source path below with a directory of test archives.
   Use a new image filename. The commands create an ext4 filesystem directly
   in a sparse file, so the guest sees a whole volume instead of a partition.

   ```sh
   test ! -e emberlib.raw &&
     truncate -s 32G emberlib.raw &&
     mkfs.ext4 -L EMBERLIB -d /path/to/test-archives emberlib.raw &&
     sudo cp -n --sparse=always emberlib.raw /var/lib/libvirt/images/emberlib.raw &&
     sudo restorecon -v /var/lib/libvirt/images/emberlib.raw
   ```

4. In **Add Hardware > Storage**, select the existing emberlib.raw file,
   raw format and VirtIO bus. Boot without USB devices. Verify automatic
   login, check the mount with `findmnt` as above, open an article offline
   and bookmark it. Reboot and verify the bookmark opens.

If the desktop fails, inspect `journalctl -b -u ember-reader -u lightdm`
from the admin account. Test both maintenance commands on a disposable
library disk and confirm that reboot restores read-only access.
Publishing a new image alone does not update an offline machine. With admin
access and connectivity, check `sudo bootc status`, run `sudo bootc upgrade`
and reboot. Back up the library before testing a new disk.

## Hardware choices

| Device | Suggested starting configuration | Tradeoff |
| --- | --- | --- |
| Used x86-64 mini PC or laptop | UEFI, integrated Intel graphics, 4 to 8 GB RAM, 128 GB SSD | Most direct match for the VM build. A laptop includes a screen and battery. |
| Raspberry Pi 4B or 400 | 4 GB or more, reliable power supply, cooling and 128 GB SSD | Good candidate for an ARM port. Budget for a display and input devices. |

These are planning estimates. Measure memory use with your largest archive
and several browser tabs before buying hardware. Allow space for multiple OS
deployments and library growth. An SSD is preferable for frequent searches.

[Fedora documents Pi 4 support](https://fedoraproject.org/wiki/Architectures/ARM/Raspberry_Pi).
The current workflow builds x86-64 only. Do not flash the VM disk to a Pi.
For a port, first verify stock Fedora boots on the exact board. Build the
recipe on an aarch64 runner, verify package availability and integrate the
board's firmware, boot partition and kernel requirements into a raw disk
image. Test graphics, USB storage, networking and cold boot before relying on
it offline. No Pi-ready image or bare-metal installer is produced here.
