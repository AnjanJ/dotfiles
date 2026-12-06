#!/usr/bin/env bash
# Neovim plugins at the commits .config/nvim/lazy-lock.json names.
#
# The lockfile is lazy.nvim's record of the commit every plugin is at. It
# is tracked, so every machine can hold the same ones: lazy.nvim installs
# a missing plugin at its locked commit, and `:Lazy restore` moves the
# installed ones there. AstroNvim's own snapshot pins only the plugins
# AstroNvim ships; the lockfile also covers the ones this config adds.
#
#   nvim-plugins.sh restore [--timeout <seconds>]
#       Runs Neovim headless once: first start on a new machine (lazy.nvim
#       is cloned, every plugin installed at its locked commit), a move to
#       the lockfile on a machine that has plugins already. install.sh
#       runs it, and update.sh and `dotfiles sync` after a pull that
#       changed the lockfile. Needs the network. The run is cut off after
#       the timeout (300s by default) and whatever is still missing
#       installs when Neovim is next opened. Never fails its caller.
#       DOTFILES_NO_NVIM_PLUGINS=1 skips it (the test suites set that).
#   nvim-plugins.sh drift
#       One line per plugin whose installed commit is not the locked one
#       ("<name> missing" or "<name> <installed> != <locked>"). Nothing
#       when they all match. `dotfiles health` uses it.
#
# The lockfile changes when plugins are updated in Neovim (:Lazy update).
# Do that on one machine and commit the file; the others follow it.
#
# Bash 3.2 compatible: install.sh runs it.

NVIM_LOCKFILE="${DOTFILES_DIR:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}/.config/nvim/lazy-lock.json"

# Where lazy.nvim keeps plugins: stdpath("data")/lazy
_nvim_lazy_root() {
    echo "${XDG_DATA_HOME:-$HOME/.local/share}/${NVIM_APPNAME:-nvim}/lazy"
}

nvim_plugins_drift() {
    local root name locked have
    root="$(_nvim_lazy_root)"
    [[ -f "$NVIM_LOCKFILE" ]] || return 0
    command -v jq >/dev/null 2>&1 || return 0
    while IFS=$'\t' read -r name locked; do
        [[ -n "$name" ]] || continue
        if [[ ! -d "$root/$name" ]]; then
            echo "$name missing"
            continue
        fi
        have=$(git -C "$root/$name" rev-parse HEAD 2>/dev/null || echo "unknown")
        [[ "$have" == "$locked" ]] || echo "$name ${have:0:7} != ${locked:0:7}"
    done < <(jq -r 'to_entries[] | select(.value.commit != null) | "\(.key)\t\(.value.commit)"' "$NVIM_LOCKFILE" 2>/dev/null)
}

nvim_plugins_restore() {
    local timeout=300
    if [[ "${1:-}" == "--timeout" && "${2:-}" =~ ^[0-9]+$ ]]; then
        timeout="$2"
    fi
    [[ -z "${DOTFILES_NO_NVIM_PLUGINS:-}" ]] || return 0
    command -v nvim >/dev/null 2>&1 || return 0
    [[ -f "$NVIM_LOCKFILE" ]] || return 0
    # Only the config this repo links: a machine with its own ~/.config/nvim
    # is not this script's to change.
    if [[ "$(readlink "$HOME/.config/${NVIM_APPNAME:-nvim}" 2>/dev/null)" != "$(dirname "$NVIM_LOCKFILE")" ]]; then
        return 0
    fi

    local state log pid ticks=0
    state="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
    log="$state/nvim-restore.log"
    mkdir -p "$state"
    # lazy.nvim's own report is a line per git step: kept in the log, and
    # summed up below from what is on disk afterwards.
    nvim --headless "+Lazy! restore" +qa >"$log" 2>&1 </dev/null &
    pid=$!
    while kill -0 "$pid" 2>/dev/null && [[ $ticks -lt $((timeout * 5)) ]]; do
        sleep 0.2
        ticks=$((ticks + 1))
    done
    if kill -0 "$pid" 2>/dev/null; then
        kill "$pid" 2>/dev/null || true
        wait "$pid" 2>/dev/null || true
        echo "  Neovim plugins: still installing after ${timeout}s, stopped; the rest install when Neovim is next opened (log: $log)" >&2
        return 0
    fi
    wait "$pid" 2>/dev/null || true

    local drift total
    drift="$(nvim_plugins_drift)"
    total=$(jq -r 'length' "$NVIM_LOCKFILE" 2>/dev/null || echo "?")
    if [[ -z "$drift" ]]; then
        echo "  Neovim plugins: all $total at the commits in lazy-lock.json"
    else
        echo "  Neovim plugins: $(grep -c . <<< "$drift") of $total are not at their locked commit (log: $log):" >&2
        # shellcheck disable=SC2001  # one prefix per line
        sed 's/^/    /' <<< "$drift" >&2
        echo "  Open Neovim and run :Lazy restore" >&2
    fi
    return 0
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    set -euo pipefail
    case "${1:-}" in
        restore) shift; nvim_plugins_restore "$@" ;;
        drift) nvim_plugins_drift ;;
        *)
            echo "Usage: nvim-plugins.sh restore [--timeout <seconds>] | drift" >&2
            exit 1
            ;;
    esac
fi
