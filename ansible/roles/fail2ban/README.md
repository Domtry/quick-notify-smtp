# Rôle Ansible : Fail2Ban

> Protection contre les attaques brute-force sur SMTP et SSH.

## Variables

| Variable | Défaut | Description |
|----------|--------|-------------|
| `fail2ban_bantime` | `3600` | Durée de ban (secondes) |
| `fail2ban_findtime` | `600` | Fenêtre de détection |
| `fail2ban_maxretry` | `3` | Tentatives avant ban |
| `fail2ban_banaction` | `multiport` | Action de ban |

## Jails configurées

- sshd
- postfix
- postfix-sasl
- rspamd (si applicable)

## Tags

- `fail2ban:install` — installation
- `fail2ban:config` — configuration
- `fail2ban:ssh` — jail SSH
- `fail2ban:smtp` — jails SMTP
