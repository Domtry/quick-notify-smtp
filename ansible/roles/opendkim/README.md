# Rôle Ansible : OpenDKIM

> Signature DKIM des e-mails sortants.

## Variables principales

| Variable | Défaut | Description |
|----------|--------|-------------|
| `opendkim_domain` | `example.com` | Domaine |
| `opendkim_selector` | `default` | Sélecteur DKIM |
| `opendkim_key_size` | `2048` | Taille de clé (2048 ou 4096) |
| `opendkim_port` | `8891` | Port de socket |
| `opendkim_dirs` | Liste des domaines/domaines+ sélecteurs | Multi-domaine |

## Génération multi-domaine

```yaml
opendkim_dirs:
  - domain: example.com
    selector: default
  - domain: example.net
    selector: mail
```

## Tags

- `opendkim:install` — installation
- `opendkim:config` — configuration
- `opendkim:generate-keys` — génération des clés
