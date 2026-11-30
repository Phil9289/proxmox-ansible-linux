# Projet d'intégration Linux - Serveurs déployés avec Ansible

Dépôt du projet d'intégration (AEC v2 - Serveur Linux).
Déploiement automatisé d'un réseau de serveurs Linux sous **GNS3 / Proxmox** avec **Ansible**.

## Équipe

| Membre | Rôle / responsabilité |
|---|---|
| Nom 1 | Infrastructure Proxmox + GNS3 |
| Nom 2 | Ansible + serveurs DHCP / DNS |
| Nom 3 | Web / BDD / HAProxy |
| Nom 4 | Sauvegarde + documentation |

Enseignant ajouté au dépôt avec droits en écriture.

## Architecture

```
                 +-------------------------------+
                 |  Hôte physique -> Proxmox VE  |
                 |   VM GNS3 (2-30 Go RAM dyn.)  |
                 +---------------+---------------+
                                 |
        ----------------- réseau du projet 192.168.200.0/24 -----------------
        |        |        |         |        |          |          |
     ansible    dhcp     dns    web1/web2    bdd        lb       backup
     .10       .11      .12    .13/.14     .15       .20       .16
                                                                      |
                                        client Ubuntu Desktop (DHCP) --+
```

| Rôle | Adresse | Service |
|---|---|---|
| ansible   | 192.168.200.10 | Serveur de contrôle Ansible |
| dhcp      | 192.168.200.11 | isc-dhcp-server |
| dns       | 192.168.200.12 | BIND9 (zones directe + inverse, forwarders) |
| web1/web2 | 192.168.200.13-14 | Apache2 + virtualhosts |
| bdd       | 192.168.200.15 | MariaDB |
| lb        | 192.168.200.20 | HAProxy (répartition de charge) |
| backup    | 192.168.200.16 | Sauvegarde (rsync/tar + mysqldump + cron) |
| client    | DHCP | Ubuntu Desktop |

## Structure du dépôt

```
projet-integration-ansible/
├── ansible.cfg            # Configuration Ansible
├── inventory.ini          # Inventaire des machines
├── site.yml               # Playbook principal (appelle tous les rôles)
├── group_vars/all.yml     # Variables communes (IP, domaine, mots de passe)
├── roles/                 # Un rôle par service
│   ├── common/  dhcp/  dns/  web/  bdd/  lb/  backup/
└── docs/
    ├── 01-Commandes-essentielles.md
    ├── 02-Journal-de-bord.md
    ├── 03-Proxmox-GNS3.md
    └── 04-Planification.md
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
- `docs/05-GitHub-etapes.md` : étapes pour créer le dépôt, ajouter les membres et pousser le code.
- `docs/02-Journal-de-bord.md` : journal des activités (à tenir à chaque séance).

## Suivi hebdomadaire

Voir `docs/04-Planification.md` et l'onglet **Projects** du dépôt GitHub.
