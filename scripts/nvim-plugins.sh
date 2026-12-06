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
#       Runs Neovim headless: first start on a new machine (lazy.nvim is
#       cloned, every plugin installed at its locked commit), a move to
#       the lockfile on a machine that has plugins already (a few passes,
#       with the tracked lockfile put back after each: lazy.nvim rewrites
#       it from the installed plugins when it installs a missing one, see
#       the note in nvim_plugins_restore). install.sh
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

    local state log tracked pass=0 max_passes=5 started=$SECONDS left pid ticks
    local drift="" rewritten=false timed_out=false
    state="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
    log="$state/nvim-restore.log"
    mkdir -p "$state"
    : > "$log"

    # What the lockfile says now is what this run restores to, so keep it
    # aside. lazy.nvim cannot be left to read it from the file: whenever
    # it installs a missing plugin at startup it then rewrites the lockfile
    # from whatever is installed, before `restore` runs, and the restore
    # then moves nothing (it happened on the first machine this ran on:
    # the plugins stayed on the old AstroNvim and the tracked file was
    # overwritten with their commits). After every pass the kept content
    # goes back.
    #
    # One pass is not always enough either. The first installs what is
    # missing, the next can restore, and a new AstroNvim major then brings
    # its own plugin list, with more to install. So: until the plugins are
    # where the lockfile says and lazy.nvim has left the file alone, a few
    # times at most, inside the one time limit.
    tracked="$(mktemp)"
    cp "$NVIM_LOCKFILE" "$tracked"
    while [[ $pass -lt $max_passes ]]; do
        pass=$((pass + 1))
        left=$((timeout - (SECONDS - started)))
        if [[ $left -le 0 ]]; then
            timed_out=true
            break
        fi
        echo "== pass $pass ==" >> "$log"
        # lazy.nvim's own report is a line per git step: kept in the log,
        # and summed up below from what is on disk afterwards.
        nvim --headless "+Lazy! restore" +qa >>"$log" 2>&1 </dev/null &
        pid=$!
        ticks=0
        while kill -0 "$pid" 2>/dev/null && [[ $ticks -lt $((left * 5)) ]]; do
            sleep 0.2
            ticks=$((ticks + 1))
        done
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
            timed_out=true
        fi
        wait "$pid" 2>/dev/null || true
        rewritten=false
        if ! cmp -s "$tracked" "$NVIM_LOCKFILE"; then
            cat "$tracked" > "$NVIM_LOCKFILE"
            rewritten=true
        fi
        [[ "$timed_out" == true ]] && break
        drift="$(nvim_plugins_drift)"
        if [[ -z "$drift" && "$rewritten" == false ]]; then
            break
        fi
    done
    rm -f "$tracked"

    if [[ "$timed_out" == true ]]; then
        echo "  Neovim plugins: still installing after ${timeout}s, stopped; the rest install when Neovim is next opened (log: $log)" >&2
        return 0
    fi
    local total
    drift="$(nvim_plugins_drift)"
    total=$(jq -r 'length' "$NVIM_LOCKFILE" 2>/dev/null || echo "?")
    if [[ -z "$drift" ]]; then
        echo "  Neovim plugins: all $total at the commits in lazy-lock.json"
    else
        echo "  Neovim plugins: $(grep -c . <<< "$drift") of $total are not at their locked commit after $pass passes (log: $log):" >&2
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
