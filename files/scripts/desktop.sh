#!/usr/bin/bash
set -euo pipefail

dnf5 install -y --setopt=install_weak_deps=False \
    lightdm lightdm-gtk xorg-x11-server-Xorg xorg-x11-drv-libinput \
    xorg-x11-xauth xorg-x11-xinit dbus-x11 mesa-dri-drivers \
    xfce4-session xfce4-settings xfce4-panel xfdesktop xfwm4 xfce4-terminal \
    Thunar xdg-utils exfatprogs gvfs udisks2 adwaita-icon-theme google-noto-sans-fonts \
    NetworkManager-wifi network-manager-applet xfce-polkit \
    spice-vdagent firefox kiwix-desktop mousepad sudo openssl shadow-utils util-linux
dnf5 clean all

test -f /usr/share/xsessions/xfce.desktop
test -f /usr/share/applications/org.kiwix.desktop.desktop
test -x /usr/bin/kiwix-desktop
grep -q application/org.kiwix.desktop.x-zim /usr/share/applications/org.kiwix.desktop.desktop
systemctl mask sshd.service sshd.socket sshd@.service
systemctl enable lightdm.service NetworkManager.service
systemctl set-default graphical.target
