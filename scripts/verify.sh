#!/usr/bin/env bash
# Verificação pós-provisionamento (VM de teste ou pós-restore de verdade).
# Rode NA MÁQUINA PROVISIONADA como usuário comum: ./scripts/verify.sh
# Sai com código 0 se tudo passar; imprime PASS/FAIL por item.
set -u

pass=0; fail=0
ok()   { echo "  PASS  $1"; pass=$((pass+1)); }
erro() { echo "  FAIL  $1"; fail=$((fail+1)); }
check() { # $1 = descrição, $2 = comando (string)
    if bash -c "$2" >/dev/null 2>&1; then ok "$1"; else erro "$1"; fi
}

echo "== Sistema =="
check "multilib habilitado no pacman.conf"   "grep -q '^\[multilib\]' /etc/pacman.conf"
check "locale pt_BR.UTF-8"                    "grep -q '^LANG=pt_BR.UTF-8' /etc/locale.conf"
check "keymap br-abnt2 no console"            "grep -q '^KEYMAP=br-abnt2' /etc/vconsole.conf"
check "timezone America/Recife"               "[ \"\$(readlink /etc/localtime)\" = /usr/share/zoneinfo/America/Recife ]"

echo "== GPU =="
gpu=$(lspci -mm -nn 2>/dev/null | grep -Ei 'vga|3d controller|display' | head -1)
if [ -n "$gpu" ]; then
    ok "GPU detectada: $(echo "$gpu" | cut -c1-70)"
else
    erro "nenhuma GPU detectada via lspci"
fi
if echo "$gpu" | grep -qi 'amd|radeon'; then
    check "módulo amdgpu carregado"     "lsmod | grep -q '^amdgpu'"
    check "vulkan-radeon (RADV) instalado" "pacman -Q vulkan-radeon"
    check "lib32-vulkan-radeon instalado"  "pacman -Q lib32-vulkan-radeon"
elif echo "$gpu" | grep -qi 'nvidia|geforce|quadro'; then
    check "módulo nouveau ou nvidia carregado" "lsmod | grep -qE '^(nouveau|nvidia)'"
    if echo "$gpu" | grep -qiE 'GT ?[67][0-9]{2}|GTX ?[4567][0-9]{2}'; then
        echo "  INFO  NVIDIA legada (Fermi/Kepler, ex. GT 730): esperado nouveau; o driver atual da NVIDIA não suporta"
    fi
else
    echo "  INFO  GPU não-AMD/NVIDIA (VM/Intel): apenas mesa é esperado"
fi

echo "== Serviços =="
for s in docker libvirtd bluetooth NetworkManager zerotier-one; do
    check "$s habilitado" "systemctl is-enabled $s"
done
for s in ufw mariadb; do
    check "$s desabilitado (fidelidade à referência)" "! systemctl is-enabled $s"
done

echo "== Usuário/grupos =="
check "grupo docker"  "id -nG | grep -qw docker"
check "grupo libvirt" "id -nG | grep -qw libvirt"
check "grupo wheel"   "id -nG | grep -qw wheel"

echo "== Pacotes-chave =="
for p in hyprland waybar kitty wofi dunst tmux docker ansible neovim git fzf; do
    check "pacote $p" "pacman -Q $p"
done
check "yay (AUR helper)" "command -v yay"

echo "== Dotfiles =="
check "hyprland.conf"        "test -f ~/.config/hypr/hyprland.conf"
check "kitty.conf"           "test -f ~/.config/kitty/kitty.conf"
check "waybar config.jsonc"  "test -f ~/.config/waybar/config.jsonc"
check "waybar style.css"     "test -f ~/.config/waybar/style.css"
check ".tmux.conf"           "test -f ~/.tmux.conf"
check ".bashrc"              "test -f ~/.bashrc"
check ".gitconfig (noreply)" "grep -q noreply.github.com ~/.gitconfig"
check "wallpapers (>=7)"     "[ \"\$(ls ~/Imagens/Wallpapers/*.png 2>/dev/null | wc -l)\" -ge 7 ]"

echo "== SSH =="
check "~/.ssh/config com git_pessoal" "grep -q git_pessoal ~/.ssh/config"
check "chave git_pessoal gerada"      "test -f ~/.ssh/git_pessoal.pub"

echo "== Neovim =="
check "repo nvim-config em ~/.config/nvim" "git -C ~/.config/nvim rev-parse --is-inside-work-tree"

echo
echo "Resultado: $pass passaram, $fail falharam"
[ "$fail" -eq 0 ] || exit 1
