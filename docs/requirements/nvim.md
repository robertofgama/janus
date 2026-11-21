---
title: Requisitos da integração com o neovim
aliases:
  - FR-NVIM-NN
  - NFR-NVIM-NN
tags:
  - requisitos/funcionais
  - requisitos/nao-funcionais
---

# Requisitos da integração com o neovim (`NVIM`)

O que o plugin do neovim (`integrations/nvim/`) deve atender: o comando `:Janus [pasta]`, que escolhe um modelo com o seletor do editor, pergunta o nome quando é preciso, cria o arquivo com `janus new` e o abre. É o nível nativo de integração ([[bootstrap#Dois níveis de integração]]). Derivados da seção do neovim e do roteiro manual do neovim em [[bootstrap]], em 2026-11-20, no desenho de [[roadmap|RM-01.03]]. Os testes são headless, com substitutos de `vim.ui.select`, `vim.ui.input` e `vim.notify`, o `janus` compilado da árvore e uma pasta de modelos temporária, e rodam na versão instalada e no neovim 0.10 ([[decisions#DE-29 — O plugin do neovim tem testes headless, sem framework|DE-29]]). O roteiro manual roda no neovim real do autor.

## Funcionais

- **FR-NVIM-01** ✅ — **`:Janus` cria o arquivo de um modelo `fixed` no diretório de trabalho e o abre.** O seletor é `vim.ui.select` sobre o resultado de `janus list --json`, mostra o `id` de cada modelo e tem o título `Modelo: `. Modelo `fixed` não pergunta o nome. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* passo 1 do roteiro: escolhendo `info.ai/agents/react.AGENTS.md`, o seletor recebe os modelos da listagem, o campo de nome não é chamado, e `AGENTS.md` nasce no diretório de trabalho, aberto no buffer atual.
- **FR-NVIM-02** ✅ — **O argumento escolhe a pasta de destino.** Sem argumento, vale `getcwd()`. Com argumento, o valor passa por `expand()`, o que permite `:Janus %:h`; se a expansão der vazio, como num buffer sem nome, vale `getcwd()`. O comando completa só nomes de pasta, com uma função própria que os escapa como nomes de arquivo, e o `expand()` não aplica o `'wildignore'` ([[decisions#DE-27 — O :Janus completa pastas com uma função própria|DE-27]], [[decisions#DE-32 — A completação do :Janus escapa os espaços|DE-32]], [[decisions#DE-33 — A pasta do :Janus volta igual da completação e ignora o 'wildignore'|DE-33]]). (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* passo 4 do roteiro: com um arquivo de uma subpasta aberto, `:Janus %:h` cria o arquivo nessa subpasta; num buffer sem nome, `:Janus %:h` cria no diretório de trabalho; uma pasta com espaço no nome funciona como argumento, com ou sem o espaço escapado; a completação devolve pastas, escapadas, e nenhum arquivo, e completa dentro de uma pasta com espaço; toda pasta oferecida pela completação recebe o arquivo, inclusive com `$` ou `[` no nome; uma pasta casada pelo `'wildignore'` também.
- **FR-NVIM-03** ✅ — **Modelo `ask` pergunta o nome com a sugestão.** O campo é `vim.ui.input`, com o título `Nome do arquivo: ` e `name.suggestion` como valor inicial, e o nome confirmado vai ao `janus new` em `--name`. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* passo 3 do roteiro: escolhendo a contestação, o campo recebe `01.2. Civ. Contestação.tex` como valor inicial, e confirmar `Fulano` cria e abre `Fulano.tex`.
- **FR-NVIM-04** ✅ — **Uma falha do `janus` vira notificação de erro.** A saída de erro do `janus`, sem a quebra de linha final, vai para `vim.notify` no nível de erro, sem nova tentativa, para qualquer código diferente de 0, no `list` ou no `new`. Saída de erro vazia vira uma mensagem com o código. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* passo 2 do roteiro: repetir o passo 1 notifica o destino existente (código 8), e o `AGENTS.md` e o buffer atual não mudam; com o manifesto inválido, a notificação traz a mensagem do código 4, sem abrir o seletor; confirmar o campo vazio notifica o nome inválido (código 7).
  - *Nota:* a pasta de destino inexistente, ou dentro da pasta de modelos, só é recusada depois do seletor, pelo `janus new` ([[decisions#DE-31 — No neovim, o código 10 aparece depois do seletor|DE-31]]).
- **FR-NVIM-05** ✅ — **Cancelar não faz nada.** No seletor ou no campo de nome, nada é criado e nada é notificado. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* passo 5 do roteiro: cancelar no seletor e cancelar no campo, cada um, deixam a pasta de destino vazia, o buffer atual igual e nenhuma notificação.
- **FR-NVIM-06** ✅ — **O caminho criado é escapado antes do `:edit`.** O caminho impresso pelo `janus new`, sem a quebra de linha final, passa por `vim.fn.fnameescape`, porque o `:edit` interpreta `%`, `#` e `|` ([[technical-debts|DT-10]]). (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* com a pasta de destino `a%b#c|d e`, o nome do buffer aberto é exatamente o caminho criado.
- **FR-NVIM-07** ✅ — **Os casos fora do contrato avisam, sem erro do Lua.** O `janus` fora do `PATH` e a saída do `list --json` que não é JSON notificam um erro; outro erro ao rodar o `janus`, como a falta de permissão, e o `janus` morto por um sinal notificam um erro com o motivo; a lista vazia notifica um aviso, sem abrir o seletor; o `:edit` que falha depois de criar notifica um erro com o caminho criado e o erro do Vim, ou um aviso, quando o buffer abriu apesar do erro ([[decisions#DE-30 — O plugin do neovim avisa nos casos que o contrato não cobre|DE-30]], [[decisions#DE-34 — As notificações do plugin dizem o motivo, sem o contexto interno do neovim|DE-34]]). (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* cada caso produz uma notificação, no nível dito, e nenhum erro do Lua; o `janus` sem permissão de execução cita o `EACCES`, e o morto pelo sinal 9 cita o sinal; no caso do `:edit`, com `nohidden` e o buffer atual modificado, o arquivo existe e a notificação cita o caminho e o `E37`, sem o contexto interno do neovim; com um autocomando que falha ao abrir, o buffer abre e o aviso cita o caminho e o erro do autocomando; nenhuma notificação termina com quebra de linha.

## Não funcionais

- **NFR-NVIM-01** ✅ — **O adaptador só usa o contrato.** Não percorre a pasta de modelos nem lê o manifesto: só chama `janus list --json` e `janus new` ([[decisions#DE-03 — Núcleo em linha de comando com adaptadores finos|DE-03]]). O `new` recebe as opções na forma `--opção=valor` e o identificador depois de `--`, para que nenhum valor começado por `-` seja lido como opção. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* o plugin não chama outros subcomandos, o que se confere na leitura do código; um modelo chamado `-traço.txt` é criado pelo plugin.
- **NFR-NVIM-02** ✅ — **Neovim 0.10 ou mais novo, sem dependências além do `janus` no `PATH`.** (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* os testes headless passam no neovim 0.10.x e na versão instalada, com `--clean`, sem nenhum outro plugin.
- **NFR-NVIM-03** ✅ — **Carregar o plugin não carrega a lógica.** `plugin/janus.lua` só registra o comando; `lua/janus/init.lua` é carregado na primeira execução, e o `janus` só roda quando o comando roda. (registrada em 2026-11-20; atendido em 2026-11-21)
  - *Critério:* depois de carregar `plugin/janus.lua`, o comando `:Janus` existe e `package.loaded.janus` é `nil`.
