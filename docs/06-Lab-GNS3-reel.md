# État réel du labo GNS3

> Relevé sur le labo existant. À mettre à jour à chaque changement.

## Topologie

```
Switch1 --- VYOS-1 (routeur) --- NAT2 --- Cloud2
                |
      réseau interne 192.168.50.0/24 (passerelle 192.168.50.1)
                |
  dns .100 | ansible .101 | web .102 | dhcp .103 | mariadb .104 | backup .105 | desktop .106
```

- VM GNS3 : `172.16.152.65`, projet **proxmox-linux**.
- Les VM sont des QEMU Ubuntu (appliance *osboxes*), **non pontées** au LAN :
  ni ping ni SSH depuis le PC -> uniquement la **console VNC** (`172.16.152.65:5900-5906`).
- Accès SSH direct sur la VM GNS3 : utilisateur `gns3`, mot de passe `gns3`.

## Correspondance VNC <-> VM

| VNC | Hostname | IP | État |
|---|---|---|---|
| 5900 | dns | 192.168.50.100 | openssh-server installé |
| 5901 | web | 192.168.50.102 | openssh-server installé |
| 5902 | (ansible) | 192.168.50.101 ? | hostname non changé, IP à confirmer |
| 5903 | dhcp | 192.168.50.103 | openssh-server installé |
| 5904 | mariadb | 192.168.50.104 | openssh-server installé |
| 5905 | backup | 192.168.50.105 | openssh-server installé |
| 5906 | desktop | 192.168.50.106 | install en cours lors de la dernière séance |

## Ce qui a déjà été fait

- Hostnames posés sur les 6 VM (`hostnamectl set-hostname <role>`, `sed` de `/etc/hosts`).
- `openssh-server` installé et actif sur les 5 VM texte.
- Compte `osboxes`, mot de passe `osboxes.org` (dans `inventory.ini`).

## À faire / à confirmer

1. **IP du nœud Ansible** : supposée `192.168.50.101` -> à vérifier et corriger dans `inventory.ini`.
2. **Adresses MAC** : remplacer les valeurs d'exemple de `dhcp_reservations` dans `group_vars/all.yml`
   (`ip link show` sur chaque VM).
3. **Répartition de charge** : il n'y a qu'un seul serveur web. Trois options :
   - viser la **tolérance de panne** (le critère autorise l'un *ou* l'autre) ;
   - ajouter une 2e VM web + un nœud HAProxy dans GNS3 ;
   - installer HAProxy sur une VM existante qui balance vers 2 virtualhosts.
   Le rôle `roles/haproxy/` est prêt ; il ne s'active que si le groupe `[lb]` contient un hôte.
4. **desktop.106** : terminer l'installation d'`openssh-server` (ou le laisser en client DHCP pur).

## Rappel : accéder aux VM

- Console VNC : `vncviewer 172.16.152.65::5900` (5900 = dns, etc.).
- Une fois SSH actif, on peut aussi y accéder depuis la VM ansible :
  `ssh osboxes@192.168.50.100`.
