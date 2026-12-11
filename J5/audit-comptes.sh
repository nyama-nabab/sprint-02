#!/bin/bash
#===============================================================
# Nom    : audit-comptes.sh
# Objet  : Audit des comptes Sonagri vs fichier CSV (M. Adjovi)
# Usage  : sudo ./audit-comptes.sh personnel-test.csv
#===============================================================

set -euo pipefail

if [[ $EUID -ne 0 ]]; then
    echo "Erreur : Ce script doit être lancé avec sudo." >&2
    exit 1
fi

if [[ $# -ne 1 || ! -r "$1" ]]; then
    echo "Usage : $0 <fichier.csv>" >&2
    exit 1
fi

CSV="$1"
COMPTES_ADMIN_LOCAUX=("karim" "ubuntu")

echo "==============================================================="
echo " RAPPORT D'AUDIT DES COMPTES SONAGRI — $(date '+%Y-%m-%d %H:%M')"
echo "==============================================================="

# 1. Nombre de comptes humains actifs (UID >= 1000 et < 65534)
mapfile -t COMPTES_SYS < <(awk -F: '$3>=1000 && $3<65534 {print $1}' /etc/passwd)
echo ""
echo "1. Nombre de comptes humains sur le système : ${#COMPTES_SYS[@]}"

# 2. Comptes présents sur le système mais absents du CSV (fantômes)
echo ""
echo "2. Comptes présents sur le système mais ABSENTS du CSV (fantômes) :"
NB_FANTOMES=0
for user in "${COMPTES_SYS[@]}"; do
    est_admin_local=false
    for adm in "${COMPTES_ADMIN_LOCAUX[@]}"; do
        [[ "$user" == "$adm" ]] && est_admin_local=true
    done
    [[ "$est_admin_local" == true ]] && continue

    if ! awk -F';' 'NR>1 {print $3}' "$CSV" | grep -qx "$user"; then
        echo "   [ALERTE FANTÔME] Compte non répertorié dans le CSV : $user"
        ((NB_FANTOMES++)) || true
    fi
done
[[ $NB_FANTOMES -eq 0 ]] && echo "   Aucun compte fantôme détecté."

# 3. Comptes du CSV non créés sur le système
echo ""
echo "3. Comptes du CSV NON CRÉÉS sur le système :"
NB_MANQUANTS=0
while IFS=';' read -r nom prenom identifiant role service site || [[ -n "$identifiant" ]]; do
    [[ -z "$identifiant" ]] && continue
    if ! getent passwd "$identifiant" > /dev/null 2>&1; then
        echo "   [MANQUANT] $identifiant ($prenom $nom)"
        ((NB_MANQUANTS++)) || true
    fi
done < <(tail -n +2 "$CSV")
[[ $NB_MANQUANTS -eq 0 ]] && echo "   Tous les comptes du CSV sont bien présents."

# 4. Date de dernière connexion de chaque compte
echo ""
echo "4. Date de dernière connexion des comptes humains :"
for user in "${COMPTES_SYS[@]}"; do
    lastlog -u "$user" | tail -n 1
done
echo "==============================================================="
