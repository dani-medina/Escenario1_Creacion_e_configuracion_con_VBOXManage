#!/bin/bash


if [[ ! -f variables.bash ]]; then
    echo "ERRO: non existe o ficheiro variables.bash" >&2
    exit 1
fi
source variables.bash


## PREPRANDO ARQUIVO PLANTILLAS
FICHEIROPLANTILLASORIXINAL="Plantillas.txt.orixinal"
FICHEIROPLANTILLAS="Plantillas.txt"
sed  "s/USUARIO/${USER}/g" ${FICHEIROPLANTILLASORIXINAL} > ${FICHEIROPLANTILLAS}   




#Modificamos IFS para que non faga saltos no bucle cos espazos dos nomes das variables.
IFS=$'\n'




#Creamos as máquinas da rede interna coa axuda de FicheroMaquinas
for PLANTILLA in $(cat ${FICHEIROPLANTILLAS} | cut -f 2 -d :);
do
	for LINEA in $(cat ${FICHEROMAQUINAS} | grep "${PLANTILLA}" )
	do
		MAQUINA=$(echo ${LINEA} | cut -d : -f 1)
		NOMESNAPSHOT=$MAQUINA-"SNAPSHOT"
		# Creamos un snapshot por cada plantilla para poder facer clons enlazados só no caso que non exista previamente.
		if ! vboxmanage snapshot "${PLANTILLA}" list | grep ${NOMESNAPSHOT}  > /dev/null; then
			echo Facendo snapshot da plantilla
			vboxmanage snapshot "${PLANTILLA}" take ${NOMESNAPSHOT} 
		fi
		if ! vboxmanage list vms | grep -F "\"${MAQUINA}\"" > /dev/null; then
			echo "CREANDO MAQUINA ${MAQUINA}"
			vboxmanage clonevm ${PLANTILLA} --options=link  --name ${MAQUINA}  --register --snapshot=${NOMESNAPSHOT}
			vboxmanage modifyvm ${MAQUINA} --groups ""
			vboxmanage modifyvm ${MAQUINA} --groups "/E1"
			vboxmanage modifyvm ${MAQUINA} --boot1 disk
			vboxmanage modifyvm ${MAQUINA} --nic1 intnet --intnet1 ${REDEINT}
			vboxmanage modifyvm ${MAQUINA} --macaddress1 auto
			vboxmanage sharedfolder add ${MAQUINA} --name=Compartida-E1 --hostpath=${HOME}/Compartida-E1 --automount
		else
			echo "A máquina ${MAQUINA} xa existe. "
		fi
	done
done







