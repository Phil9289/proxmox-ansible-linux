#!/bin/bash
# ===========================================================================
# destroy-machines.sh - remet les disques des VM du labo a l'etat de l'image
#                       de base. TOUT est perdu : comptes, cles, services,
#                       adresses, journaux.
#
# POURQUOI CE N'EST PAS UN PLAYBOOK ANSIBLE
#   Ansible se connecte AUX machines pour agir. Il ne peut pas effacer le disque
#   de la machine sur laquelle il s'execute, ni recreer un disque depuis GNS3.
#   Cette operation se fait donc au niveau de GNS3, avec ses outils.
#
# CE QUE LE SCRIPT FAIT, POUR CHAQUE VM
#   1. arrete la VM
#   2. renomme son disque actuel (sauvegarde horodatee, jamais supprime)
#   3. cree un disque NEUF, vide, qui pointe sur l'image de base
#   Au demarrage suivant, la machine est comme au premier jour : l'image de base
#   est intacte et partagee, seuls les disques de travail sont recreees.
#
# CE QUE LE SCRIPT NE TOUCHE PAS
#   - l'image de base elle-meme (elle est en LECTURE seule pour les VM)
#   - le routeur VyOS : il n'a PAS de disque de travail issu d'une image, mais
#     une installation complete avec toute la configuration du reseau (adresses,
#     DHCP, routage). Le detruire couperait le labo entier. Il est donc laisse
#     tel quel, deliberement.
#   - la topologie GNS3 : liens, ports, reservations DHCP, proprietes des noeuds
#
# UTILISATION, SUR LA VM GNS3 :
#   bash destroy-machines.sh            montre ce qui serait fait, ne fait rien
#   bash destroy-machines.sh --oui      detruit pour de vrai
# ===========================================================================
set -uo pipefail

API=http://127.0.0.1/v2/projects/0868ca2f-c559-4923-aaad-de49094149a7
IMAGE_BASE=/opt/gns3/images/QEMU/ubuntu-26.10-server.qcow2
DOSSIER=/opt/gns3/projects/0868ca2f-c559-4923-aaad-de49094149a7/project-files/qemu
HORODATAGE=$(date +%Y%m%d-%H%M%S)

# Le routeur n'est pas dans cette liste : voir l'explication en tete de fichier.
MACHINES="dns ansible web web2 dhcp bdd backup proxy desktop siem"

if [ "${1:-}" != "--oui" ]; then
    echo "MODE SIMULATION : rien ne sera detruit."
    echo "Pour detruire pour de vrai :  bash destroy-machines.sh --oui"
    echo
fi

echo "########## 1. verification de l'image de base ##########"
if [ ! -f "$IMAGE_BASE" ]; then
    echo "  image de base INTROUVABLE : $IMAGE_BASE"
    echo "  arret immediat : sans elle, les disques recreees seraient vides."
    exit 1
fi
ls -lh "$IMAGE_BASE" | sed 's/^/  /'
echo "  (elle n'est jamais modifiee : tous les disques de travail en derivent)"

echo
echo "########## 2. arret de toutes les machines du labo ##########"
for nom in $MACHINES; do
    UUID=$(grep -l -- "-name $nom " "$DOSSIER"/*/qemu.log 2>/dev/null | head -1 | xargs -r dirname | xargs -r basename)
    if [ -z "$UUID" ]; then
        echo "  $nom : introuvable dans les journaux, ignore"
        continue
    fi
    if [ "${1:-}" = "--oui" ]; then
        curl -s --max-time 60 -X POST -H "Content-Type: application/json" \
             -d '{"force": true}' "$API/nodes/$UUID/stop" >/dev/null 2>&1
        echo "  $nom : arret demande"
    else
        echo "  $nom : serait arrete"
    fi
done
[ "${1:-}" = "--oui" ] && sleep 15

echo
echo "########## 3. recreation des disques de travail ##########"
for nom in $MACHINES; do
    UUID=$(grep -l -- "-name $nom " "$DOSSIER"/*/qemu.log 2>/dev/null | head -1 | xargs -r dirname | xargs -r basename)
    [ -z "$UUID" ] && continue
    DISQUE="$DOSSIER/$UUID/hda_disk.qcow2"
    if [ ! -f "$DISQUE" ]; then
        echo "  $nom : aucun disque trouve, ignore"
        continue
    fi
    if [ "${1:-}" = "--oui" ]; then
        mv "$DISQUE" "$DISQUE.remplace-$HORODATAGE"
        qemu-img create -f qcow2 -b "$IMAGE_BASE" -F qcow2 "$DISQUE" >/dev/null
        echo "  $nom : disque neuf ($(stat -c%s "$DISQUE") octets), ancien garde sous .remplace-$HORODATAGE"
    else
        echo "  $nom : disque recree depuis l'image de base (simulation)"
    fi
done

echo
echo "########## 4. etat final ##########"
echo "  Les anciens disques sont CONSERVES, pas supprimes :"
echo "    finissant par  .remplace-$HORODATAGE  dans $DOSSIER"
echo "  Pour recuperer une machine telle qu'elle etait, il suffit de remettre"
echo "  son ancien fichier a la place du nouveau."
echo
echo "  POUR REDEMARRER : depuis GNS3, il faut d'abord rouvrir le projet :"
echo "    curl -X POST $API/open"
echo "  puis demarrer VyOS en premier (c'est lui qui donne les adresses),"
echo "  ensuite les machines. Sans la cle SSH ni sudo, il faudra relancer"
echo "  l'etape 1 avec un mot de passe :"
echo "    ansible-playbook playbooks/site.yml --ask-pass"
echo "TERMINE"
