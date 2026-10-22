#!/usr/bin/env bash
# Instala os pacotes do AUR listados em aur-packages.txt.
# Fica FORA do ansible porque makepkg se recusa a rodar como root e o yay
# precisa de tty interativa para pedir a senha do sudo.
set -euo pipefail

list="$(cd "$(dirname "$0")" && pwd)/aur-packages.txt"
mapfile -t pkgs < <(grep -vE '^\s*(#|$)' "$list")

if ((${#pkgs[@]} == 0)); then
    echo "Nada a instalar (lista vazia)."
    exit 0
fi

echo "==> Instalando do AUR: ${pkgs[*]}"
yay -S --needed "${pkgs[@]}"
