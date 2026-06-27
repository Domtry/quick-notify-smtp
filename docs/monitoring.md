# Guide Monitoring pour Quick-Notify SMTP

## Table des matières

1. [Vue d'ensemble](#vue-densemble)
2. [Node Exporter](#node-exporter)
3. [Postfix Exporter](#postfix-exporter)
4. [Prometheus](#prometheus)
5. [Grafana](#grafana)
6. [Alertes](#alertes)

---

## Vue d'ensemble

```
┌─────────────┐     ┌──────────────┐     ┌──────────┐
│   Node      │     │   Postfix    │     │ Prometheus│
│  Exporter   │────▶│   Exporter   │────▶│  + Grafana│
│  :9100      │     │  :9125       │     │           │
└─────────────┘     └──────────────┘     └──────────┘
```

---

## Node Exporter

### Installation

Installé via le rôle Ansible `monitoring`. Expose les métriques système sur `:9100`.

### Métriques disponibles

| Métrique | Description |
|----------|-------------|
| `node_cpu_seconds_total` | CPU par mode (user, system, iowait) |
| `node_memory_MemAvailable_bytes` | Mémoire disponible |
| `node_memory_SwapUsed_bytes` | Swap utilisé |
| `node_disk_io_time_seconds_total` | I/O disque |
| `node_disk_used_bytes` | Espace disque utilisé |
| `node_network_receive_bytes_total` | Trafic réseau entrant |
| `node_load1` | Charge système 1 min |

---

## Postfix Exporter

### Installation

Binaire téléchargé depuis la release GitHub officielle. Expose sur `:9125`.

### Métriques disponibles

| Métrique | Description |
|----------|-------------|
| `postfix_up` | Postfix est-il up ? (0/1) |
| `postfix_messages_total_total` | Nombre total de messages |
| `postfix_messages_rejected_total` | Messages rejetés |
| `postfix_queue_length` | Taille de la file d'attente |
| `postfix_smtpd_connects_total` | Connexions SMTP |
| `postfix_smtpd_rejected_total` | Connexions rejetées |
| `postfix_delivery_delay_seconds` | Délai de livraison |

---

## Prometheus

### Configuration de scraping

```yaml
# /etc/prometheus/prometheus.yml (sur le serveur Prometheus)
scrape_configs:
  - job_name: 'smtp-node'
    static_configs:
      - targets:
        - 'smtp1.example.com:9100'
        - 'smtp2.example.com:9100'
        labels:
          group: 'smtp'

  - job_name: 'smtp-postfix'
    static_configs:
      - targets:
        - 'smtp1.example.com:9125'
        - 'smtp2.example.com:9125'
        labels:
          group: 'smtp'
```

---

## Grafana

### Dashboard recommandé

- **Node Exporter Full** : ID Grafana 1860
- **Postfix** : à créer (voir requêtes ci-dessous)

### Requêtes utiles

```promql
# Taux d'envoi par minute
rate(postfix_messages_total_total[5m])

# Taux de rejet
rate(postfix_messages_rejected_total[5m])

# Taille de la file d'attente
postfix_queue_length

# CPU usage
100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Mémoire utilisée
1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)

# Disque utilisé
1 - (node_disk_avail_bytes{mount="/"} / node_disk_size_bytes{mount="/"})
```

---

## Alertes

### Règles Prometheus

```yaml
# /etc/prometheus/alerts/smtp.yml
groups:
  - name: smtp
    rules:
      - alert: PostfixDown
        expr: postfix_up == 0
        for: 1m
        labels:
          severity: critical
        annotations:
          summary: "Postfix est down sur {{ $labels.instance }}"

      - alert: HighQueue
        expr: postfix_queue_length > 1000
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "File d'attente élevée ({{ $value }} messages)"

      - alert: HighRejectionRate
        expr: rate(postfix_messages_rejected_total[5m]) > 0.1
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Taux de rejet élevé"

      - alert: HighCPU
        expr: 100 - (avg by(instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100) > 90
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "CPU > 90% sur {{ $labels.instance }}"

      - alert: HighMemory
        expr: 1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes) > 0.9
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Mémoire > 90% sur {{ $labels.instance }}"

      - alert: DiskFull
        expr: 1 - (node_disk_avail_bytes{mount="/"} / node_disk_size_bytes{mount="/"}) > 0.85
        for: 5m
        labels:
          severity: warning
        annotations:
          summary: "Disque > 85% sur {{ $labels.instance }}"
```

---

## Vérification

```bash
# Node Exporter
curl -s http://localhost:9100/metrics | head -20

# Postfix Exporter
curl -s http://localhost:9125/metrics | head -20

# Vérifier que Prometheus scrape
curl -s http://prometheus:9090/api/v1/targets | jq '.data.activeTargets[] | {instance: .labels.instance, health: .health}'
```
