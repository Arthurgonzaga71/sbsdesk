# Contrato de integração SBS Gate

O guard chama `POST /internal/gate/validate` com `{device_id,ticket,transport}` e recebe `{allow,relay_required,session_id,expires_at}`. A API autentica o guard por mTLS e mantém lista de revogação. Uma resposta negada é falha fechada. Cache deve ser no máximo 60 segundos e nunca sobreviver à troca de segredo.

Este arquivo é uma especificação de patch, não substitui a alteração do código upstream. Não publique o Compose como produto SBS até que o patch seja implementado e revisado.
