#!/bin/bash
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

RED='\033[0;31m' GREEN='\033[0;32m' YELLOW='\033[1;33m' CYAN='\033[0;36m' NC='\033[0m'
info() { printf "${CYAN}[INFO]${NC} %s\n" "$1"; }
ok()   { printf "${GREEN}[OK]${NC} %s\n" "$1"; }
warn() { printf "${YELLOW}[WARN]${NC} %s\n" "$1"; }
err()  { printf "${RED}[ERROR]${NC} %s\n" "$1"; }

PKG_CMD="sudo apt-get install -y"
install_packages() { $PKG_CMD "$@"; }

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
BG_DIR="/usr/share/backgrounds"
CFG_DIR="$HOME/.config"
FONT_DIR="/usr/share/fonts"
APT_DIR="/etc/apt"
THM_DIR="/usr/share/themes"

# ── Multiarch ────────────────────────────────────────────
sudo dpkg --add-architecture i386
sudo apt-get update

# ── Runtime dependencies ─────────────────────────────────
info "Installing runtime dependencies..."
install_packages git ufw vim curl xorg rofi feh dkms psmisc thunar wget picom \
  polybar lightdm bspwm sxhkd steam flameshot alacritty steam lxappearance \
  thunar-archive-plugin slick-greeter build-essential linux-headers-amd64 \
  firefox-esr pavucontrol mate-polkit-bin network-manager xdg-user-dirs \
  network-manager-gnome pipewire-audio papirus-icon-theme keepassxc-minimal \
  fonts-noto-color-emoji fonts-material-design-icons-iconfont
ok "Runtime dependencies installed."

# ── Fonts ────────────────────────────────────────────────
info "Installing fonts..."
sudo mkdir -p "$FONT_DIR"
if [[ -d "$REPO_DIR/config/polybar/fonts" ]]; then
    sudo cp -r "$REPO_DIR/config/polybar/fonts/"* "$FONT_DIR/"
    fc-cache -fv >/dev/null 2>&1
    ok "Fonts installed."
fi

# ── Wallpapers + themes ──────────────────────────────────    
info "Installing wallpapers..."
sudo mkdir -p "$BG_DIR"
sudo cp "$REPO_DIR/1r1kk9qi00961.png" "$BG_DIR"
ok "Wallpapers installed."
info "Installing themes..."
sudo mkdir -p "$THM_DIR"
sudo cp -r "$REPO_DIR/Nordic-darker" "$THM_DIR"
ok "Themes installed."

# ── LightDM greeter config ───────────────────────────────
if [[ -f /usr/sbin/lightdm ]] || command -v lightdm &>/dev/null; then
    info "Deploying LightDM config..."
    sudo make -C "$REPO_DIR/lightdm" install
    ok "LightDM config deployed."
fi

# ── UFW ──────────────────────────────────────────────────
if sudo ufw status | grep -qw "active"; then
    ok "UFW is already active."
else
    info "Configuring UFW..."
    sudo ufw default deny incoming
    sudo ufw default allow outgoing
    sudo ufw --force enable
    ok "UFW deployed."
fi

# ── Nvidia ───────────────────────────────────────────────
info "Installing Nvidia drivers..."
sudo systemctl enable nvidia-resume.service nvidia-suspend.service
echo "nvidia NVreg_PreserveVideoMemoryAllocations=1" | sudo tee /etc/modprobe.d/nvidia-power-management.conf > /dev/null
echo "options nvidia-drm modeset=1 fbdev=1" | sudo tee /etc/modprobe.d/nvidia-drm.conf > /dev/null
sudo update-initramfs -u
sudo cp "$REPO_DIR/10gpgv" "$APT_DIR/apt.conf.d"
sudo cp "$REPO_DIR/nvidia-d12.list" "$APT_DIR/sources.list.d"
sudo cp "$REPO_DIR/nvidia-d12-archive.key" "$APT_DIR/keyrings"
sudo apt-get update && sudo apt-get dist-upgrade
install_packages nvidia-driver-pinning-580
sudo apt update
install_packages cuda-drivers
ok "Nvidia driver installed."

# ── Grub ─────────────────────────────────────────────────
sudo mkdir -p /etc/default/grub.d
sudo cp "$REPO_DIR/99-grub-custom.cfg" /etc/default/grub.d
sudo update-grub

# ── CFG dirs ─────────────────────────────────────────────
info "Installing config directories..."
command -v xdg-user-dirs-update &>/dev/null && xdg-user-dirs-update
mkdir -p "$CFG_DIR"
for dir in config/*/; do
    dst="${CFG_DIR}/$(basename "$dir")";
    if [[ -L "$dst" ]]; then
      rm -f "$dst"
    fi
    cp -rfL --remove-destination "$dir" "$dst";
done

# ── RinCat wifi driver ───────────────────────────────────
info "Installing RinCat Wifi Driver"
sudo git clone "https://github.com/RinCat/RTL88x2BU-Linux-Driver.git" /usr/src/rtl88x2bu-git
sudo sed -i 's/PACKAGE_VERSION="@PKGVER@"/PACKAGE_VERSION="git"/g' /usr/src/rtl88x2bu-git/dkms.conf
sudo dkms add -m rtl88x2bu -v git
sudo dkms autoinstall
echo "options 88x2bu rtw_switch_usb_mode=1" | sudo tee /etc/modprobe.d/99-RTL88x2BU.conf > /dev/null
echo "blacklist rtw88_8822bu" | sudo tee /etc/modprobe.d/rtw8822bu.conf > /dev/null
ok "RinCat Wifi Driver installed." 
