#!/usr/bin/env bash
#
# amber-phosphor.sh — Amber CRT terminal setup
# --------------------------------------------
# Turns a plain Linux terminal into a warm amber-phosphor CRT:
#   1. Retro fonts: VT323, Glass TTY VT220, Terminus
#   2. cool-retro-term (optional real CRT emulator: glow, scanlines, curvature)
#   3. An "Amber Phosphor" gnome-terminal profile (amber-on-black + transparency)
#   4. An amber two-line bash prompt (hostname, clock, git branch, error highlighting)
#
# Font selection:
#   - Run in a terminal  -> interactive menu lets you pick the profile font.
#   - Non-interactive    -> set TERM_FONT, e.g.  TERM_FONT="Terminus (TTF) 15" bash amber-phosphor.sh
#   - Neither            -> defaults to Terminus 15.
#
# Safe to re-run. Backs up ~/.bashrc and the gnome-terminal dconf tree first.
# Portable across apt / dnf / pacman / zypper based distros.
#
# Usage:  bash amber-phosphor.sh
set -uo pipefail

# ── pretty output ────────────────────────────────────────────
A='\033[1;38;2;255;205;80m'; D='\033[2;38;2;255;176;0m'; R='\033[0m'
say()  { printf "${A}▸ %s${R}\n" "$*"; }
info() { printf "${D}  %s${R}\n" "$*"; }
warn() { printf "\033[1;38;2;255;90;31m! %s${R}\n" "$*"; }

TS=$(date +%Y%m%d-%H%M%S)

# ── 1. backups ───────────────────────────────────────────────
say "Backing up existing config"
[ -f "$HOME/.bashrc" ] && cp "$HOME/.bashrc" "$HOME/.bashrc.bak-$TS" && info "~/.bashrc -> ~/.bashrc.bak-$TS"
if command -v dconf >/dev/null 2>&1; then
  dconf dump /org/gnome/terminal/ > "$HOME/gnome-terminal-dconf.bak-$TS" 2>/dev/null && \
    info "gnome-terminal dconf -> ~/gnome-terminal-dconf.bak-$TS"
fi

# ── 2. retro fonts ───────────────────────────────────────────
say "Installing retro fonts"
FONT_DIR="$HOME/.local/share/fonts"
mkdir -p "$FONT_DIR"

dl_font() {  # name  url  outfile
  local name="$1" url="$2" out="$FONT_DIR/$3"
  if [ -f "$out" ]; then info "$name already present"; return; fi
  if   command -v curl >/dev/null 2>&1; then curl -fsSL "$url" -o "$out"
  elif command -v wget >/dev/null 2>&1; then wget -q "$url" -O "$out"
  else warn "no curl/wget — skipping $name"; return; fi
  [ -s "$out" ] && info "$name installed" || { warn "$name download failed"; rm -f "$out"; }
}

# Downloaded TTFs (stable family names across all distros)
dl_font "VT323"           "https://github.com/google/fonts/raw/main/ofl/vt323/VT323-Regular.ttf" "VT323-Regular.ttf"
dl_font "Glass TTY VT220" "https://github.com/svofski/glasstty/raw/master/Glass_TTY_VT220.ttf"   "Glass_TTY_VT220.ttf"

# Terminus comes from the distro (family name resolved dynamically later)
if ! fc-list 2>/dev/null | grep -qi terminus; then
  if   command -v apt-get >/dev/null 2>&1; then sudo apt-get install -y fonts-terminus
  elif command -v dnf     >/dev/null 2>&1; then sudo dnf install -y terminus-fonts
  elif command -v pacman  >/dev/null 2>&1; then sudo pacman -S --needed --noconfirm terminus-font
  elif command -v zypper  >/dev/null 2>&1; then sudo zypper install -y terminus-bitmap-fonts
  else warn "Install Terminus manually for that option"; fi
fi
command -v fc-cache >/dev/null 2>&1 && fc-cache -f "$FONT_DIR" >/dev/null 2>&1

# ── 3. cool-retro-term (optional) ────────────────────────────
if [ "${SKIP_CRT:-0}" = "1" ]; then
  info "SKIP_CRT=1 — skipping cool-retro-term"
else
  say "Installing cool-retro-term (optional CRT emulator)"
  if command -v cool-retro-term >/dev/null 2>&1; then
    info "Already installed, skipping"
  else
    if   command -v apt-get >/dev/null 2>&1; then sudo apt-get update -qq && sudo apt-get install -y cool-retro-term
    elif command -v dnf     >/dev/null 2>&1; then sudo dnf install -y cool-retro-term
    elif command -v pacman  >/dev/null 2>&1; then sudo pacman -S --needed --noconfirm cool-retro-term
    elif command -v zypper  >/dev/null 2>&1; then sudo zypper install -y cool-retro-term
    else warn "Unknown package manager — install cool-retro-term manually"; fi
    command -v cool-retro-term >/dev/null 2>&1 && info "cool-retro-term installed" || warn "cool-retro-term not installed"
  fi
fi

# ── 4. gnome-terminal "Amber Phosphor" profile ───────────────
if command -v dconf >/dev/null 2>&1 && command -v gnome-terminal >/dev/null 2>&1; then
  say "Configuring gnome-terminal 'Amber Phosphor' profile"
  BASE=/org/gnome/terminal/legacy/profiles:

  # Terminus family name differs by distro (e.g. "Terminus (TTF)" or "xos4 Terminus")
  resolve_terminus() {
    local fam
    fam=$(fc-list : family 2>/dev/null | tr ',' '\n' | grep -i terminus | grep -i ttf | head -1)
    [ -z "$fam" ] && fam=$(fc-list : family 2>/dev/null | tr ',' '\n' | grep -i terminus | head -1)
    printf '%s' "${fam:-Terminus (TTF)}"
  }

  # ── choose the profile font ─────────────────────────────────
  DEFAULT_FONT="$(resolve_terminus) 15"
  if [ -n "${TERM_FONT:-}" ]; then
    CHOSEN_FONT="$TERM_FONT"
    info "Using font from \$TERM_FONT: $CHOSEN_FONT"
  elif [ -t 0 ]; then
    echo
    say "Choose a terminal font:"
    info "1) Terminus 15         — crisp Linux-console bitmap (default)"
    info "2) VT323 18            — VT100 era, thin & tall"
    info "3) Glass TTY VT220 14  — classic amber DEC terminal"
    printf "${A}  Choose 1-3 [1]: ${R}"
    read -r choice
    case "${choice:-1}" in
      1) CHOSEN_FONT="$DEFAULT_FONT" ;;
      2) CHOSEN_FONT="VT323 18" ;;
      3) CHOSEN_FONT="Glass TTY VT220 14" ;;
      *) warn "Invalid choice — defaulting to Terminus 15"; CHOSEN_FONT="$DEFAULT_FONT" ;;
    esac
    info "Selected: $CHOSEN_FONT"
  else
    CHOSEN_FONT="$DEFAULT_FONT"
    info "Non-interactive — defaulting to $CHOSEN_FONT (set TERM_FONT to override)"
  fi

  find_profile_by_name() {
    local u
    for u in $(dconf list $BASE/ 2>/dev/null | grep '^:' | tr -d ':/'); do
      [ "$(dconf read $BASE/:$u/visible-name 2>/dev/null)" = "'Amber Phosphor'" ] && { printf '%s' "$u"; return 0; }
    done
    return 1
  }

  # reuse existing Amber Phosphor profile if present, else mint a new UUID
  P=$(find_profile_by_name) || P=""
  if [ -z "$P" ]; then
    if command -v uuidgen >/dev/null 2>&1; then P=$(uuidgen)
    else P=$(cat /proc/sys/kernel/random/uuid); fi
    info "Created new profile $P"
  else
    info "Reusing existing profile $P"
  fi

  PB="$BASE/:$P"
  dconf write $PB/visible-name            "'Amber Phosphor'"
  dconf write $PB/use-theme-colors        "false"
  dconf write $PB/foreground-color        "'#FFB000'"
  dconf write $PB/background-color         "'#000000'"
  dconf write $PB/bold-color-same-as-fg   "true"
  dconf write $PB/bold-is-bright          "true"
  dconf write $PB/cursor-colors-set       "true"
  dconf write $PB/cursor-background-color "'#FFC733'"
  dconf write $PB/cursor-foreground-color "'#000000'"
  dconf write $PB/cursor-shape            "'block'"
  dconf write $PB/cursor-blink-mode       "'on'"
  dconf write $PB/use-system-font         "false"
  dconf write $PB/font                    "'$CHOSEN_FONT'"
  dconf write $PB/audible-bell            "false"
  dconf write $PB/scrollbar-policy        "'never'"
  dconf write $PB/use-transparent-background    "true"
  dconf write $PB/background-transparency-percent "25"
  dconf write $PB/palette "['#1A1200', '#FF5A1F', '#FFB000', '#FFC733', '#CC8800', '#FFAA22', '#FFCC66', '#FFD494', '#3A2A00', '#FF7A3A', '#FFC24D', '#FFD866', '#E0A020', '#FFBB55', '#FFDD99', '#FFF0D0']"

  # ensure it's in the profile list (once) and is the default
  cur=$(dconf read $BASE/list 2>/dev/null)
  if [ -z "$cur" ] || [ "$cur" = "@as []" ]; then
    dconf write $BASE/list "['$P']"
  elif ! printf '%s' "$cur" | grep -q "$P"; then
    dconf write $BASE/list "${cur%]}, '$P']"
  fi
  dconf write $BASE/default "'$P'"
  info "Set 'Amber Phosphor' as default profile (other profiles left intact)"
else
  info "gnome-terminal/dconf not found — skipping terminal profile (cool-retro-term still works)"
fi

# ── 5. amber bash prompt ─────────────────────────────────────
say "Installing amber bash prompt into ~/.bashrc"
# remove any previous block so re-runs don't stack
if [ -f "$HOME/.bashrc" ]; then
  sed -i '/# >>> amber-phosphor prompt >>>/,/# <<< amber-phosphor prompt <<</d' "$HOME/.bashrc"
fi
cat >> "$HOME/.bashrc" <<'PROMPT_EOF'
# >>> amber-phosphor prompt >>>
# Amber two-line CRT prompt. Delete from this line to the matching
# "<<< amber-phosphor prompt <<<" line to revert.
case $- in
  *i*)  # interactive shells only
    __ap_amber='\[\e[38;2;255;176;0m\]'        # base amber
    __ap_bright='\[\e[1;38;2;255;205;80m\]'    # bright amber (bold)
    __ap_dim='\[\e[2;38;2;255;176;0m\]'        # dim amber (frame)
    __ap_err='\[\e[1;38;2;255;90;31m\]'        # orange-red (errors)
    __ap_rst='\[\e[0m\]'

    __ap_git() {
      local b
      b=$(git symbolic-ref --short HEAD 2>/dev/null) || \
        b=$(git rev-parse --short HEAD 2>/dev/null) || return
      local d=""
      git diff --quiet --ignore-submodules HEAD 2>/dev/null || d="*"
      printf ' <git:%s%s>' "$b" "$d"
    }

    __ap_prompt() {
      local ec=$?
      local g; g=$(__ap_git)
      local mc="$__ap_amber"
      [ "$ec" -ne 0 ] && mc="$__ap_err"
      PS1="${__ap_dim}┌─${__ap_rst}${__ap_bright}[ $(hostname -s | tr '[:lower:]' '[:upper:]') · \t ]${__ap_rst}${__ap_amber}─[ \u ]─[ \w ]${__ap_dim}${g}${__ap_rst}\n${__ap_dim}└─${mc}\$ ${__ap_rst}"
    }
    PROMPT_COMMAND=__ap_prompt
    ;;
esac
# <<< amber-phosphor prompt <<<
PROMPT_EOF

if bash -n "$HOME/.bashrc" 2>/dev/null; then
  info "~/.bashrc syntax OK"
else
  warn "~/.bashrc syntax check FAILED — restore from ~/.bashrc.bak-$TS"
fi

# ── done ─────────────────────────────────────────────────────
echo
say "Amber Phosphor setup complete."
info "Open a NEW terminal window (Ctrl+Shift+N) to see it, or run: source ~/.bashrc"
info "For the full CRT experience: launch  cool-retro-term  and pick the 'Default Amber' profile."
