# Janus no neovim

Plugin do neovim com dois comandos. `:Janus [pasta]` cria um arquivo: escolha um modelo da pasta de modelos no seletor do neovim, confirme o nome quando o modelo não tiver nome fixo, e o arquivo é criado e aberto. `:JanusFill` preenche o buffer atual, quando ele está vazio, com o conteúdo do modelo escolhido.

## Requisitos

- neovim 0.10 ou mais novo.
- `janus` no `PATH` que o neovim enxerga. O plugin não usa o `fzf` nem o `bat`.

## Instalação

1. Na raiz do repositório do Janus, instale o binário:

   ```
   go install ./cmd/janus
   ```

   Ele vai para a pasta de `$GOBIN`, se ela estiver definida, ou para `$GOPATH/bin`, que por padrão é `~/go/bin`. Essa pasta precisa estar no `PATH`.

2. Aponte o gerenciador de plugins para a pasta `integrations/nvim` do repositório. Com o [lazy.nvim](https://lazy.folke.io):

   ```lua
   {
       name = "janus",
       dir = "~/caminho/do/janus/integrations/nvim",
       lazy = false,
   }
   ```

   Troque `~/caminho/do/janus` pela pasta do seu clone do repositório. O `name` é necessário porque a pasta se chama `nvim`. O carregamento preguiçoso não ganharia nada: ao carregar, o plugin só registra os comandos, e a lógica vem na primeira chamada.

   Sem gerenciador de plugins, acrescente a pasta ao `runtimepath` no `init.lua`:

   ```lua
   vim.opt.runtimepath:append(vim.fn.expand("~/caminho/do/janus/integrations/nvim"))
   ```

3. Abra o neovim de novo.

## Uso

- `:Janus` cria o arquivo no diretório de trabalho (`:pwd`).
- `:Janus %:h` cria ao lado do arquivo aberto, e `:Janus <pasta>`, na pasta dada. O `Tab` completa nomes de pasta.
- Um modelo com nome fixo é criado direto; os outros pedem o nome, sugerindo o do modelo. A extensão do modelo é acrescentada quando falta.
- Se o arquivo já existe, ou se algo falha, uma notificação mostra a mensagem do `janus`, e nada muda. A exceção é a abertura: se só o `:edit` falhar, o arquivo já foi criado, e a notificação diz onde.
- Cancelar o seletor ou o campo de nome não faz nada.
- Dentro da pasta de modelos o Janus recusa criar o arquivo, mas a recusa só aparece depois da escolha do modelo.
- `:JanusFill` preenche o buffer atual com o conteúdo do modelo escolhido, sem perguntar o nome: é o caso de `nvim novo.tex`, em que o arquivo já tem nome e só falta o modelo. Só o buffer vazio, com uma linha e nenhum caractere, recebe o modelo. Com qualquer conteúdo, ou num buffer que não pode ser modificado, o comando avisa e não abre o seletor; um modelo binário ou vazio também só gera um aviso. O buffer é conferido de novo depois da escolha: se ele mudou ou foi fechado com o seletor aberto, o comando avisa, e nada muda. Um `u` desfaz o preenchimento inteiro, e ao salvar valem o formato e a codificação do buffer.

O seletor e o campo são os do neovim (`vim.ui.select` e `vim.ui.input`). Plugins como o telescope-ui-select, o dressing ou o snacks trocam um deles ou os dois, e o Janus usa o que estiver configurado.

O plugin não cria atalhos. Para ter os dois:

```lua
vim.keymap.set("n", "<leader>jn", "<cmd>Janus<cr>", { desc = "Novo arquivo a partir de modelo" })
vim.keymap.set("n", "<leader>jf", "<cmd>JanusFill<cr>", { desc = "Preencher o buffer com um modelo" })
```

## Testes

Na raiz do repositório, com o Go e o neovim no `PATH`:

```
nvim --clean --headless -l integrations/nvim/tests/run.lua
```

O script compila o `janus` da árvore e usa uma pasta de modelos temporária: não lê a sua pasta de modelos nem a sua configuração do neovim.

## Problemas comuns

- **"janus não encontrado no PATH":** o neovim foi aberto por um lançador gráfico que não leva o `~/go/bin` no `PATH`. Abra o neovim pelo terminal, ou ponha o `~/go/bin` no `PATH` da sessão gráfica. `:echo exepath("janus")` mostra o `janus` que o neovim enxerga; vazio quer dizer que ele não enxerga nenhum.
- **`:Janus` ou `:JanusFill` não existe (E492):** o plugin não foi carregado. Com o lazy.nvim, confira o `dir` e o `name` da entrada e o `:Lazy`; sem gerenciador, confira a linha do `runtimepath` no `init.lua` (`:echo &runtimepath` mostra se a pasta entrou).
- **`:Janus %:h` num buffer sem nome cria o arquivo no diretório de trabalho:** é o esperado. Sem arquivo aberto, `%:h` não tem pasta, e o comando volta ao `:pwd`.
- **Um erro do Janus aparece como `E5108`, com *stack trace*:** o `:Janus` ou o `:JanusFill` foi chamado por `vim.cmd`, ou pelo comando que o lazy.nvim cria quando a entrada tem `cmd = "Janus"` ou `cmd = "JanusFill"`, com o `vim.notify` padrão, que transforma o erro em exceção. Use `<cmd>Janus<cr>` ou `<cmd>JanusFill<cr>` no atalho, ou um plugin de notificações, como o noice ou o nvim-notify.
- **`:JanusFill` notifica "subcomando desconhecido: show":** o `janus` do `PATH` é anterior ao `janus show`. Instale de novo com `go install ./cmd/janus`, na raiz do repositório do Janus.
