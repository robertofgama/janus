# Janus no fish

Completação do comando `janus` no fish: o `Tab` oferece os subcomandos, as opções e, em `janus new` e `janus show`, os identificadores dos modelos.

## Requisitos

- fish 4.0 ou mais novo.
- `janus` no `PATH` do fish. A completação não usa o `fzf` nem o `bat`.

## Instalação

1. Na raiz do repositório do Janus, instale o binário:

   ```
   go install ./cmd/janus
   ```

   Ele vai para a pasta de `$GOBIN`, se ela estiver definida, ou para `$GOPATH/bin`, que por padrão é `~/go/bin`. Essa pasta precisa estar no `PATH`.

2. Ponha a pasta `integrations/fish/completions` do repositório no começo do `fish_complete_path`, num arquivo novo, `~/.config/fish/conf.d/janus.fish`:

   ```fish
   set -l completions ~/caminho/do/janus/integrations/fish/completions
   if test -d $completions
       set -g fish_complete_path $completions $fish_complete_path
   end
   ```

   Troque `~/caminho/do/janus` pela pasta do seu clone do repositório. Assim a completação acompanha o repositório, e um `git pull` a atualiza. Sem o clone, copie o arquivo para a pasta de completações do fish:

   ```
   cp integrations/fish/completions/janus.fish ~/.config/fish/completions/
   ```

3. Abra um fish novo. A completação carrega no primeiro `Tab` depois de `janus`.

## Uso

- `janus <Tab>` mostra `list`, `new` e `show`, cada um com uma descrição; `janus -<Tab>` mostra `--hold`, `--help` e `--version`.
- `janus new <Tab>` e `janus show <Tab>` mostram os identificadores dos modelos. O fish casa o que já foi digitado com o começo do identificador e, se nenhum começa assim, com qualquer trecho dele: `janus new contes<Tab>` acha `direito/01.2. Civ. Contestação.tex`. O identificador entra na linha escapado, entre aspas quando tem espaço ou outro caractere especial, e o `janus` o recebe igual.
- Depois do identificador, `-<Tab>` mostra as opções que ainda faltam. `--dir <Tab>` completa só pastas, também na forma `--dir=`, e `--name` não sugere nada: o nome é livre.
- O identificador que começa com `-` só aparece depois de `--`, como em `janus new -- <Tab>`, porque é assim que o `janus` o aceita.
- O `Tab` só oferece o que o `janus` aceitaria ali: nada depois de `--hold`, `--help` ou `--version`, e nenhum segundo identificador.

## Testes

Na raiz do repositório, com o Go e o fish no `PATH`:

```
fish --no-config integrations/fish/tests/run.fish
```

O script compila o `janus` da árvore e usa uma pasta de modelos temporária: não lê a sua pasta de modelos nem a sua configuração do fish.

## Problemas comuns

- **O `Tab` depois de `janus new` não mostra nenhum modelo:** o `janus list` falhou, e a completação fica em silêncio para não escrever por cima da linha. Rode `janus list` para ver o erro, como um manifesto inválido ou a pasta de modelos ausente.
- **O `Tab` depois de `janus` mostra arquivos:** o fish não carregou a completação. Ele só a carrega quando acha o `janus` no `PATH`: confira com `command -v janus`. Se o `janus` está lá, confira com `echo $fish_complete_path`, num fish novo, se a pasta da completação entrou.
