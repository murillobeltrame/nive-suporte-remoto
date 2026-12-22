# Suporte Nive

Cópia (fork) do [RustDesk](https://github.com/rustdesk/rustdesk) usada pela Nive Sistemas
para atender lojistas a distância. Licença AGPL-3.0, igual ao original: este código precisa
continuar público.

## O que muda em relação ao RustDesk

Tudo fica em `src/nive.rs`, chamado por uma linha em `common::load_custom_client`:

- **Servidor fixo**: `suporte.nivesistemas.com.br` (hbbs/hbbr na VPS) e a chave pública dele.
  O usuário não consegue trocar pela tela de configurações.
- **Nome**: "Suporte Nive".
- **Aceite só por clique**: não existe senha. Toda conexão abre um aviso no computador do
  cliente e só segue se ele clicar em **Aceitar**.
- **Sem atualização do RustDesk original**, que trocaria servidor e nome.
- **Ícones** da Nive em `res/` e `flutter/windows/runner/resources/app_icon.ico`.

## Branches

- `nive` (padrão): o Suporte Nive.
- `master`: espelho do RustDesk original, para receber atualizações.

Para trazer uma versão nova do RustDesk:

```bash
git fetch upstream
git checkout master && git merge --ff-only upstream/master && git push origin master
git checkout nive && git merge master
```

Conflitos costumam aparecer só nos ícones (manter os da Nive).

## Gerar o executável

Workflow **Suporte Nive · Windows** (`.github/workflows/nive-windows.yml`), só Windows x64:

- Manual: Actions → Suporte Nive · Windows → Run workflow. O `SuporteNive.exe` sai como
  artefato da execução.
- Versão publicada: `git tag nive-1.0.0 && git push origin nive-1.0.0`. Cria uma Release com
  o `SuporteNive.exe`.

O build leva perto de uma hora na primeira vez (depois o cache ajuda).

O executável não é assinado: o Windows mostra o aviso do SmartScreen ("Executar assim mesmo")
até a Nive ter um certificado de assinatura de código.

## Suporte Nive para Mac

Workflow **Suporte Nive · Mac** (`.github/workflows/nive-macos.yml`). Gera dois instaladores:
`SuporteNive-Mac.pkg` (chip Apple, macOS 12.3 ou mais novo) e `SuporteNive-Mac-Intel.pkg`.

- `nive/macos/package.sh` troca nome, identificador e ícone do aplicativo compilado e monta o
  `.pkg`. O projeto do Xcode fica igual ao original.
- O ERP entrega o arquivo como `SuporteNive_<código da loja>.pkg`. O `postinstall` grava o nome em
  `/Library/Application Support/SuporteNive/loja`, de onde o programa lê o código da loja.
- O nome interno é `SuporteNive`, sem espaço: os scripts do RustDesk não aceitam espaço no Mac.
- Não há assinatura da Apple. Na primeira abertura é preciso liberar o instalador em Ajustes do
  Sistema → Privacidade e Segurança → Abrir Mesmo Assim. Sem ela, o macOS também pede de novo as
  permissões de Gravação de Tela e Acessibilidade a cada versão instalada.

## Como o lojista usa

1. Baixa o `SuporteNive.exe` pelo ERP (Ajuda → Suporte remoto).
2. Abre como administrador. Não precisa instalar.
3. Clica em **Aceitar** quando a Nive conectar.

## Deixar instalado (ícone ao lado do relógio)

Na tela do programa há o cartão **Instalar**. É a instalação do próprio RustDesk: copia para
`Arquivos de Programas\Suporte Nive`, cria o serviço do Windows e o ícone ao lado do relógio,
que abre junto com o computador. O aceite continua sendo por clique.

O aviso para a Nive (`start_window_checkin` e `start_checkin` em `src/nive.rs`) tem dois modos:

- **Janela aberta** (`open: true`): o lojista está pedindo suporte; a equipe recebe o alerta.
- **Só o ícone** (`open: false`): o computador aparece como instalado no admin, sem alerta.

O código da loja vem do nome do arquivo baixado e fica guardado na opção `nive-store-token`,
porque o programa instalado não tem mais o código no nome.
