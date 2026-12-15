# Dotfiles

Personal config files for macOS. See [CLAUDE.md](CLAUDE.md) for full new-laptop setup instructions.

## Contents

| File/Directory | Description |
|----------------|-------------|
| `Brewfile` | All formulae, casks, and VS Code extensions — restored with `brew bundle` |
| `claude/` | `terminal-setup-prompt.md` — prompt for Claude Code to set up Terminal.app with Snazzy, Fira Code Nerd Font, Starship and a matching status line |
| `Ghostty/` | Terminal emulator |
| `nvim/` | Neovim — Packer, LSP (Mason), Telescope, Treesitter, nvim-tree |
| `nvm/` | `default-packages` — npm globals auto-installed on every `nvm install` (e.g. socket.dev CLI) |
| `zsh/` | Shell — Oh-My-Zsh, Homebrew, nvm, asdf, Starship |

## Install

```bash
git clone https://github.com/marioestradaf/dots.git ~/dots
cd ~/dots
bash install.sh
```

`install.sh` symlinks every config to its expected location under `$HOME`.

## Secrets

Tokens and credentials are **not** stored here. After running `install.sh`:

```bash
cp ~/dots/zsh/.secrets.zsh.example ~/.secrets.zsh
# edit ~/.secrets.zsh and fill in GITHUB_TOKEN, SIDEKIQ_PRO_TOKEN, etc.
```

## Neovim

Cyberpunk-inspired start screen.

<img width="600" alt="neovim dashboard" src="https://github.com/marioestradaf/dots/assets/2767513/4e7bec38-6be2-4dfc-bd57-3e1e26315bf8">
