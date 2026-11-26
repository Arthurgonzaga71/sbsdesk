# Gate obrigatório para o fork RustDesk OSS

Faça clone do upstream RustDesk OSS como submódulo/espelho auditado neste diretório e mantenha `LICENSE`/notices AGPL. Antes de liberar um binário:

1. Adicione ao protocolo de registro/conexão `sbs_device_id`, `sbs_ticket` e versão do cliente.
2. Em `hbbs`, valide assinatura HMAC/assimétrica, `exp`, associação a ID, estado aprovado e lista de revogação da API; rejeite antes de atribuir/registrar ID.
3. Em `hbbr`, repita a validação antes de abrir relay e exija `relay_required` quando solicitado.
4. Consulte revogação com cache máximo de 60 s e derrube pares quando expirar/revogar. Não aceite IP direto nem configuração de host/chave vinda do cliente distribuído.
5. Assine binários Windows e rode testes de interoperabilidade, pen-test de replay e teste de queda de sessão por bloqueio.

`lejianwen/rustdesk-api` pode ser lido como referência, mas não é dependência nem base produtiva. Faça revisão de segurança e licença de todo código trazido ao fork.
