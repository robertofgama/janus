---
title: Requisitos da integração com o fish
aliases:
  - FR-FISH-NN
  - NFR-FISH-NN
tags:
  - requisitos/funcionais
  - requisitos/nao-funcionais
---

# Requisitos da integração com o fish (`FISH`)

O que a integração com o fish (`integrations/fish/`) deve atender: a completação do comando `janus`, que oferece no `Tab` os subcomandos, as opções e, em `new` e `show`, os identificadores de `janus list`. É o nível nativo de integração ([[bootstrap#Dois níveis de integração]]): o adaptador usa o contrato. Derivados de [[bootstrap#Fish: autocompletar]] e de [[bootstrap#Roteiro de verificação manual: fish]] em 2026-12-02, no desenho de [[roadmap|RM-02.02]]. Os testes são headless, com `complete -C`, o `janus` compilado da árvore e uma pasta de modelos temporária, e rodam no fish instalado e no 4.0 ([[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado|DE-40]]). A inserção do candidato na linha, que o `complete -C` não alcança, é conferida no roteiro manual.

## Funcionais

- **FR-FISH-01** ✅ — **`janus` seguido de `Tab` oferece os subcomandos do contrato.** `list`, `new` e `show`, cada um com uma descrição em português. Com a palavra começada por `-`, oferece `--hold`, `--help` e `--version`, só como a única palavra depois de `janus`, e nada sai depois deles. O `__preview` nunca aparece. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* `janus ` dá `list`, `new` e `show`, cada um com descrição; `janus -` dá `--hold`, `--help` e `--version`; `janus --hold `, `janus --hold -`, `janus --help -` e `janus --version -` não dão nada; nenhuma linha dos testes dá `__preview`.
  - *Nota:* [[decisions#DE-38 — O autocompletar do fish é um arquivo de completação que só usa janus list|DE-38]] e [[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]].
- **FR-FISH-02** ✅ — **Em `new` e `show`, o `Tab` oferece os identificadores de `janus list`, uma vez só.** O subcomando é a primeira palavra depois de `janus` que não é opção. Depois do identificador, nenhum outro sai, e o valor de `--dir` e de `--name`, separado da opção, não conta como identificador. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* `janus new ` e `janus show ` dão os identificadores da pasta de teste, menos o começado por `-`; `janus new contes` dá só `direito/01.2. Civ. Contestação.tex`; `janus new --dir pasta ` e `janus new --name x ` dão os identificadores; `janus new Empty\ Bash `, `janus show 'Empty Bash' ` e `janus new --dir pasta Empty\ Bash ` não dão identificador; `janus list ` e `janus list new ` não dão identificador.
  - *Nota:* [[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]]. Os identificadores saem sem descrição, na ordem do fish.
- **FR-FISH-03** ✅ — **Antes do `--`, a palavra começada por `-` só completa opções; depois dele, só identificadores.** O identificador que começa com `-` só sai depois de `--`, que é como o `janus` o aceita ([[cli|FR-CLI-02]]). (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* com o modelo `-x.md` na pasta de teste, `janus new ` não o dá, e `janus new -- ` e `janus show -- ` dão; `janus new -` dá só as opções; `janus new -- -` dá `-x.md` e nenhuma opção.
- **FR-FISH-04** ✅ — **Cada subcomando oferece as suas opções, uma vez cada.** `list`: `--json` e `--help`; `new`: `--dir`, `--name` e `--help`; `show`: `--help`. A opção já usada não sai de novo, e `--help` só sai como a única palavra depois do subcomando. `--dir` completa só pastas, também na forma `--dir=`, e `--name` não completa nada. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* `janus list -` dá `--json` e `--help`; `janus list --json -` não dá nada; `janus new -` dá `--dir`, `--name` e `--help`; `janus new x -` dá `--dir` e `--name`; `janus new x --dir p -` e `janus new x --dir=p -` dão só `--name`; `janus show -` dá `--help`; `janus show x -` não dá nada; numa pasta atual com duas subpastas e um arquivo, `janus new x --dir ` e `janus new x --dir=` dão só as duas subpastas; `janus new x --name ` não dá nada; `janus new x --dir -` e `janus new x --name -` não dão nada, porque a palavra é o valor da opção, e a opção não sai de novo.
  - *Nota:* [[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]]. Opção repetida e `--help` acompanhado são uso incorreto ([[cli|FR-CLI-01]]).
- **FR-FISH-05** ✅ — **Na falha, o `Tab` fica em silêncio.** Quando o `janus list` falha, como com o manifesto inválido, a pasta de modelos ausente ou o `janus` fora do `PATH`, ou quando não há modelos, nenhum identificador sai, e nada vai para a saída de erro. Os subcomandos e as opções continuam saindo. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* com o manifesto inválido, com `XDG_TEMPLATES_DIR` apontando para uma pasta inexistente e com uma pasta de modelos vazia, `janus new ` não dá nada, e a saída de erro do fish fica vazia; nos três casos, `janus new -` dá as opções; com a completação já carregada e o `janus` fora do `PATH`, `janus new ` não dá nada, e o fish não escreve nada na saída de erro.
  - *Nota:* [[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]]. O `README.md` da integração manda rodar `janus list` para ver o erro.
- **FR-FISH-06** ✅ — **O identificador completado chega igual ao `janus`.** O fish escapa o candidato ao inseri-lo, e o identificador digitado com escape conta como uma palavra só. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* nos testes, cada identificador da pasta de teste, inclusive os com espaço, `;`, acento, `$`, `*`, aspas, `(` e `~` no começo, escapado com `string escape`, ocupa o lugar do identificador: `janus new <escapado> ` não dá outro identificador. Passos 2, 4 e 5 do roteiro manual: o identificador inserido pelo `Tab` chega ao `janus`, que cria o arquivo ou imprime o conteúdo, com o código 0.

## Não funcionais

- **NFR-FISH-01** ✅ — **O adaptador só usa `janus list`.** Ele não percorre a pasta de modelos nem lê o manifesto ([[decisions#DE-03 — Núcleo em linha de comando com adaptadores finos|DE-03]]), e `integrations/fish/completions/` tem só `janus.fish`, para poder entrar inteira no `fish_complete_path`. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* revisão do código: o único comando externo que o script roda é `janus list`; a pasta `completions/` tem um arquivo só; os testes carregam a completação pelo `fish_complete_path`, e não com `source`.
- **NFR-FISH-02** ✅ — **A completação funciona no fish 4.0 e no instalado.** (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* os testes passam no fish 4.9.3 e no 4.0.0.
  - *Nota:* [[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado|DE-40]]. A versão mínima vem do `commandline -x`.
- **NFR-FISH-03** ✅ — **O `janus` só roda quando o `Tab` pede identificadores.** Abrir o shell não roda nada, e o `Tab` em subcomandos e opções não chama o `janus`. (registrada em 2026-12-02; atendido em 2026-12-02)
  - *Critério:* com um `janus` falso que registra as chamadas, `janus `, `janus -`, `janus list -` e `janus new x --dir ` não o chamam, e `janus new ` o chama com `list`; no passo 6 do roteiro, o `conf.d/janus.fish` instalado só mexe no `fish_complete_path`.
  - *Nota:* [[decisions#DE-41 — Na máquina do autor, o fish lê a completação da main pelo fish_complete_path|DE-41]].
