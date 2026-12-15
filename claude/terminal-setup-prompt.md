Set up my macOS terminal so it's comfortable for day-to-day work with you, using the same look as my dotfiles (Ghostty `theme = Snazzy`, Fira Code Nerd Font, my Starship prompt). Do every step yourself; I don't want to install or configure anything by hand. Rules: keep the built-in Terminal.app (no new terminal apps, no Homebrew, no sudo), back up any file before you change it, and tell me if macOS asks me to allow something.

1. **Fira Code Nerd Font.** Download https://github.com/ryanoasis/nerd-fonts/releases/download/v3.4.0/FiraCode.zip to a new empty temp folder, unzip it, copy every `*.ttf` into `~/Library/Fonts/`, and check `FiraCodeNerdFont-Regular.ttf` is there. (The Nerd Font is needed: my prompt and status line use glyphs like ``, ``, ``.)

2. **Snazzy theme.** Download https://raw.githubusercontent.com/sindresorhus/terminal-snazzy/HEAD/Snazzy.terminal and import it with `open` (it opens a window with the profile; close that window afterwards). Then, with `osascript`, tell Terminal to:
   - set the font of the "Snazzy" settings set to `FiraCodeNF-Reg`, size 12 (same size as my Ghostty). If Terminal rejects that name, read the real PostScript name with `mdls -name com_apple_ats_name_postscript ~/Library/Fonts/FiraCodeNerdFont-Regular.ttf` and use it
   - make "Snazzy" both the default and the startup settings
   - apply "Snazzy" to every open tab
   macOS may ask me to let Terminal control Terminal: tell me to click OK.

3. **Starship prompt.** If `command -v starship` finds nothing, install it without Homebrew: `curl -sS https://starship.rs/install.sh | sh -s -- --bin-dir ~/.local/bin --yes`, and make sure `~/.local/bin` is on my PATH in `~/.zshrc`. Then download my config from https://raw.githubusercontent.com/marioestradaf/dots/HEAD/starship/starship.toml to `~/.config/starship.toml` (if that file exists and differs, back it up first; if it's a symlink into `~/dots`, leave it alone). If `~/.zshrc` has no `starship init` line, back it up and append `eval "$(starship init zsh)"` at the end.

4. **Claude Code status line.** Write the script below exactly as it is to `~/.claude/statusline-command.sh` and make it executable. Then add this to `~/.claude/settings.json`, keeping every other key (create the file if it doesn't exist, and back it up first if it does):
   `"statusLine": {"type": "command", "command": "sh ~/.claude/statusline-command.sh"}`
   The script needs `jq`. macOS 15 and later ship it at `/usr/bin/jq`. If `command -v jq` finds nothing, download the jq 1.7.1 binary for my CPU (arm64 or amd64) from https://github.com/jqlang/jq/releases into `~/.local/bin/jq`, make it executable, and add `~/.local/bin` to my PATH in `~/.zshrc`.

5. **Check it works.** Run `starship --version` and `STARSHIP_CONFIG=~/.config/starship.toml starship prompt` and show me both. Then pipe this sample into the status line script and show me the output:
   `echo '{"model":{"display_name":"Claude Opus"},"workspace":{"current_dir":"'"$HOME"'"},"context_window":{"total_input_tokens":42000,"context_window_size":200000,"used_percentage":21,"remaining_percentage":79},"rate_limits":{"five_hour":{"used_percentage":35,"resets_at":'"$(($(date +%s)+7200))"'},"seven_day":{"used_percentage":12,"resets_at":'"$(($(date +%s)+86400*3))"'}},"cost":{"total_cost_usd":1.23}}' | sh ~/.claude/statusline-command.sh`

6. **Finish.** Tell me in 3 lines what changed, and that I need to open a new Terminal window and restart Claude Code to see everything.

The status line reads, from left to right: model and effort, folder and git branch, context used and left, thinking on or off, how much of the 5-hour and 7-day limits I've used (with the time they reset), and the session cost. Its colors are the Snazzy palette from my `starship.toml`, and the folder and branch look like my Starship prompt: repo name plus sub-path in cyan inside a repo, `~`-path in light grey-blue outside, branch in pink with ``, and git counts (`+staged *modified ?untracked`) in orange.

Status line script (`~/.claude/statusline-command.sh`):

```sh
#!/bin/sh
# Claude Code status line — single line, Snazzy palette (matches starship.toml)
# model · effort │ path branch status │ context │ think │ 5h │ 7d │ cost
input=$(cat)

rgb() { printf '\033[38;2;%s;%s;%sm' "$1" "$2" "$3"; }

RESET=$(printf '\033[0m')
BOLD=$(printf '\033[1m')
BLUE=$(rgb 87 199 255)       # #57c7ff  model (starship ▲)
CYAN=$(rgb 154 237 254)      # #9aedfe  repo path
MIDNIGHT=$(rgb 180 195 219)  # #b4c3db  non-repo path
PINK=$(rgb 255 106 193)      # #ff6ac1  git branch
ORANGE=$(rgb 255 159 67)     # #ff9f43  git status
GREEN=$(rgb 90 247 142)      # #5af78e  < 60%
YELLOW=$(rgb 243 249 157)    # #f3f99d  60–84%
RED=$(rgb 255 92 87)         # #ff5c57  ≥ 85%
LABEL=$(rgb 165 165 169)     # #a5a5a9  base04 labels / units
DIM=$(rgb 120 120 126)       # #78787e  base03 separators / reset times
BRIGHT=$(rgb 239 240 235)    # #eff0eb  base05 headline numbers

SEP="${DIM}│${RESET}"
BARLEN=6

# ── helpers ──────────────────────────────────────────────────────────────────

used_color() {
  pct=$1
  if   [ "$pct" -ge 85 ]; then printf '%s' "$RED"
  elif [ "$pct" -ge 60 ]; then printf '%s' "$YELLOW"
  else                         printf '%s' "$GREEN"
  fi
}

dot_bar() {
  pct=$1
  filled=$(( (pct * BARLEN + 50) / 100 ))
  [ "$filled" -gt "$BARLEN" ] && filled=$BARLEN
  bar=""
  i=0
  while [ $i -lt $filled ]; do bar="${bar}●"; i=$(( i + 1 )); done
  while [ $i -lt $BARLEN ]; do bar="${bar}○"; i=$(( i + 1 )); done
  printf '%s' "$bar"
}

tokens_fmt() {
  n=${1:-0}
  if   [ "$n" -ge 1000000 ]; then awk -v n="$n" 'BEGIN{printf "%.1fM", n/1000000}'
  elif [ "$n" -ge 1000 ];    then printf '%dk' $(( n / 1000 ))
  else                            printf '%d' "$n"
  fi
}

reset_at() {
  epoch=$1
  case "$epoch" in
    ''|*[!0-9]*) return ;;
  esac
  if [ "$(date -r "$epoch" +%j 2>/dev/null)" = "$(date +%j)" ]; then
    date -r "$epoch" +'@%H:%M' 2>/dev/null
  else
    date -r "$epoch" +'@%b %-d, %H:%M' 2>/dev/null
  fi
}

# same as starship's custom.directory_not_git: $HOME → ~
home_path() {
  case "$1" in
    "$HOME")   printf '~' ;;
    "$HOME"/*) printf '~/%s' "${1#"$HOME"/}" ;;
    *)         printf '%s' "$1" ;;
  esac
}

add() {
  if [ -n "$line" ]; then line="${line} ${SEP} $1"; else line="$1"; fi
}

# ── data ─────────────────────────────────────────────────────────────────────

eval "$(echo "$input" | jq -r '
  @sh "cwd=\(.workspace.current_dir // .cwd // "")",
  @sh "model=\(.model.display_name // "" | sub("^Claude ";""))",
  @sh "effort=\(.effort.level // "")",
  @sh "thinking=\(if .thinking.enabled == false then "off" else "on" end)",
  @sh "ctx_used=\(.context_window.total_input_tokens // "")",
  @sh "ctx_size=\(.context_window.context_window_size // "")",
  @sh "ctx_pct=\(.context_window.used_percentage // "")",
  @sh "ctx_left=\(.context_window.remaining_percentage // "")",
  @sh "five_pct=\(.rate_limits.five_hour.used_percentage // "")",
  @sh "five_reset=\(.rate_limits.five_hour.resets_at // "")",
  @sh "week_pct=\(.rate_limits.seven_day.used_percentage // "")",
  @sh "week_reset=\(.rate_limits.seven_day.resets_at // "")",
  @sh "cost=\(.cost.total_cost_usd // "")"
')"

root=""
branch=""
gstatus=""
if [ -n "$cwd" ] && root=$(git -C "$cwd" rev-parse --show-toplevel 2>/dev/null); then
  branch=$(git -C "$cwd" -c core.fsmonitor=false symbolic-ref --short HEAD 2>/dev/null \
           || git -C "$cwd" -c core.fsmonitor=false rev-parse --short HEAD 2>/dev/null)
  gstatus=$(git -C "$cwd" -c core.fsmonitor=false status --porcelain 2>/dev/null | awk '
    /^\?\?/ { u++; next }
    { x = substr($0,1,1); y = substr($0,2,1)
      if (x != " ") s++
      if (y != " ") m++ }
    END {
      out = ""
      if (s) out = out "+" s " "
      if (m) out = out "*" m " "
      if (u) out = out "?" u " "
      sub(/ $/, "", out); printf "%s", out
    }')
else
  root=""
fi

# ── assemble ─────────────────────────────────────────────────────────────────

line=""

if [ -n "$model" ]; then
  seg="${BLUE}${BOLD}${model}${RESET}"
  [ -n "$effort" ] && seg="${seg} ${DIM}·${RESET} ${LABEL}${effort}${RESET}"
  add "$seg"
fi

if [ -n "$cwd" ]; then
  if [ -n "$root" ]; then
    seg="${CYAN}${BOLD}$(basename "$root")${cwd#"$root"}${RESET}"
    [ -n "$branch" ] && seg="${seg} ${PINK}${BOLD} ${branch}${RESET}"
    [ -n "$gstatus" ] && seg="${seg} ${ORANGE}${BOLD}${gstatus}${RESET}"
  else
    seg="${MIDNIGHT}${BOLD}$(home_path "$cwd")${RESET}"
  fi
  add "$seg"
fi

if [ -n "$ctx_pct" ]; then
  ctx_int=$(printf '%.0f' "$ctx_pct")
  ctx_col=$(used_color "$ctx_int")
  seg=""
  if [ -n "$ctx_used" ] && [ -n "$ctx_size" ]; then
    seg="${ctx_col}$(tokens_fmt "$ctx_used")${RESET}${LABEL}/$(tokens_fmt "$ctx_size")${RESET} "
  fi
  seg="${seg}${ctx_col}${ctx_int}%${RESET} ${LABEL}used${RESET}"
  if [ -n "$ctx_left" ]; then
    seg="${seg} ${DIM}·${RESET} ${BRIGHT}$(printf '%.0f' "$ctx_left")%${RESET} ${LABEL}left${RESET}"
  fi
  add "$seg"
fi

if [ "$thinking" = "on" ]; then
  add "${DIM}think:${RESET} ${GREEN}on${RESET}"
else
  add "${DIM}think:${RESET} ${LABEL}off${RESET}"
fi

if [ -n "$five_pct" ]; then
  five_int=$(printf '%.0f' "$five_pct")
  five_col=$(used_color "$five_int")
  add "${LABEL}5h${RESET} ${five_col}$(dot_bar "$five_int") ${five_int}%${RESET} ${DIM}$(reset_at "$five_reset")${RESET}"
fi

if [ -n "$week_pct" ]; then
  week_int=$(printf '%.0f' "$week_pct")
  week_col=$(used_color "$week_int")
  add "${LABEL}7d${RESET} ${week_col}$(dot_bar "$week_int") ${week_int}%${RESET} ${DIM}$(reset_at "$week_reset")${RESET}"
fi

if [ -n "$cost" ]; then
  add "${BRIGHT}\$$(printf '%.2f' "$cost")${RESET}"
fi

printf '%s' "$line" | tr -d '\n'
```
