# SBS Desk

Projeto white-label de suporte remoto para Windows, com cliente SBS Desk baseado no motor RustDesk OSS, API de autorização e implantação própria de servidor. Não depende do RustDesk Server Pro. VPS, domínio, tráfego, backups e manutenção continuam sendo custos operacionais.

## Teste local em dois PCs

O cliente Windows de teste está em `client/dist/SBSDesk/SBSDesk.exe`; o pacote para transferir está em `client/dist/SBSDesk-Windows.zip`. O servidor de ID e relay desta rede está preparado em `local-server`.

Siga o [guia para conectar o segundo computador](local-server/INSTRUCOES-SEGUNDO-PC.md). O teste atual é restrito à LAN e usa a autenticação padrão do motor RustDesk OSS. O gate SBS com MFA, tickets de sessão e auditoria ainda não foi integrado ao fluxo de conexão remota; não use este build para acesso pela Internet nem para dispositivos sem consentimento.

## Componentes

- `client/rustdesk`: fonte do cliente OSS compilado com nome SBS Desk.
- `client`: interface administrativa Tauri em desenvolvimento.
- `api`: API de autorização SBS.
- `server-fork/rustdesk-server`: fonte do servidor OSS reservado para integração das regras SBS.
- `deploy`: Compose e configuração para uma implantação futura.
- `docs`: arquitetura, regras e operação.

## Estado da plataforma

A API e a interface administrativa ainda são uma fundação de desenvolvimento. O cliente Windows de teste não consulta a API SBS para emitir ou verificar tickets e a aprovação/MFA da plataforma não controla as sessões remotas atuais. Antes de qualquer uso produtivo, é necessário integrar e revisar esses controles no cliente e no servidor, além de completar a auditoria e os testes de segurança.

Consulte [arquitetura](docs/arquitetura.md), [regras de negócio](docs/regras-de-negocio.md) e [operação do servidor](docs/operacao-servidor.md).
