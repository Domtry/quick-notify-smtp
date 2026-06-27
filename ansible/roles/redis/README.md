# Rôle Ansible : Redis

> Cache haute performance pour Rspamd et statistiques.

## Variables principales

| Variable | Défaut | Description |
|----------|--------|-------------|
| `redis_bind` | `127.0.0.1` | Adresse d'écoute |
| `redis_port` | `6379` | Port |
| `redis_maxmemory` | `256mb` | Limite mémoire |
| `redis_maxmemory_policy` | `allkeys-lru` | Politique d'éviction |
| `redis_password` | `""` | Mot de passe (requis en production) |

## Configuration

- Persistance : RDB toutes les 5 minutes
- Bind : localhost uniquement
- Mémoire limitée avec éviction LRU
- Pas de commandes dangereuses (FLUSHALL, FLUSHDB désactivées)

## Tags

- `redis:install` — installation
- `redis:config` — configuration
- `redis:security` — sécurité
