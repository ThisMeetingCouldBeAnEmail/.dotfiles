#!/usr/bin/env bash
# backs up your current configs, then copies these in.
set -euo pipefail
cd "$(dirname "$0")"
bak="$HOME/.dotfiles-backup/$(date +%F-%H%M)"; mkdir -p "$bak"

# terminal tools that share the apple palette
command -v apt-get >/dev/null && sudo apt-get install -y bat git-delta fzf btop lazygit tmux neovim cava || true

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
