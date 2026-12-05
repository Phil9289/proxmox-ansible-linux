# Planification du projet

> Équipe de **2 membres**. À recopier dans l'onglet **Projects** de GitHub
> (colonnes : À faire / En cours / À valider / Terminé).
> Chaque tâche reçoit un responsable et une estimation.

## Estimation et répartition des tâches

| # | Tâche | Estimation | Responsable | Statut |
|---|---|---|---|---|
| 1 | Installer Proxmox sur la machine physique | 2 h | Membre 1 | À faire |
| 2 | Créer la VM GNS3 (RAM dynamique 2-30 Go) | 2 h | Membre 1 | À faire |
| 3 | Créer le dépôt GitHub + ajouter l'autre membre et l'enseignant | 30 min | Membre 2 | À faire |
| 4 | Créer le board GitHub et répartir les tâches | 1 h | Membre 2 | À faire |
| 5 | Structure du dépôt Ansible (rôles, inventaire) | 2 h | Membre 1 | Fait |
| 6 | Rôle `common` (paquets, hosts, timezone) | 1 h | Membre 1 | Fait |
| 7 | Serveur Ansible (installation + clés SSH) | 1 h | Membre 1 | À faire |
| 8 | Rôle `dhcp` + tests client | 3 h | Membre 1 | À faire |
| 9 | Rôle `dns` (zones directe + inverse + forwarders) | 4 h | Membre 1 | À faire |
| 10 | Rôle `web` + virtualhosts | 3 h | Membre 2 | À faire |
| 11 | Rôle `bdd` + utilisateurs/permissions | 3 h | Membre 2 | À faire |
| 12 | Répartition de charge / tolérance de panne | 3 h | Membre 2 | À faire |
| 13 | Rôle `backup` + tests de restauration | 3 h | Membre 2 | À faire |
| 14 | Client Ubuntu Desktop en DHCP | 2 h | Membre 2 | À faire |
| 15 | README + documentation + journal de bord | 3 h | Membre 2 | À faire |
| 16 | Préparer la présentation orale (30-45 min) | 4 h | Les 2 | À faire |

Total estimé : environ 37 h, soit ~18 h par membre.

## Répartition par membre

**Membre 1 — Infrastructure et réseau**
Proxmox, VM GNS3, serveur Ansible, rôle `common`, serveurs **DHCP** et **DNS**.
(Soit 9 tâches, ~16 h.)

**Membre 2 — Services et documentation**
Serveur **web**, base de données **MariaDB**, répartition de charge / tolérance de panne,
**sauvegarde**, client **Ubuntu Desktop**, documentation et journal de bord.
(Soit 8 tâches, ~19 h.)

**En commun** — la présentation orale : se répartir le temps de parole et les manipulations.

> Équipe de 2 alors que l'énoncé demande 3 ou 4 étudiants : à signaler à l'enseignant
> dès la prochaine rencontre de suivi.

## Correspondance avec la grille d'évaluation

| Critère | Points | Élément du dépôt |
|---|---|---|
| 1. Proxmox | 5 | `docs/03-Proxmox-GNS3.md` |
| 2. VM GNS3 | 5 | `docs/03-Proxmox-GNS3.md` |
| 3. Déploiement Ansible | 5 | `site.yml`, `roles/` |
| 4. Client Ubuntu Desktop | 5 | inventaire `[clients]` |
| 5. Serveur DHCP | 5 | `roles/dhcp/` |
| 6. Serveur DNS | 10 | `roles/dns/` |
| 7. Serveur Web | 5 | `roles/web/` |
| 8. Serveur BDD | 5 | `roles/bdd/` |
| 9. Répartition de charge | 5 | `roles/haproxy/` |
| 10. Sauvegarde | 5 | `roles/backup/` |
| 11. Documentation et GitHub | 10 | `README.md`, `docs/` |
| 12. Planification et suivi | 10 | GitHub Projects |

## Rencontres de suivi

| Date | Présence | Avancement | Prochaines étapes |
|---|---|---|---|
| 2026-11-25 | | | |
| 2026-12-02 | | | |
