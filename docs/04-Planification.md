# Planification du projet

> A recopier dans l'onglet **Projects** de GitHub (colonnes : A faire / En cours / A valider / Termine).
> Chaque tache recoit un responsable et une estimation.

## Estimation et repartition des taches

| # | Tache | Estimation | Responsable | Statut |
|---|---|---|---|---|
| 1 | Installer Proxmox sur la machine physique | 2 h | | A faire |
| 2 | Creer la VM GNS3 (RAM dynamique 2-30 Go) | 2 h | | A faire |
| 3 | Creer le depot GitHub + ajouter les membres et l'enseignant | 30 min | | A faire |
| 4 | Creer le board GitHub et repartir les taches | 1 h | | A faire |
| 5 | Structure du depot Ansible (roles, inventaire) | 2 h | | A faire |
| 6 | Role `common` (paquets, hosts, timezone) | 1 h | | A faire |
| 7 | Serveur Ansible (installation + cles SSH) | 1 h | | A faire |
| 8 | Role `dhcp` + tests client | 3 h | | A faire |
| 9 | Role `dns` (zones directe + inverse + forwarders) | 4 h | | A faire |
| 10 | Role `web` + virtualhosts | 3 h | | A faire |
| 11 | Role `bdd` + utilisateurs/permissions | 3 h | | A faire |
| 12 | Role `haproxy` (repartition de charge) | 3 h | | A faire |
| 13 | Role `backup` + tests de restauration | 3 h | | A faire |
| 14 | Client Ubuntu Desktop en DHCP | 2 h | | A faire |
| 15 | README + documentation + journal de bord | 3 h | | A faire |
| 16 | Preparer la presentation orale | 3 h | | A faire |

## Correspondance avec la grille d'evaluation

| Critere | Points | Element du depot |
|---|---|---|
| 1. Proxmox | 5 | `docs/03-Proxmox-GNS3.md` |
| 2. VM GNS3 | 5 | `docs/03-Proxmox-GNS3.md` |
| 3. Deploiement Ansible | 5 | `site.yml`, `roles/` |
| 4. Client Ubuntu Desktop | 5 | inventaire `[clients]` |
| 5. Serveur DHCP | 5 | `roles/dhcp/` |
| 6. Serveur DNS | 10 | `roles/dns/` |
| 7. Serveur Web | 5 | `roles/web/` |
| 8. Serveur BDD | 5 | `roles/bdd/` |
| 9. Repartition de charge | 5 | `roles/haproxy/` |
| 10. Sauvegarde | 5 | `roles/backup/` |
| 11. Documentation et GitHub | 10 | `README.md`, `docs/` |
| 12. Planification et suivi | 10 | GitHub Projects |

## Rencontres de suivi

| Date | Presence | Avancement | Prochaines etapes |
|---|---|---|---|
| 2024-11-25 | | | |
| 2024-12-02 | | | |
