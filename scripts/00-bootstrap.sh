#!/usr/bin/env bash
# Prepara uma Arch Linux recém-instalada para receber o provisionamento:
# instala ansible e o yay (AUR helper). É o único passo antes do `make provision`.
set -euo pipefail

[[ -f /etc/arch-release ]] || { echo "ERRO: este script é para Arch Linux."; exit 1; }
command -v pacman >/dev/null || { echo "ERRO: pacman não encontrado."; exit 1; }

echo "==> Instalando ansible e ferramentas de build..."
sudo pacman -S --needed --noconfirm base-devel git ansible

if ! command -v yay >/dev/null 2>&1; then
    echo "==> Instalando yay (AUR helper)..."
    rm -rf /tmp/yay-build
    git clone https://aur.archlinux.org/yay.git /tmp/yay-build
    (cd /tmp/yay-build && makepkg -si --noconfirm)
    rm -rf /tmp/yay-build
else
    echo "==> yay já instalado: $(yay --version | head -1)"
fi

cat <<'EOF'

Pronto. Próximos passos:
  1. make provision   # pacotes + configs via ansible (pede senha sudo)
  2. make aur         # pacotes do AUR via yay
  3. reboot -> login no TTY -> rodar "Hyprland"
EOF
