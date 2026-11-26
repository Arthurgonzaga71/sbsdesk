# Empacotar o SBS Desk para Windows

O empacotador portátil está em `scripts/build-sbsdesk-windows.ps1`. Ele compila
o cliente Flutter para Windows, renomeia o binário para `SBSDesk.exe`, copia as
DLLs e os assets do runtime e inclui a licença AGPL-3.0 e um ZIP do código-fonte
correspondente ao checkout local.

Execute na raiz de `client/rustdesk`:

```powershell
.\scripts\build-sbsdesk-windows.ps1
```

Para gerar também um ZIP pronto para transferir a outro computador, use
`-CreateZip`:

```powershell
.\scripts\build-sbsdesk-windows.ps1 -CreateZip
```

O padrão usa `puro --env nexus flutter build windows --release`. Se Puro não
estiver instalado, tenta `flutter build windows --release`. Para empacotar um
build que já existe:

```powershell
.\scripts\build-sbsdesk-windows.ps1 -SkipBuild
```

O pacote é criado em `client/dist/SBSDesk-<versão>-win64`; com `-CreateZip`,
também é criado `client/dist/SBSDesk-<versão>-win64.zip`. Para substituir um
pacote dessa pasta, informe `-Force`; o script mantém uma cópia de recuperação
durante a troca. `-OutputDirectory` só aceita caminhos dentro de `client/dist`.

O script verifica o executável, as bibliotecas Flutter/Rust, os assets e o ZIP
do código-fonte antes de concluir. O artefato é portátil: ainda não instala
serviço Windows, atalhos ou desinstalador e precisa de um servidor compatível
configurado para conectar a outro computador. A criação do instalador SBS
personalizado esta disponivel; detalhes abaixo.

## Instalador Windows

Compile o pacote portatil antes de gerar o instalador. Para selecionar a pasta
mais recente automaticamente:

```powershell
.\scripts\build-sbsdesk-installer.ps1
```

O instalador `client/dist/SBSDesk-Setup-<versao>-x64.exe` instala por usuario
em `%LOCALAPPDATA%\Programs\SBS Desk`, cria atalho no menu Iniciar e oferece
um atalho opcional na area de trabalho. O codigo-fonte correspondente fica
instalado em `licenses\source`; o mesmo ZIP acompanha o pacote portatil.
O instalador nao configura servidor nem instala o servico Windows do motor.

`-PackageDirectory <pasta>` permite escolher uma pasta especifica dentro de
`client/dist`. O script valida o pacote antes de compilar e falha se o Inno
Setup 6 nao estiver disponivel.