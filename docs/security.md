# Guide Sécurité pour Quick-Notify SMTP

## Table des matières

1. [TLS](#tls)
2. [SSH](#ssh)
3. [Firewall](#firewall)
4. [Fail2Ban](#fail2ban)
5. [Utilisateurs et permissions](#utilisateurs-et-permissions)
6. [Journalisation](#journalisation)
7. [Rotation des logs](#rotation-des-logs)
8. [Limitation des ressources](#limitation-des-ressources)

---

## TLS

### Politique

- TLS 1.2 minimum (TLS 1.3 si disponible)
- Pas de SSLv3, TLS 1.0, TLS 1.1
- Ciphers modernes uniquement (ECDHE + AES-GCM)
- Perfect Forward Secrecy (PFS) obligatoire

### Configuration Postfix

```ini
# TLS sortant (vers autres serveurs)
smtpd_tls_security_level = may
smtpd_tls_protocols = !SSLv2, !SSLv3, !TLSv1, !TLSv1.1
smtpd_tls_ciphers = high
smtpd_tls_mandatory_ciphers = high
smtpd_tls_mandatory_protocols = !SSLv2, !SSLv3, !TLSv1, !TLSv1.1
smtpd_tls_eecdh_grade = ultra

# TLS entrant (depuis les Workers)
smtpd_tls_auth_only = yes
smtpd_tls_cert_file = /etc/letsencrypt/live/smtp.example.com/fullchain.pem
smtpd_tls_key_file = /etc/letsencrypt/live/smtp.example.com/privkey.pem
```

### Vérification

```bash
openssl s_client -connect smtp.example.com:587 -starttls smtp
# Vérifier : Protocol : TLSv1.3, Cipher : TLS_AES_256_GCM_SHA384
```

### Objectif

- **A+** sur SSL Labs (https://www.ssllabs.com/ssltest/)
- 100% des connexions chiffrées

---

## SSH

### Configuration

```bash
# /etc/ssh/sshd_config
Port 22
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
AllowUsers deploy
MaxAuthTries 3
ClientAliveInterval 300
ClientAliveCountMax 2
X11Forwarding no
Protocol 2
```

### Vérification

```bash
ssh -o PreferredAuthentications=password user@server
# Doit répondre : Permission denied (publickey).
```

---

## Firewall

### Règles UFW

```bash
# Politique par défaut : tout refuser
ufw default deny incoming
ufw default allow outgoing

# Ports autorisés
ufw allow 22/tcp    # SSH
ufw allow 25/tcp    # SMTP
ufw allow 587/tcp   # Submission (avec AUTH)
ufw allow 465/tcp   # SMTPS (legacy)
ufw allow 1025:1050/tcp  # Rspamd proxy (si besoin interne)

# Activer
ufw enable
```

### Vérification

```bash
ufw status verbose
```

---

## Fail2Ban

### Jails configurées

| Jail | Port | MaxRetry | FindTime | BanTime |
|------|------|----------|----------|---------|
| sshd | 22 | 3 | 10m | 24h |
| postfix | 25, 587 | 3 | 10m | 24h |
| postfix-sasl | 25, 587 | 3 | 5m | 1h |
| rspamd | 11334 | 5 | 5m | 1h |

### Vérification

```bash
fail2ban-client status
fail2ban-client status postfix-sasl
```

---

## Utilisateurs et permissions

### Principe

- Tout s'exécute sous l'utilisateur `quicknotify` (non-root)
- Postfix tourne sous son propre utilisateur `postfix`
- Rspamd tourne sous `_rspamd`
- Pas de shell pour les utilisateurs de service

```bash
useradd -r -s /usr/sbin/nologin quicknotify
```

### Fichiers de configuration

```bash
# Permissions
chown -R quicknotify:quicknotify /etc/quicknotify
chmod 750 /etc/quicknotify
chmod 640 /etc/quicknotify/*.conf
```

---

## Journalisation

### Niveaux de log

| Composant | Fichier | Niveau |
|-----------|---------|--------|
| Postfix | `/var/log/mail.log` | info |
| Rspamd | `/var/log/rspamd/rspamd.log` | warning |
| Fail2Ban | `/var/log/fail2ban.log` | info |
| OpenDKIM | `/var/log/syslog` | info |

### Bonnes pratiques

- Pas de log en DEBUG en production
- Logs envoyés vers un serveur central (optionnel)
- Ne jamais logger les contenus des e-mails (RGPD)

---

## Rotation des logs

```bash
# /etc/logrotate.d/quick-notify
/var/log/mail.log
/var/log/mail.warn
{
    daily
    missingok
    rotate 30
    compress
    delaycompress
    notifempty
    create 0640 postfix postfix
    sharedscripts
    postrotate
        systemctl reload postfix
    endscript
}

/var/log/rspamd/rspamd.log
{
    daily
    missingok
    rotate 14
    compress
    delaycompress
    notifempty
    create 0640 _rspadm _rspamd
    sharedscripts
    postrotate
        systemctl reload rspamd
    endscript
}
```

---

## Limitation des ressources

### systemd

```ini
# /etc/systemd/system/postfix.service.d/limits.conf
[Service]
LimitNOFILE=65535
LimitNPROC=4096
MemoryMax=2G
CPUQuota=80%
```

### Postfix

```ini
# Limiter la mémoire par processus
default_process_limit = 100
qmgr_message_active_limit = 20000
qmgr_message_recipient_limit = 20000
```

### Redis

```ini
# /etc/redis/redis.conf
maxmemory 256mb
maxmemory-policy allkeys-lru
```

---

## Checklist sécurité

- [ ] TLS 1.2+ uniquement
- [ ] SSH sans mot de passe, pas de root
- [ ] Firewall actif, ports minimaux
- [ ] Fail2Ban actif sur tous les services exposés
- [ ] Utilisateurs de service sans shell
- [ ] Logs rotatés et surveillés
- [ ] Pas de version banner (désactiver les bannières)
- [ ] Mises à jour automatiques de sécurité (unattended-upgrades)
