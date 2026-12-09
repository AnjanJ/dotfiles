#!/bin/bash
# Claude Code status line: directory | branch | model | context used.
#
# Colours come from the active theme: `dotfiles theme` renders
# themes/_templates/claude-statusline.sh.tpl into the state directory, and
# this sources it. Without a rendered theme the line is printed uncoloured.

input=$(cat)

# --- Colours from the rendered theme ---
STATUSLINE_DIR_RGB="" STATUSLINE_BRANCH_RGB="" STATUSLINE_MODEL_RGB=""
STATUSLINE_CONTEXT_RGB="" STATUSLINE_SEPARATOR_RGB=""
theme_colours="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}/current/theme/claude-statusline.sh"
# shellcheck source=/dev/null  # generated per machine by dotfiles theme
[ -f "$theme_colours" ] && . "$theme_colours"

# "r,g,b" → 24-bit foreground escape; empty in, empty out.
rgb_fg() { [ -n "$1" ] && printf '\033[38;2;%sm' "${1//,/;}"; }
CYAN=$(rgb_fg "$STATUSLINE_DIR_RGB")
PURPLE=$(rgb_fg "$STATUSLINE_BRANCH_RGB")
YELLOW=$(rgb_fg "$STATUSLINE_MODEL_RGB")
GREEN=$(rgb_fg "$STATUSLINE_CONTEXT_RGB")
SEPARATOR=$(rgb_fg "$STATUSLINE_SEPARATOR_RGB")
RESET=""
[ -n "$CYAN$PURPLE$YELLOW$GREEN$SEPARATOR" ] && RESET=$'\033[0m'

# --- Directory (cyan) ---
current_dir=$(echo "$input" | jq -r '.workspace.current_dir // .cwd')
dir_display=$(basename "$current_dir")
[ "$current_dir" = "$HOME" ] && dir_display="~"

# --- Git branch (purple), skip optional locks for speed/safety ---
git_branch=""
if git -C "$current_dir" --no-optional-locks rev-parse --is-inside-work-tree &>/dev/null; then
  branch=$(git -C "$current_dir" --no-optional-locks branch --show-current 2>/dev/null)
  if [ -z "$branch" ]; then
    branch=$(git -C "$current_dir" --no-optional-locks rev-parse --short HEAD 2>/dev/null)
  fi
  [ -n "$branch" ] && git_branch="${branch}"
fi

# --- Model name (yellow) ---
model_name=$(echo "$input" | jq -r '.model.display_name // empty')

# The sketchybar usage item shows the weekly limit of the model in use, and
# only the status line is told which model that is. The latest render of any
# session wins, which is the session being worked in.
if [ -n "$model_name" ]; then
  model_state="${DOTFILES_STATE_DIR:-$HOME/.local/state/dotfiles}"
  mkdir -p "$model_state" && printf '%s\n' "$model_name" >"$model_state/claude-model"
fi

# --- Context / token usage (green) ---
used_pct=$(echo "$input" | jq -r '.context_window.used_percentage // empty')
context_display=""
if [ -n "$used_pct" ]; then
  context_display=$(printf '%.0f%% ctx' "$used_pct")

  # Hooks cannot see this number, so leave it for handoff-check.sh.
  session_id=$(echo "$input" | jq -r '.session_id // empty' | tr -cd 'A-Za-z0-9_-')
  if [ -n "$session_id" ]; then
    handoff_state="${TMPDIR:-/tmp}/claude-handoff"
    mkdir -p "$handoff_state" && printf '%.0f\n' "$used_pct" >"$handoff_state/$session_id.pct"
  fi
fi

# --- Assemble ---
parts=()
parts+=("${CYAN}${dir_display}${RESET}")
[ -n "$git_branch" ] && parts+=("${PURPLE} ${git_branch}${RESET}")
[ -n "$model_name" ] && parts+=("${YELLOW}${model_name}${RESET}")
[ -n "$context_display" ] && parts+=("${GREEN}${context_display}${RESET}")

out=""
for i in "${!parts[@]}"; do
  if [ "$i" -eq 0 ]; then
    out="${parts[$i]}"
  else
    out="${out} ${SEPARATOR}|${RESET} ${parts[$i]}"
  fi
done

printf '%s' "$out"
