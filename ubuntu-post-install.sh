#!/usr/bin/env bash
# ============================================
# Ubuntu Setup & Optimization Script
# Author: Sifatullah
# Description: Automates Ubuntu setup after reinstall.
# ============================================

# Exit immediately if a command fails
set -e

# Colors for better readability
GREEN="\e[32m"
YELLOW="\e[33m"
RED="\e[31m"
NC="\e[0m" # No color

# ---------- CONFIGURATION ----------
LOG_FILE="$HOME/ubuntu_setup.log"
MOZILLA_KEYRING="/etc/apt/keyrings/packages.mozilla.org.asc"
FLATHUB_REPO="https://dl.flathub.org/repo/flathub.flatpakrepo"
ZTI_INSTALL_URL="https://install.zerotier.com"
# ----------------------------------

# ---------- UTILITY FUNCTIONS ----------
log() {
    echo -e "${GREEN}[+] $1${NC}"
    echo "[INFO] $1" >> "$LOG_FILE"
}

warn() {
    echo -e "${YELLOW}[!] $1${NC}"
    echo "[WARN] $1" >> "$LOG_FILE"
}

error_exit() {
    echo -e "${RED}[ERROR] $1${NC}"
    echo "[ERROR] $1" >> "$LOG_FILE"
    exit 1
}

run_safe() {
    "$@" || error_exit "Command failed: $*"
}

# ---------- CORE FUNCTIONS ----------

update_system() {
    log "Updating and upgrading the system..."
    sudo apt update -y && sudo apt upgrade -y
    sudo apt autoremove -y
    snap refresh
}

install_essentials() {
    log "Installing essential apt packages..."
    local pkgs=(
        ubuntu-restricted-extras
        vlc
        gnome-tweaks
        htop
        qbittorrent
        gdebi
        build-essential
        curl
        wget
        mesa-vulkan-drivers
        gnome-shell-extension-manager
    )
    run_safe sudo apt install -y "${pkgs[@]}"
}

setup_flatpak() {
    log "Setting up Flatpak and Flathub..."
    sudo apt install -y flatpak gnome-software-plugin-flatpak
    flatpak remote-add --if-not-exists flathub "$FLATHUB_REPO"
}

install_flatpak_apps() {
    log "Installing Flatpak applications..."
    flatpak install -y flathub \
    	com.obsproject.Studio
        com.obsproject.Studio.Plugin.GStreamerVaapi \
        com.obsproject.Studio.Plugin.OBSVkCapture \
        org.equicord.equibop
}

setup_librewolf_firefox() {
    log "Installing LibreWolf and Mozilla’s Firefox (Deb version)..."
    sudo apt install -y extrepo
    sudo extrepo enable librewolf
    sudo apt update && sudo apt install -y librewolf

    # Set up Mozilla APT repository
    sudo install -d -m 0755 /etc/apt/keyrings
    wget -q https://packages.mozilla.org/apt/repo-signing-key.gpg -O- | \
        sudo tee "$MOZILLA_KEYRING" > /dev/null

    cat <<EOF | sudo tee /etc/apt/sources.list.d/mozilla.sources >/dev/null
Types: deb
URIs: https://packages.mozilla.org/apt
Suites: mozilla
Components: main
Signed-By: $MOZILLA_KEYRING
EOF

    echo '
Package: *
Pin: origin packages.mozilla.org
Pin-Priority: 1000
' | sudo tee /etc/apt/preferences.d/mozilla >/dev/null

    sudo apt update && sudo apt install -y firefox

    log "Migrating Firefox profile from Snap to APT version..."
    mkdir -p ~/.mozilla/firefox/
    if [ -d ~/snap/firefox/common/.mozilla/firefox ]; then
        cp -a ~/snap/firefox/common/.mozilla/firefox/* ~/.mozilla/firefox/ || warn "Firefox profile not found."
    fi

    log "Removing Snap version of Firefox..."
    sudo snap remove firefox || warn "Firefox Snap not installed."
    sudo rm -rf /var/snap/firefox ~/snap/firefox /var/cache/snapd/
}

setup_gaming_and_java() {
    log "Installing Java and Minecraft dependencies..."
    sudo apt install -y default-jdk libgdk-pixbuf2.0-0
}

setup_zerotier() {
    log "Installing and configuring ZeroTier..."
    curl -s "$ZTI_INSTALL_URL" | sudo bash
    sudo systemctl enable --now zerotier-one
    sudo zerotier-cli info || warn "ZeroTier service might need manual setup."
}

setup_virtualization() {
    log "Installing virtualization tools..."
    sudo apt install -y qemu-kvm libvirt-daemon-system libvirt-clients bridge-utils gnome-boxes virt-manager
    sudo systemctl enable --now libvirtd
    sudo usermod -aG libvirt,kvm "$USER"
}

install_bangla_keyboard() {
    log "Installing Bangla keyboard tools..."
    sudo apt install -y ibus-avro
}

clean_system() {
    log "Cleaning up unnecessary packages and caches..."
    sudo apt autoremove -y
    sudo apt clean
    sudo apt autoclean
    rm -rf ~/.cache/thumbnails/*
    sudo journalctl --vacuum-time=7d
}

# ---------- MAIN EXECUTION ----------
main() {
    clear
    echo -e "${GREEN}Starting Ubuntu setup...${NC}"
    echo "Logs will be saved to $LOG_FILE"
    echo "-------------------------------------------"

    update_system
    install_essentials
    setup_flatpak
    install_flatpak_apps
    setup_librewolf_firefox
    setup_gaming_and_java
    setup_zerotier
    setup_virtualization
    install_bangla_keyboard
    clean_system

    log "All tasks completed successfully!"
    log "Reboot your system to apply all changes."
}

# Run the main function
main

