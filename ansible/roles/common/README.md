# Rôle Ansible : Common

> Prépare le système Ubuntu 24.04 LTS (hardening, timezone, NTP, SSH, firewall, utilisateur).

## Variables

| Variable | Défaut | Description |
|----------|--------|-------------|
| `timezone` | `UTC` | Fuseau horaire |
| `ssh_port` | `22` | Port SSH |
| `deploy_user` | `deploy` | Utilisateur de déploiement |
| `deploy_user_ssh_key` | `""` | Clé SSH publique |
| `ufw_allowed_ports` | `[22, 25, 587, 465]` | Ports autorisés |
| `sysctl_overcommit_memory` | `1` | Overcommit pour Redis |

## Tâches

1. Mise à jour du système (`apt upgrade`)
2. Installation des paquets de base (curl, wget, vim, htop, etc.)
3. Configuration du timezone
4. Configuration de NTP (systemd-timesyncd)
5. Configuration du hostname
6. Création de l'utilisateur de déploiement
7. Configuration SSH (désactiver root, clés uniquement)
8. Configuration UFW
9. Optimisation sysctl (somme de fichiers, TCP, mémoire)
10. Installation et configuration de logrotate
11. Installation d'unattended-upgrades

## Tags

- `common:update` — mise à jour uniquement
- `common:hardening` — hardening uniquement
- `common:firewall` — firewall uniquement
