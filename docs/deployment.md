# Guide de déploiement Quick-Notify SMTP

## Table des matières

1. [Prérequis](#prérequis)
2. [Configuration initiale](#configuration-initiale)
3. [Déploiement](#déploiement)
4. [Post-déploiement](#post-déploiement)
5. [Multi-VPS](#multi-vps)
6. [Rollback](#rollback)

---

## Prérequis

### Sur la machine de contrôle

```bash
# Installer Ansible
sudo apt update
sudo apt install -y ansible sshpass

# Ou via pip
pip install ansible-core>=2.14

# Installer les collections
ansible-galaxy collection install ansible.posix community.general
```

### Sur le(s) VPS

- Ubuntu 24.04 LTS fraîchement installé
- Accès SSH en tant que root (temporaire)
- IP publique dédiée
- Ports 25, 587, 465 ouverts chez le fournisseur
- Reverse DNS configuré

---

## Configuration initiale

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
cp ansible/group_vars/smtp_servers.yml.example ansible/group_vars/smtp_servers.yml
vim ansible/group_vars/smtp_servers.yml
```

Variables importantes à modifier :
- `postfix_myhostname` : votre hostname
- `postfix_mydomain` : votre domaine
- `rspamd_controller_password` : mot de passe sécurisé
- `redis_password` : mot de passe sécurisé
- `certbot_email` : email administratif
- `opendkim_dirs` : vos domaines DKIM

### 4. Configurer le vault (mots de passe)

```bash
# Créer un fichier vault chiffré
ansible-vault create ansible/vault/secrets.yml
```

```yaml
vault_rspamd_controller_password: "SECURE_PASSWORD_HERE"
vault_redis_password: "SECURE_PASSWORD_HERE"
```

---

## Déploiement

### Test de connectivité

```bash
ansible -i ansible/inventory/production smtp_servers -m ping
```

### Dry run

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml --check --diff
```

### Déploiement complet

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml
```

### Déploiement par tag

```bash
# Seulement Postfix
ansible-playbook -i ansible/inventory/production ansible/site.yml --tags postfix

# Seulement la configuration
ansible-playbook -i ansible/inventory/production ansible/site.yml --tags config

# Seulement la sécurité
ansible-playbook -i ansible/inventory/production ansible/site.yml --tags security
```

### Avec vault

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml --ask-vault-pass
# ou
ansible-playbook -i ansible/inventory/production ansible-site.yml --vault-password-file .vault_pass
```

---

## Post-déploiement

### 1. Validation

```bash
# Via Ansible
ansible-playbook -i ansible/inventory/production ansible/tests/validate.yml

# Ou manuellement sur le serveur
ssh deploy@smtp1.example.com
sudo /opt/quick-notify/scripts/validate.sh smtp1.example.com example.com
```

### 2. Configuration DNS

Suivre le guide DNS dans `docs/dns.md` :

1. Ajouter l'enregistrement SPF
2. Ajouter l'enregistrement DKIM (affiché à la fin du déploiement)
3. Ajouter l'enregistrement DMARC (commencer avec `p=none`)
4. Vérifier le PTR

### 3. Test d'envoi

```bash
# Installer swaks
sudo apt install swaks

# Envoyer un test
swaks --to check-auth@verifier.port25.com \
      --from test@example.com \
      --server smtp.example.com \
      --port 587 \
      --auth \
      --auth-user your_username \
      --auth-password your_password \
      --tls
```

### 4. Vérifier la délivrabilité

- https://www.mail-tester.com/
- https://mxtoolbox.com/
- https://dmarcian.com/dmarc-inspector/

---

## Multi-VPS

Pour déployer plusieurs serveurs SMTP identiques :

### 1. Ajouter les VPS dans l'inventaire

```ini
[smtp_servers]
smtp1.example.com ansible_host=203.0.113.10
smtp2.example.com ansible_host=203.0.113.11
smtp3.example.com ansible_host=203.0.113.12
```

### 2. Variables par hôte (optionnel)

Créer `host_vars/smtp1.example.com.yml` pour des variables spécifiques.

### 3. Déployer en parallèle

```bash
ansible-playbook -i ansible/inventory/production ansible/site.yml -f 10
```

### 4. Load balancing

Pour répartir la charge entre plusieurs SMTP :

- **DNS Round Robin** : plusieurs enregistrements A pour `smtp.example.com`
- **HAProxy** : en frontal avec health checks
- **IPLB** : chez votre fournisseur (ex: OVH Load Balancer)

---

## Rollback

### Annuler une modification de configuration

```bash
# Rejouer le playbook (idempotent)
ansible-playbook -i ansible/inventory/production ansible/site.yml --tags postfix:config

# Ou restaurer manuellement
sudo cp /etc/postfix/main.cf.bak /etc/postfix/main.cf
sudo systemctl restart postfix
```

### Restaurer un backup

```bash
# Les backups sont dans /var/backups/quick-notify/
sudo cp /var/backups/quick-notify/postfix-main.cf-$(date +%Y%m%d) /etc/postfix/main.cf
sudo systemctl restart postfix
```

---

## Commandes utiles

```bash
# Statut des services
systemctl status postfix rspamd redis-server opendkim opendmarc fail2ban

# Logs
tail -f /var/log/mail.log
tail -f /var/log/rspamd/rspamd.log
journalctl -u postfix -f

# File d'attente
postqueue -p                    # voir la queue
postqueue -f                    # forcer le traitement
postsuper -d ALL               # supprimer TOUT (danger!)

# Test DKIM
opendkim-testkey -d example.com -s default -vvv

# Test TLS
openssl s_client -connect smtp.example.com:587 -starttls smtp

# Fail2ban
fail2ban-client status
fail2ban-client status postfix-sasl
fail2ban-client set postfix-sasl unbanip 1.2.3.4

# Métriques
curl -s http://localhost:9100/metrics
curl -s http://localhost:9125/metrics
```
