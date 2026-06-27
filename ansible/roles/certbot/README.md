# Rôle Ansible : Certbot

> Gestion des certificats TLS Let's Encrypt.

## Variables

| Variable | Défaut | Description |
|----------|--------|-------------|
| `certbot_mail` | `admin@example.com` | Email pour Let's Encrypt |
| `certbot_domain` | `smtp.example.com` | Domaine du certificat |
| `certbot_webroot` | `/var/www/certbot` | Webroot pour validation |
| `certbot_deploy_hook` | `systemctl reload postfix` | Hook post-renouvellement |

## Tags

- `certbot:install` — installation
- `certbot:obtain` — obtenir un certificat
- `certbot:renew` — configurer le renouvellement
