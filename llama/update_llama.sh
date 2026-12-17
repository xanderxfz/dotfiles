#!/usr/bin/env bash
#
# Download and install llama for ubuntu amd64/arm64
#
#
# Exit immediately if a command exits with a non-zero status
set -e

TARGET="/opt/llama.cpp/bin"
SERVICE_NAME="llama-server.service"
WEB_PORT=11434

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m'

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

# Detect cpu architecture
ARCH_RAW=$(uname -m)
if [[ "$ARCH_RAW" == "x86_64" ]]; then
    ARCH_PATTERN="ubuntu-vulkan-x64"
elif [[ "$ARCH_RAW" == "aarch64" ]]; then
    ARCH_PATTERN="ubuntu-vulkan-arm64"
else
    echo "Error: Unsupported architecture $ARCH_RAW"
    exit 1
fi


# Get the newest release that contains the matching asset.
# /releases/latest can point to a release without build assets (e.g. v1.2.0),
# so search the recent releases list instead.
URL=$(wget -qO- "https://api.github.com/repos/ggml-org/llama.cpp/releases?per_page=30" | \
  jq -r --arg PATTERN "$ARCH_PATTERN" \
  '[.[] | .assets[] | select(.name | contains($PATTERN)) | .browser_download_url][0] // empty')

if [[ -z "$URL" ]]; then
    echo "Error: Could not find a release for $ARCH_PATTERN"
    exit 1
fi


# Download and unpack
log_info "Downloading ${GREEN}$URL${NC}"
TMP=$(mktemp -d)
wget -qO- "$URL" | tar -xz -C "$TMP"


# Stop the service if it is running
#if systemctl list-unit-files | grep -q "^${SERVICE_NAME}"; then
if systemctl is-active --quiet "$SERVICE_NAME"; then
    log_info "Stopping ${GREEN}$SERVICE_NAME${NC} for update..."
    sudo systemctl stop "$SERVICE_NAME"
    WAS_RUNNING=true
fi


# Clean and replace
log_info "Updating binaries in ${GREEN}$TARGET${NC}"
sudo mkdir -p "$TARGET"
sudo rm -rf "${TARGET:?}"/*
sudo mv "$TMP"/*/* "$TARGET" 2>/dev/null || sudo mv "$TMP"/* "$TARGET"
rm -rf "$TMP"


# Restart the service if needed
if [ "$WAS_RUNNING" = true ]; then
    log_info "Restarting ${GREEN}$SERVICE_NAME${NC}..."
    sudo systemctl start "$SERVICE_NAME"
else
    log_info "Update complete. Service was not running, so it remains stopped."
fi

log_info "All done. Update completed."

# Get the IP used by the default route
HOST_IP=$(ip route get 1.1.1.1 2>/dev/null | grep -oP 'src \K\S+')
ACCESS_URL="http://${HOST_IP}:${WEB_PORT}"
log_info "${GREEN}llama.cpp${NC} started at ${GREEN}$ACCESS_URL${NC}"
