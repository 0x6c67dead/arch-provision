#!/usr/bin/env bash
# Re-mapeia a máquina de referência: atualiza as listas de pacotes em docs/raw/
# e copia as configs vivas para dentro da role dotfiles. Rode e commite
# periodicamente para manter este repo fiel à máquina real.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
raw="$root/docs/raw"
files="$root/ansible/roles/dotfiles/files"
home="$HOME"

mkdir -p "$raw" "$files/hypr" "$files/kitty" "$files/waybar" "$files/wallpapers" "$files/home"

echo "==> Exportando listas do pacman..."
pacman -Qe   > "$raw/pacman-explicit.txt"
pacman -Qm   > "$raw/pacman-aur.txt"
pacman -Qqen > "$raw/pacman-explicit-native.txt"
pacman -Qqem > "$raw/pacman-explicit-aur.txt"

echo "==> Copiando configs vivas..."
cp "$home/.config/hypr/hyprland.conf"               "$files/hypr/"
cp "$home/.config/kitty/kitty.conf"                 "$files/kitty/"
cp "$home/.config/kitty/current-theme.conf"         "$files/kitty/"
cp "$home/.config/waybar/config.jsonc"              "$files/waybar/"
cp "$home/.config/waybar/style.css"                 "$files/waybar/"
cp "$home"/Imagens/Wallpapers/*.png                 "$files/wallpapers/"
cp "$home/.bashrc"                                  "$files/home/bashrc"
cp "$home/.gitconfig"                               "$files/home/gitconfig"
cp "$home/.tmux.conf"                               "$files/home/tmux.conf"

# ~/.ssh: SOMENTE o config (aliases). Chaves privadas nunca entram no repo.
ssh_role="$root/ansible/roles/ssh/files"
[ -f "$home/.ssh/config" ] && cp "$home/.ssh/config" "$ssh_role/ssh_config"

echo "Snapshot concluído. Revise com 'git diff' (dentro de $root) e commite."
echo "DICA: se instalou pacotes novos, edite ansible/group_vars/all.yml também."
