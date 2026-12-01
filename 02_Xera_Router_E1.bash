#!/bin/bash
set -Eeuo pipefail

info() { echo "[OK] $*"; }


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
MAQUINA="${NOMEROUTER}"
NOMESNAPSHOT="${MAQUINA}-SNAPSHOT"

if ! vboxmanage list vms | grep -w ${MAQUINA} > /dev/null; then
	
	# Creamos un snapshot por cada plantilla para poder facer clons enlazados só no caso que non exista previamente.
	if ! vboxmanage snapshot "${PLANTILLAROUTER}" list | grep ${NOMESNAPSHOT}  > /dev/null; then
		echo Facendo snapshot da plantilla
		vboxmanage snapshot "${PLANTILLAROUTER}" take ${NOMESNAPSHOT} 
	fi
	
	vboxmanage clonevm "${PLANTILLAROUTER}" --options=link  --name ${MAQUINA}  --register --snapshot=${NOMESNAPSHOT}
	vboxmanage modifyvm ${MAQUINA} --groups ""
	vboxmanage modifyvm ${MAQUINA} --groups "/E1"
	vboxmanage modifyvm ${MAQUINA} --boot1 disk
	#O primeiro NIC ten que estar en bridge
	vboxmanage modifyvm ${MAQUINA} --nic1 bridged
	vboxmanage modifyvm ${MAQUINA} --bridgeadapter1 ${TARXETABRIDGE}
	vboxmanage modifyvm ${MAQUINA} --macaddress1 auto
	vboxmanage modifyvm ${MAQUINA} --nic2 intnet --intnet2 ${REDEINT}
	vboxmanage modifyvm ${MAQUINA} --macaddress2 auto
	vboxmanage sharedfolder add ${MAQUINA} --name=Compartida-E1 --hostpath=${HOME}/Compartida-E1 --automount 
fi
