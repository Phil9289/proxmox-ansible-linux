# Commandes essentielles du projet

> Aide-memoire : toutes les commandes utiles pour ne plus avoir a les chercher.

---

## 1. GIT - versionner le depot

```bash
git init                                   # creer le depot local
git clone git@github.com:UTILISATEUR/projet-integration-ansible.git
git status                                 # etat des fichiers
git add .                                  # tout ajouter
git commit -m "Ajout du role DHCP"
git push origin main                       # envoyer sur GitHub
git pull                                   # recuperer les changements des coequipiers

git checkout -b feature/dns                # nouvelle branche pour une tache
git switch main                            # revenir sur main
git merge feature/dns                      # fusionner une branche

git log --oneline --graph --all            # historique
git diff                                   # modifications non indexees
```

Configuration de base (une seule fois) :

```bash
git config --global user.name  "Prenom Nom"
git config --global user.email "courriel@exemple.com"
ssh-keygen -t ed25519 -C "courriel@exemple.com"   # puis copier la cle publique dans GitHub
cat ~/.ssh/id_ed25519.pub
```

---

## 2. ANSIBLE - piloter les serveurs

```bash
ansible --version                          # version
ansible all -m ping                        # tester la connexion a toutes les machines
ansible all -m setup                       # inventaire des infos (facts) des machines
ansible-inventory --list                   # voir l'inventaire tel qu'Ansible le comprend
ansible-inventory --graph                  # arbre des groupes/hotes

ansible web -m shell -a "uptime"           # executer une commande ad-hoc sur un groupe
ansible dns -m apt -a "name=bind9" -b     # ad-hoc avec elevation de privilege

ansible-playbook site.yml                  # executer le playbook principal
ansible-playbook site.yml --check          # mode simulation (dry-run)
ansible-playbook site.yml --diff           # montrer les differences de fichiers
ansible-playbook site.yml --limit web      # seulement les hotes du groupe web
ansible-playbook site.yml --tags dns       # seulement le role DNS
ansible-playbook site.yml --start-at-task "Install"
ansible-playbook site.yml -vvv             # verbeux (debug)

ansible-doc apt                            # documentation d'un module
ansible-doc -l                             # liste de tous les modules
ansible-galaxy install -r requirements.yml # installer des collections/roles
ansible-vault encrypt group_vars/all.yml   # chiffrer un fichier de secrets
ansible-vault edit group_vars/all.yml      # editer un fichier chiffre
```

---

## 3. PROXMOX - hyperviseur (sur l'hote physique)

```bash
# --- Depuis le shell de Proxmox ---
pveversion -v                              # version de Proxmox
pvecm status                               # etat du cluster

# --- Gestion des VM (QEMU) ---
qm list                                    # liste des VM
qm create 100 --name gns3 --memory 4096 --cores 4 --net0 virtio,bridge=vmbr0
qm start 100
qm shutdown 100
qm stop 100
qm config 100                              # configuration d'une VM
qm resize 100 scsi0 +20G                   # agrandir un disque
qm guest cmd 100 fsinfo                    # infos via l'agent invité

# --- Gestion des conteneurs (LXC) ---
pct list
pct create 200 local:vztmpl/debian-12-standard_amd64.tar.zst --hostname srv --memory 1024
pct start 200
pct enter 200                              # entrer dans un conteneur
pct exec 200 -- ip a

# --- Stockage et sauvegardes ---
pvesm status                               # etat des stockages
vzdump 100 --storage local --mode snapshot # sauvegarde d'une VM (backup)
ls /var/lib/vz/dump/                       # liste des backups
```

> **Important** : pour une VM GNS3, activer la **memoire ballon (ballooning)** afin que la RAM
> varie dynamiquement entre 2 et 30 Go (dans l'interface : VM > Materiel > Memoire > Ballooning).
> Activer aussi l'**agent QEMU** dans les options de la VM.

---

## 4. GNS3 - reseau simule

```bash
# GNS3 se pilote surtout par l'interface graphique.
# Depuis la console d'un equipement, ou en SSH sur la VM GNS3 :
sudo systemctl status gns3-server        # etat du serveur GNS3
sudo systemctl restart gns3-server
```

- Creer un **projet** dans GNS3, puis relier les VM Proxmox au cloud/reseau simule.
- Configurer le **serveur GNS3** dans Edit > Preferences > Server.
- La VM GNS3 doit avoir l'adresse 172.16.152.11 a .14 selon le groupe.

---

## 5. RESEAU - verifier et configurer

```bash
ip a                                       # adresses IP des interfaces
ip r                                       # table de routage
ip -c a                                    # avec couleurs
hostname -I                                # IP de la machine
nmcli device status                        # etat des interfaces (NetworkManager)
nmcli connection show
nmcli con mod "Wired connection 1" ipv4.addresses 192.168.200.12/24
nmcli con mod "Wired connection 1" ipv4.gateway 192.168.200.1
nmcli con mod "Wired connection 1" ipv4.dns 192.168.200.12
nmcli con mod "Wired connection 1" ipv4.method manual
nmcli con up "Wired connection 1"

netplan apply                              # appliquer la config netplan
ping -c 3 192.168.200.1                    # tester la connectivite
ss -tulpn                                  # ports en ecoute
ss -tulpn | grep :53                       # verifier un port precis
traceroute 8.8.8.8
curl -I http://www.labo.local              # tester un serveur web
```

---

## 6. DHCP - client et serveur

```bash
# --- Cote serveur ---
sudo systemctl status isc-dhcp-server
sudo systemctl restart isc-dhcp-server
sudo dhcpd -t -cf /etc/dhcp/dhcpd.conf     # tester la syntaxe du fichier
sudo journalctl -u isc-dhcp-server -f      # suivre les logs en direct
cat /var/lib/dhcp/dhcpd.leases             # baux attribues

# --- Cote client (Ubuntu Desktop) ---
sudo dhclient -v eth0                      # demander une IP en DHCP
sudo dhclient -r eth0                      # relacher le bail
ip a show eth0                             # verifier l'IP obtenue
cat /var/lib/dhcp/dhclient.leases
```

---

## 7. DNS - BIND9

```bash
sudo systemctl status bind9
sudo systemctl restart bind9
sudo named-checkconf                       # tester la syntaxe des fichiers de conf
sudo named-checkzone labo.local /etc/bind/db.labo.local          # tester la zone directe
sudo named-checkzone 200.168.192.in-addr.arpa /etc/bind/db.200.168.192.in-addr.arpa

dig www.labo.local +short                  # resoudre un nom
dig -x 192.168.200.13 +short               # resolution inverse (PTR)
nslookup www.labo.local 192.168.200.12
host www.labo.local 192.168.200.12
dig @192.168.200.12 google.com             # tester la redirection (forwarder)

sudo tail -f /var/log/syslog | grep named  # logs BIND
```

---

## 8. WEB - Apache

```bash
sudo systemctl status apache2
sudo apache2ctl configtest                 # tester la config
sudo a2ensite site.conf                    # activer un virtualhost
sudo a2dissite 000-default.conf            # desactiver le site par defaut
sudo a2enmod rewrite                       # activer un module
sudo systemctl reload apache2

curl -I http://www.labo.local
tail -f /var/log/apache2/access.log
tail -f /var/log/apache2/error.log
ls /etc/apache2/sites-available/
```

---

## 9. BASE DE DONNEES - MariaDB / MySQL

```bash
sudo mysql                                  # se connecter en root (socket)
mysql -u appuser -p -h 192.168.200.15 appdb # depuis un autre serveur

# Requetes SQL utiles
SHOW DATABASES;
SHOW TABLES;
SELECT user, host FROM mysql.user;
SHOW GRANTS FOR 'appuser'@'%';
CREATE DATABASE appdb;
CREATE USER 'appuser'@'%' IDENTIFIED BY 'motdepasse';
GRANT ALL PRIVILEGES ON appdb.* TO 'appuser'@'%';
FLUSH PRIVILEGES;
SELECT VERSION();

# Sauvegarde / restauration
mysqldump -u root -p --all-databases > backup.sql
mysqldump -u root -p appdb | gzip > appdb.sql.gz
mysql -u root -p appdb < backup.sql
zcat appdb.sql.gz | mysql -u root -p appdb
```

---

## 10. REPARTITION DE CHARGE - HAProxy

```bash
sudo systemctl status haproxy
sudo haproxy -c -f /etc/haproxy/haproxy.cfg   # valider la config
sudo systemctl restart haproxy

# Stats : http://192.168.200.20:8404/stats
# Tester la repartition (les reponses doivent alterner entre web1 et web2) :
for i in $(seq 1 6); do curl -s http://192.168.200.20 | grep -o '<h1>.*</h1>'; done

# Test de tolerance de panne : arreter un serveur web et relancer le test
curl -s http://192.168.200.20/hostname.html
```

---

## 11. SAUVEGARDE

```bash
sudo /usr/local/sbin/sauvegarde.sh         # executer manuellement
ls -lh /srv/backup/                         # lister les sauvegardes
crontab -l                                  # voir les taches planifiees
sudo crontab -l
tail -f /var/log/sauvegarde.log

# Restaurer une base
zcat /srv/backup/bdd-2024-12-01_0200.sql.gz | mysql -u root -p
# Restaurer des fichiers
tar xzf /srv/backup/fichiers-2024-12-01_0200.tar.gz -C /
```

---

## 12. SYSTEME - diagnostic general

```bash
systemctl status SERVICE          # etat d'un service
systemctl restart SERVICE
systemctl enable SERVICE          # demarrer au boot
journalctl -xe                    # logs recents en cas d'erreur
journalctl -u SERVICE -f          # suivre un service
journalctl --since "10 min ago"
df -h                             # espace disque
free -h                           # memoire
top / htop                        # processus
sudo apt update && sudo apt upgrade -y
sudo reboot
uptime
```

---

## 13. Raccourcis utiles

| Besoin | Commande |
|---|---|
| Qui ecoute sur quel port | `sudo ss -tulpn` |
| Tester un port ouvert | `nc -zv 192.168.200.12 53` |
| Comparer deux fichiers | `diff a.txt b.txt` |
| Chercher dans les logs | `grep -rn "erreur" /var/log/` |
| Suivre un fichier | `tail -f /var/log/syslog` |
| Copier vers un serveur | `scp fichier user@192.168.200.12:/tmp/` |
