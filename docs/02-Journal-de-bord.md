# Journal de bord

> À remplir à **chaque séance de travail**. C'est la preuve du travail accompli
> (critère 11 de la grille d'évaluation : documentation et journal des activités).

## Modèle d'entrée

```
### AAAA-MM-JJ - Séance de travail (membres présents : ___)

**Objectif de la séance :**

**Travail réalisé :**
-

**Difficultés rencontrées :**
-

**À faire pour la prochaine séance :**
-
```

---

### 2026-11-25 - Présentation du projet

**Objectif :** constitution de l'équipe, installation Proxmox, création du dépôt GitHub.

**Travail réalisé :**
- Installation de Proxmox sur la machine physique.
- Création du dépôt GitHub `proxmox-ansible-linux`, ajout des membres et de l'enseignant.
- Création du labo GNS3 (VM Ubuntu : dns, web, dhcp, mariadb, backup, desktop).
- Pose des hostnames sur les VM.

**Difficultés rencontrées :**
- Les VM du labo ne sont pas pontées au réseau du local : joignables seulement par la
  console VNC de la VM GNS3.

**À faire pour la prochaine séance :**
- Rendre les VM accessibles (SSH) pour pouvoir les piloter avec Ansible.

---

### 2026-11-30 - SSH et début du playbook Ansible

**Objectif :** régler les problèmes SSH pour se connecter aux machines, puis commencer
la construction du playbook Ansible.

**Travail réalisé :**
- Installation d'`openssh-server` sur les VM du labo.
- Résolution des problèmes de connexion SSH (accès aux machines depuis le serveur Ansible).
- Mise en place de la structure Ansible dans le dépôt : inventaire, `site.yml`,
  `group_vars/all.yml` et les rôles (`common`, `dhcp`, `dns`, `web`, `bdd`, `haproxy`,
  `backup`).
- Documentation du labo réel (`docs/06-Lab-GNS3-reel.md`).

**Difficultés rencontrées :**
- (à compléter : décrire le problème SSH exact et sa solution)

**À faire pour la prochaine séance :**
- Terminer le playbook et lancer le premier déploiement sur une machine de test.
- Vérifier la connexion Ansible : `ansible all -m ping`.

---
