# Troubleshooting

Problemas reais encontrados ao testar o provisionamento numa máquina nova
(desktop, 2026-11-26) e como foram resolvidos. Ordem cronológica.

## 1. `pacman` falha com conflito de dependências na role `base`

**Sintoma:**

```
error: failed to prepare transaction (could not satisfy dependencies)
:: installing nettle (4.0-1) breaks dependency 'libnettle.so=8-64' required by dnsmasq
```

**Causa:** Arch não suporta *partial upgrade* — sincronizar o banco de pacotes
(`pacman -Sy`) sem atualizar o sistema inteiro antes de instalar pacotes novos
pode quebrar dependências quando o sistema já está um pouco desatualizado.
A role `base` fazia só `update_cache: true` + instalar a lista, sem nunca
rodar o equivalente a `pacman -Syu`.

**Correção (já aplicada no repo):** `ansible/roles/base/tasks/main.yml` agora
tem uma task dedicada antes da instalação:

```yaml
- name: Atualiza o sistema por completo (Arch não suporta partial upgrade)
  community.general.pacman:
    update_cache: true
    upgrade: true
```

## 2. "Partição `/` muito cheia" ao tentar `pacman -Syu`

**Sintoma:**

```
error: Partition / too full: 260662 blocks needed, 63085 blocks free
error: failed to commit transaction (not enough free disk space)
```

**Causa real:** não era espaço de disco — a máquina estava rodando a **ISO
live do Arch** (`archiso`), não um sistema instalado. `df -h /` mostrava
`airootfs` de 256M (overlay em RAM), e `lsblk`/`/run/archiso/airootfs`
confirmaram. Qualquer coisa feita ali (usuário criado, chave SSH copiada,
sudoers editado) some no reboot — está tudo em RAM, nunca foi gravado em
disco.

**Como identificar rápido se você está numa live ISO e não num sistema instalado:**

```bash
mount | grep airootfs   # ou: df -h /
```

Se aparecer `airootfs`, é a ISO live — falta instalar o Arch base de fato
(`archinstall`, ver `docs/RESTORE.md` passo 1) antes de rodar qualquer
provisionamento.

## 3. Sem IPv4 após instalar o Arch base (interface `UP` mas sem endereço)

**Sintoma:** `ip link show enp7s0` mostra `UP` e `LOWER_UP` (cabo linkado,
carrier OK), mas `ip a show enp7s0` não tem nenhum IPv4, e `ping` dá "rede
inacessível".

**Causa:** perfil mínimo do `archinstall` não instalou nenhum cliente DHCP
(nem `dhcpcd`, nem `NetworkManager`) — só o pacote `systemd` básico, que já
inclui `systemd-networkd` mas ele não estava configurado/habilitado.

**Correção manual (antes do primeiro `pacman -Syu`, já que não dá pra
instalar nada sem rede):**

```bash
cat <<EOF > /etc/systemd/network/20-wired.network
[Match]
Name=enp7s0

[Network]
DHCP=yes
EOF

systemctl enable --now systemd-networkd
```

Depois disso a role `base` do ansible instala e habilita o `NetworkManager`
de verdade — esse passo do `systemd-networkd` é só bootstrap manual pra
conseguir baixar pacotes na primeira vez.

## 4. DNS falha mesmo com IP funcionando (`ping 8.8.8.8` OK, domínio não resolve)

**Sintoma:** `ping -c1 8.8.8.8` funciona, mas `ping archlinux.org` ou
`ping google.com` dá "Falha temporária na resolução de nome".
`/etc/resolv.conf` apontava pro stub `127.0.0.53` (systemd-resolved).

**Causa:** `systemd-resolved` não estava habilitado/rodando, então o stub
resolver em `127.0.0.53` não respondia a nenhuma consulta.

**Correção:**

```bash
systemctl enable --now systemd-resolved
resolvectl status   # confere se pegou DNS server via DHCP
```

**Fallback rápido** se o `resolved` não pegar os DNS do DHCP automaticamente
(bypassa o resolved, só pra destravar o `pacman -Syu` inicial):

```bash
rm -f /etc/resolv.conf
echo "nameserver 1.1.1.1" > /etc/resolv.conf
```

## 5. Ansible falha com `The module interpreter '/usr/bin/python3' was not found`

**Sintoma:** `ansible all --limit <host> -m ping` falha com esse erro mesmo com SSH
funcionando.

**Causa:** instalação mínima do `archinstall` não traz Python — e o Ansible precisa dele
no host gerenciado (controller não basta). `inventory/hosts.yml` já assume
`ansible_python_interpreter: /usr/bin/python3`, mas o pacote não vem por padrão.

**Correção:** instalar Python manualmente via SSH *antes* de qualquer comando ansible
nesse host (ovo e galinha — não dá pra usar o módulo `pacman` do ansible sem python):

```bash
ssh -t -i <chave> <user>@<host> 'sudo pacman -S --needed python'
```

## 6. `sudo` nega com "X is not in the sudoers file" mesmo com usuário no grupo `wheel`

**Sintoma:** `ansible-playbook ... --ask-become-pass` falha na primeira task
(`Gathering Facts`) com `<user> is not in the sudoers file.` no `module_stdout`, mesmo o
usuário aparecendo em `groups` como membro de `wheel`.

**Causa:** estar no grupo `wheel` não é suficiente — o `/etc/sudoers` do Arch vem com a
linha que libera esse grupo **comentada por padrão**:

```
## Uncomment to allow members of group wheel to execute any command
# %wheel ALL=(ALL:ALL) ALL
```

Isso precisa ser descomentado em **cada instalação nova** (não persiste entre a live ISO
e o sistema instalado de verdade — são ambientes/discos diferentes, ver item 2).

**Correção** (como root, via console ou `su` numa sessão SSH de outro usuário):

```bash
sed -i 's/^# %wheel ALL=(ALL:ALL) ALL/%wheel ALL=(ALL:ALL) ALL/' /etc/sudoers
visudo -c -f /etc/sudoers   # confirma "parsed OK" antes de confiar na mudança
```

## 7. `pacote nodejs-lts-iron` não encontrado

**Sintoma:** role `dev` falha com `Failed to list package nodejs-lts-iron` /
`could not find or read package`.

**Causa:** pacotes `nodejs-lts-<codename>` saem dos repositórios quando aquela linha LTS
do Node vira EOL — o Arch só mantém as LTS ativas no momento. `iron` (Node 20) saiu;
hoje (2026-11) os disponíveis são `nodejs-lts-jod` (Node 22) e `nodejs-lts-krypton`
(Node 24). Não é bug de host, é o nome do pacote mudando com o tempo.

**Correção:** `pacman -Ss nodejs-lts` pra ver o nome atual e atualizar
`group_vars/all.yml` (`pkgs_dev`) de acordo. Feito: trocado para `nodejs-lts-jod`
(bate com o Node 22 que o `nvm install 22` já usa).

## 8. Role `virt` falha com "Group wireshark does not exist"

**Sintoma:** task "Adiciona usuário aos grupos de acesso" da role `virt` falha porque o
grupo `wireshark` não existe ainda.

**Causa:** bug real de ordenação em `site.yml` — o grupo `wireshark` só é criado quando
o pacote `wireshark-qt` é instalado pela role `security`, mas `security` rodava
**depois** de `virt`. Não é nada específico do host, ia falhar em qualquer máquina nova.

**Correção:** inverter a ordem em `ansible/site.yml` — `security` antes de `virt`.

## 9. Hyprland novo (>=0.57) não lê corretamente o `hyprland.conf` clássico

**Sintoma:** Hyprland sobe, mas os keybinds customizados não funcionam (fica tudo no
default de fábrica — ex.: Super+Q abre terminal em vez de Super+C). `hyprctl
configerrors` mostra algo como:

```
return hl.dispatch(exit):1: hl.dispatch: expected a dispatcher (e.g. hl.dsp.window.close()) or a lua function
```

**Causa:** a partir da versão 0.57, o Hyprland migrou o motor de configuração pra
**Lua** (arquivo `hyprland.lua`, API `hl.*`). Ele ainda tenta ler/traduzir um
`hyprland.conf` clássico via uma camada de compatibilidade, mas essa tradução automática
é frágil e pode falhar silenciosamente em certas linhas (no nosso caso, o fallback de
shutdown que chama `hyprctl dispatch exit` dentro de um `exec`), quebrando o parse do
resto do arquivo e caindo pros binds de fábrica.

Isso não é bug de host — é diferença de versão do Hyprland entre máquinas (notebook:
0.55.4, clássico; desktop: 0.57.2, Lua). `pkgs_gui` no `group_vars/all.yml` não fixa
versão, então cada máquina nova pode pegar uma versão diferente dependendo de quando o
`pacman -Syu` rodar.

**Diagnóstico útil:**
```bash
hyprctl version          # confere a versão instalada
hyprctl configerrors     # erros de parsing do config ativo
hyprctl binds | grep -A3 "key: C$"   # confere o que REALMENTE está carregado
```
(Se `hyprctl` disser `HYPRLAND_INSTANCE_SIGNATURE not set!`, é porque o shell não tem
as env vars da sessão gráfica — pegue elas do processo rodando:
`tr '\0' '\n' < /proc/<pid-do-hyprland>/environ | grep -E 'HYPRLAND|XDG_RUNTIME'`.)

**Correção:** o projeto agora mantém os dois formatos lado a lado em
`ansible/roles/dotfiles/files/hypr/`:
- `hyprland.conf` — formato clássico, pro notebook (Hyprland 0.55.4 e qualquer versão
  < 0.57).
- `hyprland.lua` — formato novo, migrado à mão usando `/usr/share/hypr/hyprland.lua` e
  `/usr/share/hypr/stubs/hl.meta.lua` do próprio pacote instalado como referência.
  Hyprland >=0.57 prioriza o `.lua` quando os dois existem; versões antigas simplesmente
  ignoram o `.lua` (não sabem que ele existe).

A role `dotfiles` copia os dois. **Mantê-los sincronizados é manual** — se você mudar um
bind/cor/opção, precisa editar os dois arquivos até o notebook também atualizar pra
Hyprland >=0.57 (aí dá pra aposentar o `.conf`).
