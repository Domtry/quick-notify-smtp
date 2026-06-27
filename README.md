# Quick-Notify SMTP — Infrastructure de production

> Serveur SMTP de production haute performance pour la plateforme Quick-Notify SaaS.

## Table des matières

1. [Vue d'ensemble](#vue-densemble)
2. [Architecture](#architecture)
3. [Prérequis](#prérequis)
4. [Déploiement rapide](#déploiement-rapide)
5. [Configuration détaillée](#configuration-détaillée)
6. [DNS (SPF, DKIM, DMARC, PTR, MX)](#dns)
7. [Sécurité](#sécurité)
8. [Monitoring](#monitoring)
9. [Validation](#validation)
10. [Opérations](#opérations)
11. [FAQ / Troubleshooting](#faq--troubleshooting)

---

## Vue d'ensemble

Quick-Notify est une plateforme SaaS de communication omnicanale. Ce dépôt contient
l'infrastructure complète pour déployer un (ou plusieurs) serveurs SMTP de production
qui serviront de moteur d'envoi pour les Workers Go.

### Composants

| Composant        | Rôle                                          |
|------------------|-----------------------------------------------|
| **Postfix**      | MTA (Mail Transfer Agent) — envoi/réception SMTP |
| **Rspamd**       | Filtrage anti-spam, scoring, DKIM signing     |
| **Redis**        | Cache pour Rspamd et statistiques              |
| **OpenDKIM**     | Signature DKIM des e-mails sortants            |
| **OpenDMARC**    | Validation DMARC des e-mails entrants          |
| **Certbot**      | Certificats TLS Let's Encrypt                  |
| **Fail2Ban**     | Protection contre les attaques brute-force     |
| **Node Exporter**| Métriques système pour Prometheus              |
| **Postfix Exporter** | métriques Postfix pour Prometheus          |

### Pourquoi Ansible ?

- **Idempotence** : rejouer le playbook ne casse rien
- **Réplicabilité** : déployer 10 VPS identiques en quelques minutes
- **Documentation vivante** : le code est la documentation
- **Rollback facile** : chaque rôle est indépendant

---

## Architecture

```
                          ┌─────────────────────────────────────┐
                          │          Workers Go                  │
                          │  (consomment RabbitMQ, envoient SMTP)│
                          └──────────────┬──────────────────────┘
                                         │ SMTP AUTH (587)
                                         ▼
┌────────────────────────────────────────────────────────────────────┐
│                        VPS SMTP (Ubuntu 24.04)                     │
│                                                                    │
│  ┌──────────┐    ┌──────────┐    ┌──────────┐    ┌──────────────┐  │
│  │ Postfix  │───▶│  Rspamd  │───▶│  Redis   │    │  OpenDKIM    │  │
│  │ (25/587) │    │ (spam/   │    │ (cache)  │    │  (signing)   │  │
│  │          │    │  DKIM)   │    │          │    │              │  │
│  └────┬─────┘    └──────────┘    └──────────┘    └──────────────┘  │
│       │                                                            │
│       │    ┌──────────┐    ┌──────────┐    ┌──────────────┐        │
│       ├───▶│OpenDMARC │    │ Fail2Ban │    │   Certbot    │        │
│       │    │(validate)│    │(protect) │    │  (TLS)       │        │
│       │    └──────────┘    └──────────┘    └──────────────┘        │
│       │                                                            │
│       │    ┌────────────────┐    ┌──────────────────┐              │
│       └───▶│ Postfix Export │    │  Node Exporter   │              │
│            │ (métriques)    │    │  (métriques)     │              │
│            └────────────────┘    └──────────────────┘              │
│                                                                    │
└────────────────────────────────────────────────────────────────────┘
                                         │
                                         ▼
                              ┌──────────────────┐
                              │   Prometheus +   │
                              │    Grafana       │
                              └──────────────────┘
```

### Flux d'un e-mail sortant

```
Worker Go → SMTP AUTH (587) → Postfix → Rspamd (DKIM sign + spam check)
    → Relais externe (Internet) → Destinataire
```

### Flux d'un e-mail entrant

```
Expéditeur → Postfix (25) → Rspamd (spam + DKIM verify + DMARC)
    → File d'attente → Worker Go (via pickup)
```

---

## Prérequis

### VPS

- Ubuntu Server 24.04 LTS (min 2 vCPU, 4 GB RAM, 40 GB SSD)
- IP publique dédiée (pas d'IP résidentielle)
- Reverse DNS configurable
- Ports 25, 587, 465 ouverts chez le fournisseur

### Contrôle (machine depuis laquelle on déploie)

- Ansible >= 2.14
- Python 3.10+
- Accès SSH au VPS (clé SSH)

### DNS

Un nom de domaine avec possibilité d'ajouter des enregistrements DNS.

---

## Déploiement rapide

### 1. Cloner le dépôt

```bash
git clone https://github.com/quick-notify/smtp-infrastructure.git
cd quick-notify-smtp
```

### 2. Configurer l'inventaire

```bash
cp ansible/inventory/production.example ansible/inventory/production
vim ansible/inventory/production
```

```ini
[smtp_servers]
smtp1.example.com ansible_host=203.0.113.10 ansible_user=deploy
smtp2.example.com ansible_host=203.0.113.11 ansible_user=deploy
```

### 3. Configurer les variables

```bash
cp ansible/vars/vars.yml.example ansible/vars/vars.yml
vim ansible/vars/vars.yml
```

### 4. Déployer

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml
```

---

## Configuration détaillée

Chaque rôle Ansible est documenté dans son propre `README.md` :

- [Common](ansible/roles/common/README.md) — OS hardening
- [Postfix](ansible/roles/postfix/README.md) — MTA
- [Rspamd](ansible/roles/rspamd/README.md) — Filtrage
- [Redis](ansible/roles/redis/README.md) — Cache
- [OpenDKIM](ansible/roles/opendkim/README.md) — DKIM
- [OpenDMARC](ansible/roles/opendmarc/README.md) — DMARC
- [Certbot](ansible/roles/certbot/README.md) — TLS
- [Fail2Ban](ansible/roles/fail2ban/README.md) — Protection
- [Monitoring](ansible/roles/monitoring/README.md) — Métriques

---

## DNS

Voir le [guide DNS complet](docs/dns.md) :

- [SPF](docs/dns.md#spf)
- [DKIM](docs/dns.md#dkim)
- [DMARC](docs/dns.md#dmarc)
- [PTR (Reverse DNS)](docs/dns.md#ptr-reverse-dns)
- [MX](docs/dns.md#mx)

---

## Sécurité

Voir le [guide Sécurité](docs/security.md) :

- TLS obligatoire, désactivation des ciphers faibles
- SSH durci (pas de root, clés uniquement)
- Firewall UFW (ports 22, 25, 587, 465)
- Fail2Ban (SMTP + SSH)
- Utilisateur non-root avec sudo
- Rotation des logs (logrotate)

---

## Monitoring

Voir le [guide Monitoring](docs/monitoring.md) :

- Node Exporter : métriques système (CPU, RAM, disque, réseau)
- Postfix Exporter : métriques SMTP (queue, rejet, débit)
- Prometheus scraping
- Grafana dashboard (à fournir)

---

## Validation

Après déploiement, lancer :

```bash
ansible-playbook -i ansible/inventory/production ansible/tests/validate.yml
```

Ou manuellement :

```bash
# Postfix
systemctl status postconf
postconf -n | grep -E "(smtpd_tls|inet_interfaces)"

# TLS
openssl s_client -connect smtp.example.com:587 -starttls smtp

# DKIM
opendkim-testkey -d example.com -s default -vvv

# Rspamd
rspamadm configtest

# Fail2ban
fail2ban-client status
```

---

## Opérations

### Ajouter un nouveau domaine DKIM

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml \
  --tags opendkim \
  --extra-vars "dkim_domains=['newdomain.com']"
```

### Vérifier la file d'attente

```bash
postqueue -p
postqueue -f  # flush
```

### Bannir/Débannir une IP

```bash
fail2ban-client set postfix-smtp banip 1.2.3.4
fail2ban-client set postfix-smtp unbanip 1.2.3.4
```

### Rotation manuelle des clés DKIM

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml \
  --tags opendkim-rotate
```

---

## FAQ / Troubleshooting

### "Connection refused" sur le port 25

Vérifiez que le VPS autorise le port 25 (certains fournisseurs le bloquent par défaut).

### "Relay access denied"

Le Worker Go doit s'authentifier en SMTP AUTH. Vérifiez `smtpd_relay_restrictions`.

### Délai d'envoi élevé

Vérifiez `postqueue -p` et les logs `/var/log/mail.log`. Un Rspamd lent peut causer
des délais — augmentez `soft_bounce_timeout`.

### Rspamd utilise trop de mémoire

Ajustez `max_message_size` et limitez Redis dans `/etc/redis/redis.conf`.

---

## Licence

Projet propriétaire Quick-Notify.
