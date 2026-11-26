# Regras de negócio e LGPD

Papéis: **Admin** configura organização, técnicos e bloqueios; **Supervisor** aprova dispositivos e acessos; **Técnico** conecta somente com MFA e autorização; **Auditor** apenas lê auditoria. Toda decisão de autorização é server-side.

- Um dispositivo nasce `Pending`; não recebe ID utilizável até aprovação. `Blocked`/`Revoked` não registra e não inicia sessão.
- Acesso supervisionado exige motivo e janela local identificando técnico e motivo, com Aprovar/Recusar. Recusa encerra o pedido e é auditada.
- Não supervisionado exige técnico autorizado + MFA + senha por dispositivo Argon2id. Rotação/revogação invalida a senha/ticket anterior.
- Bloqueio impede futuras conexões e revoga sessões/tickets ativos no próximo heartbeat.
- Chat é WebSocket autenticado, limitado a sessão ativa. Exibir aviso de retenção e obter aceite antes da primeira mensagem; cifrar conteúdo em repouso; apagar conteúdo aos 12 meses, preservando metadados mínimos conforme política.
- Eventos de login, MFA, enrollment, aprovação, recusa, conexão, desconexão, senha, bloqueio e chat são append-only. Somente Admin/Auditor podem consultar logs, com a própria consulta auditada.

Defina base legal, controlador/operador, DPA, prazo de retenção, canal de direitos do titular e avaliação de impacto com encarregado/jurídico antes de operar. AGPL-3.0 exige disponibilização do código-fonte correspondente nas hipóteses aplicáveis; valide o modelo comercial com jurídico.
