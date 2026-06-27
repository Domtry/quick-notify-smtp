# Rôle Ansible : Postfix

> Configure Postfix comme MTA de production haute performance.

## Variables principales

| Variable | Défaut | Description |
|----------|--------|-------------|
| `postfix_myhostname` | `smtp.example.com` | Hostname EHLO/HELO |
| `postfix_mydomain` | `example.com` | Domaine |
| `postfix_inet_interfaces` | `all` | Interfaces d'écoute |
| `postfix_smtpd_tls_cert_file` | Let's Encrypt fullchain | Certificat TLS |
| `postfix_smtpd_tls_key_file` | Let's Encrypt privkey | Clé privée |
| `postfix_smtpd_sasl_auth_enable` | `yes` | Activer AUTH |
| `postfix_smtpd_relay_restrictions` | permit_sasl_authenticated, reject | Restrictions de relay |
| `postfix_default_process_limit` | `100` | Limite de processus |
| `postfix_queue_run_delay` | `300s` | Intervalle de traitement |

## Configuration de performance

| Paramètre | Valeur | Justification |
|-----------|--------|---------------|
| `default_process_limit` | 100 | Limite la mémoire par processus |
| `qmgr_message_active_limit` | 20000 | Messages actifs simultanés |
| `qmgr_message_recipient_limit` | 20000 | Destinataires par message |
| `minimal_backoff_time` | 300s | Délai minimal avant retry |
| `maximal_backoff_time` | 4000s | Délai maximal avant retry |
| `queue_run_delay` | 300s | Intervalle entre traitements |
| `smtp_connect_timeout` | 30s | Timeout connexion sortante |
| `smtp_helo_timeout` | 60s | Timeout HELO |

## Tags

- `postfix:install` — installation
- `postfix:config` — configuration
- `postfix:tuning` — optimisation
