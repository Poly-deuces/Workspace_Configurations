#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$(realpath "$0")")"

HOST="${1:?Usage: ./install.sh <server-ip>}"
TARGET="root@$HOST"
IDENTITY="${SSH_KEY:-$HOME/.ssh/id_ed25519}"
HOST_ALIAS="${HOST_KEY_ALIAS:-vultr-installer-$HOST}"

SSH_OPTS=(
    -i "$IDENTITY"
    -o IdentitiesOnly=yes
    -o HostKeyAlias="$HOST_ALIAS"
    -o StrictHostKeyChecking=yes
    -o BatchMode=yes
)

echo "[1/5] Checking installation environment"

ssh "${SSH_OPTS[@]}" "$TARGET" '
    set -e
    grep -qx "VARIANT_ID=installer" /etc/os-release
    test -b /dev/vda
    test -d /sys/firmware/efi
    free -h
    swapon --show
    lsblk
'

echo "[2/5] Preparing committed configuration"

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

CONFIG_DIR="$TMP_DIR/etc/nixos"
mkdir -p "$CONFIG_DIR"

git archive HEAD:dotfiles/Nixos | tar -x -C "$CONFIG_DIR"

echo "[3/5] Building NixOS locally"

nix --extra-experimental-features 'nix-command flakes' \
    build "path:$CONFIG_DIR#nixosConfigurations.vultr.config.system.build.toplevel" \
    --no-link

echo "[4/5] Installing NixOS"

echo "WARNING: Installation will erase the target disk."
read -r -p "Enter the target IP ($HOST) to confirm: " CONFIRM
[[ "$CONFIRM" == "$HOST" ]] || exit 1

ssh "${SSH_OPTS[@]}" "$TARGET" \
    'mount -o remount,size=512M /nix/.rw-store'

nix --extra-experimental-features 'nix-command flakes' \
    run github:nix-community/nixos-anywhere -- \
    --flake "path:$CONFIG_DIR#vultr" \
    --phases disko,install \
    --build-on local \
    --no-disko-deps \
    --copy-host-keys \
    --extra-files "$TMP_DIR" \
    --ssh-option "HostKeyAlias=$HOST_ALIAS" \
    -i "$IDENTITY" \
    --target-host "$TARGET"

echo "[5/5] Synchronizing disk"

ssh "${SSH_OPTS[@]}" "$TARGET" sync

echo "Installation completed."
echo "Detach the ISO in Vultr and boot from disk."
