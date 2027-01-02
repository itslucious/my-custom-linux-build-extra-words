# Butt Linux custom ujust helper commands
# Run `ujust --choose` for an interactive menu, or `ujust <command>` directly.

# Preview missing default Flatpaks, pending OS/Flatpak/Homebrew updates, then confirm (aka `ujust butt-stuff`)
bbl:
    #!/usr/bin/env bash
    set -euo pipefail
    echo ">>> Scheduling your Brazilian Butt Lift..."
    echo ""
    exec ujust butt-stuff

# Preview missing default Flatpaks, pending OS/Flatpak/Homebrew updates, then confirm before installing/updating
butt-stuff:
    #!/usr/bin/env bash
    set -euo pipefail

    CONFIG="/usr/share/bluebuild/default-flatpaks/configuration.yaml"
    NU_BIN="/usr/libexec/bluebuild/nu/nu"
    MARKER="/var/lib/butt-linux/flatpaks-initialized"

    missing_default_flatpaks() {
        if [[ ! -f "${CONFIG}" || ! -x "${NU_BIN}" ]]; then
            return 0
        fi
        local expected installed app app_id
        expected=$("${NU_BIN}" -c "open '${CONFIG}' | where scope == system | get install | flatten | uniq | str join (char nl)" 2>/dev/null || true)
        if [[ -z "${expected}" ]]; then
            return 0
        fi
        installed=$(flatpak list --system --app --columns=application 2>/dev/null || true)
        while IFS= read -r app; do
            [[ -z "${app}" ]] && continue
            app_id="${app%%//*}"
            if ! grep -qxF "${app_id}" <<< "${installed}"; then
                echo "${app}"
            fi
        done <<< "${expected}"
    }

    echo "=========================================="
    echo "  Butt Linux -- Checking for Updates"
    echo "=========================================="
    echo ""

    echo ">>> 1. OS Image (bootc version & timestamp):"
    sudo bootc upgrade --check || true
    echo ""

    echo ">>> 2a. Missing Default Flatpak Apps (will be installed):"
    MISSING_FP=$(missing_default_flatpaks)
    if [[ -n "${MISSING_FP}" ]]; then
        echo "${MISSING_FP}" | sed 's/^/  - /'
    else
        echo "  All default Butt Linux Flatpak apps are installed."
    fi
    echo ""

    echo ">>> 2b. Flatpak Apps (system -- versions & download sizes):"
    FP_SYS=$(flatpak remote-ls --updates --system --columns=name,version,download-size 2>/dev/null || true)
    if [[ -n "${FP_SYS}" ]]; then
        echo "${FP_SYS}"
    else
        echo "  All system Flatpaks are up to date."
    fi

    FP_USR=$(flatpak remote-ls --updates --user --columns=name,version,download-size 2>/dev/null || true)
    if [[ -n "${FP_USR}" ]]; then
        echo ""
        echo ">>> 2c. Flatpak Apps (user -- versions & download sizes):"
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

    read -r -p "Install available apps and updates now? [y/N] " REPLY
    if [[ ! "${REPLY}" =~ ^[Yy]$ ]]; then
        echo "Cancelled -- nothing was modified."
        exit 0
    fi

    if [[ -n "${MISSING_FP}" ]]; then
        echo ""
        echo ">>> Installing missing default Butt Linux Flatpak apps..."
        sudo bluebuild-flatpak-manager apply system
        if flatpak preinstall --help >/dev/null 2>&1; then
            sudo flatpak preinstall -y || true
        fi
        if [[ -z "$(missing_default_flatpaks)" ]]; then
            sudo mkdir -p "$(dirname "${MARKER}")"
            sudo touch "${MARKER}"
        fi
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

# Check internet connectivity, then install or repair default Butt Linux Flatpak apps
setup-apps:
    #!/usr/bin/env bash
    set -euo pipefail

    CONFIG="/usr/share/bluebuild/default-flatpaks/configuration.yaml"
    NU_BIN="/usr/libexec/bluebuild/nu/nu"
    MARKER="/var/lib/butt-linux/flatpaks-initialized"

    missing_default_flatpaks() {
        if [[ ! -f "${CONFIG}" || ! -x "${NU_BIN}" ]]; then
            return 0
        fi
        local expected installed app app_id
        expected=$("${NU_BIN}" -c "open '${CONFIG}' | where scope == system | get install | flatten | uniq | str join (char nl)" 2>/dev/null || true)
        if [[ -z "${expected}" ]]; then
            return 0
        fi
        installed=$(flatpak list --system --app --columns=application 2>/dev/null || true)
        while IFS= read -r app; do
            [[ -z "${app}" ]] && continue
            app_id="${app%%//*}"
            if ! grep -qxF "${app_id}" <<< "${installed}"; then
                echo "${app}"
            fi
        done <<< "${expected}"
    }

    echo ">>> Checking connection to Flathub..."
    if ! curl -fsSL --head --connect-timeout 5 --max-time 10 https://dl.flathub.org/repo/flathub.flatpakrepo >/dev/null 2>&1; then
        echo "Offline: could not reach flathub.org."
        echo "Connect to Wi-Fi or Ethernet, then re-run: ujust setup-apps"
        exit 1
    fi

    echo ">>> Installing/repairing default Butt Linux Flatpak apps..."
    sudo bluebuild-flatpak-manager apply system

    if flatpak preinstall --help >/dev/null 2>&1; then
        echo ">>> Checking built-in Bluefin Flatpak preinstalls..."
        sudo flatpak preinstall -y || true
    fi

    if [[ -z "$(missing_default_flatpaks)" ]]; then
        sudo mkdir -p "$(dirname "${MARKER}")"
        sudo touch "${MARKER}"
    fi

    echo ""
    echo ">>> Installed system Flatpak apps:"
    flatpak list --system --app

# Full health report for your Butt Linux system and laptop hardware
health:
    #!/usr/bin/env bash
    set -euo pipefail

    IS_USB=0
    if [[ -f /etc/systemd/journald.conf.d/00-butt-linux-volatile.conf ]]; then
        IS_USB=1
    fi

    echo "=========================================="
    if [[ "${IS_USB}" -eq 1 ]]; then
        echo "  Butt Linux -- System & USB Health"
    else
        echo "  Butt Linux -- System & Laptop Health"
    fi
    echo "=========================================="
    echo ""

    if command -v ublue-fastfetch >/dev/null 2>&1; then
        ublue-fastfetch
        echo ""
    elif command -v fastfetch >/dev/null 2>&1; then
        if [[ -f /usr/share/butt-linux/fastfetch-logos/butt-linux ]]; then
            fastfetch --logo /usr/share/butt-linux/fastfetch-logos/butt-linux
        else
            fastfetch
        fi
        echo ""
    fi

    echo ">>> Booted OS & Rollback Status:"
    bootc status || sudo bootc status || true
    echo ""

    if [[ "${IS_USB}" -eq 1 ]]; then
        echo ">>> BIOS/Hardware Clock Safety (USB Edition):"
        LOCAL_RTC=$(timedatectl show -p LocalRTC --value 2>/dev/null || echo "unknown")
        if [[ "${LOCAL_RTC}" == "yes" ]]; then
            echo "  RTC mode: LOCAL (matches Windows)"
        else
            echo "  WARNING: RTC mode is '${LOCAL_RTC}' (expected 'yes' for LOCAL)."
            echo "  Fix without writing to BIOS: sudo timedatectl set-local-rtc 1 --adjust-system-clock"
        fi
        if grep -Eq '^[[:space:]]*rtcsync\b' /etc/chrony.conf /etc/chrony.d/*.conf 2>/dev/null; then
            echo "  WARNING: Chrony rtcsync is ENABLED (may write to BIOS/RTC clock)!"
        else
            echo "  Chrony rtcsync: DISABLED (safe -- never writes to BIOS/RTC)"
        fi
        echo ""
    else
        if command -v nvidia-smi >/dev/null 2>&1; then
            echo ">>> NVIDIA GPU Status:"
            nvidia-smi --query-gpu=name,driver_version,memory.used,memory.total,temperature.gpu --format=csv,noheader 2>/dev/null | sed 's/^/  /' || echo "  nvidia-smi unavailable."
            echo ""
        fi
        if command -v asusctl >/dev/null 2>&1; then
            echo ">>> ASUS ROG Controls (asusctl):"
            asusctl profile get 2>/dev/null | sed 's/^/  /' || true
            asusctl battery info 2>/dev/null | sed 's/^/  /' || true
            echo ""
        fi
    fi

    if [[ "${IS_USB}" -eq 1 ]]; then
        echo ">>> USB Storage Usage:"
    else
        echo ">>> SSD Storage Usage:"
    fi
    df -h / /var/home 2>/dev/null || df -h /
    echo ""

    if [[ "${IS_USB}" -eq 1 ]]; then
        echo ">>> System Logs (RAM / volatile):"
    else
        echo ">>> System Logs (persistent SSD):"
    fi
    journalctl --disk-usage || true
    echo ""

    echo ">>> Battery Health & Charge Thresholds:"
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

# Free up space on your USB drive or internal SSD (alias: ujust clean-disk)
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
    echo ">>> Remaining Disk Space:"
    df -h / /var/home 2>/dev/null || df -h /

# Alias for health check (system, GPU/ROG controls, battery, temps)
butt-check: health

# Alias for clean-usb on internal-SSD installations
clean-disk: clean-usb

# Cheeky alias for clean-usb / clean-disk (frees unused Flatpaks, Homebrew cache & Podman leftovers)
wipe:
    #!/usr/bin/env bash
    set -euo pipefail
    echo ">>> Wiping Butt Linux clean..."
    echo ""
    exec ujust clean-usb

# Interactive rollback helper (shows current vs fallback OS deployment and confirms `bootc rollback`)
back-it-up:
    #!/usr/bin/env bash
    set -euo pipefail

    echo "=========================================="
    echo "  Butt Linux -- Back It Up (Rollback)"
    echo "=========================================="
    echo ""
    bootc status || sudo bootc status || true
    echo ""

    read -r -p "Roll back to the previous OS deployment on next reboot? [y/N] " REPLY
    if [[ ! "${REPLY}" =~ ^[Yy]$ ]]; then
        echo "Cancelled -- staying on current OS deployment."
        exit 0
    fi

    echo ""
    sudo bootc rollback
    echo ""
    echo "Done! Reboot whenever you are ready to boot into the previous deployment."

# Quiet fans & turn keyboard/Aura RGB off for bed-TV viewing (or power-saver on non-ROG laptops)
bed-mode:
    #!/usr/bin/env bash
    set -euo pipefail

    if command -v asusctl >/dev/null 2>&1; then
        echo ">>> Switching ASUS ROG to Bed Mode (Quiet profile, LEDs off)..."
        asusctl profile set Quiet || true
        asusctl leds set off || true
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -a "Butt Linux" -i weather-clear-night "ROG Bed Mode Active" "Quiet fan profile enabled and keyboard/Aura RGB turned off." || true
        fi
        echo "Bed Mode enabled."
    elif command -v powerprofilesctl >/dev/null 2>&1; then
        echo ">>> Switching power profile to power-saver..."
        powerprofilesctl set power-saver || true
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -a "Butt Linux" -i weather-clear-night "Bed Mode Active" "Power profile set to power-saver." || true
        fi
        echo "Bed Mode enabled (power-saver)."
    else
        echo "No supported power/RGB control tool found (asusctl or powerprofilesctl)."
        exit 1
    fi

# Performance fans & keyboard lighting back on for gaming (or performance profile on non-ROG laptops)
game-mode:
    #!/usr/bin/env bash
    set -euo pipefail

    if command -v asusctl >/dev/null 2>&1; then
        echo ">>> Switching ASUS ROG to Game Mode (Performance profile, LEDs med)..."
        asusctl profile set Performance || true
        asusctl leds set med || true
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -a "Butt Linux" -i input-gaming "ROG Game Mode Active" "Performance fan profile enabled and keyboard lighting restored." || true
        fi
        echo "Game Mode enabled."
    elif command -v powerprofilesctl >/dev/null 2>&1; then
        echo ">>> Switching power profile to performance..."
        powerprofilesctl set performance || true
        if command -v notify-send >/dev/null 2>&1; then
            notify-send -a "Butt Linux" -i input-gaming "Game Mode Active" "Power profile set to performance." || true
        fi
        echo "Game Mode enabled (performance)."
    else
        echo "No supported power/RGB control tool found (asusctl or powerprofilesctl)."
        exit 1
    fi

# Interactively switch GRUB boot menu resolution in /boot/grub2/user.cfg (no NVRAM/BIOS changes)
grub-res:
    #!/usr/bin/env bash
    set -euo pipefail

    GRUB_DIR="/boot/grub2"
    USER_CFG="${GRUB_DIR}/user.cfg"
    MARKER="/var/lib/butt-linux/grub-res-done"
    BEGIN_TAG="# BEGIN BUTT LINUX GRUB RES"
    END_TAG="# END BUTT LINUX GRUB RES"

    if [[ ! -d "${GRUB_DIR}" ]]; then
        echo "ERROR: ${GRUB_DIR} not found on this system."
        exit 1
    fi

    DETECTED_RES=""
    for status_file in /sys/class/drm/card*-eDP-*/status; do
        [[ -f "${status_file}" ]] || continue
        if [[ "$(cat "${status_file}" 2>/dev/null || true)" != "connected" ]]; then
            continue
        fi
        mode_file="$(dirname "${status_file}")/modes"
        [[ -f "${mode_file}" ]] || continue
        mode="$(head -n 1 "${mode_file}" 2>/dev/null || true)"
        if [[ "${mode}" =~ ^[0-9]{3,5}x[0-9]{3,5}$ ]]; then
            DETECTED_RES="${mode}"
            break
        fi
    done

    CURRENT_GFXMODE="default (not set)"
    if sudo test -f "${USER_CFG}"; then
        found=$(sudo grep -Eo '^[[:space:]]*set[[:space:]]+gfxmode=["'\'']?[^"'\''[:space:]]+["'\'']?' "${USER_CFG}" | tail -n 1 || true)
        if [[ -n "${found}" ]]; then
            CURRENT_GFXMODE="${found}"
        fi
    fi

    if [[ -n "${DETECTED_RES}" ]]; then
        NATIVE_TARGET="${DETECTED_RES},auto"
        NATIVE_LABEL="Native internal panel (${NATIVE_TARGET} — crisp, smaller text)"
    else
        NATIVE_TARGET="auto"
        NATIVE_LABEL="Auto-detect (auto)"
    fi

    echo "=========================================="
    echo "  Butt Linux -- GRUB Menu Resolution"
    echo "=========================================="
    echo "Current setting: ${CURRENT_GFXMODE}"
    echo ""
    echo "  1) ${NATIVE_LABEL}"
    echo "  2) 1280x800,auto  (larger, easy to read from bed)"
    echo "  3) 1024x768,auto  (extra-large text)"
    echo "  4) Cancel"
    echo ""
    read -r -p "Choose an option [1-4]: " CHOICE

    case "${CHOICE}" in
        1) TARGET_GFXMODE="${NATIVE_TARGET}" ;;
        2) TARGET_GFXMODE="1280x800,auto" ;;
        3) TARGET_GFXMODE="1024x768,auto" ;;
        4|*) echo "Cancelled -- GRUB resolution unchanged."; exit 0 ;;
    esac

    TMP_CFG=$(mktemp)
    trap 'rm -f "${TMP_CFG}"' EXIT

    if sudo test -f "${USER_CFG}"; then
        sudo awk -v b="${BEGIN_TAG}" -v e="${END_TAG}" '
            $0 == b { skip = 1; next }
            $0 == e { skip = 0; next }
            !skip { print }
        ' "${USER_CFG}" > "${TMP_CFG}"
        if [[ -s "${TMP_CFG}" ]]; then
            printf '\n' >> "${TMP_CFG}"
        fi
    fi

    cat <<EOF >> "${TMP_CFG}"
    ${BEGIN_TAG}
    insmod all_video
    insmod gfxterm
    if [ -f \$prefix/fonts/unicode.pf2 ]; then
      loadfont \$prefix/fonts/unicode.pf2
    fi
    set gfxmode=${TARGET_GFXMODE}
    set gfxpayload=keep
    terminal_output gfxterm
    ${END_TAG}
    EOF

    sudo install -m 0644 "${TMP_CFG}" "${USER_CFG}"
    sudo mkdir -p "$(dirname "${MARKER}")"
    sudo touch "${MARKER}"

    echo ""
    echo "Updated ${USER_CFG} to gfxmode=${TARGET_GFXMODE}."
    echo "You will see the new GRUB resolution on your next reboot."

# Print the calico cat-butt ANSI logo and a quick 1-line status summary
meow:
    #!/usr/bin/env bash
    set -euo pipefail
    if [[ -f /usr/share/butt-linux/fastfetch-logos/butt-linux ]]; then
        cat /usr/share/butt-linux/fastfetch-logos/butt-linux
        echo ""
    fi
    EDITION="Butt Linux"
    if [[ -f /etc/systemd/journald.conf.d/00-butt-linux-volatile.conf ]]; then
        EDITION="Butt Linux (ThinkPad USB)"
    elif command -v asusctl >/dev/null 2>&1; then
        EDITION="Butt Linux (ASUS ROG SSD)"
    fi
    KERNEL=$(uname -r)
    UPTIME=$(uptime -p 2>/dev/null || echo "up")
    echo "meow. ${EDITION} | kernel ${KERNEL} | ${UPTIME}"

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
