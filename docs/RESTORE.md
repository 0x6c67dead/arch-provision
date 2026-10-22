# Runbook: zerar a máquina e reconstruir

Ordem completa para uma máquina nova ou recém-formatada. O provisionamento
**não** particiona nem instala o SO base — ele começa depois do archinstall.

## 0. Antes de apagar (backup)

- [ ] `/home` inteiro (ou no mínimo: `~/.ssh` **— chaves privadas não têm repo!**,
      `~/.gnupg`, `~/Imagens`, `~/Downloads` (tem o AppImage do Anytype),
      `~/.kimi-code`, perfis de firefox/chromium)
- [ ] Imagens/volumes docker que importa: `docker save` / volumes
- [ ] VMs libvirt: `/var/lib/libvirt/images`
- [ ] ID da rede ZeroTier (e autorizar o novo nó no painel)
- [ ] Exportar basecodes/2FA se usar (gnome-keyring/seahorse)

> **Dica de ordem:** se for restaurar o `~/.ssh` do backup, faça ANTES do
> `make provision` — assim a role `ssh` encontra a `git_pessoal` existente e
> não gera chave nova. O config do repo traz apenas o alias pessoal do
> GitHub; os aliases de trabalho/servidores voltam pelo backup do `~/.ssh`
> (ou são recriados na hora, caso a caso).

## 1. Instalar o Arch base

Com o ISO e `archinstall` (ou manual), respeitando o layout de referência:

| Ponto de montagem | Tamanho | FS |
|---|---|---|
| `/boot/efi` | 1 GB | vfat |
| `/` | 50 GB | ext4 |
| `/home` | resto (~426 GB) | ext4 |

- Bootloader: GRUB (UEFI), systemd-init
- NetworkManager habilitado
- Usuário `0x6c67dead` com grupo `wheel` + sudo
- Locale `pt_BR.UTF-8`, timezone `America/Recife`, keymap `br-abnt2`

## 2. Provisionar

```bash
sudo pacman -S --needed git     # só o necessário para clonar
git clone https://github.com/0x6c67dead/arch-provision.git
cd arch-provision

make bootstrap     # ansible + yay
make provision     # pacotes nativos + configs + nvim (pede senha sudo)
make aur           # pacotes do AUR
```

## 3. Passos manuais pós-provisionamento

1. **Reboot** e login no TTY → rodar `Hyprland` (sddm fica desabilitado por padrão)
2. **Node via nvm:** `nvm install 22 && nvm alias default 22`
3. **GitHub:** `gh auth login` (e trocar remote do nvim-config para SSH se quiser).
   Se a chave `git_pessoal` for nova (sem backup de ~/.ssh), cadastre:
   `gh ssh-key add ~/.ssh/git_pessoal.pub -t "arch"`
4. **Anytype:** baixar AppImage para `~/Downloads/` + copiar o `.desktop` do backup
   para `~/.local/share/applications/`
5. **kimi-code:** restaurar `~/.kimi-code` do backup
6. **Restaurar dados** do backup (`~/.ssh`, perfis, Imagens, etc.)
7. **ZeroTier:** `sudo zerotier-cli join <id-da-rede>`
8. **Docker:** `docker pull` das imagens de trabalho; mariadb sobe on-demand
   (`sudo systemctl start mariadb`) quando precisar
9. **Neovim:** primeira abertura instala os plugins pelo lockfile automaticamente
   (`:Lazy restore`); LSPs Java via `:MasonInstallAll`

## 4. Verificação final

- `Hyprland` sobe com waybar/dunst/hyprpaper e wallpaper certo
- Bluetooth, áudio (pavucontrol) e brilho (brightnessctl) funcionando
- `docker run hello-world` sem sudo
- `nvim` com plugins; `tmux` abre automático no bash
- Repos de código: clonar de `github.com/0x6c67dead` conforme preciso
