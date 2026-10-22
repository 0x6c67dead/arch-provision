# Mapeamento da máquina — snapshot de 2026-10-22

Inventário completo do que a máquina tem e de onde cada coisa vive. As listas cruas
do pacman estão em `docs/raw/` (127 pacotes nativos explícitos, 15 do AUR explícitos).

## Hardware

| Item | Detalhe |
|---|---|
| CPU | AMD Ryzen 7 5825U (8 núcleos / 16 threads) |
| GPU | iGPU AMD "Barcelo" (Radeon integrada) — driver `amdgpu` no kernel |
| RAM | 16 GB |
| Tela | eDP-1, 1920x1200 @ 60 Hz (configurada na hyprland.conf) |
| Disco | NVMe 476,9 GB — `/boot/efi` 1G vfat, `/` 50G ext4, `/home` 425,9G ext4 |
| Bluetooth | controlador interno (bluez 5.87, serviço habilitado) |
| Extras | RGB via OpenRGB, mouse via libratbag/piper |

**Stack de vídeo (userspace):** `mesa` + `vulkan-radeon` (RADV) + `lib32-vulkan-radeon`
(precisa do repo `[multilib]`, habilitado na role base) + `gamescope`.
`linux-firmware-nvidia` está instalado mas **não há NVIDIA** — resíduo inofensivo.

**A role gpu é adaptativa** (útil pro home lab, que tem uma NVIDIA GT 730): ela
detecta o hardware via `lspci` e instala `mesa`+RADV para AMD, só `mesa` para
Intel/VM, e para NVIDIA usa nouveau — com trava explícita contra o driver
proprietário atual em placas legadas (GT 730 é Kepler/Fermi, não suportada;
alternativa manual: `nvidia-470xx-dkms` do AUR).

## Sistema

- **Boot:** UEFI + GRUB, Secure Boot desativado, TPM2 presente
- **Kernel:** `linux` 7.1.2.arch3-1 + `linux-headers` + `linux-firmware`
- **Locale:** `pt_BR.UTF-8` · **Timezone:** `America/Recife` · **Keymap:** `br-abnt2`
- **Shell:** bash (`.bashrc` com tmux automático, fzf, aliases, nvm, PATH do kimi-code)
- **Rede:** NetworkManager (habilitado) + zerotier-one (habilitado); ufw instalado porém **desativado**
- **Áudio:** PipeWire completo (pipewire, wireplumber, pipewire-pulse/alsa/jack) — serviços de usuário
- **Usuário:** `0x6c67dead` nos grupos wheel, docker, libvirt, wireshark, kvm, video, input, audio (+ `ollama` órfão)

## GUI — Hyprland (Wayland)

Login **manual**: sddm está instalado mas desabilitado; entra-se pelo TTY e roda `Hyprland`.

| Componente | Config versionada? | Onde |
|---|---|---|
| Hyprland | ✅ `hyprland.conf` | role dotfiles |
| hyprpaper | sem config (wallpaper via `hyprctl` no exec-once) | — |
| kitty | ✅ `kitty.conf` + `current-theme.conf` | role dotfiles |
| waybar | ✅ `config.jsonc` + `style.css` (workspaces, ícones, bateria colorida) | role dotfiles → `~/.config/waybar` |
| tmux | ✅ `.tmux.conf` (prefixo C-a, splits vim, modo vi, mouse) | role dotfiles |
| wofi / dunst | ❌ usam default | — |
| Wallpapers | ✅ 7 PNGs (o `1351305.png` é o da sessão) | role dotfiles → `~/Imagens/Wallpapers` |
| Cursor | Bibata-Modern-Classic 24 (`hyprctl setcursor`) | via pacote AUR |

> **Nota waybar (2026-10-22):** a config custom vivia em `/etc/xdg/waybar/` (caminho
> global, sujeito a ser sobrescrito por atualização do pacote). Foi migrada para
> `~/.config/waybar/` na máquina de referência e é essa cópia que o provisionamento
> instala. Os arquivos antigos em `/etc/xdg/waybar/` ficaram lá (inofensivos).

Destaques da hyprland.conf: layout `master`, gaps 4/5, sem animação/blur/sombra,
teclado ABNT2, gestos de 3 dedos, prints com grim+slurp+wl-copy, regras para
Tor Browser flutuante. Atalhos: Super+C kitty, Super+E thunar, Super+R wofi,
Super+F firefox, Super+A Anytype (AppImage).

## Linguagens e ferramentas de dev

| Ferramenta | Versão (out/2026) | Origem |
|---|---|---|
| GCC | 16.1.1 | base-devel |
| Rust | 1.96.1 | pacman *(hoje é dependência; playbook instala explícito)* |
| Go | 1.26.4 | pacman *(idem)* |
| Node | 22.23.3 | **nvm** (pacote oficial `nvm`, versão do node é manual) |
| Node (sistema) | 20 LTS | nodejs-lts-iron + npm — **mantido por decisão**, convive com o nvm |
| Python | 3.14.6 | pacman (base) |
| Java | OpenJDK 26 | via maven/jdk-openjdk |
| Lua/LuaJIT, make, cmake, nasm | — | pacman |
| LSPs | pyright, bash-language-server, typescript-language-server, jdtls (via Mason) | pacman / nvim |
| Debuggers | gdb + pwndbg, strace, checksec | pacman |
| Containers | Docker 29.6.1 + docker-compose (serviço habilitado) | pacman |
| Virtualização | qemu-full, libvirt, virt-manager (libvirtd habilitado) | pacman |
| Provisionamento | Ansible 14 / core 2.21 | pacman |

## Segurança / pentest

Nativos: nmap, wireshark-qt, gobuster, proxychains-ng, tor (off), freerdp,
openbsd-netcat, checksec, pwndbg, mariadb (serviço **off** — uso pontual,
ex: treino de SQLi), bind (dig), whois, seclists-adjacent.
AUR: burpsuite, ghidra-git, dirb, seclists, wrk.

## Aplicativos

chromium, firefox, VS Code OSS (`code`), Antigravity (AUR), insomnia (AUR),
obs-studio (+ v4l2loopback), libreoffice-fresh, zathura+pdf-mupdf, mpv,
prismlauncher (Minecraft), gamescope, OpenRGB, piper, gnome-keyring+seahorse,
fastfetch, glow, htop, tmux, fzf, fd, ripgrep.

## SSH e contas Git

O `~/.ssh/config` **versionado** (role `ssh`) contém **apenas o acesso pessoal**:
alias `github.com` → chave `git_pessoal` (a que a role gera numa máquina nova).

Os aliases de trabalho (`git-fh`, `git-mel`, `git-abelardo`, `git-breshop`),
Azure e servidores existem só no config da máquina local — decisão 2026-10-22:
recriar manualmente em cada caso de uso, sem entrar no repo. Na prática isso
significa: num restore, os aliases voltam pelo backup do `~/.ssh` (ou são
redigitados quando precisar do acesso).

Há ainda ~15 chaves privadas na máquina (servidores, homelab, AWS lab).
**Chaves privadas nunca entram neste repo** — item de backup obrigatório
(ver RESTORE.md).

## AUR (explícitos)

antigravity, bibata-cursor-theme, burpsuite, claude-code, dirb, ghidra-git,
insomnia, seclists, terminus-font-ttf, wrk, z-code-bin (+ yay, instalado pelo
bootstrap). Variantes `-debug` e `python-clickgen` são dependências — ignoradas.

## Fora do gerenciador de pacotes (manual pós-restore)

1. **Anytype** — AppImage em `~/Downloads/Anytype-0.55.4.AppImage` (atalho Super+A)
   + `.desktop` em `~/.local/share/applications/anytype.desktop`
2. **kimi-code** — `~/.kimi-code/bin/kimi` (PATH já vem no .bashrc versionado)
3. **node via nvm** — `nvm install 22 && nvm alias default 22`
4. **gh auth login** — token do GitHub (keyring não migrado)
5. Perfil/credenciais de navegadores, chaves SSH/GPG, imagens e volumes Docker,
   VMs em `/var/lib/libvirt/images`, rede do ZeroTier

## Sujeiras encontradas — decisão (2026-10-22): FORA do provisionamento

Fora das listas de propósito, por não serem usados: `swww-debug` (wallpaper é
hyprpaper), `linux-firmware-nvidia` (não há NVIDIA), grupo `ollama` órfão,
config `figma-linux` de app desinstalado. Limpar na máquina de referência quando
quiser — não afeta o restore. O node 20 do sistema convive com o nvm **por
decisão do dono**.
