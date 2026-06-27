# Rôle Ansible : Rspamd

> Filtrage anti-spam, scoring, DKIM signing, statistiques.

## Variables principales

| Variable | Défaut | Description |
|----------|--------|-------------|
| `rspamd_proxy_port` | `11332` | Port proxy milter |
| `rspamd_controller_port` | `11334` | Port contrôleur (stats) |
| `rspamd_redis_host` | `127.0.0.1` | Hôte Redis |
| `rspamd_redis_port` | `6379` | Port Redis |
| `rspamd_dkim_signing` | `true` | Activer DKIM signing |
| `rspamd_dkim_selector` | `default` | Sélecteur DKIM |
| `rspamd_dkim_domain` | `example.com` | Domaine DKIM |

## Configuration

### Modules activés

- **antivirus** : scan des pièces jointes
- **dkim_signing** : signature automatique
- **fuzzy_check** : détection de spam par similarité
- **spf** : validation SPF entrant
- **dmarc** : validation DMARC entrant
- **reputation** : réputation par domaine/IP
- **greylist** : greylisting pour nouveaux expéditeurs

### Seuils de scoring

| Action | Score |
|--------|-------|
| Pas de spam | < 15 |
| Spam probable | 15-25 |
| Spam certain | > 25 (rejet) |

## Tags

- `rspamd:install` — installation
- `rspamd:config` — configuration
- `rspamd:dkim` — configuration DKIM
