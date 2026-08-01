#!/usr/bin/env bash
#
# install_dev_tools.sh
#
# Automatically installs Docker, Docker Compose, Python (>= 3.9) and Django
# on Ubuntu/Debian systems. Skips installation for any tool that is already
# present, so the script is safe to run multiple times.

set -euo pipefail

PYTHON_MIN_VERSION="3.9"

log() {
    echo -e "\n>>> $1"
}

require_apt_update() {
    if [ "${APT_UPDATED:-0}" -eq 0 ]; then
        log "Updating apt package index..."
        sudo apt-get update -y
        APT_UPDATED=1
    fi
}
APT_UPDATED=0

version_ge() {
    # Returns 0 (true) if $1 >= $2
    [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]
}

install_docker() {
    if command -v docker &>/dev/null; then
        log "Docker is already installed: $(docker --version)"
        return
    fi

    log "Installing Docker..."
    require_apt_update
    sudo apt-get install -y ca-certificates curl gnupg
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg

    # shellcheck disable=SC1091
    echo \
        "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/ubuntu $(. /etc/os-release && echo "$VERSION_CODENAME") stable" |
        sudo tee /etc/apt/sources.list.d/docker.list >/dev/null

    sudo apt-get update -y
    sudo apt-get install -y docker-ce docker-ce-cli containerd.io

    log "Docker installed: $(docker --version)"
}

install_docker_compose() {
    if docker compose version &>/dev/null || command -v docker-compose &>/dev/null; then
        log "Docker Compose is already installed."
        return
    fi

    log "Installing Docker Compose plugin..."
    require_apt_update
    sudo apt-get install -y docker-compose-plugin

    log "Docker Compose installed."
}

# Resolved by install_python() to whichever interpreter satisfies
# PYTHON_MIN_VERSION, so the rest of the script never hardcodes "python3"
# (which apt may resolve to an older default, e.g. 3.8 on Ubuntu 20.04).
PYTHON_BIN=""

install_python() {
    if command -v python3 &>/dev/null; then
        current_version="$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
        if version_ge "$current_version" "$PYTHON_MIN_VERSION"; then
            log "Python $current_version is already installed (>= $PYTHON_MIN_VERSION)."
            PYTHON_BIN="python3"
            return
        fi
        log "Python $current_version found, but $PYTHON_MIN_VERSION or newer is required."
    else
        log "Python 3 not found."
    fi

    # Installing the generic "python3" package is not enough: on some
    # distros (e.g. Ubuntu 20.04) it resolves to Python 3.8, which is below
    # PYTHON_MIN_VERSION. Install the specific 3.9 package instead.
    local target="python${PYTHON_MIN_VERSION}"
    log "Installing $target explicitly to guarantee >= $PYTHON_MIN_VERSION..."
    require_apt_update

    if ! apt-cache show "$target" &>/dev/null; then
        log "$target is not available in the configured repositories."
        log "Adding the deadsnakes PPA to get a supported Python build..."
        sudo apt-get install -y software-properties-common
        sudo add-apt-repository -y ppa:deadsnakes/ppa
        sudo apt-get update -y
    fi

    sudo apt-get install -y "$target" "${target}-venv" "${target}-distutils"
    PYTHON_BIN="$target"

    installed_version="$("$PYTHON_BIN" -c 'import sys; print("%d.%d" % sys.version_info[:2])')"
    if ! version_ge "$installed_version" "$PYTHON_MIN_VERSION"; then
        echo "ERROR: installed $PYTHON_BIN reports version $installed_version, expected >= $PYTHON_MIN_VERSION" >&2
        exit 1
    fi

    log "Python installed: $("$PYTHON_BIN" --version)"
}

install_django() {
    if ! "$PYTHON_BIN" -m pip --version &>/dev/null; then
        log "Installing pip for $PYTHON_BIN..."
        require_apt_update
        sudo apt-get install -y python3-pip
        "$PYTHON_BIN" -m ensurepip --upgrade
    fi

    if "$PYTHON_BIN" -c "import django" &>/dev/null; then
        log "Django is already installed: $("$PYTHON_BIN" -c 'import django; print(django.get_version())')"
        return
    fi

    log "Installing Django..."
    "$PYTHON_BIN" -m pip install --user django

    log "Django installed: $("$PYTHON_BIN" -c 'import django; print(django.get_version())')"
}

main() {
    install_docker
    install_docker_compose
    install_python
    install_django

    log "All tools are installed and up to date."
}

main "$@"
