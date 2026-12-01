#!/bin/bash
set -euo pipefail

info() { echo "[OK] $*"; }


## PREPARANDO ARQUIVO VARIABLES.bash

FICHEIROVARIABLESORIXINAL="variables.bash.orixinal"
FICHEIROVARIABLES="variables.bash"
# Comprobamos que existe a plantilla orixinal
if [[ ! -f "$FICHEIROVARIABLESORIXINAL" ]]; then
    echo "ERRO: non existe o ficheiro $FICHEIROVARIABLESORIXINAL" >&2
    exit 1
fi

NOMETARXETA=$(ip -o -4 route show to default | awk '{print $5; exit}')
if [[ -z "$NOMETARXETA" ]]; then
    echo "ERRO: non se puido detectar a tarxeta de rede por defecto" >&2
    exit 1
fi

# IP da tarxeta
IPANFITRION=$(ip -o -4 addr show dev "$NOMETARXETA" | awk '{split($4, a, "/"); print a[1]; exit}')
if [[ -z "$IPANFITRION" ]]; then
    echo "ERRO: non se puido obter a IP da tarxeta $NOMETARXETA" >&2
    exit 1
fi



TALLER=$(echo "$IPANFITRION" | cut -d. -f3)

ANFITRION=$(echo "$IPANFITRION" | cut -d. -f4)

ANFITRIONPLUS50=$(( ANFITRION + 50 ))


sed  "s/NOMETARXETA/${NOMETARXETA}/g"  ${FICHEIROVARIABLESORIXINAL} | sed "s/TALLER/${TALLER}/g" | sed "s/\bANFITRION\b/${ANFITRION}/g" | sed "s/ANFITRIONPLUS50/${ANFITRIONPLUS50}/g" > ${FICHEIROVARIABLES}   


source ${FICHEIROVARIABLES}
info "Xerado $FICHEIROVARIABLES (tarxeta=$NOMETARXETA, IPANFITRION=$IPANFITRION)"


## PREPRANDO ARQUIVO PLANTILLAS
FICHEIROPLANTILLASORIXINAL="Plantillas.txt.orixinal"
FICHEIROPLANTILLAS="Plantillas.txt"
if [[ ! -f "$FICHEIROPLANTILLASORIXINAL" ]]; then
    echo "ERRO: non existe o ficheiro $FICHEIROPLANTILLASORIXINAL" >&2
    exit 1
fi
sed  "s/USUARIO/${USER}/g" ${FICHEIROPLANTILLASORIXINAL} > ${FICHEIROPLANTILLAS}   
info "Xerado $FICHEIROPLANTILLAS para o usuario $USER"




# Creación da cartafol compartida
if [ ! -e ${HOME}/Compartida-E1 ]; then
	mkdir ${HOME}/Compartida-E1
fi
info "Carpeta ${HOME}/Compartida-E1 lista"

echo "Script rematado correctamente."
