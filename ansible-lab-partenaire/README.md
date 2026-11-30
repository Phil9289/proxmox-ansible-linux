# Version du partenaire - premiere version du playbook

> Cette arborescence est la **version proposee par le partenaire** (extraite de
> `Ansible complet.docx`). Elle est deposee telle quelle pour analyse.
> Elle est volontairement placee dans un sous-dossier separe : elle n'est pas encore
> fusionnee avec la structure principale du depot.

## Ce que couvre cette version

- 7 serveurs : `dns`, `web`, `web2`, `dhcp`, `bdd`, `backup`, `proxy` (+ control node `ansible`).
- 7 roles : `common`, `dns_bind9`, `dhcp_server`, `db_mariadb`, `web_apache`,
  `proxy_nginx`, `backup_server`.
- Domaine : `lab.local` ; reseau `192.168.50.0/24` ; plage DHCP `.150-.200`.
- Repartition de charge via **Nginx reverse proxy** (upstream `web_cluster` vers web + web2).
- Sauvegarde via **mysqldump + rsync** planifiee par cron sur le serveur `backup`.

## Plan d'adressage

| Nom d'hote | Groupe | IP | Service |
|---|---|---|---|
| ansible | control node | 192.168.50.101 | Ansible Core, OpenSSH |
| dns | dns | 192.168.50.100 | BIND9 (lab.local) |
| web | web | 192.168.50.102 | Apache2 + PHP + rsyncd |
| dhcp | dhcp | 192.168.50.103 | ISC DHCP (.150-.200) |
| bdd | bdd | 192.168.50.104 | MariaDB |
| backup | backup | 192.168.50.105 | mysqldump + rsync + cron |
| web2 | web | 192.168.50.107 | Apache2 + PHP + rsyncd |
| proxy | proxy | 192.168.50.108 | Nginx reverse proxy / load balancer |

## Arborescence

```
ansible-lab-partenaire/
├── ansible.cfg
├── inventory/
│   ├── hosts.ini
│   ├── group_vars/{all,dns,dhcp,bdd,web,proxy,backup}.yml
│   └── host_vars/{web,web2}.yml
├── playbooks/{site,deploy_dns,deploy_dhcp,deploy_bdd,deploy_web,deploy_proxy,deploy_backup}.yml
└── roles/{common,dns_bind9,dhcp_server,db_mariadb,web_apache,proxy_nginx,backup_server}/
```

## Deploiement (depuis le control node `ansible`)

```bash
cd ~/ansible-lab
ansible all -m ping
ansible-playbook playbooks/site.yml --syntax-check
ansible-playbook playbooks/site.yml
ansible-playbook playbooks/site.yml   # 2e passe : doit afficher changed=0
```

## A analyser (points a verifier)

- Divergence de domaine avec la structure principale du depot (`lab.local` ici, `labo.local` ailleurs).
- Divergence de nommage des roles (`dns_bind9` vs `dns`, `db_mariadb` vs `bdd`, ...).
- Le fichier `ansible.cfg` impose `remote_user = osboxes` + cle `~/.ssh/id_ed25519`.
- Deux emplacements de `group_vars`/`host_vars` (ici sous `inventory/`) : a unifier.
- Mot de passe BDD en clair (`app_db_password`) : a mettre dans un vault.
