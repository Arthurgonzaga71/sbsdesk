# Operação do servidor

## Rotina

```sh
cd /opt/sbsdesk/deploy
docker compose --env-file .env ps
docker compose --env-file .env logs --tail=100 api
BACKUP_RECIPIENT='age1...' ./scripts/backup-postgres.sh
```

Backups devem ser cifrados, enviados a armazenamento fora da VPS e testados mensalmente. Restauração: isole a instância, decifre o dump em host confiável e use `psql` contra banco vazio; registre responsáveis, data e consistência verificada.

## Chaves e incidente

Rotacione `SBS_TICKET_SECRET`, chaves de assinatura do fork e credenciais PostgreSQL a cada incidente e periodicamente. Uma rotação de ticket revoga todos os tickets emitidos: avise suporte e reinicie API/guard de forma coordenada. Em suspeita de comprometimento: bloqueie dispositivos/contas, revogue sessões, preserve logs imutáveis, troque segredos, aplique patches e comunique DPO/clientes conforme avaliação LGPD.

Monitorar indisponibilidade API, tentativas negadas, taxa de relay, latência p95 e espaço de backups. Banco, Prometheus e painéis administrativos ficam em rede privada/VPN; não exponha portas adicionais na internet.
