# Version finale du projet : un labo complet construit et réparé par Ansible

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

## Démarrage rapide

Toutes les commandes se lancent **sur le contrôleur** (`ansible`, 192.168.50.101,
utilisateur `osboxes`), ouvert par la console GNS3 ou par SSH.

### 1. Ce qu'il faut avant de commencer

Côté serveur :

- Un serveur GNS3 2.2 (API `http://ADRESSE/v2`), avec la virtualisation imbriquée
  activée (sous Proxmox : processeur de type `host`).
- Le projet GNS3 `final-project` (Ansible l'ouvre lui-même), qui contient déjà le NAT, le routeur VyOS,
  le commutateur (nommé `Switch1`, port 0 = VyOS, port 1 = contrôleur) et le contrôleur.
  Les autres machines sont créées par Ansible.
- Les images `lab-server.qcow2`, `lab-desktop.qcow2` et `lab-kuma.qcow2` importées dans GNS3.
  Elles sont trop grosses pour GitHub et ne sont donc pas dans ce dépôt.
  Les paquets des services sont déjà dedans : la construction ne télécharge rien.
- Environ 24 Go de RAM pour la VM GNS3, 4 Go de plus avec le SIEM.

Côté contrôleur (déjà fait dans l'image `lab-controller.qcow2`) :

- Ansible (paquet `ansible`) et les collections de `ansible-lab/requirements.yml`
  (voir [ansible-galaxy](#cest-quoi-ansible-galaxy)).
- La clé SSH `~/.ssh/id_ed25519`. Sa partie publique est déjà dans les images,
  donc Ansible entre dans les machines neuves sans mot de passe.
- Le dépôt cloné dans `~/proxmox-ansible-linux`, sur la branche `version-finale-projet`.

Vérifier rapidement :

```bash
ansible --version                       # Ansible répond
ansible-galaxy collection list | grep -E "posix|general|mysql|uptime_kuma"
ls ~/.ssh/id_ed25519.pub                # la clé existe
curl -s http://ADRESSE_GNS3/v2/version  # l'API de GNS3 répond (ex. {"version": "2.2..."})
```

### 2. Récupérer le code

```bash
cd ~
git clone -b version-finale-projet https://github.com/Phil9289/proxmox-ansible-linux.git
# ou, s'il est déjà là :
cd ~/proxmox-ansible-linux && git checkout version-finale-projet && git pull

cd ~/proxmox-ansible-linux/ansible-lab   # TOUJOURS lancer les playbooks d'ici
ansible-galaxy collection install -r requirements.yml   # seulement si une collection manque
```

Il faut être dans `ansible-lab/` : c'est là qu'Ansible trouve `ansible.cfg`, donc
l'inventaire, l'utilisateur `osboxes`, la clé SSH et le dossier des rôles.

### 3. Adapter l'inventaire et les variables

Les adresses des machines du labo (192.168.50.x) ne changent pas d'un endroit à l'autre.
Seul le serveur GNS3 change. Tout se règle dans `inventory/group_vars/all.yml` :

| Variable | Valeur par défaut | Au cégep | À quoi elle sert |
|---|---|---|---|
| `gns3_host` | `192.168.1.165` (maison) | `172.16.152.65` | adresse de l'API de GNS3 (port 80) |
| `gns3_project` | `final-project` | pareil | nom du projet GNS3 à remplir |
| `gns3_cores` | `20` | `6` | processeurs de la VM GNS3 : sous 8, chaque serveur reçoit 1 processeur au lieu de 2 |
| `refresh_packages` | `false` | pareil | `true` seulement avec des machines Ubuntu vides (il faut alors Internet) |

Deux façons de faire :

```bash
# a) modifier le fichier une fois pour toutes
nano inventory/group_vars/all.yml

# b) ou laisser le fichier tel quel et donner la valeur à chaque commande
ansible-playbook playbooks/rebuild.yml -e gns3_host=172.16.152.65 -e gns3_cores=6
```

Les autres fichiers :

- `inventory/hosts.ini` : quelle machine est dans quel groupe (`svc_dns`, `svc_web`, ...).
- `inventory/group_vars/svc_*.yml` : les réglages d'un service (zones DNS, plage DHCP, etc.).
- `inventory/host_vars/web.yml`, `web2.yml` : ce qui diffère entre les deux serveurs web.

Vérifier que l'inventaire est bien lu :

```bash
ansible-inventory --graph
```

### 4. Construire le labo, dans l'ordre

| # | Commande | Ce qu'elle fait | Durée mesurée |
|---|---|---|---|
| 1 | `ansible-playbook playbooks/rebuild.yml` | crée, câble et démarre les 8 machines (`infrastructure.yml`), puis installe tous les services (`site.yml`) | 4 à 6 min |
| 2 | `ansible-playbook playbooks/kuma.yml` | crée la machine `kuma` et démarre Uptime Kuma | 1 à 2 min |
| 3 | `ansible-playbook playbooks/repair-setup.yml` | une seule fois, avec Internet : installe le service de réparation sur le contrôleur | — |
| 4 | `ansible-playbook playbooks/kuma-monitors.yml` | seulement avec un Kuma neuf : compte admin, sondes et alerte (demande un mot de passe) | — |
| 5 | `ansible-playbook playbooks/siem.yml` | **en option** : Loki + Grafana et l'envoi des journaux | environ 5 min |

On peut aussi faire l'étape 1 en deux temps : `infrastructure.yml` (les machines) puis
`site.yml` (les services). Les durées viennent du serveur de la maison (voir plus bas) ;
au cégep, avec 6 processeurs, c'est plus long.

### Lancer seulement Kuma ou seulement le SIEM

Les deux sont indépendants de `rebuild.yml` : on peut les lancer seuls, à n'importe quel
moment, une fois les machines du labo en place (le DNS `dns` doit répondre).

```bash
cd ~/proxmox-ansible-linux/ansible-lab

# Kuma seul : crée la machine kuma (.110) et démarre Uptime Kuma
ansible-playbook playbooks/kuma.yml                 # 1 min 19 (2 min 12 avec une image neuve)

# SIEM seul : crée la machine siem (.109), Loki + Grafana, et l'agent Promtail partout
ansible-playbook playbooks/siem.yml                 # environ 5 min, demande Internet

# Au cégep, ajouter l'adresse du serveur GNS3 et ses processeurs, par exemple :
ansible-playbook playbooks/kuma.yml -e gns3_host=172.16.152.65 -e gns3_cores=6
```

- Si la machine existe déjà, elle n'est pas recréée : seule sa configuration est refaite.
- Pour refaire uniquement la configuration du SIEM (sans toucher à la VM) :
  `ansible-playbook playbooks/deploy_siem.yml`.
- Pour enlever seulement l'une des deux :
  `ansible-playbook playbooks/destroy-infrastructure.yml -e confirm=yes -e only=kuma` (ou `only=siem`).
- Kuma : http://192.168.50.110:3001 ; Grafana : http://192.168.50.109:3000.

### 5. Le résultat attendu

- À la fin de chaque playbook, le `PLAY RECAP` affiche `failed=0` et `unreachable=0`
  pour chaque machine, puis la liste des tâches les plus longues (`profile_tasks`).
- Relancer le même playbook ne recrée rien : les machines existantes sont gardées
  et presque tout s'affiche en `ok` plutôt qu'en `changed`.
- Dans GNS3, les machines apparaissent, câblées au commutateur et démarrées.

Vérifications à la main :

```bash
ansible lab -m ping                             # chaque machine répond "pong"
dig @192.168.50.100 web.lab.local +short        # 192.168.50.102
dig @192.168.50.100 debian.org +short           # une adresse : la résolution Internet marche
curl -s http://192.168.50.108 | head            # la page du site, servie par le proxy
```

Les pages à ouvrir sont listées plus bas ([Les pages](#les-pages-depuis-le-réseau-du-labo-par-exemple-le-poste-desktop)).

### 6. Dépannage courant

| Symptôme | Cause probable | Quoi faire |
|---|---|---|
| `Projet GNS3 'final-project' introuvable` | mauvaise adresse GNS3, ou projet absent | vérifier `gns3_host` et `curl http://ADRESSE/v2/projects` ; ouvrir le projet dans GNS3 |
| `Connection refused` vers l'API, port 3080 | ce GNS3 écoute sur le port 80 | garder `gns3_url: http://{{ gns3_host }}/v2` sans port |
| `UNREACHABLE` sur une machine neuve | elle démarre encore, ou elle n'a pas eu son adresse | attendre et relancer ; vérifier dans GNS3 qu'elle est démarrée et câblée ; la MAC dans `infra_nodes` doit rester la même (VyOS donne l'adresse selon la MAC) |
| `Permission denied (publickey)` | le contrôleur n'a pas la bonne clé | vérifier `~/.ssh/id_ed25519` ; l'image doit contenir la clé publique du contrôleur |
| `couldn't resolve module/action 'community.mysql...'` (ou `goodolclint...`) | collection manquante | `ansible-galaxy collection install -r requirements.yml` |
| `Temporary failure in name resolution` (ex. `siem.yml`, `apt`) | le DNS ne résout pas les noms Internet | voir ci-dessous |
| Des machines s'arrêtent seules, ou tout est très lent | pas assez de processeurs ou de RAM pour GNS3 | `-e gns3_cores=6`, laisser le SIEM de côté, mode « performance » sur Proxmox |
| `kuma-monitors.yml` refuse le mot de passe | Kuma exige 10 caractères : majuscule, minuscule, chiffre et symbole | choisir un mot de passe plus fort |
| La réparation démarre pendant qu'on détruit | Kuma voit la panne et appelle le contrôleur | `touch ~/repair.pause` avant, `rm ~/repair.pause` après |

**Le DNS ne résout pas Internet (SERVFAIL).** Le chemin est :
machine → BIND (`dns`, .100) → VyOS (.1) → DNS reçu par DHCP sur `eth0` de VyOS.
Il faut trouver quel maillon échoue :

```bash
ping -c 2 8.8.8.8                        # Internet par IP : si non, c'est le NAT ou VyOS
dig @192.168.50.1   debian.org +short    # VyOS seul
dig @192.168.50.100 debian.org +short    # BIND, qui passe par VyOS
```

- Si VyOS (.1) répond `SERVFAIL` mais que le DNS en amont répond, c'est le relais
  DNS de VyOS. Une piste (pas encore confirmée) est la validation DNSSEC, que certains
  réseaux d'école laissent mal passer. À tester sur VyOS, en mode configuration :
  `set service dns forwarding dnssec off`, puis `commit` et `save`.
- Si seul BIND échoue (VyOS répond, mais pas .100) : désactiver la validation DNSSEC
  de BIND. C'est la solution utilisée pour la démonstration au cégep :

  ```bash
  ssh osboxes@192.168.50.100 "sudo sed -i 's/dnssec-validation auto;/dnssec-validation no;/' /etc/bind/named.conf.options && sudo named-checkconf && sudo systemctl restart named"
  dig @192.168.50.100 apt.grafana.com | grep status    # attendu : status: NOERROR
  ```

  Attention : `site.yml`, `rebuild.yml` et `deploy_dns.yml` remettent `auto`. Pour que ce
  soit permanent, changer la même ligne dans
  `roles/dns_bind9/templates/named.conf.options.j2`.

### 7. Démonstration : la VM web se rallume toute seule

Prérequis : `kuma.yml`, puis `repair-setup.yml` (avec `-e gns3_host=...` au cégep, car le
service de réparation garde cette adresse), et toutes les sondes de Kuma **vertes**.
Tout se tape sur le contrôleur, dans `~/proxmox-ansible-linux/ansible-lab`.

**a) Vérifier que la réparation est prête** (terminal 1)

```bash
systemctl is-active repair                                        # attendu : active
systemctl show repair -p Environment | grep -o 'GNS3_HOST=[^ ]*'  # la bonne adresse GNS3
rm -f ~/repair.pause                                              # pas de pause en cours
```

**b) Regarder la réparation en direct** (terminal 2, à laisser ouvert)

```bash
tail -f ~/repair.log
```

Sur le poste `desktop`, ouvrir Kuma (http://192.168.50.110:3001) et le site
(http://192.168.50.108). Garder GNS3 visible sur le projet `final-project`.

**c) Voir que le proxy alterne entre web et web2** (terminal 1)

```bash
for i in 1 2 3 4; do curl -s http://192.168.50.108/ | grep -o "Serveur Web [12]"; done
```

**d) Éteindre le PC web**, au choix (terminal 1) :

```bash
# 1. l'éteindre comme si on appuyait sur le bouton
ssh osboxes@192.168.50.102 "sudo poweroff"

# 2. ou dans GNS3 : clic droit sur web, puis Stop

# 3. panne plus dure : détruire complètement la VM
ansible-playbook playbooks/destroy-infrastructure.yml -e confirm=yes -e only=web
```

**e) Ce qu'on doit voir**

1. Le site reste en ligne : relancer la commande c), seul « Serveur Web 2 » répond.
2. 10 à 30 secondes plus tard, Kuma passe `web` au rouge et le terminal 2 affiche
   l'alerte, puis le début de `repair.yml`.
3. `repair.yml` voit que la VM est éteinte et la **redémarre** dans GNS3 (l'icône
   repasse au vert). Si elle a été détruite, il la **recrée** et la reconfigure.
4. Le terminal 2 affiche `FIN ... OK`, Kuma repasse au vert, et la commande c)
   montre de nouveau Serveur Web 1 et 2 en alternance.

Temps mesurés pour une VM détruite : 2 min 34 (3 min 35 avec le SIEM). Une VM
seulement éteinte revient plus vite, puisqu'elle est juste redémarrée.

Voir l'état des machines directement dans l'API de GNS3 (remplacer l'adresse au besoin) :

```bash
GNS3=172.16.152.65
PID=$(curl -s http://$GNS3/v2/projects | python3 -c "import sys,json;print([p['project_id'] for p in json.load(sys.stdin) if p['name']=='final-project'][0])")
curl -s http://$GNS3/v2/projects/$PID/nodes | python3 -c "import sys,json;[print(n['name'],n['status']) for n in json.load(sys.stdin)]"
```

**Si rien ne se passe après 40 secondes :** vérifier a) (service actif, pas de pause),
lire `tail -n 30 ~/repair.log`, puis réparer à la main :
`ansible-playbook playbooks/repair.yml -e target=web`.

Règles pour la démo : attendre que toutes les sondes soient vertes avant la panne
suivante (Kuma n'alerte qu'au passage de Up à Down), et ne jamais arrêter `web`, `web2`
et `proxy` en même temps.

## Les commandes utiles

| Je veux | Commande |
|---|---|
| tout détruire (sauf le contrôleur et le réseau) | `ansible-playbook playbooks/destroy-infrastructure.yml -e confirm=yes` |
| détruire certaines machines | ... `-e confirm=yes -e only=web,web2` |
| tout détruire sauf certaines | ... `-e confirm=yes -e keep=siem,kuma` |
| désinstaller les services sans détruire les machines | `ansible-playbook playbooks/destroy-config.yml -e confirm_destroy=yes` |
| refaire un seul service | `ansible-playbook playbooks/deploy_dns.yml` |
| voir ce qui changerait, sans rien changer | ajouter `--check --diff` (certaines tâches ne peuvent que deviner) |
| voir les détails d'une erreur | ajouter `-v` (ou `-vvv`) |

Après `destroy-config.yml`, il faut Internet et `-e refresh_packages=true` pour réinstaller.

## C'est quoi ansible-galaxy

[Ansible Galaxy](https://galaxy.ansible.com) est le « magasin » public de contenu Ansible,
et `ansible-galaxy` est la commande, installée avec Ansible, qui sert à l'utiliser.
Elle gère deux sortes de choses :

- **les collections** : des paquets de modules, de plugins et de rôles écrits par d'autres
  (ex. `community.mysql` apporte les modules `mysql_db` et `mysql_user`) ;
- **les rôles** : une seule recette réutilisable (comme nos dossiers `roles/`).

Les commandes de base :

```bash
ansible-galaxy collection install community.mysql          # installer une collection
ansible-galaxy collection install -r requirements.yml      # installer toute une liste
ansible-galaxy collection list                             # voir ce qui est installé
ansible-galaxy role init roles/mon_role                    # créer le squelette d'un rôle
```

Les collections s'installent dans `~/.ansible/collections`. Un module s'écrit avec son
nom complet, `auteur.collection.module` : c'est pourquoi le code écrit
`ansible.builtin.apt` (fourni avec Ansible) ou `community.mysql.mysql_db` (collection).

**Dans ce projet :**

| Collection | Utilisée pour | D'où elle vient |
|---|---|---|
| `ansible.builtin` | presque tout (apt, template, uri, service...) | toujours fournie avec Ansible |
| `ansible.posix` | `authorized_key` (clé du contrôleur), `profile_tasks` (chronométrage) | paquet `ansible` |
| `community.general` | `timezone` | paquet `ansible` |
| `community.mysql` | base et utilisateur MariaDB | paquet `ansible` |
| `goodolclint.uptime_kuma` | compte, sondes et alerte d'Uptime Kuma | Galaxy, installée par `repair-setup.yml` |

Le fichier `ansible-lab/requirements.yml` regroupe cette liste. Sur un contrôleur neuf,
une seule commande suffit :

```bash
cd ~/proxmox-ansible-linux/ansible-lab
ansible-galaxy collection install -r requirements.yml
```

La version de `goodolclint.uptime_kuma` est fixée (`0.3.1`) : c'est une collection d'un
tiers, et une nouvelle version pourrait changer son fonctionnement sans prévenir.
Nos propres rôles (`roles/`) restent dans le dépôt : ils n'ont pas besoin de Galaxy.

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

### Ce que la réparation automatique ajoute au projet de base

Un projet Ansible « de base » a un inventaire, des `group_vars` par service, des rôles et
`site.yml`. Pour que Kuma fasse redémarrer une machine, il a fallu ajouter ceci.

**Variables dans `inventory/group_vars/all.yml`**

| Variable | Rôle dans la réparation |
|---|---|
| `kuma_ip` | adresse d'Uptime Kuma (.110) |
| `kuma_nodes` | la VM `kuma` à créer dans GNS3 (nom, IP, MAC, port, RAM, image `lab-kuma.qcow2`) |
| `infra_nodes` | la liste des VM avec `name`, `ip`, `mac`, `port`, `ram`, `cpus`, `x`, `y`, `symbol`, `image` : `repair.yml` y lit l'IP à tester et tout ce qu'il faut pour recréer une VM |
| `gns3_host`, `gns3_url`, `gns3_project` | où se trouve l'API de GNS3 qui démarre, détruit et recrée les VM |
| `gns3_image`, `gns3_cores`, `server_vcpus`, `start_delay` | comment recréer et démarrer une VM (image, processeurs, pause entre deux démarrages) |
| `proxy_ip`, `primary_dns_ip`, `bdd_ip`, `local_domain` | les cibles des sondes de Kuma (proxy, DNS, base de données) |

**Inventaire (`inventory/hosts.ini`)** : le groupe `[monitoring]` avec `kuma ansible_host=192.168.50.110`.

**Variables propres aux playbooks**

| Où | Variable | Rôle |
|---|---|---|
| `repair.yml` | `target` (`-e target=web`) | quelle machine réparer ; seules `web`, `web2` et `proxy` sont permises |
| `repair.yml` | `service`, `service_role` | le service à redémarrer (`apache2` ou `nginx`) et le rôle à rejouer s'il a disparu (`web_apache` ou `proxy_nginx`) |
| `repair-setup.yml` | `token` | jeton secret, créé une fois dans `~/.config/repair-token` (jamais dans le dépôt) |
| `repair-setup.yml` | `service_user`, `home_dir`, `lab_dir` | l'utilisateur et le dossier d'où le service lance `repair.yml` |
| `kuma-monitors.yml` | `kuma_password` | mot de passe admin de Kuma, demandé au lancement (`vars_prompt`) |
| `kuma-monitors.yml` | `token` | le même jeton, envoyé par Kuma dans l'en-tête `X-Token` |

**Réglages des sondes** (`kuma-monitors.yml`) : `interval: 20`, `retry_interval: 20`,
`max_retries: 0` (panne signalée dès le premier échec), `timeout: 10` et
`notification_names: [repair]`, seulement sur `web`, `web2` et `proxy`.

**Autres éléments ajoutés**

- Les playbooks `kuma.yml`, `kuma-monitors.yml`, `repair-setup.yml`, `repair.yml` et le
  script `playbooks/files/repair_webhook.py`.
- Le service systemd `repair` sur le contrôleur (port 5000), avec les variables
  d'environnement `TOKEN`, `ANSIBLE_PLAYBOOK`, `GNS3_HOST` et `GNS3_PROJECT`.
- Les fichiers `~/repair.log` (journal) et `~/repair.pause` (pause).
- La collection `goodolclint.uptime_kuma` 0.3.1 et les paquets Python
  `python3-socketio`, `python3-websocket`, `python3-requests`.
- Les fichiers `tasks/gns3-project.yml`, `gns3-nodes.yml` et `gns3-start.yml`, réutilisés
  par `repair.yml` pour démarrer ou recréer une VM.

Sans GNS3 (machines créées à la main), seul le niveau 1 marche : redémarrer ou réinstaller
le service. Démarrer ou recréer une VM demande `infra_nodes` et les variables `gns3_*`.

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
  requirements.yml     les collections à installer avec ansible-galaxy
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
