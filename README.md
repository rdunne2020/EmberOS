# EmberOS

A small Fedora 45 bootc desktop for reading local ZIM archives. BlueBuild adds
Xfce, Thunar, Kiwix Desktop and Firefox to Fedora's base image. The OS is
updated as an image. The library and user settings live on writable storage.

**Prototype for a fresh x86-64 installation.** The recipe has been validated.
A full build and first boot still need testing. No archives ship with the OS.

## Using the reader

LightDM automatically signs in as `reader`. Thunar opens **Offline Library**
at login. Close it and double-click the folder on the desktop to return.

1. Connect a USB drive with your archives. Use exFAT for large individual files
   that exceed FAT32's 4 GiB limit. Select the drive in Thunar's sidebar.
2. Copy your .zim files into **Offline Library**. For split archives keep all
   parts together and open the .zimaa file. Wait for copying to finish and
   eject the drive. You can also read directly from the drive while attached.
3. Double-click an archive to read it in Kiwix. If needed, open Kiwix from
   the Applications menu and press Ctrl+O. Firefox is in the same menu.

Back up `/var/home/reader/Desktop/Offline Library` separately. Replacing a
virtual disk or reinstalling can erase it. Keep a second copy on another drive.

The account has a locked password and no wheel membership. Anyone with physical
access can use the browser, read history and change or delete files. Use
shutdown or restart instead of locking the screen or logging out. This setup
reserves the name `reader` for automatic login. Do not deploy over an existing
account of that name.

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
bluebuild validate recipes/recipe.yml
bluebuild build recipes/recipe.yml
```

The shell test uses a temporary home and substitutes for desktop commands.
It checks folder creation, association and reopening without losing a file.

## Try it in virt-manager

On an x86-64 Fedora host with hardware virtualization enabled, install the
tools and start the system virtualization service.

```sh
sudo dnf install podman virt-manager libvirt-daemon-kvm qemu-kvm edk2-ovmf
sudo systemctl enable --now virtqemud.socket
```

From this checkout, use [bootc-image-builder](https://github.com/osbuild/bootc-image-builder)
to convert the published container into a bootable QCOW2 disk. Both Podman
commands use root's storage. The builder runs privileged, so use trusted
images. The included config.toml requests at least 48 GiB for the root
filesystem to accommodate the library and updates. Use a fresh output
directory for each build.

```sh
image=ghcr.io/rdunne2020/ember-os:latest
sudo podman pull "$image"
mkdir -p output
sudo podman run --rm --privileged --security-opt label=type:unconfined_t \
  -v /var/lib/containers/storage:/var/lib/containers/storage \
  -v "$PWD/config.toml:/config.toml:ro" \
  -v "$PWD/output:/output" \
  quay.io/centos-bootc/bootc-image-builder:latest \
  --local --type qcow2 --rootfs ext4 "$image"
sudo mkdir -p /var/lib/libvirt/images
sudo cp -n --sparse=always output/qcow2/disk.qcow2 /var/lib/libvirt/images/ember-os.qcow2
sudo restorecon -v /var/lib/libvirt/images/ember-os.qcow2
```

The copy skips an existing disk. Choose a new filename for a second VM.

1. Open Virtual Machine Manager and connect to **QEMU/KVM system**.
   Choose **New VM > Import existing disk image**. Browse to
   `/var/lib/libvirt/images/ember-os.qcow2`. Select Fedora 45 or generic Linux.
2. Start with 2 virtual CPUs and 4096 MiB RAM. Check **Customize configuration
   before install**. Choose UEFI, VirtIO disk, SPICE display and Virtio video
   without 3D acceleration. Remove the network interface for an offline test.
3. Start the VM. To transfer files, unmount the USB drive on the host, then
   use **Show virtual hardware details > Add Hardware > USB Host Device**.
   Choose the drive carefully. Only one OS should mount it at a time.
4. Verify automatic login and the library window. Copy a sample archive,
   eject the drive and open an article with the network disconnected.
   Restart and reopen it from the desktop. Launch Firefox from Applications.

If the desktop fails, inspect `journalctl -b -u ember-reader -u lightdm`
from an administrator session. For maintenance, provision a separate
password-protected wheel account at disk build time with the builder's
`[[customizations.user]]` option. No administrator password is shipped.
Publishing a new image alone does not update an offline machine. With admin
access and connectivity, check `sudo bootc status`, run `sudo bootc upgrade`
and reboot. Back up the library before testing a new disk.

## Hardware choices

| Device | Suggested starting configuration | Tradeoff |
| --- | --- | --- |
| Used x86-64 mini PC or laptop | UEFI, integrated Intel graphics, 4 to 8 GB RAM, 128 GB SSD | Most direct match for the VM build. A laptop includes a screen and battery. |
| Raspberry Pi 4B or 400 | 4 GB or more, reliable power supply, cooling and 64 GB or larger USB SSD | Good candidate for an ARM port. Budget for a display and input devices. |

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
