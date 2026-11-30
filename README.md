# Projet d'intégration Linux - Serveurs déployés avec Ansible

Dépôt du projet d'intégration (AEC v2 - Serveur Linux).
Déploiement automatisé du labo GNS3 (Proxmox + hyperviseur) avec **Ansible**.

## Équipe

| Membre | Rôle / responsabilité |
|---|---|
| Membre 1 | Infrastructure Proxmox + GNS3, serveur Ansible, rôle `common`, DHCP, DNS |
| Membre 2 | Web, MariaDB, répartition de charge, sauvegarde, client Desktop, documentation |

Enseignant ajouté au dépôt avec droits en écriture.

> Note : l'énoncé demande une équipe de 3 ou 4 étudiants ; ce projet est réalisé en
> équipe de 2. À signaler à l'enseignant lors du suivi.

## Architecture réelle (labo GNS3)

Réseau interne du labo : **192.168.50.0/24**, passerelle `192.168.50.1` (routeur VYOS-1).
Les VM ne sont **pas pontées** au LAN : elles ne sont joignables que par la console VNC de la VM GNS3
(`172.16.152.65:5900-5906`). Le pilotage Ansible se fait depuis la VM **ansible** (elle-même dans le labo).

| Rôle | Hostname | Adresse | VNC | Service |
|---|---|---|---|---|
| Contrôle | ansible | 192.168.50.101 | 5902 | Ansible |
| DNS | dns | 192.168.50.100 | 5900 | BIND9 (zones directe + inverse, forwarders) |
| Web | web | 192.168.50.102 | 5901 | Apache2 + virtualhosts |
| DHCP | dhcp | 192.168.50.103 | 5903 | isc-dhcp-server |
| BDD | mariadb | 192.168.50.104 | 5904 | MariaDB |
| Sauvegarde | backup | 192.168.50.105 | 5905 | rsync/tar + mysqldump + cron |
| Client | desktop | 192.168.50.106 | 5906 | Ubuntu Desktop (DHCP) |

Compte des VM : `osboxes` / `osboxes.org` (déjà renseigné dans `inventory.ini`).
Le nœud « ansible » existe dans GNS3 mais son IP reste **à confirmer** (supposée .101).

## Structure du dépôt

```
projet-integration-ansible/
├── ansible.cfg            # Configuration Ansible
├── inventory.ini          # Inventaire des machines (labo réel)
├── site.yml               # Playbook principal (appelle tous les rôles)
├── group_vars/all.yml     # Variables communes (IP, domaine, mots de passe)
├── roles/                 # Un rôle par service
│   ├── common/  dhcp/  dns/  web/  bdd/  haproxy/  backup/
└── docs/
    ├── 01-Commandes-essentielles.md
    ├── 02-Journal-de-bord.md
    ├── 03-Proxmox-GNS3.md
    ├── 04-Planification.md
    ├── 05-GitHub-etapes.md
    └── 06-Lab-GNS3-reel.md
```

## Démarrage rapide

```bash
# 1. Vérifier la connexion à toutes les machines
ansible all -m ping

# 2. Installer les rôles depuis le dépôt
ansible-galaxy install -r requirements.yml

# 3. Tout déployer
ansible-playbook site.yml

# 4. Ne déployer qu'un service
ansible-playbook site.yml --tags dhcp
ansible-playbook site.yml -l web
```

## Documentation

- `docs/01-Commandes-essentielles.md` : **toutes les commandes utiles** (Proxmox, GNS3, Ansible, réseau, DNS, git...).
- `docs/03-Proxmox-GNS3.md` : installation Proxmox + création de la VM GNS3.
- `docs/04-Planification.md` : découpage des tâches pour le board GitHub.
- `docs/05-GitHub-etapes.md` : créer le dépôt, ajouter les membres, pousser le code.
- `docs/06-Lab-GNS3-reel.md` : état réel du labo et points à compléter.
- `docs/02-Journal-de-bord.md` : journal des activités (à tenir à chaque séance).

## Suivi hebdomadaire

Voir `docs/04-Planification.md` et l'onglet **Projects** du dépôt GitHub.
