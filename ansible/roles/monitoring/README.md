# Rôle Ansible : Monitoring

> Node Exporter et Postfix Exporter pour Prometheus.

## Variables

| Variable | Défaut | Description |
|----------|--------|-------------|
| `node_exporter_version` | `1.8.2` | Version de Node Exporter |
| `node_exporter_port` | `9100` | Port Node Exporter |
| `postfix_exporter_version` | `0.3.0` | Version de Postfix Exporter |
| `postfix_exporter_port` | `9125` | Port Postfix Exporter |

## Tags

- `monitoring:install-node` — Node Exporter
- `monitoring:install-postfix` — Postfix Exporter
