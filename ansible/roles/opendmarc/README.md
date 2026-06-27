# Rôle Ansible : OpenDMARC

> Validation DMARC des e-mails entrants.

## Variables principales

| Variable | Défaut | Description |
|----------|--------|-------------|
| `opendmarc_socket` | `unix:/var/run/opendmarc/opendmarc.sock` | Socket |
| `opendmarc_reject_fail` | `true` | Rejeter les échecs DMARC |
| `opendmarc_reject_multi` | `false` | Rejeter les multi-from |

## Tags

- `opendmarc:install` — installation
- `opendmarc:config` — configuration
