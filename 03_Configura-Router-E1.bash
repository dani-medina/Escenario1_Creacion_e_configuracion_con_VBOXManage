#!/bin/bash
#set -Eeuo pipefail
info() { echo "[OK] $*"; }
erro() { echo "ERRO: $*" >&2; exit 1; }

cd "$(dirname "$(readlink -f "$0")")"

if [[ ! -f variables.bash ]]; then
    echo "ERRO: non existe o ficheiro variables.bash" >&2
    exit 1
fi
source variables.bash
if [[ ! -f variables-Router-E1.bash ]]; then
    echo "ERRO: non existe o ficheiro variables-Router-E1.bash" >&2
    exit 1
fi
source variables-Router-E1.bash

#Configuramos R-INT


MAQUINA=${NOMEROUTER}

USUARIO=${USUARIORINT}
CONTRASINAL=${CONTRASINALRINT}

if ! vboxmanage list runningvms | grep "${MAQUINA}" > /dev/null; then
	vboxmanage startvm ${MAQUINA}
fi

EXITCODE=1
while [ ${EXITCODE} -ne 0 ];
do
	vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run --exe "/bin/uptime" > /dev/null 2>/dev/null 
	EXITCODE=$?
	echo "Esperando a que máquina ${MAQUINA} estea dispoñible para a inxección de comandos"
	sleep 5s
	
done
NOME=$(vboxmanage guestcontrol ${MAQUINA} \
	--username ${USUARIO} \
	--password ${CONTRASINAL} \
	run  --exe "/bin/hostname" |  tr -d '\r\n')

if [ "${NOME}" = "${MAQUINA}" ]; then 
	echo A máquina xa foi configurada previamente.
else 

	sed "s/CAMBIAME/${MAQUINA}/g" files/hosts > /tmp/hosts-${MAQUINA}
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/hosts-${MAQUINA} /etc/hosts && info "Cambiando o nome da máquina") \
		|| erro "Non foi posible cambiar o nome da máquina en /etc/hosts"

	
	sed "s/CAMBIAME/${MAQUINA}/g" files/hostname > /tmp/hostname-${MAQUINA}
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/hostname-${MAQUINA} /etc/hostname && info "Cambiando o nome da máquina" ) \
		|| erro "Non foi posible cambiar o nome da máquina en /etc/hostname"
		
	
	sed "s/IPPUBLICA/${IPPUBLICA}/g" files/E1-R-INT/interfaces | \
		sed "s/MASCARAPUBLICA/${MASCARAIPUBLICA}/g" | \
		sed "s/GWPUBLICA/${GWPUBLICA}/g" | \
		sed "s/IPINT/${IPINT}/g" | \
		sed "s/MASCARAINT/${MASCARAINT}/g" \
		> /tmp/interfaces-${MAQUINA}
			
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/interfaces-${MAQUINA} /etc/network/interfaces && info "Cambiando a IP da máquina" ) \
		|| erro "Non foi posible cambiar a IP da máquina"
	
	vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run --exe "/usr/bin/systemctl" -- stop networking


	sed "s/DNS/${DNSINT}/g" files/E1-R-INT/resolv.conf > /tmp/resolv.conf-${MAQUINA}

	if vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/resolv.conf-${MAQUINA} /etc/resolv.conf; then

		info "Cambiando o DNS"
	else
		erro "Cambiando o DNS"
	fi



	
	echo "net.ipv4.ip_forward=1" > /tmp/enable-forwarding.conf
	
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/enable-forwarding.conf /etc/sysctl.d/ && info "Activando o forwarding" ) \
		|| erro "Activando o forwarding"


	sed "s/IPPUBLICA/${IPPUBLICA}/g" files/E1-R-INT/nftables.conf | \
		sed "s/IPANFITRION/${IPANFITRION}/g" > /tmp/nftables.conf-${MAQUINA}	

	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		copyto /tmp/nftables.conf-${MAQUINA} /etc/nftables.conf && info "Copiado o ficheiro de regras de firewall" ) \
		|| erro "Copiado o ficheiro de regras de firewall"


		
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run --exe "/usr/bin/systemctl" -- enable nftables && info "Activado o servizo nftables" ) \
		|| erro "Activado o servizo nftables"
fi	
vboxmanage controlvm ${MAQUINA} acpipowerbutton	

