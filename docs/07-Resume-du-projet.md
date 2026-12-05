# Résumé du projet — branche personnelle `ansible-lab-phil`

> Ce document décrit **le travail de la branche personnelle `ansible-lab-phil`**.
> Le `README.md` à la racine reste celui du projet d'équipe du cours, et n'est
> pas modifié. Sur cette branche, le laboratoire a été reconstruit de zéro et
> étendu : c'est ce que ce document résume.

## En une phrase

Dix machines virtuelles réseau — un routeur et neuf serveurs ou postes — montées
dans GNS3 sur un hôte Proxmox, et **entièrement configurées par Ansible**, avec
supervision centralisée des journaux.

## Pourquoi ce projet

Deux objectifs. Reproduire chez moi, en la reconstruisant de zéro,
l'infrastructure enseignée en cours. Et démontrer une compétence qui ne
s'apprend pas dans un cours : **industrialiser un déploiement**. Tout ce que
contient ce laboratoire est décrit dans des fichiers, reproductible par une
commande, et vérifiable.

## Architecture

```
Internet
   |
[ NAT GNS3, 192.168.42.0/24 ]
   |
[ VYOS-1 192.168.50.1 ]   routeur : NAT sortant, DHCP, DNS de secours
   |
[ switch 192.168.50.0/24 ]
   |
   +-- dns          .100   BIND9              le domaine lab.local
   +-- controleur   .101   Ansible            pilote les 9 autres machines
   +-- web          .102   Apache             site intranet
   +-- dhcp         .103   Kea                distribue les adresses
   +-- bdd          .104   MariaDB
   +-- backup       .105   rsync + cron       sauvegardes quotidiennes
   +-- web2         .107   Apache             second serveur, meme contenu
   +-- proxy        .108   Nginx              proxy inverse + cache de paquets
   +-- supervision  .109   Loki + Grafana     recoit les journaux des 9 machines
   +-- desktop      .150   Xfce + navigateur  poste client, adresse reservee
```

## Déploiement : cinq segments indépendants

Chaque segment se lance seul. C'est ce qui permet d'isoler une panne au lieu de
chercher dans un déploiement monolithique. `site.yml` ne fait rien lui-même :
il enchaîne les cinq.

| Segment | Contenu |
|---|---|
| `etapes/01-preparation.yml` | Acces par cle SSH et `sudo` sans mot de passe sur les 10 machines |
| `etapes/02-reseau.yml` | Cache de paquets partage, resolution DNS, depots logiciels |
| `etapes/03-services.yml` | BIND9, Kea, MariaDB, deux serveurs Apache, Nginx, sauvegardes |
| `etapes/04-poste-client.yml` | Bureau Xfce, navigateur, second compte utilisateur |
| `etapes/05-supervision.yml` | Loki, Grafana, et Promtail sur les 9 machines |

Le segment de supervision ne partage rien avec les services du cours : il peut
etre deploye, casse ou retire sans toucher au reste.

## Resultats verifies, pas supposes

- **Idempotence** : un second passage de `site.yml` donne `changed=0` sur les
  serveurs. Le deploiement peut etre relance sans rien casser.
- **Debit reseau augmente de 60 %** en passant les cartes virtuelles de `e1000`
  a `virtio` : 1,5 -> 2,4 Mo/s, mesures sur le meme fichier et la meme machine.
- **Supervision de bout en bout** : en interrogeant Loki, les **neuf machines**
  s'annoncent comme sources de journaux. Ce n'est pas « le playbook a reussi »,
  c'est « les journaux arrivent ».
- **Deux serveurs web reellement identiques** : `web2`, longtemps reste
  invisible, est deploye et sert la meme page que `web`.

## Trois pieges documentes dans le code

1. **Un groupe et une machine ne peuvent pas porter le meme nom.** Ansible
   choisit alors la machine et ignore le groupe : `hosts: web` ne visait que la
   machine `web`, jamais `web2`. Le seul signe etait un avertissement au
   demarrage, facile a prendre pour une broutille. Les groupes sont desormais
   prefixes (`svc_web`, `svc_dns`...).
2. **Un cache de paquets ne peut pas mettre en cache du HTTPS.** Faire passer
   toutes les requetes `apt` par lui bloquait les depots HTTPS (Grafana, Wazuh)
   tout en laissant fonctionner les depots HTTP : le defaut restait invisible
   jusqu'au jour ou l'on installait depuis un depot HTTPS. Correctif : HTTP via
   le cache, HTTPS en direct.
3. **« Service actif » ne veut pas dire « service a l'ecoute ».** Une tache
   attendait le port de Grafana pendant 90 secondes, alors que sa premiere
   initialisation en demande davantage sur une machine de laboratoire. Le
   message d'erreur accusait Grafana ; son journal disait le contraire.

## Commandes utiles

```bash
# tout le laboratoire
ansible-playbook playbooks/site.yml

# un seul segment, pour isoler une panne
ansible-playbook playbooks/etapes/03-services.yml

# verifier la syntaxe avant de lancer
ansible-playbook playbooks/site.yml --syntax-check

# effacer la configuration des services, en gardant les acces
ansible-playbook playbooks/destroy-config.yml -e confirm_destroy=oui

# remettre les machines a leur etat d'origine (simulation par defaut)
scripts/destroy-machines.sh --oui
```

## Etat actuel

**Fonctionnel et verifie** : les neuf machines, les services, la supervision,
le cache de paquets, le poste client graphique, les sauvegardes, et la
publication du depot sur GitHub.

**En cours** : le poste client remonte son adresse reseau au moment de la
connexion graphique plutot qu'au demarrage, ce qui le rend injoignable par
Ansible apres un redemarrage tant que personne ne s'y connecte.

**Reste a faire** : adresses IP fixes par role, second site web
(`test.lab.local`), compte de base de donnees en lecture seule, restauration
des sauvegardes, et deplacement des mots de passe dans un fichier chiffre.

## Reproduire ce laboratoire

Le laboratoire se compose de deux parties qui voyagent separement :

- **le projet GNS3** : la topologie, le routeur VyOS, les disques des machines ;
- **le depot Ansible**, qui reconstruit toute la configuration par-dessus.

Sur un autre serveur GNS3 : importer le projet, verifier que l'image de base
`ubuntu-26.10-server.qcow2` est presente dans `/opt/gns3/images/QEMU/`, puis
lancer `ansible-playbook playbooks/site.yml` depuis le controleur. Le controle
du cache de paquets explique aussi pourquoi chaque machine de laboratoire a
besoin de la configuration `Acquire::http::Proxy` / `Acquire::https::Proxy`.
