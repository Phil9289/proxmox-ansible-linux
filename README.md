# Version CÉGEP du projet : un labo complet construit et réparé par Ansible

> **Branche `projet-final-ansible-cegep` = la bonne version pour le cégep.** Même code que `version-finale-projet`, avec l'adresse du GNS3 du cégep déjà réglée dans `ansible-lab/inventory/group_vars/all.yml` : `gns3_host: 172.16.152.65` (API sur le port 80) et `gns3_cores: 6` (`server_vcpus` forcé à 2). Aucun `-e` à ajouter. Sur un autre serveur, changer ces deux valeurs.

À partir d'un projet GNS3 presque vide, une commande crée les machines, les configure
et met le site en ligne. Ensuite, le labo se surveille et répare lui-même ses serveurs web.

## Les buts

- **Construire à partir de presque rien**, sans cliquer dans GNS3 : Ansible parle à l'API de GNS3.
- **Pouvoir tout détruire et tout refaire**, avec le même résultat à chaque fois.
- **Surveiller et réparer** : Uptime Kuma détecte une panne, un playbook répare.
- **Centraliser les journaux** (en option) avec un petit SIEM.
- **Mesurer pour accélérer** : chaque tâche est chronométrée.
- **Rester simple** : code court, commentaires en français, noms de fichiers en anglais.

## L'équipe

Projet réalisé en équipe dans le cadre d'un cours sur Ansible.

## L'architecture (réseau 192.168.50.0/24)

Au départ, le projet GNS3 `final-project` contient seulement un accès Internet (NAT),
le routeur VyOS, un commutateur et le contrôleur Ansible.

| Machine | Adresse | Rôle | Créée par |
|---|---|---|---|
| VYOS-1 | .1 | routeur : adresses fixes, DNS de repli, Internet | déjà là |
| ansible | .101 | contrôleur : on lance tout d'ici | déjà là |
| dns | .100 | noms du réseau (BIND9) | `rebuild.yml` |
| web, web2 | .102, .107 | site intranet (Apache + PHP) | `rebuild.yml` |
| dhcp | .103 | distribution d'adresses (Kea) | `rebuild.yml` |
| bdd | .104 | base de données (MariaDB) | `rebuild.yml` |
| backup | .105 | sauvegarde chaque nuit | `rebuild.yml` |
| proxy | .108 | répartit les visiteurs entre web et web2 (Nginx) | `rebuild.yml` |
| desktop | .150 | poste client graphique | `rebuild.yml` |
| kuma | .110 | surveillance (Uptime Kuma) | `kuma.yml` |
| siem | .109 | journaux (Loki + Grafana), **en option** | `siem.yml` |

## Ce qu'il faut avant de commencer

- Un serveur GNS3 2.2 (virtualisation imbriquée activée) et le projet `final-project`.
- Les images `lab-server.qcow2`, `lab-desktop.qcow2` et `lab-kuma.qcow2` dans GNS3.
  Elles sont trop grosses pour GitHub et ne sont donc pas dans ce dépôt.
- Environ 24 Go de RAM pour la VM GNS3, davantage avec le SIEM (4 Go de plus).

## Les commandes (sur le contrôleur)

```bash
cd ~/proxmox-ansible-linux/ansible-lab
ansible-playbook playbooks/rebuild.yml      # machines + services
ansible-playbook playbooks/kuma.yml         # surveillance
ansible-playbook playbooks/siem.yml         # journaux (en option)
```

Sur un autre serveur GNS3, ajouter `-e gns3_host=ADRESSE`. Avec peu de processeurs,
ajouter `-e gns3_cores=6` (nombre donné à la VM GNS3).

| Je veux | Commande |
|---|---|
| tout détruire (sauf le contrôleur et le réseau) | `ansible-playbook playbooks/destroy-infrastructure.yml -e confirm=yes` |
| détruire certaines machines | ... `-e confirm=yes -e only=web,web2` |
| tout détruire sauf certaines | ... `-e confirm=yes -e keep=siem,kuma` |
| désinstaller les services sans détruire les machines | `ansible-playbook playbooks/destroy-config.yml -e confirm_destroy=yes` |
| refaire un seul service | `ansible-playbook playbooks/deploy_dns.yml` |

Après `destroy-config.yml`, il faut Internet et `-e refresh_packages=true` pour réinstaller.

## La surveillance et la réparation automatique

Uptime Kuma vérifie `web`, `web2` et `proxy` toutes les 20 secondes. En cas de panne :

**Kuma → webhook → petit service sur le contrôleur → `playbooks/repair.yml`**

Le playbook essaie toujours la solution la plus légère d'abord :

1. redémarrer le service (Apache ou Nginx) ;
2. s'il a été désinstallé, le réinstaller avec son rôle Ansible ;
3. si la VM est éteinte, la démarrer ;
4. sinon, la détruire, la recréer et la reconfigurer.

Installation du service, une seule fois (avec Internet) :

```bash
ansible-playbook playbooks/repair-setup.yml
ansible-playbook playbooks/kuma-monitors.yml    # seulement avec un Kuma neuf
```

| Je veux | Commande |
|---|---|
| voir la réparation en direct | `tail -f ~/repair.log` |
| mettre en pause | `touch ~/repair.pause` |
| réactiver | `rm ~/repair.pause` |
| réparer à la main | `ansible-playbook playbooks/repair.yml -e target=web` |

**Mettre en pause avant de détruire ou reconstruire soi-même.**

## Les pages (depuis le réseau du labo, par exemple le poste desktop)

| Page | Adresse |
|---|---|
| Site web | http://192.168.50.108 |
| Uptime Kuma | http://192.168.50.110:3001 |
| Grafana (si SIEM) | http://192.168.50.109:3000 |

## Les temps mesurés

Serveur : 2 × Xeon E5-2620 (2012), VM GNS3 avec 20 processeurs, le 5 décembre 2026.

| Étape | Meilleur essai | Premier essai avec des images neuves |
|---|---|---|
| détruire toutes les machines | 20 s | 21 s |
| créer et démarrer les 8 machines | 1 min 52 | 3 min 13 |
| configurer les services | 2 min 22 | 3 min 02 |
| Uptime Kuma | 1 min 19 | 2 min 12 |
| SIEM (en option) | non refait | 5 min 09 |

La première utilisation d'une image est plus lente : GNS3 calcule alors son empreinte
et le disque n'est pas encore en cache.

| Panne (de la commande jusqu'au retour de la page) | Temps |
|---|---|
| Apache arrêté | 37 s |
| Nginx désinstallé | 1 min 11 à 1 min 17 |
| Apache désinstallé | 1 min 30 |
| machine web détruite | 2 min 34, ou 3 min 35 avec le SIEM |

## Pourquoi chronométrer chaque tâche

`ansible.cfg` active `ansible.posix.profile_tasks` : à la fin de chaque playbook,
Ansible liste les tâches de la plus longue à la plus courte. Au lieu de deviner,
on corrige ce qui coûte vraiment : un téléchargement, un démarrage, une attente.
C'est comme ça qu'on est passé d'environ 19 minutes à moins de 6 minutes pour les machines,
les services et Kuma (serveur déjà « chaud »).

## Les gros problèmes rencontrés

| Problème | Cause | Solution |
|---|---|---|
| Construction très lente | Le serveur Proxmox était en économie d'énergie (1,2 GHz) | Mode « performance » et `-cpu host` pour les VM |
| Tout se téléchargeait à chaque fois | Machines installées à partir d'un Ubuntu vide | Images avec les paquets déjà installés |
| Une VM restait bloquée en mode de secours au démarrage | Un seul processeur occupé par des services inutiles : le disque `/boot` n'était pas prêt à temps | 2 processeurs par serveur et images allégées (démarrage en 18 à 20 s) |
| Des VM s'arrêtaient sans message | Trop de VM démarrées en même temps | Démarrage une par une, puis attente de SSH |
| Uptime Kuma prenait plus de 10 minutes | Docker et Kuma téléchargés à chaque fois | Image `lab-kuma` déjà prête |
| Le proxy réagissait lentement aux pannes | Réglages de sa sonde différents de ceux de web | Même réglage : échec signalé tout de suite |
| Le SIEM allonge la construction | Machine plus lourde, et un agent sur chaque machine | Playbook séparé, en option |
| Le DNS cassait hors de l'école | DNS d'un réseau précis écrit en dur | Le routeur du labo relaie le DNS |

## Comment le projet est rangé

```
ansible-lab/
  ansible.cfg
  inventory/
    hosts.ini          qui est dans quel groupe
    group_vars/        les variables (all.yml = communes, svc_xxx.yml = par service)
    host_vars/         les variables d'une seule machine
  playbooks/           ce qu'on lance
  roles/<nom>/         comment installer chaque service (tasks, templates, defaults, handlers)
  tasks/               la création des machines par l'API de GNS3
```

| Fichier | Rôle |
|---|---|
| `playbooks/infrastructure.yml` | crée les machines dans GNS3 |
| `playbooks/site.yml` | installe tous les services |
| `playbooks/rebuild.yml` | les deux à la suite |
| `playbooks/destroy-infrastructure.yml` | supprime des machines |
| `playbooks/destroy-config.yml` | désinstalle les services |
| `playbooks/kuma.yml`, `kuma-monitors.yml` | surveillance et sondes |
| `playbooks/repair-setup.yml`, `repair.yml` | service et playbook de réparation |
| `playbooks/siem.yml`, `deploy_siem.yml` | SIEM en option |
| `playbooks/deploy_*.yml` | un service à la fois |
| `tasks/gns3-*.yml` | trouver le projet, créer, câbler et démarrer |

## Où changer quoi

| Je veux changer | Variable | Fichier |
|---|---|---|
| l'adresse du serveur GNS3 | `gns3_host` | `inventory/group_vars/all.yml` |
| le projet GNS3 | `gns3_project` | `inventory/group_vars/all.yml` |
| les machines (RAM, MAC, position) | `infra_nodes`, `kuma_nodes`, `siem_nodes` | `inventory/group_vars/all.yml` |
| les noms DNS (puis augmenter `dns_serial`) | `a_records`, `cname_records` | `inventory/group_vars/svc_dns.yml` |
| la plage DHCP | `dhcp_range_start`, `dhcp_range_end` | `inventory/group_vars/svc_dhcp.yml` |
| les serveurs derrière le proxy | `web_backends` | `inventory/group_vars/svc_proxy.yml` |
| les sauvegardes | `web_sources`, `backup_retention_days` | `inventory/group_vars/svc_backup.yml` |
| la durée des journaux | `log_retention_days` | `roles/grafana_loki/defaults/main.yml` |

## Limites

- La réparation automatique couvre seulement `web`, `web2` et `proxy`.
- Les mots de passe écrits dans ce dépôt public sont des mots de passe de labo seulement.
- Les images et le projet GNS3 ne sont pas dans le dépôt.

Le dossier `ancien-equipe/` contient un travail antérieur gardé pour référence ; le projet ne l'utilise pas.
