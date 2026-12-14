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
echo "done. backup: $bak — log out and back in."
