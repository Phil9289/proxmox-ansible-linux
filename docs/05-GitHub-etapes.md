# Mettre le depot sur GitHub - etapes

## 1. Creer le depot distant

Sur https://github.com : **New repository** -> nom `projet-integration-ansible`,
visibilite **Private** (ou Public), **ne rien cocher** (pas de README ni .gitignore,
ils existent deja en local).

## 2. Envoyer le travail deja commite en local

```bash
cd "projet-integration-ansible"

# IDENTITE (deja configuree sur ce poste, a refaire sur les autres)
git config --global user.name  "Phil9289"
git config --global user.email "philippeletourneau7@gmail.com"

# Cle SSH (une seule fois par poste) puis coller id_ed25519.pub dans GitHub > Settings > SSH keys
ssh-keygen -t ed25519 -C "philippeletourneau7@gmail.com"
cat ~/.ssh/id_ed25519.pub
ssh -T git@github.com        # doit repondre "successfully authenticated"

# Lier le depot local au depot distant et pousser
git branch -M main
git remote add origin git@github.com:Phil9289/projet-integration-ansible.git
git push -u origin main
```

En HTTPS (alternative si pas de cle SSH) :

```bash
git remote set-url origin https://github.com/Phil9289/projet-integration-ansible.git
git push -u origin main
```

## 3. Ajouter les membres de l'equipe et l'enseignant

Sur le depot : **Settings > Collaborators and teams > Add people**
(ou **Settings > Access > Collaborators**), puis inviter par nom d'utilisateur GitHub.
L'enseignant doit avoir les droits **Write**.

## 4. Creer le board de suivi

**Projects > New project** -> modele **Board** (colonnes : `A faire`, `En cours`,
`A valider`, `Termine`) ou **Table**.
Ajouter les taches de `docs/04-Planification.md` (une carte par ligne),
assigner un responsable et une estimation a chacune.

## 5. Partager l'URL avec l'enseignant

Copier l'adresse du depot (`https://github.com/Phil9289/projet-integration-ansible`)
et celle du board, puis les envoyer a l'enseignant.

## 6. Rythme de travail en equipe

```bash
git pull                               # TOUJOURS avant de commencer
git checkout -b feature/dhcp           # travailler sur une branche par tache
git add . && git commit -m "Role DHCP"
git push -u origin feature/dhcp        # puis ouvrir une Pull Request sur GitHub
```

Le coequipier relit, commente, puis **Merge**. On revient ensuite sur `main` avec `git pull`.
