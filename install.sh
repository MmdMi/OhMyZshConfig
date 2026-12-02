#!/usr/bin/env bash
#
# Personal Oh My Zsh setup: installs zsh + Oh My Zsh + custom plugins
# and copies this repo's .zshrc into $HOME. Safe to re-run.

set -euo pipefail

# ---------------------------------------------------------------------------
# Config (edit here)
# ---------------------------------------------------------------------------
PACKAGES=(git wget curl zsh)

# Custom plugins cloned into $ZSH_CUSTOM/plugins.
# Remember to also list them in plugins=(...) inside .zshrc.
declare -A PLUGINS=(
  [zsh-autosuggestions]="https://github.com/zsh-users/zsh-autosuggestions"
  [zsh-syntax-highlighting]="https://github.com/zsh-users/zsh-syntax-highlighting"
)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ZSH_DIR="$HOME/.oh-my-zsh"
ZSH_CUSTOM="${ZSH_CUSTOM:-$ZSH_DIR/custom}"
OMZ_INSTALL_URL="https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh"

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
YELLOW='\033[1;33m'
NC='\033[0m'

info() { printf "${CYAN}==> %s${NC}\n" "$*"; }
ok()   { printf "${GREEN}  ✓ %s${NC}\n" "$*"; }
warn() { printf "${YELLOW}  ! %s${NC}\n" "$*"; }
die()  { printf "${RED}  ✗ %s${NC}\n" "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# Steps
# ---------------------------------------------------------------------------
install_packages() {
  info "Installing packages: ${PACKAGES[*]}"
  command -v apt-get >/dev/null || die "apt-get not found (this script targets Debian/Ubuntu)."
  sudo apt-get update -qq
  sudo apt-get install -y "${PACKAGES[@]}"
  ok "Packages installed"
}

install_ohmyzsh() {
  info "Installing Oh My Zsh"
  if [[ -d "$ZSH_DIR" ]]; then
    ok "Already installed at $ZSH_DIR"
    return
  fi
  # RUNZSH=no: don't launch zsh (would halt this script)
  # CHSH=no:   we handle the default shell ourselves
  # KEEP_ZSHRC=yes: we install our own .zshrc afterwards
  RUNZSH=no CHSH=no KEEP_ZSHRC=yes \
    sh -c "$(wget -qO- "$OMZ_INSTALL_URL")" "" --unattended
  ok "Oh My Zsh installed"
}

install_plugins() {
  info "Installing custom plugins"
  local name dest
  for name in "${!PLUGINS[@]}"; do
    dest="$ZSH_CUSTOM/plugins/$name"
    if [[ -d "$dest" ]]; then
      ok "$name (already present)"
    else
      git clone --depth=1 --quiet "${PLUGINS[$name]}" "$dest"
      ok "$name"
    fi
  done
}

install_zshrc() {
  info "Installing .zshrc"
  local src="$SCRIPT_DIR/.zshrc" dest="$HOME/.zshrc"
  [[ -f "$src" ]] || die "Missing $src"

  if [[ -f "$dest" ]]; then
    if cmp -s "$src" "$dest"; then
      ok "~/.zshrc already up to date"
      return
    fi
    local backup="$dest.bak.$(date +%Y%m%d%H%M%S)"
    cp "$dest" "$backup"
    warn "Existing ~/.zshrc backed up to $backup"
  fi
  cp "$src" "$dest"
  ok "~/.zshrc installed"
}

set_default_shell() {
  info "Setting zsh as default shell"
  local zsh_path
  zsh_path="$(command -v zsh)"
  if [[ "$(basename "${SHELL:-}")" == "zsh" ]]; then
    ok "Already the default shell"
    return
  fi
  if chsh -s "$zsh_path"; then
    ok "Default shell set to $zsh_path (takes effect on next login)"
  else
    warn "Could not change shell; run manually: chsh -s $zsh_path"
  fi
}

# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------
main() {
  clear
  install_packages
  install_ohmyzsh
  install_plugins
  install_zshrc
  set_default_shell

  printf "\n${GREEN}Finished!${NC}\n"
  printf "${YELLOW}Run 'exec zsh' (or restart your terminal) to apply changes.${NC}\n"
}

main "$@"
