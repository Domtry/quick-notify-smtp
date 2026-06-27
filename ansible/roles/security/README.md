# Rôle Ansible : Security

> Regroupe les tâches de sécurité supplémentaires non couvertes par Common.

## Ce que fait ce rôle

1. Configure logrotate pour tous les services
2. Désactive les services inutiles
3. Configure rsyslog pour la centralisation (optionnel)
4. Vérifie les permissions critiques
5. Configure le fichier /etc/security/limits.conf

## Tags

- `security:logrotate`
- `security:hardening`
- `security:audit`
