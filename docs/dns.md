# Guide DNS pour Quick-Notify SMTP

Ce document détaille tous les enregistrements DNS nécessaires pour une délivrabilité optimale.

---

## Table des matières

1. [SPF](#spf)
2. [DKIM](#dkim)
3. [DMARC](#dmarc)
4. [PTR (Reverse DNS)](#ptr-reverse-dns)
5. [MX](#mx)
6. [Bonnes pratiques](#bonnes-pratiques)

---

## SPF

### Rôle

SPF (Sender Policy Framework) indique quels serveurs sont autorisés à envoyer des
e-mails pour votre domaine. C'est le premier filtre de réputation.

### Enregistrement

```dns
example.com.  IN  TXT  "v=spf1 ip4:203.0.113.10 ip4:203.0.113.11 -all"
```

### Explication

| Valeur | Signification |
|--------|---------------|
| `v=spf1` | Version SPF |
| `ip4:203.0.113.10` | Autorise ce serveur |
| `-all` | Rejeter tout autre expéditeur (strict) |
| `~all` | Softfail (plus permissif, utile en test) |

### Commande de vérification

```bash
dig TXT example.com +short
nslookup -type=TXT example.com
```

### Bonnes pratiques

- Ne pas dépasser 10 lookups DNS (limite SPF)
- Utiliser `-all` en production, `~all` en test
- Si vous utilisez des services tiers (SendGrid, etc.), les inclure :
  `"v=spf1 ip4:203.0.113.10 include:sendgrid.org -all"`

---

## DKIM

### Rôle

DKIM (DomainKeys Identified Mail) ajoute une signature cryptographique à chaque
e-mail, prouvant que le message n'a pas été modifié en transit.

### Génération des clés

Les clés sont générées automatiquement par le rôle OpenDKIM :

```bash
# Exemple manuel
opendkim-genkey -D /etc/opendkim/keys/example.com -d example.com -s default
```

### Enregistrement DNS

```dns
default._domainkey.example.com.  IN  TXT  "v=DKIM1; k=rsa; p=MIIBIjANBgkq..."
```

### Vérification

```bash
# Tester la signature
opendkim-testkey -d example.com -s default -vvv

# Résultat attendu:
# key OK
```

### Rotation des clés

Tous les 6 mois (automatisé) :

1. Générer une nouvelle clé
2. Ajouter le nouvel enregistrement DNS (le sélecteur change : `default2025`)
3. Attendre la propagation DNS (24-48h)
4. Mettre à jour la configuration OpenDKIM
5. Supprimer l'ancien enregistrement

---

## DMARC

### Rôle

DMARC (Domain-based Message Authentication, Reporting & Conformance) combine SPF
et DKIM pour donner des instructions de politique aux serveurs destinataires.

### Enregistrement

```dns
_dmarc.example.com.  IN  TXT  "v=DMARC1; p=reject; rua=mailto:dmarc@example.com; ruf=mailto:dmarc-forensic@example.com; fo=1; adkim=s; aspf=s; pct=100"
```

### Explication

| Valeur | Signification |
|--------|---------------|
| `p=reject` | Rejeter les e-mails non conformes (strict) |
| `p=quarantine` | Mettre en spam (intermédiaire) |
| `p=none` | Observer uniquement (déploiement initial) |
| `rua` | Adresse pour les rapports agrégés |
| `ruf` | Adresse pour les rapports forensiques |
| `adkim=s` | DKIM strict (le domaine doit correspondre) |
| `aspf=s` | SPF strict |

### Politique de déploiement

1. **Semaine 1-2** : `p=none` — collecter les rapports
2. **Semaine 3-4** : `p=quarantine; pct=25` — mise en spam de 25%
3. **Semaine 5+** : `p=quarantine; pct=100` — 100%
4. **Semaine 8+** : `p=reject` — rejet total

### Vérification

```bash
dig TXT _dmarc.example.com +short
```

---

## PTR (Reverse DNS)

### Rôle

Le reverse DNS (ou IP vers nom) associe l'IP du serveur à son nom d'hôte.
C'est **essentiel** pour la délivrabilité — la plupart des grands fournisseurs
(Gmail, Outlook) rejettent les e-mails provenant d'IP sans PTR.

### Configuration

Le PTR se configure chez le fournisseur du VPS (pas dans votre zone DNS) :

```
203.0.113.10 → smtp.example.com
```

### Vérification

```bash
dig -x 203.0.113.10 +short
# Résultat attendu : smtp.example.com.
```

### Bonnes pratiques

- Le PTR doit correspondre au hostname du serveur
- Le hostname doit correspondre au EHLO/HELO de Postfix
- Éviter les noms génériques comme `vps123.provider.com`

---

## MX

### Rôle

Les enregistrements MX indiquent quels serveurs reçoivent les e-mails pour votre
domaine. Si votre serveur SMTP ne fait que de l'envoi, les MX pointeront vers
votre fournisseur de réception (Google Workspace, etc.).

### Enregistrement (si réception)

```dns
example.com.  IN  MX  10  smtp.example.com.
```

### Vérification

```bash
dig MX example.com +short
```

---

## Bonnes pratiques

1. **Commencer en mode test** : `p=none` en DMARC, `~all` en SPF
2. **Vérifier avant mise en production** :
   ```bash
   # Envoyer un e-mail de test
   echo "Test" | mail -s "Test SPF/DKIM/DMARC" check-auth@verifier.port25.com
   ```
3. **Surveiller les rapports DMARC** : utiliser un outil comme DMARC Analyzer
4. **Ne jamais dépasser les limites** : 10 DNS lookups SPF, 4096 bytes TXT
5. **Alignement strict** : le domaine dans `From:` doit correspondre au DKIM domain

### Checklist pré-mise en production

- [ ] SPF configuré et vérifié
- [ ] DKIM configuré et testé avec `opendkim-testkey`
- [ ] DMARC en `p=none` minimum
- [ ] PTR configuré chez le fournisseur VPS
- [ ] TLS fonctionnel (test SSL Labs)
- [ ] Pas d'IP sur blacklist (check avec mxtoolbox.com)
- [ ] Test d'envoi vers Gmail, Outlook, Yahoo
