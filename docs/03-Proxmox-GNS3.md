# Installation de Proxmox et de la VM GNS3

## 1. Preparer la cle USB bootable

1. Telecharger l'ISO Proxmox VE (https://www.proxmox.com/en/downloads).
2. Ecrire l'ISO sur une cle USB de 2 Go minimum avec **Rufus** (mode DD) ou **balenaEtcher**.
3. Demarrer la machine physique sur la cle (touche F12 / F2 au boot).

## 2. Installer Proxmox

1. Choisir `Install Proxmox VE (Graphical)`.
2. Accepter la licence, choisir le disque de destination.
3. Pays : Canada, fuseau : America/Toronto, clavier : fr (ou en).
4. Mot de passe root + courriel (admin@exemple.com).
5. Configuration reseau :
   - **Hostname** : `pve.labo.local`
   - **IP** : `172.16.152.11` (ou .12, .13, .14 selon le groupe)
   - **Passerelle** : `172.16.152.1`
   - **DNS** : DNS du cegep
6. Terminer l'installation, retirer la cle, redemarrer.

Acces a l'interface web : `https://172.16.152.11:8006`

## 3. Creer la VM GNS3

1. Telecharger l'appliance GNS3 VM (OVA/OVF) ou l'ISO.
2. `Creer une VM` puis importer l'OVA, **ou** renseigner :
   - Nom : `gns3vm`
   - RAM : 4096 Mo (activer **Ballooning** : min 2048, max 30720 Mo)
   - Disque : 40 Go
   - CPU : 4 coeurs
   - Activer l'**agent QEMU** (Options > Agent QEMU)
3. Demarrer la VM, choisir la version GNS3 VM correspondant au client.
4. Configurer l'IP de la VM GNS3 dans la plage du groupe (172.16.152.11-.14).

## 4. Relier GNS3 au reseau

- Dans GNS3 : `Edit > Preferences > Server` : ajouter le serveur `http://172.16.152.11:3080`.
- Ajouter un noeud `Cloud` pour relier le reseau simule a l'interface de la VM GNS3.
- Creer les machines virtuelles Linux (serveurs du projet) dans GNS3.

## 5. Installer le serveur Ansible

Le serveur de controle Ansible est un serveur Linux du projet :

```bash
sudo apt update && sudo apt install -y ansible
ansible --version
ssh-keygen -t ed25519 -N "" -f ~/.ssh/id_ed25519
ssh-copy-id ubuntu@192.168.200.12       # repeter pour chaque serveur
```

## Commandes Proxmox utiles

```bash
qm list                 # liste des VM
qm start 100 / qm stop 100
qm config 100           # configuration detaillee
pct list                # conteneurs
pvesm status            # stockages
```
