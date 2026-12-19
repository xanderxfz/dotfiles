#!/usr/bin/env bash
#

# Exit immediately if a command exits with a non-zero status
set -e

# Ensure sbin directories are in PATH so admin commands (groupadd, useradd, etc.) are found
export PATH="/usr/local/sbin:/usr/sbin:/sbin:$PATH"

L_USER="llamauser"
L_GROUP="llamauser"
TARGET_DIR="/opt/llama.cpp"
BIN_DIR="$HOME/bin"

GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

check_command() {
    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Error: required command '$1' not found." >&2
        exit 1
    fi
}

check_file() {
    if [[ ! -f "$1" ]]; then
        echo "Error: required file '$1' not found." >&2
        exit 1
    fi
}

for cmd in sudo systemctl getent groupadd useradd usermod id grep; do
    check_command "$cmd"
done

check_file "llama.ini"
check_file "update_llama.sh"
check_file "etc/systemd/system/llama-server.service"

log_info "--- Starting llama.cpp System Installation ---"

# Create Group if it doesn't exist
if ! getent group "$L_GROUP" >/dev/null; then
    log_info "Creating group ${GREEN}$L_GROUP${NC}..."
    sudo groupadd "$L_GROUP"
else
    log_info "Group ${GREEN}$L_GROUP${NC} already exists."
fi

# Create User if it doesn't exist
if ! id -u "$L_USER" >/dev/null 2>&1; then
    log_info "Creating system user ${GREEN}$L_USER${NC}..."
    sudo useradd -r -g "$L_GROUP" -s /bin/false "$L_USER"
else
    log_info "User ${GREEN}$L_USER${NC} already exists."
fi

# Ensure user is in video/render groups for GPU access
for grp in render video; do
    if getent group "$grp" >/dev/null; then
        if ! id -nG "$L_USER" | grep -qw "$grp"; then
            log_info "Adding ${GREEN}$L_USER${NC} to group ${GREEN}$grp${NC}..."
            sudo usermod -aG "$grp" "$L_USER"
        fi
    else
        log_info "Warning: group ${GREEN}$grp${NC} does not exist, skipping."
    fi
done

# Add current user to Group llamauser
if ! id -nG "$USER" | grep -qw "$L_GROUP"; then
  log_info "Adding ${GREEN}$USER${NC} user to ${GREEN}$L_USER${NC}..."
  sudo usermod -aG "$L_GROUP" "$USER"
fi

# Setup Directory Structure
log_info "Preparing directories..."
sudo mkdir -p "$TARGET_DIR/bin" "$TARGET_DIR/models"
mkdir -p "$BIN_DIR"


# Copy Scripts and Service Files
log_info "Copying files..."
sudo cp llama.ini "$TARGET_DIR/"
log_info "Successfully copied ${GREEN}llama.ini${NC} to ${GREEN}$TARGET_DIR${NC}"

cp update_llama.sh "$BIN_DIR/"
chmod +x "$BIN_DIR/update_llama.sh"
log_info "Successfully copied ${GREEN}update_llama.sh${NC} to ${GREEN}$BIN_DIR${NC}"

sudo cp etc/systemd/system/llama-server.service /etc/systemd/system/
log_info "Successfully copied ${GREEN}llama-server.service${NC} to ${GREEN}/etc/systemd/system/${NC}"

ARCH_RAW=$(uname -m)
if [[ "$ARCH_RAW" == "aarch64" ]]; then
    sudo cp etc/systemd/system/cpu-performance.service /etc/systemd/system/
    log_info "Successfully copied ${GREEN}cpu-performance.service${NC} to ${GREEN}/etc/systemd/system/${NC}"
fi


# Fix Permissions
# Keep binaries and config root-owned; only models are writable by the service user
log_info "Setting ownership and permissions for ${GREEN}$TARGET_DIR${NC}..."
sudo chown root:root "$TARGET_DIR"
sudo chown -R root:root "$TARGET_DIR/bin"
sudo chown root:root "$TARGET_DIR/llama.ini"
sudo chmod 755 "$TARGET_DIR" "$TARGET_DIR/bin"
sudo chmod 644 "$TARGET_DIR/llama.ini"
sudo chown -R "$L_USER":"$L_GROUP" "$TARGET_DIR/models"

# Initialize Systemd
log_info "Reloading systemd daemon..."
sudo systemctl daemon-reload

log_info "Enabling ${GREEN}llama-server.service${NC}..."
sudo systemctl enable llama-server

if [[ "$ARCH_RAW" == "aarch64" ]]; then
    log_info "Enabling ${GREEN}cpu-performance.service${NC}..."
    sudo systemctl enable cpu-performance.service
fi


log_info "-----------------------------------------------"
log_info "Installation Complete!"
log_info "Next steps:"
log_info "1. Run: ${GREEN}~/bin/update_llama.sh${NC} (to download the latest binaries)"
log_info "2. Place your GGUF model in ${GREEN}$TARGET_DIR/models/${NC} if needed"
log_info "3. Run: ${GREEN}sudo systemctl start llama-server${NC} (service is already enabled at boot)"
log_info "-----------------------------------------------"
