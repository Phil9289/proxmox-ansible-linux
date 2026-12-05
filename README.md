# Labo Ansible sur GNS3 (branche `verification-claude`)

Ansible cree les machines dans GNS3, installe les services, puis ajoute un mini SIEM.

## Quel dossier regarder ?

| Dossier | Contenu |
|---|---|
| **`ansible-lab-phil/`** | **le projet a jour** |
| `ancien-equipe/` | ancien travail d'equipe, garde pour reference, non utilise |

## Les machines (reseau 192.168.50.0/24)

| Machine | Adresse | Role |
|---|---|---|
| VYOS-1 | .1 | routeur : adresses, DNS de repli, acces Internet |
| ansible | .101 | controleur : on lance tout d'ici |
| dns | .100 | BIND9 |
| web, web2 | .102, .107 | Apache + PHP |
| dhcp | .103 | Kea |
| bdd | .104 | MariaDB |
| backup | .105 | sauvegarde chaque nuit |
| proxy | .108 | Nginx, repartit entre web et web2 |
| desktop | .150 | poste client graphique (console VNC) |
| siem | .109 | ajoute par `mini-siem.yml` : Loki + Grafana |
| kuma | .110 | ajoute par `kuma.yml` : Uptime Kuma (image GNS3 `verif-claude-kuma-v3.qcow2`, compte et sondes inclus) |

Au depart, GNS3 contient seulement : NAT, VYOS-1, Switch1 et ansible.

## Les commandes (sur la machine ansible)

```bash
cd ~/proxmox-ansible-linux/ansible-lab-phil
ansible-playbook playbooks/infrastructure.yml -e gns3_hote=ADRESSE_DE_LA_VM_GNS3
ansible-playbook playbooks/site.yml
ansible-playbook playbooks/mini-siem.yml -e gns3_hote=ADRESSE_DE_LA_VM_GNS3
```

Pour une demonstration : tout supprimer puis tout refaire.

```bash
ansible-playbook playbooks/detruire-infrastructure.yml -e confirme=oui
ansible-playbook playbooks/reconstruire.yml
```

Au cegep, ajouter `-e gns3_hote=ADRESSE_DE_LA_VM_GNS3` a ces deux commandes.
Destructions partielles (meme `-e confirme=oui`) :

| Playbook | Supprime | Puis reconstruire avec |
|---|---|---|
| `detruire-web.yml` | web, web2 | `reconstruire.yml --limit localhost,web,web2` |
| `detruire-serveurs.yml` | tout sauf siem, kuma et desktop | `reconstruire.yml --limit 'all:!siem:!desktop:!kuma,localhost'` |
| `detruire-infrastructure.yml` | tout | `reconstruire.yml` |

`destroy-config.yml` est different : il desinstalle les paquets, il faut ensuite Internet.

Facultatif, avec Internet : `ansible-playbook playbooks/interfaces.yml`

| Page | Adresse |
|---|---|
| Site web (par le proxy) | http://192.168.50.108 |
| Grafana (admin / admin la premiere fois) | http://192.168.50.109:3000 |
| Uptime Kuma (compte `admin`, mot de passe choisi au lancement de `kuma-sondes.yml`) | http://192.168.50.110:3001 |
| Semaphore (d'abord `sudo creer-admin-semaphore` sur siem) | http://192.168.50.109:3002 |

Ces pages se voient depuis le reseau du labo, par exemple avec le navigateur du poste desktop.

## Surveillance et reparation automatique (demonstration)

Uptime Kuma verifie `web`, `web2` et `proxy` toutes les 20 secondes. En cas de panne, il appelle
un petit service sur `ansible`, qui lance `playbooks/reparer.yml` : redemarrer Apache ou Nginx (le reinstaller s'il a disparu),
sinon demarrer la VM, sinon la detruire et la reconstruire.

Installation, une seule fois (avec Internet) :

```bash
ansible-playbook playbooks/kuma.yml
ansible-playbook playbooks/reparation-installer.yml
ansible-playbook playbooks/kuma-sondes.yml
```

| Je veux | Commande (sur ansible) |
|---|---|
| voir la reparation en direct | `tail -f ~/reparation.log` |
| mettre la reparation en pause | `touch ~/reparation.pause` |
| la reactiver | `rm ~/reparation.pause` |
| reparer a la main | `ansible-playbook playbooks/reparer.yml -e cible=web` |

Mettre en pause avant de lancer soi-meme une destruction ou une reconstruction.

## Installer au cegep

Il faut le fichier `labo-ecole.gns3project` (il n'est pas sur GitHub, il est trop gros).
La VM GNS3 doit avoir la virtualisation imbriquee, au moins 24 Go de RAM et 12 coeurs.

1. Dans GNS3 : **File > Import portable project**, choisir le fichier, garder le nom `labo-ecole`.
2. Demarrer **VYOS-1**, attendre une minute, puis demarrer **ansible**.
3. Ouvrir la console d'ansible (compte `osboxes`) et lancer les commandes ci-dessus.

## Comment le projet est range

```
ansible-lab-phil/
  ansible.cfg
  inventory/
    hosts.ini          qui est dans quel groupe
    group_vars/        les variables (all.yml = communes, svc_xxx.yml = par service)
    host_vars/         variables d'une seule machine
  playbooks/           ce qu'on lance
  roles/<nom>/
    tasks/             les actions
    templates/         les fichiers de configuration a trous {{ variable }}
    defaults/          les valeurs par defaut du role
    handlers/          les redemarrages de service
  taches/              la creation des machines dans GNS3
```

## Ou changer quoi ?

| Je veux changer | Variable | Fichier (dans `ansible-lab-phil/`) |
|---|---|---|
| l'adresse de la VM GNS3 | `gns3_hote` | `inventory/group_vars/all.yml` |
| le nom du projet GNS3 | `gns3_projet` | `inventory/group_vars/all.yml` |
| les machines creees (RAM, coeurs, MAC) | `infra_noeuds`, `siem_noeuds`, `kuma_noeuds` | `inventory/group_vars/all.yml` |
| le domaine `lab.local` | `domaine_local` | `inventory/group_vars/all.yml` |
| la base de donnees du site | `app_db_name`, `app_db_user`, `app_db_password` | `inventory/group_vars/all.yml` |
| telecharger les paquets (machines vides) | `maj_paquets`, `utiliser_cache_apt` | `inventory/group_vars/all.yml` |
| les noms DNS | `enregistrements_a`, `enregistrements_cname` | `inventory/group_vars/svc_dns.yml` |
| (apres un changement DNS, augmenter) | `dns_serial` | `inventory/group_vars/svc_dns.yml` |
| la plage DHCP | `dhcp_range_start`, `dhcp_range_end` | `inventory/group_vars/svc_dhcp.yml` |
| les serveurs derriere le proxy | `web_backends` | `inventory/group_vars/svc_proxy.yml` |
| ce qui est sauvegarde, combien de jours | `web_sources`, `backup_retention_days` | `inventory/group_vars/svc_backup.yml` |
| le dossier du site web | `racine_web` | `inventory/group_vars/svc_web.yml` |
| le titre affiche par web et web2 | `serveur_banniere_env` | `inventory/host_vars/web.yml`, `web2.yml` |
| le second compte du desktop | `utilisateur_2` | `roles/poste_client/defaults/main.yml` |
| la duree des journaux | `retention_jours` | `roles/grafana_loki/defaults/main.yml` |

Dans VS Code, `Ctrl+Maj+F` puis le nom de la variable montre partout ou elle sert.

Les mots de passe de ce depot sont des mots de passe de labo : le depot est public.
