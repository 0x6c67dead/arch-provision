# arch-provision

Provisionamento da minha máquina pessoal (Arch Linux) para poder zerar o disco e
reconstruir tudo igual. Snapshot de referência: **2026-10-22**.

- **Máquina:** notebook, AMD Ryzen 7 5825U (8C/16T), iGPU AMD Barcelo, 16 GB RAM, NVMe 476,9 GB
- **SO:** Arch Linux, kernel `linux`, GRUB/UEFI, locale `pt_BR.UTF-8`, timezone `America/Recife`, keymap `br-abnt2`
- **GUI:** Hyprland (Wayland) + kitty + waybar + wofi + dunst + hyprpaper, layout `master`, login via TTY
- **Neovim:** vem do repo próprio https://github.com/0x6c67dead/nvim-config

O mapeamento completo da máquina está em [`docs/MAPEAMENTO.md`](docs/MAPEAMENTO.md), o
runbook de reconstrução em [`docs/RESTORE.md`](docs/RESTORE.md) e problemas reais já
encontrados (com solução) em [`docs/TROUBLESHOOTING.md`](docs/TROUBLESHOOTING.md).

## Estrutura

```
arch-provision/
├── Makefile                  # atalhos: bootstrap / provision / aur / check / snapshot
├── scripts/
│   ├── 00-bootstrap.sh       # Arch limpa → ansible + yay
│   ├── install-aur.sh        # pacotes AUR (fora do ansible, veja por quê abaixo)
│   ├── verify.sh             # checklist PASS/FAIL pós-provisionamento (VM ou restore)
│   ├── aur-packages.txt      # lista dos pacotes AUR
│   └── snapshot.sh           # re-mapeia a máquina e atualiza este repo
├── ansible/
│   ├── ansible.cfg
│   ├── inventory/hosts.yml   # localhost
│   ├── group_vars/all.yml    # FONTE DA VERDADE: listas de pacotes por categoria
│   ├── site.yml              # orquestra as roles (com tags)
│   └── roles/
│       ├── base/       # multilib, pacotes essenciais, locale, timezone, keymap
│       ├── gpu/        # detecta AMD/NVIDIA/Intel/VM (lspci) e instala a stack certa
│       ├── audio/      # PipeWire completo
│       ├── bluetooth/  # bluez + serviço
│       ├── gui/        # Hyprland e stack de sessão + fontes
│       ├── dev/        # linguagens, compiladores, LSPs
│       ├── virt/       # docker, qemu/libvirt, zerotier, ufw + grupos do usuário
│       ├── security/   # ferramentas de pentest/análise
│       ├── apps/       # navegador, editores, mídia, escritório
│       ├── dotfiles/   # hyprland.conf, kitty, waybar, wallpapers, .bashrc, .gitconfig, .tmux.conf
│       ├── ssh/        # ~/.ssh/config (só alias pessoal do GitHub) + chave inicial git_pessoal
│       └── nvim/       # clona o repo nvim-config em ~/.config/nvim
└── docs/
    ├── MAPEAMENTO.md         # inventário completo da máquina
    ├── RESTORE.md            # runbook: ordem para zerar e reconstruir
    └── raw/                  # listas cruas do pacman (geradas)
```

## Uso em máquina nova

```bash
# 0. Arch base instalada (veja docs/RESTORE.md) com usuário no grupo wheel
# 1. clonar este repo e entrar
git clone https://github.com/0x6c67dead/arch-provision.git && cd arch-provision

# 2. instalar ansible + yay
make bootstrap

# 3. provisionar tudo (pede senha sudo)
make provision

# 4. pacotes do AUR
make aur

# 5. reboot → login no TTY → rodar "Hyprland"
```

Dá para rodar só uma parte com tags, ex.: `ansible-playbook site.yml --tags gpu --ask-become-pass`.

## Decisões de arquitetura

- **Ansible para tudo que é declarativo** (pacotes nativos, serviços, grupos, cópia de
  configs) rodando em `localhost`; **bash para o que o ansible não faz bem**:
  - `00-bootstrap.sh`: o problema da galinha e o ovo (instalar o próprio ansible/yay).
  - `install-aur.sh`: `makepkg` se recusa a rodar como root e o yay precisa de tty para
    pedir senha sudo — dentro do ansible isso não funciona de forma confiável. A lista
    de AUR fica centralizada em `scripts/aur-packages.txt`.
- **sddm fica instalado mas NÃO habilitado**: hoje o login é manual (TTY → `Hyprland`).
  Para ativar: `sudo systemctl enable sddm`.
- **Fidelidade à máquina de referência**: o playbook reproduz o estado atual — ufw e
  mariadb são instalados mas ficam desligados, tor não é habilitado etc.
- **Neovim tem repo próprio** (single source of truth); a role `nvim` só clona ele.
- **Escopo deliberado**: nada de particionar/formatar — assume Arch base já instalada.
  Dados de `/home` (perfis de navegador, chaves SSH, VMs, imagens docker) são backup,
  não provisionamento. Lista completa no RESTORE.md.

## Manter este registro atualizado

Depois de instalar/remover programas ou mudar configs no dia a dia:

```bash
make snapshot   # re-exporta listas do pacman e copia configs vivas pra cá
git add -A && git commit -m "snapshot: <data>"
```

## Fora do gerenciador de pacotes (instalação manual após restore)

- **Anytype**: AppImage em `~/Downloads/Anytype-*.AppImage` + `.desktop` em
  `~/.local/share/applications/anytype.desktop` (atalho `Super+A` no Hyprland).
- **kimi-code**: binário em `~/.kimi-code/bin/kimi` (o `.bashrc` adiciona ao PATH).
- **Node via nvm**: o nvm é pacote oficial, mas a versão do node é manual:
  `nvm install 22 && nvm alias default 22`.
