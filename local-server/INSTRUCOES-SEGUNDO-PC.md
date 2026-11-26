# Teste do SBS Desk em dois computadores da rede

## O que já está preparado

- Cliente Windows com a marca **SBS Desk**: `client/dist/SBSDesk/SBSDesk.exe`.
- Pacote para transferir ao outro computador: `client/dist/SBSDesk-Windows.zip`.
- Servidor de ID e relay iniciado neste PC (`192.168.205.126`), usando a chave abaixo.
- ID atual deste computador: `206524240`.
- Os dois computadores precisam estar na mesma rede local. O servidor não está publicado na Internet.

Este é um teste do cliente SBS Desk baseado no motor RustDesk OSS e no servidor OSS. A autorização por MFA/ticket da plataforma SBS ainda não está ligada ao tráfego remoto; use apenas com alguém de confiança e aceite a solicitação na tela do computador remoto.

## Liberar a rede local no computador servidor

O Windows negou a criação automática da regra de firewall por falta de elevação. No PC servidor, abra **PowerShell como Administrador**, vá até a pasta `sbsdesk\local-server` e rode:

```powershell
.\abrir-firewall.ps1
```

As regras liberam TCP 21115–21117 e UDP 21116 somente para a sub-rede local.

## Preparar o segundo computador

1. Transfira `SBSDesk-Windows.zip` por compartilhamento de rede ou pendrive.
2. Extraia o ZIP inteiro para uma pasta, por exemplo `C:\SBSDesk`.
3. Execute `SBSDesk.exe`. Não mova o EXE para fora da pasta extraída; os arquivos DLL e `data` precisam ficar junto dele.
4. O servidor local e a chave já vêm definidos neste build. Em **Configurações > Rede**, confirme que o servidor ID/relay é `192.168.205.126`. Se não estiver preenchido, configure:
   - Servidor ID: `192.168.205.126`
   - Servidor Relay: `192.168.205.126`
   - Chave: `aSZhFiZsPYg1zS687OyZikMUU9olA8wX4LCvAzEYZ4s=`
5. Salve e reinicie o SBS Desk. Anote o ID e a senha temporária que ele mostrar.

## Conectar a partir deste computador

1. Neste PC, abra o SBS Desk já iniciado.
2. Digite o ID do segundo PC no campo de conexão e inicie a conexão.
3. Informe a senha temporária que aparece no segundo PC, se solicitada.
4. No segundo PC, aceite a solicitação de controle. Feche a janela da sessão para encerrar o acesso.

O endereço `192.168.205.126` pode mudar quando o roteador renovar o DHCP. Se isso acontecer, rode `ipconfig` no servidor e substitua o endereço novo nas configurações de ambos os SBS Desk e no `--relay-servers` do servidor (encerre e inicie novamente com `iniciar-teste-lan.ps1`).

Para o teste inverso, do segundo computador para este PC, digite o ID `206524240` no SBS Desk do segundo computador e aceite a solicitação nesta tela. Se o ID deste PC mudar, use o novo número que aparece no app.

## Iniciar e parar o servidor

Na pasta `local-server`, use `iniciar-teste-lan.ps1` para iniciar os serviços e `parar-teste-lan.ps1` para encerrá-los. O servidor roda somente enquanto este computador estiver ligado e conectado à rede.

## Remover as regras de firewall

No PowerShell como Administrador:

```powershell
Get-NetFirewallRule -DisplayName 'SBS Desk LAN Teste*' | Remove-NetFirewallRule
```
