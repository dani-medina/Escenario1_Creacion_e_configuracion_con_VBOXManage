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

if [[ ! -f ${FICHEROMAQUINAS} ]]; then
    echo "ERRO: non existe o ficheiro ${FICHEROMAQUINAS}" >&2
    exit 1
fi

#Modificamos IFS para que non faga saltos no bucle cos espazos dos nomes das variables.
IFS=$'\n'
MAXINTENTOS=60

if [ $# -ne 1 ]; then
	echo Erro nos parametros.
	echo "Primeiro parametro pode ser t =\> configura todas as maquinas do escenario"
	echo "Primeiro parametro pode ser o nome dunha máquina e configura só esa máquina."  
	exit 1
fi

if [ "$1" = "t" ]; then
	cat ${FICHEROMAQUINAS} > /tmp/ListaMaquinas.txt
else
	grep "^$1:" ${FICHEROMAQUINAS} > /tmp/ListaMaquinas.txt
fi

if [ ! -s /tmp/ListaMaquinas.txt ]; then
	erro "Non hai ningunha máquina $1 en ${FICHEROMAQUINAS}"
fi

FICHEROMAQUINAS=/tmp/ListaMaquinas.txt

#Comezamos a configurar os equipos Windows
POWERSHELL="C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe" 
for LINEA in $(cat ${FICHEROMAQUINAS} | grep Windows); do
	MAQUINA=$(echo ${LINEA} | cut -d : -f 1)
	IP=$(echo ${LINEA} | cut -d : -f 3)
	USUARIO=$(echo ${LINEA} | cut -d : -f 4)
	CONTRASINAL=$(echo ${LINEA} | cut -d : -f 5)
	
	if ! vboxmanage list runningvms | grep -F "\"${MAQUINA}\"" > /dev/null; then
		vboxmanage startvm ${MAQUINA} && info "Arrancando ${MAQUINA}"
	fi
	
	EXITCODE=1
	INTENTOS=0
	#Esperamos a que a maquina estea dispoñible para a inxección de comandos
	while [ ${EXITCODE} -ne 0 ];
	do
		vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			run ${POWERSHELL} \
			-- -command Get-Date > /dev/null 2>/dev/null
		EXITCODE=$?
		if [ ${EXITCODE} -ne 0 ]; then
			INTENTOS=$((INTENTOS + 1))
			if [ ${INTENTOS} -ge ${MAXINTENTOS} ]; then
				erro "A máquina ${MAQUINA} non respondeu a tempo"
			fi
			echo "Esperando a que máquina ${MAQUINA} estea dispoñible para a inxección de comandos"
			sleep 5
		fi
	done
	NOME=$(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run  ${POWERSHELL} \
		-- -command Invoke-Expression -Command 'hostname' |  tr -d '\r\n')

 	if [ "${NOME}" = "${MAQUINA}" ]; then 
		echo A máquina ${MAQUINA} xa foi configurada previamente.
	else 
		# IP, MASCARA e GATEWAY
		if [ ! "${IP}" = "DHCP" ]; then
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run  ${POWERSHELL} \
				-- -command New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress ${IP} -PrefixLength ${MASCARAINT} -DefaultGateway ${GWINT} > /dev/null && info "Cambiando a IP de ${MAQUINA}") \
				|| erro "Non foi posible cambiar a IP de ${MAQUINA}"

			# DNS
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run  ${POWERSHELL} \
				-- -command Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses ${DNSINT} && info "Cambiando o DNS de ${MAQUINA}") \
				|| erro "Non foi posible cambiar o DNS de ${MAQUINA}"
		fi

		# Renomeado do equipo ao final: funciona como marca de máquina configurada
		(vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			run  ${POWERSHELL} \
			-- -command Rename-Computer ${MAQUINA} && info "Cambiando o nome da máquina ${MAQUINA}") \
			|| erro "Non foi posible cambiar o nome da máquina ${MAQUINA}"
	fi
	
	# Apagado da máquina
	(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run  ${POWERSHELL} \
		-- -command Stop-Computer && info "Apagando ${MAQUINA}") \
		|| erro "Non foi posible apagar ${MAQUINA}"
done


# Configura Equipos Ubuntu

for LINEA in $(cat ${FICHEROMAQUINAS} | grep Ubuntu); do
	MAQUINA=$(echo ${LINEA} | cut -d : -f 1)
	IP=$(echo ${LINEA} | cut -d : -f 3)
	USUARIO=$(echo ${LINEA} | cut -d : -f 4)
	CONTRASINAL=$(echo ${LINEA} | cut -d : -f 5)
	
	if ! vboxmanage list runningvms | grep -F "\"${MAQUINA}\"" > /dev/null; then
		vboxmanage modifyvm ${MAQUINA} --defaultfrontend headless # Isto é debido a que Ubuntu Desktop queda colgado cando arranca as guesaddtions ás veces.
		vboxmanage startvm ${MAQUINA} && info "Arrancando ${MAQUINA}"
	fi

	EXITCODE=1
	INTENTOS=0
	while [ ${EXITCODE} -ne 0 ];
	do
		vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			run --exe "/bin/uptime" > /dev/null 2>/dev/null
		EXITCODE=$?
		if [ ${EXITCODE} -ne 0 ]; then
			INTENTOS=$((INTENTOS + 1))
			if [ ${INTENTOS} -ge ${MAXINTENTOS} ]; then
				erro "A máquina ${MAQUINA} non respondeu a tempo"
			fi
			echo "Esperando a que máquina ${MAQUINA} estea dispoñible para a inxección de comandos"
			sleep 5s
		fi
	done
	NOME=$(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run  --exe "/bin/hostname" |  tr -d '\r\n')

 	if [ "${NOME}" = "${MAQUINA}" ]; then 
		echo A máquina ${MAQUINA} xa foi configurada previamente.
	else 
		if [ ! "${IP}" = "DHCP" ]; then
			
			NOMENMCLI=$(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- -t -f NAME,TYPE con show --active | grep ethernet | cut -f 1 -d : )
			if [ -z "${NOMENMCLI}" ]; then
				erro "Non se atopou a conexión ethernet activa en ${MAQUINA}"
			fi

			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- con mod ${NOMENMCLI} ipv4.addresses ${IP}/${MASCARAINT} && info "Cambiando a IP de ${MAQUINA}") \
				|| erro "Non foi posible cambiar a IP de ${MAQUINA}"
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- con mod ${NOMENMCLI} ipv4.gateway ${GWINT} && info "Cambiando o gateway de ${MAQUINA}") \
				|| erro "Non foi posible cambiar o gateway de ${MAQUINA}"
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- con mod ${NOMENMCLI} ipv4.dns ${DNSINT} && info "Cambiando o DNS de ${MAQUINA}") \
				|| erro "Non foi posible cambiar o DNS de ${MAQUINA}"
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- con mod ${NOMENMCLI} ipv4.method manual && info "Configurando IP manual en ${MAQUINA}") \
				|| erro "Non foi posible poñer a IP manual en ${MAQUINA}"
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/nmcli" -- con up ${NOMENMCLI} && info "Reiniciada a conexión de ${MAQUINA}") \
				|| erro "Non foi posible reiniciar a conexión de ${MAQUINA}"
		fi

		# hosts e hostname ao final: funcionan como marca de máquina configurada
		sed "s/CAMBIAME/${MAQUINA}/g" files/hosts > /tmp/hosts-${MAQUINA}
		(vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			copyto /tmp/hosts-${MAQUINA} /etc/hosts && info "Cambiado /etc/hosts de ${MAQUINA}") \
			|| erro "Non foi posible cambiar /etc/hosts en ${MAQUINA}"

		sed "s/CAMBIAME/${MAQUINA}/g" files/hostname > /tmp/hostname-${MAQUINA}
		(vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			copyto /tmp/hostname-${MAQUINA} /etc/hostname && info "Cambiado /etc/hostname de ${MAQUINA}") \
			|| erro "Non foi posible cambiar /etc/hostname en ${MAQUINA}"
	fi		
	
	vboxmanage controlvm ${MAQUINA} acpipowerbutton && info "Apagando ${MAQUINA}"
done


#Configuramos equipos Debian Server

for LINEA in $(cat ${FICHEROMAQUINAS} | grep Debian); do
	MAQUINA=$(echo ${LINEA} | cut -d : -f 1)
	IP=$(echo ${LINEA} | cut -d : -f 3)
	USUARIO=$(echo ${LINEA} | cut -d : -f 4)
	CONTRASINAL=$(echo ${LINEA} | cut -d : -f 5)
	if ! vboxmanage list runningvms | grep -F "\"${MAQUINA}\"" > /dev/null; then
		vboxmanage startvm ${MAQUINA} && info "Arrancando ${MAQUINA}"
	fi
	
	EXITCODE=1
	INTENTOS=0
	#Esperamos a que a maquina estea dispoñible para a inxección de comandos
	while [ ${EXITCODE} -ne 0 ];
	do
		vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			run --exe "/bin/uptime" > /dev/null 2>/dev/null
		EXITCODE=$?
		if [ ${EXITCODE} -ne 0 ]; then
			INTENTOS=$((INTENTOS + 1))
			if [ ${INTENTOS} -ge ${MAXINTENTOS} ]; then
				erro "A máquina ${MAQUINA} non respondeu a tempo"
			fi
			echo "Esperando a que máquina ${MAQUINA} estea dispoñible para a inxección de comandos"
			sleep 5s
		fi
	done
	NOME=$(vboxmanage guestcontrol ${MAQUINA} \
		--username ${USUARIO} \
		--password ${CONTRASINAL} \
		run  --exe "/bin/hostname" |  tr -d '\r\n')

 	if [ "${NOME}" = "${MAQUINA}" ]; then 
		echo A máquina ${MAQUINA} xa foi configurada previamente.
	else 
		if [ ! "${IP}" = "DHCP" ]; then
			sed "s/CAMBIAME/${IP}/g" files/interfaces-INT > /tmp/interfaces-${MAQUINA}
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				copyto /tmp/interfaces-${MAQUINA} /etc/network/interfaces && info "Cambiando a IP de ${MAQUINA}") \
				|| erro "Non foi posible cambiar a IP de ${MAQUINA}"
			
			vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				run --exe "/usr/bin/systemctl" -- stop networking


			sed "s/CAMBIAME/${DNSINT}/g" files/resolv.conf-INT > /tmp/resolv.conf-${MAQUINA}
			(vboxmanage guestcontrol ${MAQUINA} \
				--username ${USUARIO} \
				--password ${CONTRASINAL} \
				copyto /tmp/resolv.conf-${MAQUINA} /etc/resolv.conf && info "Cambiando o DNS de ${MAQUINA}") \
				|| erro "Non foi posible cambiar o DNS de ${MAQUINA}"
		fi

		# hosts e hostname ao final: funcionan como marca de máquina configurada
		sed "s/CAMBIAME/${MAQUINA}/g" files/hosts > /tmp/hosts-${MAQUINA}
		(vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			copyto /tmp/hosts-${MAQUINA} /etc/hosts && info "Cambiado /etc/hosts de ${MAQUINA}") \
			|| erro "Non foi posible cambiar /etc/hosts en ${MAQUINA}"

		sed "s/CAMBIAME/${MAQUINA}/g" files/hostname > /tmp/hostname-${MAQUINA}
		(vboxmanage guestcontrol ${MAQUINA} \
			--username ${USUARIO} \
			--password ${CONTRASINAL} \
			copyto /tmp/hostname-${MAQUINA} /etc/hostname && info "Cambiado /etc/hostname de ${MAQUINA}") \
			|| erro "Non foi posible cambiar /etc/hostname en ${MAQUINA}"
	fi	
	
	vboxmanage controlvm ${MAQUINA} acpipowerbutton && info "Apagando ${MAQUINA}"
done