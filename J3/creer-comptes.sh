sudo tee /opt/sonagri/scripts/creer-comptes.sh > /dev/null << 'EOF'
#!/bin/bash
#===============================================================
# Nom    : creer-comptes.sh (v2)
# Objet  : Création idempotente et sécurisée des comptes Sonagri
# Usage  : sudo ./creer-comptes.sh personnel-test.csv
#===============================================================

set -euo pipefail

#--- Constantes ------------------------------------------------
readonly ROLES_VALIDES=("admin" "dev" "guest")
readonly FICHIER_MDP="/root/mdp-initiaux.csv"
readonly JOURNAL="/var/log/sonagri-comptes.log"

#--- Compteurs -------------------------------------------------
NB_CREES=0
NB_IGNORES=0
NB_ERREURS=0

#--- Fonctions -------------------------------------------------
log() {
    local niveau="$1"; shift
    local message="[$(date '+%Y-%m-%d %H:%M:%S')] [$niveau] $*"
    echo "$message"
    echo "$message" >> "$JOURNAL"
}

erreur_fatale() {
    log "FATAL" "$*"
    exit 1
}

verifier_prerequis() {
    [[ $EUID -eq 0 ]] || erreur_fatale "Ce script doit être lancé avec sudo."
    [[ $# -eq 1 ]] || erreur_fatale "Usage : $0 <fichier.csv>"
    [[ -f "$1" ]] || erreur_fatale "Fichier introuvable : $1"
    [[ -r "$1" ]] || erreur_fatale "Fichier illisible : $1"
}

role_valide() {
    local role_teste="$1"
    for r in "${ROLES_VALIDES[@]}"; do
        [[ "$r" == "$role_teste" ]] && return 0
    done
    return 1
}

#--- Programme principal ---------------------------------------
main() {
    verifier_prerequis "$@"
    local fichier="$1"

    # Initialisation sécurisée du fichier des mots de passe
    touch "$FICHIER_MDP"
    chmod 600 "$FICHIER_MDP"

    # S'assurer que les groupes autorisés existent (idempotent)
    for grp in "${ROLES_VALIDES[@]}"; do
        getent group "$grp" > /dev/null 2>&1 || groupadd "$grp"
    done

    log "INFO" "Démarrage du traitement de $fichier"

    # Lecture ligne par ligne en ignorant l'en-tête
    while IFS=';' read -r nom prenom identifiant role service site || [[ -n "$nom" ]]; do
        # Ignorer les lignes totalement vides
        if [[ -z "${nom// }" && -z "${prenom// }" && -z "${identifiant// }" ]]; then
            continue
        fi

        # Vérifier la présence des champs obligatoires
        if [[ -z "$nom" || -z "$prenom" || -z "$identifiant" || -z "$role" ]]; then
            log "ERREUR" "Ligne malformée ou champ manquant : $nom;$prenom;$identifiant;$role"
            ((NB_ERREURS++)) || true
            continue
        fi

        # Valider le rôle autorisé
        if ! role_valide "$role"; then
            log "ERREUR" "Rôle invalide '$role' pour l'identifiant '$identifiant'"
            ((NB_ERREURS++)) || true
            continue
        fi

        # Idempotence : vérifier si le compte existe déjà
        if getent passwd "$identifiant" > /dev/null 2>&1; then
            log "SKIP" "Le compte $identifiant existe déjà (ignoré)"
            ((NB_IGNORES++)) || true
            continue
        fi

        # Création du compte, mot de passe aléatoire et expiration forcée
        useradd -m -s /bin/bash -c "$prenom $nom ($service - $site)" -G "$role" "$identifiant"
        local mdp
        mdp=$(openssl rand -base64 12)
        echo "$identifiant:$mdp" | chpasswd
        chage -d 0 "$identifiant"

        echo "$identifiant;$mdp" >> "$FICHIER_MDP"
        log "OK" "Compte $identifiant créé (groupe : $role)"
        ((NB_CREES++)) || true

    done < <(tail -n +2 "$fichier")

    log "INFO" "Terminé — $NB_CREES créés, $NB_IGNORES ignorés, $NB_ERREURS erreurs"
}

main "$@"
EOF
