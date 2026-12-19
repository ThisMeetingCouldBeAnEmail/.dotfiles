#!/usr/bin/env bash
# backs up your current configs, then copies these in.
set -euo pipefail
cd "$(dirname "$0")"
bak="$HOME/.dotfiles-backup/$(date +%F-%H%M)"; mkdir -p "$bak"

# terminal tools that share the apple palette
command -v apt-get >/dev/null && sudo apt-get install -y bat git-delta fzf btop lazygit tmux neovim cava mpv mpv-mpris pipx ffmpeg curl || true

for f in config/*; do
  n=$(basename "$f")
  [ -e "$HOME/.config/$n" ] && cp -r "$HOME/.config/$n" "$bak/"
  cp -r "$f" "$HOME/.config/"
done
[ -e ~/.zshrc ] && cp ~/.zshrc "$bak/"
cp home/.zshrc ~/
(command -v bat || command -v batcat) >/dev/null && "$(command -v bat || command -v batcat)" cache --build >/dev/null
if [ -f ~/.config/btop/btop.conf ]; then sed -i 's|^color_theme = .*|color_theme = "apple"|' ~/.config/btop/btop.conf
else echo 'color_theme = "apple"' > ~/.config/btop/btop.conf; fi
mkdir -p ~/.local/share/applications && cp applications/*.desktop ~/.local/share/applications/

# ytm: terminal YouTube Music. debian's yt-dlp is too old for youtube, and its node too old for yt-dlp
mkdir -p ~/.local/bin && cp bin/* ~/.local/bin/
if command -v pipx >/dev/null; then
  pipx install -q 'yt-dlp[default]' >/dev/null 2>&1 || pipx upgrade -q yt-dlp >/dev/null 2>&1 || true
  command -v deno >/dev/null || pipx install -q deno >/dev/null 2>&1 || true
fi
# ytm's menus (falls back to fzf without it)
command -v go >/dev/null && go install github.com/ThisMeetingCouldBeAnEmail/termmenu/cmd/termmenu@latest || true

bash firefox/install.sh
bash apps/install.sh
bash kde/apply-macos.sh
bash kde/window-zones.sh
# rounded WhiteSur-style icons for apps the icon theme doesn't cover (re-run after installing apps)
if [ -d ~/.local/share/icons/WhiteSur ] && python3 -c 'import PIL' 2>/dev/null; then
  echo ":: rounded icons for apps WhiteSur doesn't theme"
  python3 kde/round-icons.py | tail -1
else
  echo ":: skipped rounded icons (needs the WhiteSur icon theme and python3-pil)"
fi
echo "done. backup: $bak — log out and back in."
