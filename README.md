# Escenario E1 - Intranet virtual con VirtualBox

Conxunto de scripts en **bash** que despregan de forma automática o escenario **E1** en VirtualBox: unha intranet (LAN) illada detrás dun router Debian, con servidores e clientes Windows, Ubuntu e Debian, clonados a partir de plantillas e configurados sen intervención manual mediante `vboxmanage guestcontrol`.

## Topoloxía

![Esquema do escenario E1](https://github.com/dani-medina/Escenario1_Creacion_e_configuracion_con_VBOXManage/blob/main/E1%20-%20Xilgaro%20-%20LAN.jpg?raw=true)

| Elemento | Detalle |
|---|---|
| Rede VirtualBox | Interna, nome `E1-LAN` |
| Rede IP | `10.1.0.0/16` |
| Router `E1-R-INT` | `eth0` en *bridge* coa rede do anfitrión (`192.168.TALLER.(X+50)/24`, GW `192.168.TALLER.253`, DNS `192.168.10.101`); `eth1` na LAN en `10.1.0.1/16`. Fai de gateway, activa o *forwarding* e carga regras `nftables` |
| Máquinas da LAN | Definidas en `Info-Maquinas-E1.txt` |

### Máquinas do escenario

| Nome | Plantilla | IP | Usuario |
|---|---|---|---|
| E1-XDC-01 | Windows 2025 Server 24H2 | 10.1.0.100 | administrador |
| E1-XDC-02 | Windows 2025 Server 24H2 | 10.1.0.101 | administrador |
| E1-XFS-01 | Windows 2025 Server 24H2 | 10.1.0.110 | administrador |
| E1-W-01 | Windows 11 Pro 25H2 | DHCP | administrador |
| E1-W-02 | Windows 11 Pro 25H2 | DHCP | administrador |
| E1-Trono-02 | Windows 11 Pro 25H2 | 10.1.0.3 | administrador |
| E1-Trono-01 | Ubuntu 24.04 Desktop | 10.1.0.2 | root |
| E1-VPNServer | Debian 13 Server | 10.1.0.4 | root |

## Requisitos

- Anfitrión GNU/Linux con **VirtualBox** e o comando `vboxmanage`.
- As plantillas xa **importadas en VirtualBox** cos nomes exactos que aparecen en `Plantillas.txt.orixinal` (por exemplo `Debian 13 Server - Plantilla`). Os guest additions deben estar instalados nelas, porque os scripts usan `guestcontrol`.
- Ferramentas habituais: `bash`, `sed`, `awk`, `ip`, `grep`.
- Cartafol `files/` ao carón dos scripts coas plantillas de configuración que copian ao convidado (`hosts`, `hostname`, `interfaces-INT`, `resolv.conf-INT` e `E1-R-INT/` con `interfaces`, `resolv.conf` e `nftables.conf`).

## Estrutura do proxecto

```
.
├── 01_Prepara_Contorna.bash        # Xera variables.bash e Plantillas.txt, crea a carpeta compartida
├── 02_Xera_Router_E1.bash          # Clona e configura o hardware da VM do router
├── 03_Configura-Router-E1.bash     # Configura o SO do router (hostname, IP, DNS, forwarding, nftables)
├── 04_Xera-Maquinas-E1.bash        # Clona as máquinas da LAN dende as plantillas
├── 05_Configura-Maquinas-E1.bash   # Configura IP, DNS e nome das máquinas da LAN
├── variables.bash.orixinal         # Plantilla das variables xerais (marcadores NOMETARXETA, TALLER...)
├── variables-Router-E1.bash        # Variables do router (usuario, plantilla, nome, IP interna)
├── Plantillas.txt.orixinal         # Mapa  ruta-do-OVA:nome-da-plantilla  (marcador USUARIO)
├── Info-Maquinas-E1.txt            # Inventario  NOME:PLANTILLA:IP:usuario:contrasinal
├── E1_-_Xilgaro_-_LAN.jpg          # Esquema da rede
└── files/                          # Ficheiros de configuración que se copian ás máquinas
```

> Os ficheiros `variables.bash` e `Plantillas.txt` **xéranse** ao executar `01_Prepara_Contorna.bash`; non hai que editalos a man.

## Configuración previa

### 1. `variables.bash.orixinal`

Contén dous bloques de parámetros de rede, **`INSTITUTO - ENRUTADO`** e **`CASA - ENRUTADO`**. Ambos definen as mesmas variables, polo que **o último ten prioridade**. Deixa activo só o que necesites e comenta o outro:

| Variable | Significado |
|---|---|
| `REDEINT` | Nome da rede interna de VirtualBox (`E1-LAN`) |
| `MASCARAINT` / `GWINT` | Máscara (prefixo) e gateway da LAN |
| `TARXETABRIDGE` | Tarxeta física do anfitrión para o *bridge* |
| `IPPUBLICA` / `MASCARAIPUBLICA` / `GWPUBLICA` | Datos da pata externa do router |
| `DNSINT` | DNS que se entrega ás máquinas |
| `IPANFITRION` | IP do anfitrión (usada nas regras de firewall do router) |

No modo instituto, `01_Prepara_Contorna.bash` detecta automaticamente a tarxeta por defecto e substitúe os marcadores:

- `NOMETARXETA` -> tarxeta de rede por defecto
- `TALLER` -> terceiro octeto da IP do anfitrión
- `ANFITRION` -> cuarto octeto da IP do anfitrión
- `ANFITRIONPLUS50` -> cuarto octeto + 50 (IP pública do router)

### 2. `Plantillas.txt.orixinal`

Cada liña ten o formato `ruta/ao/ficheiro.ova:Nome da plantilla`. O marcador `USUARIO` substitúese polo usuario que executa o script. Axusta as rutas ao teu sistema.

### 3. `Info-Maquinas-E1.txt`

Inventario das máquinas da LAN, cunha por liña:

```
NOME:PLANTILLA:IP:usuario:contrasinal
```

Se a IP é `DHCP`, o script non lle cambia a configuración de rede. O tipo de SO detéctase polo nome da plantilla (`Windows`, `Ubuntu`, `Debian`).

## Uso

Executa os scripts **en orde**, dende o cartafol do proxecto e co usuario que ten as VMs en VirtualBox:

```bash
chmod +x *.bash

./01_Prepara_Contorna.bash          # 1. Prepara a contorna
./02_Xera_Router_E1.bash            # 2. Crea a VM do router
./03_Configura-Router-E1.bash       # 3. Configura o router
./04_Xera-Maquinas-E1.bash          # 4. Crea as máquinas da LAN
./05_Configura-Maquinas-E1.bash t   # 5. Configura todas as máquinas
```

O script 05 recibe un parámetro obrigatorio:

```bash
./05_Configura-Maquinas-E1.bash t           # todas as máquinas
./05_Configura-Maquinas-E1.bash E1-Trono-01 # só unha máquina
```

## Que fai cada script

1. **`01_Prepara_Contorna.bash`**: detecta a tarxeta e a IP do anfitrión, xera `variables.bash` e `Plantillas.txt` a partir dos `.orixinal` e crea `~/Compartida-E1`.
2. **`02_Xera_Router_E1.bash`**: crea un *snapshot* da plantilla Debian 13 e fai un **clon enlazado** chamado `E1-R-INT`, no grupo `/E1`. A NIC 1 vai en *bridge* e a NIC 2 na rede interna `E1-LAN`. Engade a carpeta compartida `Compartida-E1`. Se a VM xa existe, non a toca.
3. **`03_Configura-Router-E1.bash`**: arranca o router, agarda a que acepte comandos e inxecta: `/etc/hosts`, `/etc/hostname`, `/etc/network/interfaces`, `/etc/resolv.conf`, o *IP forwarding* e `/etc/nftables.conf` (activando o servizo). Ao rematar apágao. Se o hostname xa coincide co nome, considera o router configurado.
4. **`04_Xera-Maquinas-E1.bash`**: para cada máquina de `Info-Maquinas-E1.txt` crea un *snapshot* da súa plantilla e un clon enlazado na rede interna `E1-LAN`, no grupo `/E1`, coa carpeta compartida. Se a máquina xa existe, sáltaa.
5. **`05_Configura-Maquinas-E1.bash`**: arranca cada máquina, agarda ata 60 intentos (5 s cada un) e configura por SO:
   - **Windows**: `New-NetIPAddress`, `Set-DnsClientServerAddress` e `Rename-Computer` por PowerShell.
   - **Ubuntu**: `nmcli` (IP, gateway, DNS, método manual), `/etc/hosts` e `/etc/hostname`.
   - **Debian**: `/etc/network/interfaces`, `/etc/resolv.conf`, `/etc/hosts` e `/etc/hostname`.

   O nome da máquina faise **ao final** e serve de marca de «xa configurada», polo que o script se pode relanzar sen repetir o traballo. Ao rematar, apaga cada máquina.

## Notas

- Os clones son **enlazados** (`--options=link`): ocupan pouco espazo, pero dependen do snapshot da plantilla. Non borres os snapshots `<MAQUINA>-SNAPSHOT` mentres existan os clones.
- As máquinas Ubuntu arrancan en modo *headless* porque o Ubuntu Desktop ás veces queda colgado ao cargar os guest additions.
- As credenciais están en texto plano en `Info-Maquinas-E1.txt` e `variables-Router-E1.bash`. Está pensado para un **laboratorio**; non subas contrasinais reais a un repositorio público.

## Licenza

Engade aquí a licenza do proxecto (por exemplo MIT ou GPL-3.0).