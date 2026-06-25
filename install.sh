#!/usr/bin/env bash
set -euo pipefail

DOTFILES="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# ── Helpers ───────────────────────────────────────────────────────────────────
link() {
  local src="$DOTFILES/$1"
  local dst="$HOME/$2"
  mkdir -p "$(dirname "$dst")"
  ln -sf "$src" "$dst"
  echo "  linked $dst"
}

clone_if_missing() {
  local repo="$1"
  local dst="$2"
  if [[ ! -d "$dst" ]]; then
    git clone "$repo" "$dst"
    echo "  cloned $dst"
  else
    echo "  already exists $dst"
  fi
}

# ── OS detection ──────────────────────────────────────────────────────────────
IS_MAC=false
IS_FEDORA=false
case "$(uname -s)" in
  Darwin) IS_MAC=true ;;
  Linux)
    if [[ -f /etc/os-release ]] && grep -qi '^ID=fedora' /etc/os-release; then
      IS_FEDORA=true
    fi
    ;;
esac

# Homebrew (macOS only) — load into this session and install if missing.
load_brew() {
  if [[ -x /opt/homebrew/bin/brew ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  elif [[ -x /usr/local/bin/brew ]]; then
    eval "$(/usr/local/bin/brew shellenv)"
  fi
}

ensure_brew() {
  load_brew
  if command -v brew >/dev/null 2>&1; then
    echo "  brew already installed"
    return
  fi
  echo "  installing Homebrew"
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  load_brew
}

# ── Packages ──────────────────────────────────────────────────────────────────
echo "==> Packages"
if $IS_MAC; then
  xcode-select --install 2>/dev/null || true
  ensure_brew
  brew bundle --file="$DOTFILES/Brewfile"

elif $IS_FEDORA; then
  echo "  Fedora: native dnf + COPR + flatpak"
  sudo dnf install -y \
    git curl file \
    neovim \
    gh \
    flatpak \
    dnf-plugins-core

  # tree-sitter CLI is optional — nvim-treesitter compiles parsers without it.
  sudo dnf install -y tree-sitter-cli 2>/dev/null \
    || echo "  tree-sitter-cli not packaged for this release — skipped (optional)"

  # starship is not in the Fedora repos; install from the maintained COPR.
  sudo dnf copr enable -y atim/starship
  sudo dnf install -y starship

  # Runtime managers — not in the Fedora repos; install via git clone.
  # nvm is shell-based; asdf here is the classic shell version (the .zshrc
  # sources ~/.asdf/asdf.sh when present). For asdf 0.16+, install its Go
  # binary from GitHub releases instead.
  clone_if_missing "https://github.com/nvm-sh/nvm.git" "$HOME/.nvm"
  clone_if_missing "https://github.com/asdf-vm/asdf.git" "$HOME/.asdf"

  # GUI apps (the macOS casks) come from Flathub on Fedora.
  echo "==> Flatpak apps"
  flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  for app in md.obsidian.Obsidian com.visualstudio.code; do
    flatpak install -y --noninteractive flathub "$app" || echo "  skipped $app"
  done
  echo "  NOTE: Ghostty and FiraCode Nerd Font aren't on Flathub — install"
  echo "        Ghostty from its COPR/distro package and the font manually."

else
  echo "  unsupported OS — only macOS and Fedora are handled; skipping packages"
fi

# ── Node default packages ─────────────────────────────────────────────────────
echo "==> Node default packages"
mkdir -p "$HOME/.nvm"
# Installed by nvm on every `nvm install` (e.g. the socket.dev wrapper used by
# the npm/npx aliases in .zshrc). nvm reads $NVM_DIR/default-packages.
link "nvm/default-packages" ".nvm/default-packages"

# ── Shell ────────────────────────────────────────────────────────────────────
echo "==> Oh My Zsh"
clone_if_missing "https://github.com/ohmyzsh/ohmyzsh.git" "$HOME/.oh-my-zsh"

echo "==> Zsh plugins"
ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.oh-my-zsh/custom}"
clone_if_missing "https://github.com/zsh-users/zsh-autosuggestions" "$ZSH_CUSTOM/plugins/zsh-autosuggestions"
clone_if_missing "https://github.com/zsh-users/zsh-syntax-highlighting" "$ZSH_CUSTOM/plugins/zsh-syntax-highlighting"

# ── Symlinks ─────────────────────────────────────────────────────────────────
echo "==> Shell"
link "zsh/.zshrc" ".zshrc"

echo "==> Ghostty"
link "ghostty/config" ".config/ghostty/config"

echo "==> Starship"
link "starship/starship.toml" ".config/starship.toml"

echo "==> Neovim"
link "nvim" ".config/nvim"

echo ""
echo "Done. Manual steps still required — see CLAUDE.md."
echo "Next: install Node, e.g.  nvm install --lts"
