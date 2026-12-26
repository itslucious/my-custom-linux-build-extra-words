# Butt Linux custom ujust helper commands
# Run `ujust --choose` for an interactive menu, or `ujust <command>` directly.

# Preview pending OS (version/timestamp), Flatpak (versions & sizes), and Homebrew updates, then confirm before updating
butt-stuff:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=========================================="
    echo "  Butt Linux -- Checking for Updates"
    echo "=========================================="
    echo ""

    echo ">>> 1. OS Image (bootc version & timestamp):"
    sudo bootc upgrade --check || true
    echo ""

    echo ">>> 2. Flatpak Apps (system -- versions & download sizes):"
    FP_SYS=$(flatpak remote-ls --updates --system --columns=name,version,download-size 2>/dev/null || true)
    if [[ -n "${FP_SYS}" ]]; then
        echo "${FP_SYS}"
    else
        echo "  All system Flatpaks are up to date."
    fi

    FP_USR=$(flatpak remote-ls --updates --user --columns=name,version,download-size 2>/dev/null || true)
    if [[ -n "${FP_USR}" ]]; then
        echo ""
        echo ">>> 2b. Flatpak Apps (user -- versions & download sizes):"
        echo "${FP_USR}"
    fi
    echo ""

    echo ">>> 3. Homebrew CLI Tools:"
    if command -v brew >/dev/null 2>&1; then
        brew update >/dev/null 2>&1 || true
        BREW_OUT=$(brew outdated --verbose 2>/dev/null || true)
        if [[ -n "${BREW_OUT}" ]]; then
            echo "${BREW_OUT}"
        else
            echo "  All Homebrew packages are up to date."
        fi
    else
        echo "  Homebrew not initialized yet."
    fi
    echo ""

    read -r -p "Install available updates now? [y/N] " REPLY
    if [[ ! "${REPLY}" =~ ^[Yy]$ ]]; then
        echo "Cancelled -- nothing was modified."
        exit 0
    fi

    echo ""
    echo ">>> Updating Flatpak apps..."
    flatpak update -y

    if command -v brew >/dev/null 2>&1; then
        echo ""
        echo ">>> Updating Homebrew packages..."
        brew upgrade
    fi

    echo ""
    echo ">>> Pulling latest Butt Linux OS image..."
    sudo bootc upgrade

    echo ""
    echo "Done! If a new OS image was downloaded, reboot whenever you are ready to switch to it."

# Full health report for your USB drive and ThinkPad hardware
health:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=========================================="
    echo "  Butt Linux -- System & USB Health"
    echo "=========================================="
    echo ""

    if command -v fastfetch >/dev/null 2>&1; then
        fastfetch
        echo ""
    fi

    echo ">>> Booted OS & Rollback Status:"
    bootc status || sudo bootc status || true
    echo ""

    echo ">>> USB Storage Usage:"
    df -h / /var/home 2>/dev/null || df -h /
    echo ""

    echo ">>> System Logs (RAM / volatile):"
    journalctl --disk-usage || true
    echo ""

    echo ">>> Battery Health & ThinkPad Charge Thresholds:"
    FOUND_BAT=0
    for bat in /sys/class/power_supply/BAT*; do
        if [[ -d "${bat}" ]]; then
            FOUND_BAT=1
            NAME=$(basename "${bat}")
            CAP=$(cat "${bat}/capacity" 2>/dev/null || echo "?")
            STATUS=$(cat "${bat}/status" 2>/dev/null || echo "?")
            CYCLES=$(cat "${bat}/cycle_count" 2>/dev/null || echo "n/a")
            START_TH=$(cat "${bat}/charge_control_start_threshold" 2>/dev/null || echo "n/a")
            STOP_TH=$(cat "${bat}/charge_control_end_threshold" 2>/dev/null || echo "n/a")
            E_FULL=$(cat "${bat}/energy_full" 2>/dev/null || echo "")
            E_DESIGN=$(cat "${bat}/energy_full_design" 2>/dev/null || echo "")
            HEALTH="n/a"
            if [[ -n "${E_FULL}" && -n "${E_DESIGN}" && "${E_DESIGN}" -gt 0 ]]; then
                HEALTH="$(( E_FULL * 100 / E_DESIGN ))%"
            fi
            echo "  ${NAME}: ${CAP}% (${STATUS}) | Health: ${HEALTH} | Cycles: ${CYCLES} | Threshold: ${START_TH}% - ${STOP_TH}%"
        fi
    done
    if [[ "${FOUND_BAT}" -eq 0 ]]; then
        echo "  No battery detected."
    fi
    echo ""

    echo ">>> Hardware Temperatures:"
    if command -v sensors >/dev/null 2>&1; then
        sensors || true
    else
        echo "  sensors not available."
    fi

# Free up space on the 128 GB USB drive
clean-usb:
    #!/usr/bin/env bash
    set -euo pipefail

    echo ">>> Removing unused Flatpak runtimes..."
    flatpak uninstall --unused -y || true

    if command -v brew >/dev/null 2>&1; then
        echo ">>> Cleaning Homebrew cache..."
        brew cleanup --prune=all || true
    fi

    if command -v podman >/dev/null 2>&1; then
        echo ">>> Pruning unused Podman container data..."
        podman system prune -f || true
    fi

    echo ""
    echo ">>> Remaining USB Space:"
    df -h / /var/home 2>/dev/null || df -h /

# Install or update the official Google Antigravity Linux .tar.gz from ~/Downloads
install-antigravity:
    #!/usr/bin/env bash
    set -euo pipefail

    TARBALL=$(find "${HOME}/Downloads" -maxdepth 1 -type f -iname '*antigravity*.tar.gz' -printf '%T@ %p\n' 2>/dev/null | sort -nr | head -n 1 | cut -d' ' -f2- || true)

    if [[ -z "${TARBALL}" ]]; then
        echo "No Antigravity Linux .tar.gz found in ~/Downloads."
        echo ""
        echo "1. Download the official Linux x64 (.tar.gz) archive from:"
        echo "   https://antigravity.google/download"
        echo "2. Save it to ~/Downloads"
        echo "3. Re-run: ujust install-antigravity"
        echo ""
        if command -v xdg-open >/dev/null 2>&1; then
            xdg-open "https://antigravity.google/download" >/dev/null 2>&1 &
        fi
        exit 0
    fi

    echo "Installing from: ${TARBALL}"
    INSTALL_DIR="${HOME}/.local/opt/antigravity"
    rm -rf "${INSTALL_DIR}"
    mkdir -p "${INSTALL_DIR}" "${HOME}/.local/bin" "${HOME}/.local/share/applications"

    tar -xzf "${TARBALL}" -C "${INSTALL_DIR}" --strip-components=1

    BIN_PATH=""
    for candidate in "${INSTALL_DIR}/antigravity" "${INSTALL_DIR}/bin/antigravity"; do
        if [[ -x "${candidate}" ]]; then
            BIN_PATH="${candidate}"
            break
        fi
    done

    if [[ -z "${BIN_PATH}" ]]; then
        BIN_PATH=$(find "${INSTALL_DIR}" -maxdepth 3 -type f -executable -iname 'antigravity*' | head -n 1 || true)
    fi

    if [[ -z "${BIN_PATH}" ]]; then
        echo "Extracted to ${INSTALL_DIR}, but could not auto-detect the executable."
        echo "Check ${INSTALL_DIR} manually."
        exit 1
    fi

    ln -sf "${BIN_PATH}" "${HOME}/.local/bin/antigravity"

    ICON_PATH=$(find "${INSTALL_DIR}" -maxdepth 4 -type f \( -iname '*antigravity*.png' -o -iname '*antigravity*.svg' \) | head -n 1 || true)
    ICON_LINE="${ICON_PATH:-applications-development}"

    printf '%s\n' \
        '[Desktop Entry]' \
        'Name=Google Antigravity' \
        'Comment=AI-first development platform' \
        "Exec=${BIN_PATH} %U" \
        "Icon=${ICON_LINE}" \
        'Terminal=false' \
        'Type=Application' \
        'Categories=Development;IDE;' \
        'StartupNotify=true' \
        > "${HOME}/.local/share/applications/antigravity.desktop"

    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "${HOME}/.local/share/applications" || true
    fi

    echo "Google Antigravity installed to ${INSTALL_DIR} and added to your App Menu!"

# Set up fast, safe Python + pip management via uv (Homebrew)
setup-python:
    #!/usr/bin/env bash
    set -euo pipefail

    if ! command -v brew >/dev/null 2>&1; then
        echo "Homebrew not found in PATH yet. Try opening a new terminal and re-running."
        exit 1
    fi

    echo ">>> Installing uv via Homebrew..."
    brew install uv
    echo ""
    echo "Done! Quick Python cheat sheet:"
    echo "  uv venv                  # Create a virtual environment in a project folder"
    echo "  uv pip install <pkg>     # Fast drop-in replacement for pip install"
    echo "  uv run script.py         # Run Python scripts cleanly"
    echo "  uv python install 3.13   # Install any specific Python version"

# Print the permanent Butt Linux first-boot & ujust reference guide
guide:
    #!/usr/bin/env bash
    cat /usr/share/butt-linux/GUIDE.txt
