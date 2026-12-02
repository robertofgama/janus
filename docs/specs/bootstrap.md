---
title: Janus — bootstrap
aliases:
  - bootstrap
  - janus-design
tags:
  - specs/design
---

# Janus

Ferramenta de linha de comando que leva o "Criar novo documento" do gerenciador de arquivos para o terminal, o yazi e o neovim, usando a mesma pasta de modelos (`~/Modelos`) que o Nemo já usa.

O nome vem do deus romano dos começos e das passagens, de duas faces: a mesma pasta de modelos vista pela interface gráfica e pelo terminal.

## Sobre este documento

- **O que é**: a especificação de design completa do Janus e o ponto de partida deste repositório. Não há outra spec a escrever antes do código. O próximo artefato é o plano de implementação de [[roadmap|RM-01.01]], em `docs/plans/`.
- **Para quem**: quem for escrever o plano e o código, sem acesso à conversa que originou as decisões. Tudo o que foi decidido está registrado, com o motivo.
- **Origem**: a ideia amadureceu na "incubadora", um repositório de notas onde o autor registra ideias antes de criar o projeto. O desenho saiu de uma sessão de brainstorming com o Claude Code em 2026-11-09, e foi migrado para cá no mesmo dia.
- **Onde está o resto**: os termos, com o nome em inglês de cada um, em [[glossary]]; as decisões, com motivo e alternativas rejeitadas, em [[decisions]]; as entregas, em [[roadmap]]; o que ficou para depois, em [[technical-debts]].
- **O que está em aberto**: só o que aparece em [[technical-debts]].

O que foi conferido e o que não foi:

| Afirmação | Situação |
|---|---|
| Versões e caminhos de [[#Ambiente de referência]] | Lidos na máquina do autor em 2026-11-09 |
| [[#Inventário dos modelos]] | Lido na máquina do autor em 2026-11-09 |
| Sintaxe do atalho do yazi (`mgr.prepend_keymap`, `shell --block`) | Executada pelo autor na yazi 26.9.1 em 2026-11-16, com os cinco passos do roteiro manual ([[technical-debts\|DT-03]], resolvida), e de novo em 2026-11-19, com os sete passos ([[rm-01.02-manual-check]]). Os passos 1 a 6 rodaram no terminal do autor, com o arquivo de `integrations/yazi/` instalado pelo dotfiles. O passo 7 e o `janus --hold` de cada passo rodaram num `tmux` automatizado, em que o `shell --block` não roda por falta de um terminal de verdade ([[technical-debts\|DT-16]]) |
| O Nemo não mostra itens ocultos no menu de modelos | Confirmado pelo autor em 2026-11-09 para a pasta oculta `.git`; o manifesto, também oculto, segue a mesma regra ([[technical-debts\|DT-01]], resolvida) |
| Bibliotecas e opções citadas em [[#Notas para o plano de implementação]] | As escolhidas foram conferidas na documentação em 2026-11-16: `BurntSushi/toml` 1.6.0 ([[decisions#DE-18 — O manifesto é lido com BurntSushi/toml\|DE-18]]) e as opções do `fzf` 0.74 usadas no campo de nome e na prévia ([[decisions#DE-17 — O campo de nome é o próprio fzf\|DE-17]]) |
| Como a GLib lê o `user-dirs.dirs` | Código de `glib/gutilsprivate.c` lido em 2026-11-16 ([[decisions#DE-20 — O user-dirs.dirs é lido como a GLib lê\|DE-20]]) |
| APIs do neovim usadas pelo plugin (`vim.system`, `expand()`, completação do comando, `fnameescape`) | Executadas no neovim 0.12.5, em modo headless, em 2026-11-19, no desenho de [[roadmap\|RM-01.03]]: `complete = 'dir'` expande o argumento antes do plugin ([[decisions#DE-27 — O :Janus completa pastas com uma função própria\|DE-27]]), e o `vim.system` lança um erro do Lua quando o executável não existe ([[decisions#DE-30 — O plugin do neovim avisa nos casos que o contrato não cobre\|DE-30]]). Em 2026-11-21, os testes do plugin passaram no 0.10.0, no 0.10.4 e no 0.12.5, e o roteiro manual rodou no neovim do autor ([[rm-01.03-manual-check]]) |
| APIs do neovim usadas pelo `:JanusFill` (a saída do `vim.system`, com e sem `text = true`, `nvim_buf_set_lines`, a detecção do `filetype` no `:w`) | Executadas no neovim 0.12.5, em modo headless, em 2026-11-26, no desenho de [[roadmap\|RM-02.01]]: o `text = true` troca `\r\n` por `\n` em cada pedaço lido do pipe, e não na saída inteira, por isso o plugin lê a saída crua; o byte nulo passa; a troca do buffer vazio é um único passo de desfazer, com o cursor na linha 1 e o `filetype` intocado; o buffer `nomodifiable` e o que não existe dão erro do Lua; e o `:w nome.tex` de um buffer sem nome detecta o `filetype` ([[decisions#DE-36 — O :JanusFill só preenche um buffer vazio\|DE-36]]). Em 2026-11-26, os testes do plugin passaram no 0.10.0, no 0.10.4 e no 0.12.6, e o roteiro manual rodou no neovim do autor, com a pasta de dados isolada ([[rm-02.01-manual-check]]) |
| Comportamento da completação do fish (`complete -C`, `commandline -xpc`, `fish_complete_path`, `__fish_complete_directories`) | Executado num protótipo no fish 4.9.3, sem a configuração do autor, em 2026-12-02, no desenho de [[roadmap\|RM-02.02]]: o arquivo carrega pelo `fish_complete_path`, os identificadores com espaço, acento e `;` completam, o fish os casa pelo começo e, sem nenhum casamento pelo começo, por qualquer trecho, o `--dir` completa só pastas nas duas formas, e o `janus list` que falha não escreve nada na saída de erro ([[decisions#DE-38 — O autocompletar do fish é um arquivo de completação que só usa janus list\|DE-38]], [[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha\|DE-39]]). A versão mínima 4.0 vem do CHANGELOG do fish 4.9.3. Em 2026-12-02, os testes passaram no 4.0.0 e no 4.9.3, e o roteiro manual rodou num fish interativo ([[rm-02.02-manual-check]]; [[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado\|DE-40]]) |

## Problema

No GNOME, o Nemo oferece "Criar novo documento" no botão direito: escolhe-se um modelo da pasta `~/Modelos` e ele nasce na pasta atual. Fora da interface gráfica esse recurso não existe, e isso gera três atritos:

- **Troca de contexto**: para usar um modelo estando no terminal, é preciso abrir o Nemo, navegar até a pasta, criar o arquivo pela interface e voltar.
- **Renomear à mão**: o autor confirmou que o destino do nome varia por modelo. Alguns têm sempre o mesmo nome final e são renomeados para ele a cada uso (`allsoft.ai-memory.toml` vira `.ai-memory.toml`, `react.AGENTS.md` vira `AGENTS.md`, `package.json.monorepo` vira `package.json`). Outros recebem um nome novo a cada uso (`01.0. Petição Inicial.tex` vira o nome da peça do cliente).
- **Sem equivalente no yazi e no neovim**, que são as outras interfaces de uso diário.

## Solução em uma frase

Um núcleo único em linha de comando que conhece a pasta de modelos e as regras de nome, exposto por um contrato pequeno (`list`, `new` e `show`) que o terminal, o yazi, o neovim e qualquer programa futuro consomem por adaptadores de poucas linhas.

## Projeto

### Identidade

| Item | Valor |
|---|---|
| **Dono** | Darth Gama Software (`owner: darth-gama-software` em `catalog-info.yaml`) |
| **Autor** | Roberto Gama |
| **Repositório local** | `~/Projetos/dev/janus/janus`, o worktree da branch `main`. Criado em 2026-11-09. |
| **Remoto e módulo Go** | Remoto `git@gitlab.com:rg-dev/janus.git`; módulo `gitlab.com/rg-dev/janus`. Trocar um exige trocar o outro no mesmo commit ([[decisions#DE-16 — O módulo Go é gitlab.com/rg-dev/janus\|DE-16]]). |
| **Plataforma** | Linux. Nenhuma outra é alvo. |
| **Licença** | Nenhuma enquanto o repositório for privado. Entra em pauta só se houver publicação. |

### Padrões que se aplicam

O projeto segue os padrões da Darth Gama Software. O essencial, para quem não tiver o documento de padrões à mão:

- **Idioma**: identificadores, nomes de arquivo e pasta, branches e mensagens de commit em inglês. Comentários no código, mensagens ao usuário e conteúdo de `docs/` e do README em português do Brasil. Nomes de arquivo em `docs/` em inglês.
- **Commits**: `<gitmoji> tipo(escopo): descrição`, em inglês, imperativo, minúsculas, sem ponto final. Sem co-autoria de IA. Sem push sem pedido expresso. Os escopos usados neste projeto estão em [[decisions#DE-14 — Escopos de commit dentro do vocabulário da casa|DE-14]].
- **Branches**: `main` (estável), `dev` (integração), `feat/<slug>` e `fix/<slug>`. Cada branch é um worktree irmão em `~/Projetos/dev/janus/`, trocando `/` por `_` no nome da pasta. A exceção são as entregas do roadmap, em `feat/rm-NN.NN_<slug>`, no worktree que o herdr cria ([[decisions#DE-25 — A branch de entrega do roadmap leva o ID e mora no worktree do herdr|DE-25]]).
- **Documentação**: `docs/specs/`, `docs/plans/`, `docs/requirements/`, `docs/reports/`, `docs/decisions.md`, `docs/technical-debts.md` e `docs/roadmap.md`, em Markdown estilo Obsidian com frontmatter.
- **Dívida técnica**: tudo que ficar para depois vira uma `DT` antes de a tarefa terminar.
- **Testes**: moram ao lado do código que testam. Por regra do autor, a correção de um bug começa por um teste de regressão que falha antes da correção.

Os padrões da casa não têm referência para Go. As convenções de nome adotadas para o código Go estão em [[decisions#DE-13 — Código Go segue as convenções do Go; o resto, as da casa|DE-13]].

### Stack

- **Linguagem**: Go. A versão mínima é a instalada na máquina do autor, 1.27.
- **Artefato**: um único binário, `janus`.
- **Dependências**: biblioteca padrão primeiro. Dependências externas eram aceitas para duas necessidades que a biblioteca padrão não cobre: ler TOML e editar uma linha de texto com valor inicial. A primeira é `github.com/BurntSushi/toml` ([[decisions#DE-18 — O manifesto é lido com BurntSushi/toml|DE-18]]); a segunda não precisou de dependência, porque o campo de nome é o próprio `fzf` ([[decisions#DE-17 — O campo de nome é o próprio fzf|DE-17]]). Qualquer outra pede uma decisão registrada.
- **Programas externos em tempo de execução**: `fzf`, obrigatório só no modo interativo; `bat`, opcional, usado na prévia quando existir.

### Estrutura proposta do repositório

```
janus/
├── cmd/janus/            ← ponto de entrada do binário
├── internal/
│   ├── core/             ← descoberta, listagem, manifesto, nome final, cópia
│   ├── messages/         ← todo texto ao usuário, e o texto de cada erro tipado
│   ├── failure/          ← erros que não vêm do núcleo: uso incorreto, programa ausente, cancelamento
│   ├── cli/              ← argumentos, subcomandos, JSON, códigos de saída
│   ├── interactive/      ← modo interativo: seletor, campo de nome, prévia
│   └── testfixture/      ← a pasta de modelos de teste, usada pelos testes dos outros pacotes
├── integrations/
│   ├── fish/             ← completação (completions/janus.fish), testes e instruções
│   ├── nvim/             ← plugin Lua (plugin/janus.lua, lua/janus/init.lua), testes e instruções
│   └── yazi/             ← trecho de keymap.toml e instruções
├── docs/                 ← estrutura padrão da casa
├── go.mod
└── README.md
```

### Instalação

`go install ./cmd/janus` a partir da raiz do repositório. O binário vai para `~/go/bin`, que já está no `PATH` do autor.

## Arquitetura

O princípio-guia é que **só o núcleo conhece os modelos**. Nenhum adaptador percorre a pasta de modelos nem interpreta o manifesto por conta própria: identificadores, nomes e conteúdo sempre vêm do Janus.

```mermaid
graph LR
    Term[Terminal] --> Int[Modo interativo<br/>fzf + nome]
    Yazi[Yazi<br/>atalho] --> Int
    Nvim[Neovim<br/>:Janus, :JanusFill] --> CLI
    Fish[Fish<br/>Tab] --> CLI
    Futuro[Programa futuro] -.-> CLI
    Int --> Nucleo
    CLI[Contrato<br/>list / new / show] --> Nucleo[Núcleo]
    Nucleo --> Pasta[(~/Modelos)]
    Nucleo --> Man[.janus.toml]
```

### Componentes

1. **Núcleo**: descobre a pasta, lista os modelos, lê o manifesto, resolve o nome final e copia. Não imprime nada, não lê do teclado e não conhece códigos de saída: devolve valores e erros tipados.
2. **Linha de comando**: os subcomandos `list`, `new` e `show`, a saída em JSON, a tradução de erros em códigos de saída. É o contrato estável. O texto das mensagens vem de um pacote próprio, compartilhado com o modo interativo ([[decisions#DE-21 — As mensagens moram em internal/messages|DE-21]]).
3. **Modo interativo**: o frontend de terminal. Chama as funções do núcleo diretamente, dentro do mesmo processo; não executa o próprio binário como subprocesso. O seletor e o campo de nome ficam cada um atrás de uma interface, para serem substituídos nos testes.
4. **Integrações**: o plugin do neovim, o trecho de configuração do yazi e a completação do fish, cada um em sua pasta, com instruções de instalação.

### Dois níveis de integração

- **Trivial**: qualquer programa que consiga rodar um comando numa pasta reaproveita o modo interativo. É o caso do yazi.
- **Nativo**: o programa usa `list`, `new` e `show` com a própria interface. É o caso do neovim e do fish, que completa os identificadores com `list`.

## Fluxos

### Terminal

1. O usuário roda `janus` na pasta de destino.
2. Abre o seletor do `fzf` com os modelos listados pelo identificador e a prévia do conteúdo ao lado.
3. Modelo `fixed` é criado direto. Modelo `ask` abre um campo de texto com a sugestão já preenchida e editável.
4. O caminho do arquivo criado é impresso, e o usuário segue no terminal.

### Yazi

1. Um atalho roda `janus --hold` na pasta atual, em modo bloqueante.
2. O yazi se recolhe, o modo interativo acontece como no terminal, e o arquivo aparece na listagem ao voltar.

### Neovim

1. `:Janus` lê `janus list --json` e abre o seletor padrão do editor (`vim.ui.select`).
2. Se o modelo é `ask`, pede o nome por `vim.ui.input`, com a sugestão como valor inicial.
3. Chama `janus new` e abre o arquivo criado.

O arquivo nasce no diretório de trabalho do neovim (`:pwd`). Para criar ao lado do arquivo aberto, `:Janus %:h`.

Para preencher um buffer vazio, como o de `nvim novo.tex`, `:JanusFill` abre o mesmo seletor, lê o conteúdo do modelo com `janus show` e o põe no buffer, sem perguntar o nome.

### Fish

1. O usuário digita `janus new ` ou `janus show ` e tecla `Tab`.
2. O fish roda `janus list` e oferece os identificadores, casando-os com o que já foi digitado.
3. O identificador escolhido entra na linha escapado, e o usuário segue com as opções e o `Enter`.

## Contratos e formatos

### Linha de comando

| Forma | Efeito |
|---|---|
| `janus [--hold]` | Modo interativo |
| `janus list [--json]` | Lista os modelos |
| `janus new <id> [--dir <pasta>] [--name <nome>]` | Cria um arquivo a partir de um modelo |
| `janus show <id>` | Imprime o conteúdo de um modelo ([[decisions#DE-35 — O conteúdo do modelo sai por janus show, byte a byte\|DE-35]]) |
| `janus --help`, `janus <subcomando> --help` | Imprime a ajuda na saída padrão, código 0 |
| `janus --version` | Imprime a versão na saída padrão, código 0 ([[decisions#DE-22 — A versão vem do que o Go grava no binário\|DE-22]]) |

- Opções aceitam `--opcao valor` e `--opcao=valor`, antes ou depois do identificador. `--` encerra as opções, para identificadores que comecem com `-`. A leitura é feita por código próprio ([[decisions#DE-19 — Os argumentos são lidos por código próprio, sem o pacote flag|DE-19]]).
- Qualquer outro argumento, subcomando ou opção é uso incorreto (código 2).
- Existe um subcomando interno para a prévia ([[decisions#DE-12 — A prévia é produzida pelo próprio binário|DE-12]]). Ele não aparece na ajuda, não faz parte do contrato e pode mudar sem aviso.

### Descoberta da pasta de modelos

1. Se a variável de ambiente `XDG_TEMPLATES_DIR` está definida e não é vazia, ela é a pasta. Não há segunda tentativa: se o valor não for uma pasta existente, o comando falha.
2. Senão, lê-se a linha `XDG_TEMPLATES_DIR="..."` do arquivo `$XDG_CONFIG_HOME/user-dirs.dirs`, ou `~/.config/user-dirs.dirs` quando `XDG_CONFIG_HOME` não está definida. O valor vem entre aspas duplas e é ou um caminho absoluto ou um caminho iniciado por `$HOME/`, que é expandido. Nenhuma outra variável é expandida. Os detalhes seguem a GLib, que é quem dá a pasta ao Nemo ([[decisions#DE-20 — O user-dirs.dirs é lido como a GLib lê|DE-20]]):
   - espaços e tabulações são aceitos no início da linha e em volta do `=`;
   - se a variável aparece em mais de uma linha, vale a última;
   - o valor vai da primeira aspa até a última aspa da linha, e escapes como `\"` não são desfeitos;
   - `"$HOME"` sozinho também é aceito, e é a pasta pessoal;
   - barras no fim do caminho são removidas.
3. Em todos estes casos o comando falha com o código 3 e uma mensagem que diz o que foi tentado:
   - o arquivo ou a linha não existem;
   - o valor é um caminho relativo, o que inclui `$HOME` seguido de qualquer coisa que não seja `/`;
   - o caminho não existe ou não é uma pasta;
   - o caminho é a própria pasta pessoal do usuário, que no padrão XDG significa "pasta de modelos desativada".

Se a pasta for um link simbólico, como `~/Modelos` na máquina do autor, ele é seguido.

### O que conta como modelo

- Todo arquivo regular dentro da pasta, em qualquer profundidade, incluindo arquivos vazios.
- O **identificador** é o caminho relativo à raiz, com `/` como separador: `info.ai/agents/react.AGENTS.md`.
- A **categoria** é o caminho da pasta que contém o modelo. É a string vazia para modelos da raiz.
- Itens cujo nome começa com `.` são ignorados, sejam arquivos ou pastas, em qualquer nível. Isso exclui `.git` e o próprio manifesto.
- Um link simbólico para um arquivo é um modelo, e o que se copia é o conteúdo do arquivo apontado. Link quebrado é ignorado. Links simbólicos para pastas não são seguidos.
- Arquivos cujo nome contém quebra de linha ou outro caractere de controle são ignorados.
- A listagem sai ordenada por identificador, sem diferenciar maiúsculas de minúsculas. Empates são decididos pela ordem dos bytes.

### Manifesto `.janus.toml`

Arquivo TOML opcional na raiz da pasta de modelos. Associa um padrão de identificador a um nome fixo. O Janus só lê este arquivo; quem o escreve é o dono da pasta.

```toml
# ~/Modelos/.janus.toml
[names]
"info.ai/ai-memory/*"     = ".ai-memory.toml"
"info.ai/agents/*"        = "AGENTS.md"
"info.dev/package.json.*" = "package.json"
```

Estas três regras cobrem os dez modelos de nome fixo do [[#Inventário dos modelos]]. São o manifesto inicial do autor, que ele pode ampliar.

**Estrutura**

- Arquivo ausente, arquivo vazio ou tabela `[names]` ausente significam "nenhuma regra".
- A única tabela aceita é `[names]`. Suas chaves são padrões e seus valores são textos.
- Qualquer outra chave ou tabela, ou um valor que não seja texto, torna o manifesto inválido. A validação é estrita para que um erro de digitação não vire uma regra ignorada em silêncio.

**Padrões**

- O padrão é comparado com o identificador inteiro.
- O único caractere especial é `*`, que casa qualquer sequência de caracteres, inclusive vazia, sem atravessar `/`. Todos os outros caracteres são literais, incluindo `?`, `[`, `]` e `\`.
- `**` em qualquer posição torna o manifesto inválido. Fica reservado para uso futuro.
- Um padrão que não casa nenhum modelo não é erro.

**Resolução, para cada modelo**

1. Se existe um padrão sem `*` igual ao identificador, ele vence, não importa quantos padrões com `*` também casem.
2. Senão, contam-se os padrões com `*` que casam: nenhum deixa o modelo em modo `ask`; exatamente um define o nome fixo; dois ou mais tornam o manifesto inválido, e a mensagem cita os padrões e o identificador.

**Nome fixo**

- Passa pelas mesmas validações de qualquer nome (ver a seção seguinte). Nome fixo inválido torna o manifesto inválido.

Manifesto inválido faz todos os comandos falharem com o código 4.

### Resolução do nome final

Regras aplicadas a todo nome, seja o nome fixo do manifesto, o digitado no modo interativo ou o passado em `--name`:

1. Espaços nas pontas são removidos.
2. O nome é inválido se ficar vazio, se for `.` ou `..`, ou se contiver `/` ou qualquer caractere de controle.

Regras aplicadas só a nomes informados pelo usuário (digitados ou vindos de `--name`):

3. A **extensão de referência** é a do nome fixo, quando o modelo é `fixed`, ou a do arquivo do modelo, quando é `ask`.
4. **Extensão** é o trecho do nome a partir do último ponto, desde que o ponto não seja o primeiro caractere do nome, haja ao menos um caractere depois dele e o trecho não contenha espaço.
5. Se o nome informado não termina com a extensão de referência, sem diferenciar maiúsculas de minúsculas, ela é acrescentada.
6. Quando não há extensão de referência, o nome é usado como informado.

| Nome de referência | Extensão | Nome informado | Resultado |
|---|---|---|---|
| `01.2. Civ. Contestação.tex` | `.tex` | `Contestação Fulano` | `Contestação Fulano.tex` |
| `01.2. Civ. Contestação.tex` | `.tex` | `Fulano.TEX` | `Fulano.TEX` |
| `Empty Bash` | nenhuma | `deploy` | `deploy` |
| `AGENTS.md` (fixo) | `.md` | `CLAUDE` | `CLAUDE.md` |
| `package.json` (fixo) | `.json` | `pacote` | `pacote.json` |
| `.ai-memory.toml` (fixo) | `.toml` | `outro` | `outro.toml` |
| `01.0. Notas` | nenhuma | `resumo` | `resumo` |

`--name` em um modelo `fixed` substitui o nome fixo.

### `janus list`

Sem `--json`, imprime um identificador por linha. Pasta sem modelos não imprime nada. Em ambos os casos o código é 0.

Com `--json`, imprime uma lista JSON em UTF-8, na ordem da listagem. Pasta sem modelos imprime `[]`.

| Campo | Tipo | Presença | Conteúdo |
|---|---|---|---|
| `id` | texto | sempre | Identificador |
| `category` | texto | sempre | Categoria; `""` na raiz |
| `file` | texto | sempre | Nome do arquivo do modelo |
| `name.mode` | texto | sempre | `"fixed"` ou `"ask"` |
| `name.value` | texto | só em `fixed` | Nome fixo |
| `name.suggestion` | texto | só em `ask` | Nome sugerido, igual a `file` |

```json
[
  {
    "id": "direito/01.0. Petição Inicial.tex",
    "category": "direito",
    "file": "01.0. Petição Inicial.tex",
    "name": { "mode": "ask", "suggestion": "01.0. Petição Inicial.tex" }
  },
  {
    "id": "info.ai/agents/react.AGENTS.md",
    "category": "info.ai/agents",
    "file": "react.AGENTS.md",
    "name": { "mode": "fixed", "value": "AGENTS.md" }
  }
]
```

Campos novos podem ser acrescentados no futuro. Adaptadores devem ignorar campos que não conhecem.

### `janus new`

- Cria o arquivo em `--dir`, ou na pasta atual quando a opção é omitida. A pasta de destino precisa existir e ser uma pasta; um link simbólico para pasta é aceito.
- A pasta de destino não pode ser a pasta de modelos nem ficar dentro dela, comparando os caminhos reais, com os links resolvidos. Nesse caso falha com o código 10 ([[decisions#DE-23 — A pasta de destino nunca fica dentro da pasta de modelos|DE-23]]).
- O identificador é procurado na listagem, nunca juntado à pasta de modelos para formar um caminho. Por isso `../x`, `/etc/hostname`, `.janus.toml`, `.git/config` e `./Empty Bash` dão o código 5, como qualquer identificador que a listagem não traz.
- Nunca faz perguntas. Modelo `ask` sem `--name` falha com o código 6.
- Nunca sobrescreve. Se já existe qualquer coisa com o nome final na pasta de destino (arquivo, pasta ou link, mesmo quebrado), falha com o código 8. A criação é exclusiva: se o arquivo surgir entre a checagem e a escrita, o resultado também é o código 8.
- O conteúdo é copiado byte a byte. Os bits de permissão do modelo são aplicados exatamente ao arquivo novo, sem influência da `umask`. Datas não são preservadas.
- Se a cópia falhar no meio, o arquivo parcial é removido e o código é 1.
- Em caso de sucesso, imprime na saída padrão o caminho absoluto do arquivo criado, seguido de quebra de linha, e nada mais.

### `janus show`

- Imprime na saída padrão o conteúdo do modelo, byte a byte, e nada mais: sem realce, sem aviso e sem quebra de linha acrescentada ([[decisions#DE-35 — O conteúdo do modelo sai por janus show, byte a byte|DE-35]]). Modelo vazio não imprime nada, e modelo binário sai como está. Nos dois casos o código é 0.
- Aceita só o identificador e `--help`. `--` encerra as opções, para identificadores que comecem com `-`.
- O identificador é procurado na listagem, como em `janus new`.
- O modelo é lido inteiro antes de qualquer escrita: uma falha de leitura dá o código 1 e deixa a saída padrão vazia.
- Não depende do `fzf` nem do `bat`. A prévia do `fzf` continua sendo o subcomando interno ([[decisions#DE-12 — A prévia é produzida pelo próprio binário|DE-12]]), que realça o texto e avisa nos binários e nos vazios.

### `janus` (modo interativo)

- Exige um terminal: se a entrada padrão ou a saída de erro não forem um terminal, falha com o código 2 e sugere `janus new`. A saída padrão pode estar redirecionada.
- Seletor, campo de nome, avisos e erros aparecem no terminal. A saída padrão recebe apenas o caminho final, o que permite `nvim (janus)` no fish.
- **Seletor**: recebe um identificador por linha. Escolher segue adiante. Cancelar (`Esc` ou `Ctrl-C`) ou confirmar sem nenhum resultado encerra com o código 130. Qualquer outra falha do `fzf` encerra com o código 1 e a mensagem dele.
- **Prévia**: texto é exibido com realce pelo `bat` quando ele existe no `PATH`, e cru quando não existe. Arquivo binário, identificado por um byte nulo nos primeiros 8000 bytes, mostra uma linha de aviso com o tamanho. Arquivo vazio mostra uma linha de aviso.
- **Campo de nome**: abre com um valor inicial editável. `Enter` confirma. `Esc`, `Ctrl-C` ou `Ctrl-D` cancelam com o código 130.
- **Modelo `ask`**: o campo abre com a sugestão.
- **Modelo `fixed`**: não há pergunta na primeira tentativa.
- **Destino já existe**: avisa e abre o campo com o nome que colidiu como valor inicial, inclusive para modelos `fixed`. Repete até dar certo ou o usuário cancelar.
- **Nome inválido**: avisa e reabre o campo com o que foi digitado.
- **Pasta sem nenhum modelo**: avisa e encerra com o código 5.
- **`--hold`**: quando o comando vai encerrar com código diferente de 0 e de 130, espera um `Enter` depois de mostrar o erro. Existe para programas que escondem a tela do comando assim que ele termina, como o yazi. Só vale no modo interativo.
- Cancelar nunca cria arquivo e nunca mostra mensagem de erro.

### Códigos de saída

| Código | Significado |
|---|---|
| 0 | Sucesso |
| 1 | Erro inesperado (falha de leitura ou escrita, falha do `fzf`) |
| 2 | Uso incorreto (argumento ou opção inválidos; modo interativo sem terminal) |
| 3 | Pasta de modelos não encontrada |
| 4 | Manifesto inválido |
| 5 | Modelo não encontrado (identificador inexistente; ou pasta sem modelos, no modo interativo) |
| 6 | Nome obrigatório não informado |
| 7 | Nome inválido |
| 8 | Destino já existe |
| 9 | Dependência ausente (`fzf`, só no modo interativo) |
| 10 | Pasta de destino inexistente, que não é pasta ou que fica dentro da pasta de modelos |
| 130 | Cancelado pelo usuário |

Quando mais de um erro se aplica, vale o primeiro desta ordem de verificação:

- **`list`**: 2, 3, 4, 1.
- **`new`**: 2, 3, 4, 5, 10, 6, 7, 8, 1.
- **`show`**: 2, 3, 4, 5, 1.
- **Modo interativo**: 2, 3, 4, 5, 9, 10, e depois o laço de escolha e nome.

Toda falha escreve na saída de erro uma mensagem em português que cita o item envolvido (caminho, identificador, padrão ou nome) e, quando couber, como corrigir. O texto exato das mensagens não faz parte do contrato; os códigos fazem.

### Yazi: atalho

Em `~/.config/yazi/keymap.toml`. A forma `[[mgr.prepend_keymap]]` com `shell ... --block` foi conferida na documentação atual do yazi, e a versão instalada em 2026-11-09 é a 26.9.1. O trecho abaixo foi executado pelo autor em 2026-11-16, com os cinco passos do roteiro manual ([[technical-debts|DT-03]], resolvida), e de novo em 2026-11-19, no fechamento de [[roadmap|RM-01.02]] ([[rm-01.02-manual-check]]).

```toml
[[mgr.prepend_keymap]]
on   = ["c", "m"]
run  = 'shell "janus --hold" --block'
desc = "Novo arquivo a partir de modelo"
```

- O comando roda na pasta em que o yazi está.
- `prepend_keymap` dá precedência sobre o mapa de teclas padrão. A tecla é `c` seguida de `m` ([[decisions#DE-24 — O atalho do yazi é c seguido de m|DE-24]]).
- O trecho, pronto para copiar, e as instruções de instalação estão em `integrations/yazi/`. Os requisitos estão em [[yazi|requisitos do yazi]].
- Na máquina do autor, o arquivo é o pacote `yazi` do dotfiles, em `~/dotfiles/yazi/.config/yazi/keymap.toml`: uma cópia de `integrations/yazi/keymap.toml`, criada em 2026-11-19 ([[rm-01.02-manual-check]]).

### Neovim: comando `:Janus [pasta]`

Plugin Lua em `integrations/nvim/`, sem dependências além do `janus` no `PATH`. Versão mínima do neovim: 0.10, por causa de `vim.system`. Os requisitos estão em [[nvim|requisitos do neovim]].

- **Estrutura**: `plugin/janus.lua` registra o comando e não carrega a lógica; `lua/janus/init.lua` contém a lógica e só é carregado quando o comando roda.
- **Pasta de destino**: sem argumento, o diretório de trabalho (`getcwd()`). Com argumento, o valor passa por `expand()`, o que permite `:Janus %:h`; se a expansão der vazio, como em um buffer sem nome, vale o diretório de trabalho. O resultado vira um caminho absoluto. O comando completa nomes de pasta com uma função própria, e não com `complete = 'dir'`, que expandiria o argumento antes do plugin ([[decisions#DE-27 — O :Janus completa pastas com uma função própria|DE-27]]). Os nomes completados saem escapados pelo `fnameescape`, e o `expand()` desfaz o escape sem aplicar o `'wildignore'` ([[decisions#DE-32 — A completação do :Janus escapa os espaços|DE-32]], [[decisions#DE-33 — A pasta do :Janus volta igual da completação e ignora o 'wildignore'|DE-33]]).
- **Execução**: o `janus` roda de forma síncrona, com `vim.system(…):wait()` ([[decisions#DE-28 — O plugin do neovim roda o janus de forma síncrona|DE-28]]).
- **Seletor**: `vim.ui.select` sobre o resultado de `janus list --json`, mostrando o `id` de cada item, com o título `Modelo: `.
- **Nome**: para `ask`, `vim.ui.input` com o título `Nome do arquivo: ` e `name.suggestion` como valor inicial. Para `fixed`, não pergunta. Os títulos terminam com dois-pontos, como os do próprio neovim, porque o `vim.ui.input` padrão cola o valor inicial no título.
- **Criação**: `janus new --dir=<pasta> -- <id>`, com `--name=<nome>` quando houve pergunta. A forma com `=` e o `--` impedem que uma pasta, um nome ou um identificador começado por `-` seja lido como opção.
- **Sucesso**: abre com `:edit` o caminho devolvido, sem a quebra de linha final e passado por `vim.fn.fnameescape`.
- **Falha**: mostra a mensagem de erro do comando com `vim.notify`, nível de erro, e não tenta de novo. Vale para qualquer código diferente de 0. A pasta de destino só é conferida pelo `janus new`, então o código 10 aparece depois do seletor ([[decisions#DE-31 — No neovim, o código 10 aparece depois do seletor|DE-31]]).
- **Casos fora do contrato** ([[decisions#DE-30 — O plugin do neovim avisa nos casos que o contrato não cobre|DE-30]], [[decisions#DE-34 — As notificações do plugin dizem o motivo, sem o contexto interno do neovim|DE-34]]): o `janus` fora do `PATH` e a saída do `list --json` que não é JSON notificam um erro; outro erro ao rodar o `janus`, como a falta de permissão, e o `janus` morto por um sinal notificam um erro com o motivo; a lista vazia notifica um aviso, sem abrir o seletor; o `:edit` que falha depois de criar notifica um erro com o caminho criado e o erro do Vim, ou um aviso, quando o buffer abriu apesar do erro. As notificações levam só o motivo, sem o contexto interno do neovim.
- **Cancelar** o seletor ou o campo de nome não faz nada. Só o `nil` conta como cancelamento: o campo confirmado vazio vai ao `janus`, que responde com o código 7.
- **Instalação na máquina do autor**: o arquivo `lua/plugins/stage/janus.lua` do pacote `nvim` do dotfiles, uma entrada do `lazy.nvim` com `dir` apontando para `integrations/nvim` no worktree da `main` (`~/Projetos/dev/janus/janus`), sem atalho e sem carregamento preguiçoso.

### Neovim: comando `:JanusFill`

Preenche o buffer atual, vazio, com o conteúdo de um modelo ([[decisions#DE-36 — O :JanusFill só preenche um buffer vazio|DE-36]]). Mora no mesmo plugin, e `plugin/janus.lua` o registra sem carregar a lógica. Os requisitos estão em [[nvim|requisitos do neovim]], de FR-NVIM-08 a FR-NVIM-11 e em NFR-NVIM-04.

- **Argumentos**: nenhum.
- **Buffer**: só recebe o modelo o buffer vazio, com uma linha e nenhum caractere, e modificável. Com conteúdo ou `nomodifiable`, o comando avisa antes do seletor, sem rodar o `janus`, e nada muda.
- **Seletor**: o mesmo do `:Janus`, com o mesmo título e as mesmas regras para a lista vazia e para o JSON inválido. Nenhum modelo pergunta o nome.
- **Conteúdo**: `janus show -- <id>`. A saída com um byte nulo, ou vazia, vira um aviso, e o buffer não muda ([[decisions#DE-37 — Modelo binário ou vazio não vai para o buffer|DE-37]]).
- **Preenchimento**: o buffer é conferido de novo, porque pode ter mudado ou fechado enquanto o seletor estava aberto. Se mudou ou fechou, o comando avisa e nada muda; senão, o buffer recebe as linhas da saída. A quebra de linha final não vira uma linha vazia. A troca é um único passo de desfazer, o cursor fica na linha 1 e o `filetype` não muda. O plugin lê a saída crua e troca `\r\n` por `\n` uma vez só, na saída inteira, e ao salvar quem decide o formato é o buffer: o resultado não é uma cópia byte a byte do modelo, que é o que o `:Janus` cria.
- **Falha**: como no `:Janus`, para o `list` e para o `show`. Um erro ao trocar o conteúdo do buffer vira uma notificação de erro com o motivo.
- **Cancelar** o seletor não faz nada.

### Fish: autocompletar

Arquivo de completação em `integrations/fish/completions/janus.fish`, que o fish carrega pelo nome do comando no primeiro `Tab` depois de `janus` ([[decisions#DE-38 — O autocompletar do fish é um arquivo de completação que só usa janus list|DE-38]]). A pasta `completions/` só tem esse arquivo. Versão mínima do fish: 4.0, por causa do `commandline -x` ([[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado|DE-40]]). Os requisitos estão em [[fish|requisitos do fish]].

- **Identificadores**: vêm de `janus list`, com a saída de erro descartada. O adaptador não percorre a pasta de modelos nem lê o manifesto. Os identificadores saem crus, um por linha, sem descrição; nunca têm tabulação nem quebra de linha, porque o núcleo ignora os nomes com caractere de controle ([[#O que conta como modelo]]). Quem os escapa ao inserir na linha é o fish, que também os casa pelo começo ou, sem casamento pelo começo, por qualquer trecho do que foi digitado.
- **O que cada `Tab` oferece**:

| Linha digitada | Oferece |
|---|---|
| `janus ` | `list`, `new` e `show`, com descrição |
| `janus -` | `--hold`, `--help` e `--version` |
| `janus list -` | `--json` e `--help` |
| `janus new ` | os identificadores |
| `janus new -` | `--dir`, `--name` e `--help` |
| `janus new <id> -` | as opções que ainda faltam, entre `--dir` e `--name` |
| `janus new … --dir ` ou `--dir=` | só pastas |
| `janus new … --name ` | nada: o nome é livre |
| `janus show ` | os identificadores |
| `janus show -` | `--help` |
| `janus new -- ` e `janus show -- ` | todos os identificadores, inclusive os começados por `-` |

- **Só o que o `janus` aceitaria** ([[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]]): as palavras já digitadas são lidas com `commandline -xpc`. O subcomando é a primeira palavra depois de `janus` que não é opção. O identificador sai uma vez só, e o valor de `--dir` e de `--name`, separado da opção, não conta como identificador. Cada opção sai uma vez; `--help`, só como a única palavra depois do subcomando; `--hold`, `--help` e `--version`, só como a única palavra depois de `janus`, e nada sai depois deles. Antes de `--`, a palavra começada por `-` só completa opções; depois, só identificadores. O `__preview` nunca aparece.
- **Falha**: quando o `janus list` falha, inclusive por falta do `janus` no `PATH`, ou não há modelos, nenhum identificador sai, e nada vai para a saída de erro, que sairia por cima da linha digitada. Os subcomandos e as opções continuam saindo. O `README.md` da integração manda rodar `janus list` para ver o erro.
- **Textos**: as descrições dos subcomandos e das opções, em português, moram no próprio arquivo.
- **Instalação na máquina do autor**: o arquivo `conf.d/janus.fish` do pacote `terminal` do dotfiles (`~/dotfiles/terminal/.config/fish`, destino do link `~/.config/fish`) acrescenta `$HOME/Projetos/dev/janus/janus/integrations/fish/completions`, no worktree da `main`, ao começo do `fish_complete_path`, se a pasta existir ([[decisions#DE-41 — Na máquina do autor, o fish lê a completação da main pelo fish_complete_path|DE-41]]). Em outra máquina, vale a mesma linha com o caminho do repositório, ou uma cópia de `janus.fish` em `~/.config/fish/completions/`.

## Tratamento de erros

| Situação | Modo interativo | Contrato (`list` / `new` / `show`) |
|---|---|---|
| Destino já existe | Avisa e pede outro nome | Código 8 |
| Usuário cancela | Sai em silêncio, código 130 | Não se aplica |
| Nome vazio, `.`, `..`, com `/` ou caractere de controle | Avisa e pede de novo | Código 7 |
| Modelo `ask` sem nome | Pergunta | Código 6 |
| Pasta de destino inexistente | Não se aplica: usa a pasta atual | Código 10 |
| Pasta de destino dentro da pasta de modelos | Mensagem e código 10, antes de abrir o seletor | Código 10 |
| Identificador inexistente | Não se aplica: o seletor só oferece modelos existentes | Código 5 |
| Pasta sem modelos | Avisa, código 5 | `list` devolve vazio com código 0 |
| Pasta de modelos ausente | Mensagem e código 3 | Código 3 |
| Manifesto inválido | Mensagem citando o problema e código 4 | Código 4 |
| `fzf` não instalado | Mensagem e código 9 | Não se aplica |
| Sem terminal | Código 2, sugerindo `janus new` | Não se aplica |

## Cenários de aceite

Os cenários são numerados só para referência dentro deste documento. Desde 2026-11-16, cada um é o critério de um requisito com ID, em [[core|núcleo]], [[cli|linha de comando]] e [[tui|modo interativo]] ([[technical-debts|DT-07]], resolvida).

Cada cenário parte de uma pasta de modelos de teste, montada em pasta temporária e apontada por `XDG_TEMPLATES_DIR`, e de uma pasta de destino vazia. A pasta de teste contém:

```
.git/config
.janus.toml                         (as três regras do exemplo)
Empty Bash                          (permissão 755)
Empty File                          (0 bytes)
3d/fatiar.3mf                       (com bytes nulos)
direito/01.2. Civ. Contestação.tex
info.ai/agents/AGENTS.md
info.ai/agents/react.AGENTS.md
info.ai/ai-memory/default.ai-memory.toml
info.dev/package.json.monorepo
info.dev/react; script; simple.html
```

| Nº | Cenário | Resultado esperado |
|---|---|---|
| 01 | `janus list` | Nove identificadores, um por linha, ordenados sem diferenciar maiúsculas; nada de `.git` nem `.janus.toml` |
| 02 | `janus list --json` | `react.AGENTS.md` com `mode: "fixed"` e `value: "AGENTS.md"`; a contestação com `mode: "ask"` e `suggestion` igual ao nome do arquivo; `Empty Bash` com `category: ""` |
| 03 | `janus new "info.ai/agents/react.AGENTS.md"` | Cria `AGENTS.md` com conteúdo idêntico ao modelo; imprime só o caminho absoluto; código 0 |
| 04 | Repetir o cenário 03 | Código 8; o arquivo existente não muda |
| 05 | `janus new "direito/01.2. Civ. Contestação.tex"` | Código 6; nada é criado |
| 06 | O mesmo, com `--name "Contestação Fulano"` | Cria `Contestação Fulano.tex` |
| 07 | O mesmo, com `--name "Fulano.TEX"` | Cria `Fulano.TEX`, sem extensão duplicada |
| 08 | `janus new "Empty Bash" --name deploy` | Cria `deploy` com permissão 755 |
| 09 | `janus new "info.dev/package.json.monorepo" --name pacote` | Cria `pacote.json` |
| 10 | `janus new "info.dev/react; script; simple.html" --name pagina` | Cria `pagina.html` com conteúdo idêntico |
| 11 | `--name "a/b"`, `--name ".."` e `--name "  "` | Código 7 nos três |
| 12 | `--dir /caminho/inexistente` | Código 10 |
| 13 | `janus new "nao/existe"` | Código 5 |
| 14 | Manifesto com `"info.ai/agents/*"` e `"info.ai/*/react.*"` | Código 4 em `list` e em `new`; a mensagem cita os dois padrões e o identificador |
| 15 | Manifesto do cenário 14 mais a regra exata `"info.ai/agents/react.AGENTS.md" = "X.md"` | Manifesto válido; o modelo tem nome fixo `X.md` |
| 16 | Manifesto com `**`, com tabela desconhecida ou com valor numérico | Código 4 em cada caso |
| 17 | `XDG_TEMPLATES_DIR` apontando para pasta inexistente, e apontando para a pasta pessoal | Código 3 nos dois |
| 18 | Modo interativo com seletor e campo substitutos: escolher modelo `fixed` | Cria o arquivo sem perguntar |
| 19 | Idem: escolher modelo `ask` | O campo recebe a sugestão como valor inicial; cria com o nome confirmado |
| 20 | Idem: destino já existe | O campo reabre com o nome que colidiu; ao receber um nome livre, cria |
| 21 | Idem: cancelar no seletor, e cancelar no campo | Código 130, nada criado, nenhuma mensagem de erro |
| 22 | Modo interativo sem `fzf` no `PATH` | Código 9 |
| 23 | Prévia de `3d/fatiar.3mf` e de `Empty File` | Uma linha de aviso em cada caso, sem conteúdo cru |
| 24 | `janus show "info.ai/agents/react.AGENTS.md"` | Imprime só o conteúdo do modelo, byte a byte; código 0 |
| 25 | `janus show "Empty File"` e `janus show "3d/fatiar.3mf"` | Saída vazia no primeiro, e os bytes do binário como estão, com os nulos, no segundo; código 0 nos dois |
| 26 | `janus show "nao/existe"` | Código 5; saída padrão vazia |

### Roteiro de verificação manual: yazi

1. Abrir o yazi em uma pasta vazia e acionar o atalho.
2. Escolher um modelo `fixed`. Ao voltar, o arquivo aparece na listagem com o nome fixo.
3. Acionar de novo e escolher o mesmo modelo. O campo de nome abre avisando do conflito; cancelar devolve ao yazi sem criar nada.
4. Acionar e escolher um modelo `ask`, confirmando um nome. O arquivo aparece com a extensão do modelo.
5. Tornar o manifesto inválido de propósito e acionar. A mensagem de erro fica na tela até o `Enter`.
6. Abrir o yazi dentro da pasta de modelos e acionar o atalho. A mensagem do código 10 fica na tela até o `Enter`, e nada é criado.
7. Teclar `c`. O menu mostra a entrada do Janus junto das de copiar caminhos; `Esc` fecha o menu.

### Roteiro de verificação manual: neovim

1. Em uma pasta vazia, abrir o neovim e rodar `:Janus`. Escolher um modelo `fixed`: o arquivo é criado na pasta e aberto.
2. Rodar `:Janus` de novo com o mesmo modelo. Aparece a notificação de destino existente e nada muda.
3. Rodar `:Janus` e escolher um modelo `ask`. O campo traz a sugestão; ao confirmar, o arquivo abre.
4. Com um arquivo de uma subpasta aberto, rodar `:Janus %:h`. O arquivo nasce nessa subpasta.
5. Cancelar no seletor e cancelar no campo de nome. Nada é criado e não há mensagem.
6. Abrir o neovim com um arquivo novo, como `nvim novo.md`, e rodar `:JanusFill`. Escolher um modelo de texto: o buffer recebe o conteúdo, e `:w` grava o arquivo.
7. Rodar `:JanusFill` de novo, no buffer que agora tem conteúdo. Aparece o aviso, sem o seletor, e nada muda.
8. Num buffer vazio, rodar `:JanusFill` e escolher um modelo binário. Aparece o aviso, e o buffer continua vazio.

### Roteiro de verificação manual: fish

Num fish interativo, com a completação carregada e a pasta de modelos de teste numa pasta temporária. O `complete -C` dos testes devolve os candidatos, mas não insere nenhum na linha: o roteiro confere a inserção.

1. Numa pasta vazia com duas subpastas, digitar `janus ` e teclar `Tab`. Aparecem `list`, `new` e `show`, com descrição.
2. Digitar `janus new contes` e teclar `Tab`. A linha passa a ter o identificador da contestação, escapado. Acrescentar ` --name x` e dar `Enter`: nasce `x.tex`, e o caminho dele é impresso.
3. Digitar `janus new <id> --dir ` e teclar `Tab`. Aparecem só as duas subpastas.
4. Digitar `janus show simple` e teclar `Tab` e `Enter`. Sai o conteúdo de `info.dev/react; script; simple.html`, com o código 0.
5. Com modelos cujos nomes têm `$`, `*`, aspas, `(` e `~` no começo, completar cada um depois de `janus show ` e dar `Enter`. Todos saem com o código 0.
6. Depois da instalação, num fish novo com a configuração do autor, digitar `janus new ` e teclar `Tab`. Aparecem os modelos da pasta de modelos do autor.

## Testes

- **Núcleo e linha de comando**: automatizados, cobrindo os cenários 01 a 17 e 24 a 26 e os casos de borda de [[#Contratos e formatos]] (itens ocultos, links simbólicos, ordem da listagem, cada regra de nome, cada código de saída e a ordem de verificação entre eles).
- **Modo interativo**: automatizado com substitutos para o seletor e para o campo de nome, cobrindo os cenários 18 a 23.
- **Integrações**: verificação manual pelos três roteiros acima. O plugin do neovim também tem testes automatizados, em modo headless, sem framework, rodados na versão instalada e no neovim 0.10: `nvim --clean --headless -l integrations/nvim/tests/run.lua`, a partir da raiz do repositório ([[decisions#DE-29 — O plugin do neovim tem testes headless, sem framework|DE-29]]). A completação do fish também, rodados no fish instalado e no 4.0: `fish --no-config integrations/fish/tests/run.fish`, a partir da raiz ([[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado|DE-40]]).
- Os testes montam a pasta de modelos em pasta temporária. Nenhum teste lê a pasta de modelos real nem a pasta pessoal do usuário.

## Fora do escopo

- **Snippets**: ideia separada ([[decisions#DE-01 — O escopo é só modelos de arquivo|DE-01]]).
- **Variáveis dentro do conteúdo dos modelos**: incompatível com [[decisions#DE-02 — A pasta XDG de modelos é a fonte única, compartilhada com o Nemo|DE-02]] e [[decisions#DE-05 — Conteúdo estático, sem variáveis|DE-05]].
- **Modelos que são pastas inteiras**: o menu do Nemo também não oferece isso, então não há equivalência a manter.
- **Escrever na pasta de modelos**: o Janus não cria, não edita e não remove modelos nem o manifesto.
- **Publicação para terceiros** (AUR, documentação pública, outras plataformas): decisão futura.

## Ambiente de referência

Lido na máquina do autor em 2026-11-09. O Janus não pode depender de nada disto além do que a seção [[#Stack]] declara; a tabela existe para orientar instruções de instalação e testes manuais.

| Item | Valor |
|---|---|
| Sistema | Manjaro Linux, GNOME |
| Gerenciador de arquivos gráfico | Nemo 6.6.4 |
| Shell de login | fish 4.9.3 (zsh e bash também instalados) |
| Go | 1.27.1, `GOBIN=~/go/bin`, no `PATH` |
| fzf | 0.74.4 |
| bat | 0.26.1 |
| yazi | 26.9.1. Não existe `~/.config/yazi` ainda; o `keymap.toml` será criado do zero. |
| neovim | 0.12.5, plugins gerenciados com `lazy.nvim` |
| Configurações do autor | Versionadas em `~/dotfiles`, um pacote por programa (`~/dotfiles/nvim/.config/nvim` é o destino do link `~/.config/nvim`). Não há pacote `yazi` ainda. |
| Pasta de modelos | `XDG_TEMPLATES_DIR="$HOME/Modelos"` em `~/.config/user-dirs.dirs`. `~/Modelos` é um link simbólico para `~/Projetos/dev/configs/modelos`, um repositório git sem remoto. |

## Inventário dos modelos

Estado da pasta de modelos do autor em 2026-11-09: 33 arquivos em 8 pastas, todos com permissão `644`, nenhum link simbólico. O único item oculto é a pasta `.git`.

```
.
├── 3d/
│   └── fatiar.3mf                                   (binário, 24 kB)
├── direito/
│   ├── 00.0. Informacoes Cliente.tex
│   ├── 00.0. Informacoes.tex
│   ├── 00.0. Informacoes2.tex
│   ├── 00.0. Petição - Manifestação.tex
│   ├── 00.1. Procuração.tex
│   ├── 00.2. Declaração de Hipossuficiência.tex
│   ├── 01.0. Petição Inicial.tex
│   ├── 01.1. Habilitação.tex
│   ├── 01.2. Civ. Contestação.tex
│   ├── 01.2. Produção de Provas.tex
│   ├── 03.2. Trab. Contestação.tex
│   ├── 05.01. Contrato de Locação de Imóvel Residêncial.tex
│   └── 05.02. Contrato Compra e Venda.tex
├── info.ai/
│   ├── agents/
│   │   ├── AGENTS.md
│   │   ├── allsoft.EDITAR.AGENTS.md
│   │   └── react.AGENTS.md
│   └── ai-memory/
│       ├── advocacia.ai-memory.toml
│       ├── allsoft.ai-memory.toml
│       ├── darth-gama.ai-memory.toml
│       ├── default.ai-memory.toml
│       ├── docencia.ai-memory.toml
│       └── estudo.ai-memory.toml
├── info.dev/
│   ├── package.json.monorepo
│   ├── pnpm-workspace.yaml
│   ├── react; script; simple.html
│   └── react; script; tailwindcss.html
├── info.geral/
│   └── README.md
├── info.ops/
│   ├── Empty Bash
│   └── Empty Desktop File.desktop
├── Empty Bash
├── Empty Desktop File.desktop
└── Empty File                                       (0 bytes)
```

O que este inventário exige da implementação e dos testes:

- Nomes com espaço, acento, vários pontos e `;`.
- Modelos sem extensão (`Empty Bash`) e um modelo vazio (`Empty File`).
- Um modelo binário (`3d/fatiar.3mf`).
- Nomes de arquivo repetidos em pastas diferentes (`Empty Bash` na raiz e em `info.ops/`).
- Dez modelos de nome final fixo: os seis de `info.ai/ai-memory/`, os três de `info.ai/agents/` e `info.dev/package.json.monorepo`.

## Notas para o plano de implementação

Pontos de partida escritos antes do planejamento. Os que viraram decisão em 2026-11-16 apontam para ela; os demais ainda precisam ser conferidos na documentação atual.

- **Requisitos com ID**: ainda não existem. Derivar `FR` e `NFR` de [[#Contratos e formatos]] e de [[#Cenários de aceite]] é a primeira tarefa do plano ([[technical-debts|DT-07]]). Módulos sugeridos: `CORE` (núcleo), `CLI` (linha de comando), `TUI` (modo interativo), `NVIM` e `YAZI`.
- **TOML**: decidido, `github.com/BurntSushi/toml` ([[decisions#DE-18 — O manifesto é lido com BurntSushi/toml|DE-18]]).
- **Campo de nome com valor inicial**: decidido, o próprio `fzf` ([[decisions#DE-17 — O campo de nome é o próprio fzf|DE-17]]).
- **Argumentos**: a nota original apostava no pacote `flag`, mas ele para de ler opções no primeiro argumento que não é opção. Decidido um leitor próprio ([[decisions#DE-19 — Os argumentos são lidos por código próprio, sem o pacote flag|DE-19]]).
- **Seletor**: o `fzf` recebe os identificadores pela entrada padrão e chama o subcomando interno de prévia com o identificador escolhido. Conferir as opções de prévia e de rótulo e os códigos de saída do `fzf` (o desenho assume 0 para escolha, 1 para nenhum resultado, 130 para cancelamento).
- **Padrões do manifesto**: `path.Match` da biblioteca padrão interpreta `?`, `[` e `\`, que aqui são literais. O casamento precisa ser próprio.
- **Criação exclusiva**: abrir o destino com criação exclusiva e aplicar as permissões depois, para não depender da `umask`.
- **Neovim**: conferir `vim.system`, `vim.ui.select`, `vim.ui.input` e a forma de apontar o `lazy.nvim` para uma pasta local. Conferidos no desenho de [[roadmap|RM-01.03]], em 2026-11-19 ([[decisions#DE-27 — O :Janus completa pastas com uma função própria|DE-27]] e [[decisions#DE-28 — O plugin do neovim roda o janus de forma síncrona|DE-28]]); a entrada do `lazy.nvim` usa `dir`.

## Referências

Ferramentas parecidas, encontradas em uma busca rápida. Nenhuma cobre terminal, yazi e neovim com as mesmas regras, nem tem regra de nome fixo, e todas sobrescrevem o destino sem avisar. O estudo, de 2026-11-16, está em [[similar-tools]] ([[technical-debts|DT-04]], resolvida).

- [touchtemplate](https://lib.rs/crates/touchtemplate): `tt <modelo> <nome>`, lê a pasta XDG de modelos.
- [NeFT](https://github.com/tunalad/neft-py): "new from template", com interface de terminal.
- [tmpl.sh](https://github.com/loiccoyle/tmpl.sh): script de shell para a pasta XDG de modelos.
- [ttouch](https://github.com/aleksac/ttouch): script com pasta de modelos configurável.
- [template.nvim](https://github.com/nvimdev/template.nvim): modelos por pasta dentro do neovim.

Documentação consultada: [atalhos e comando `shell` do yazi](https://yazi-rs.github.io/docs/configuration/keymap).

## Histórico

- **2026-11-09**: desenho criado na incubadora do autor, a partir de uma sessão de brainstorming. Nasceu da divisão da ideia "gerenciador de snippets e modelos"; a parte de snippets continua lá como ideia separada.
- **2026-11-09**: revisão para servir de ponto de partida único. Uma leitura independente, feita sem acesso à conversa, apontou lacunas e ambiguidades, todas tratadas. Mudanças de contrato em relação ao primeiro rascunho: a tabela do manifesto passou de `[nomes]` para `[names]` ([[decisions#DE-11 — Contrato em inglês, mensagens em português|DE-11]]); o campo `extension` saiu do JSON; entraram o código de saída 10, a opção `--hold` e o subcomando interno de prévia ([[decisions#DE-12 — A prévia é produzida pelo próprio binário|DE-12]]).
- **2026-11-09**: migração para este repositório. Decisões, roadmap e dívidas técnicas passaram para arquivos próprios em `docs/`. Na migração o autor confirmou o local do manifesto ([[technical-debts|DT-01]]), aceitou as convenções de [[decisions#DE-13 — Código Go segue as convenções do Go; o resto, as da casa|DE-13]] e [[decisions#DE-14 — Escopos de commit dentro do vocabulário da casa|DE-14]] e deixou em aberto o remoto do repositório ([[technical-debts|DT-05]]).
- **2026-11-09**: na escrita do `AGENTS.md`, o glossário ganhou a coluna Inglês e dez termos que a spec já usava, e saiu desta spec para um arquivo próprio, [[glossary]] ([[decisions#DE-15 — O glossário fixa os nomes em inglês; modelo é template|DE-15]]). Com isso, "destino" passou a ser só o arquivo a criar, e duas frases de `janus new` que usavam a palavra para a pasta passaram a dizer "pasta de destino". Sem mudança de comportamento.
- **2026-11-16**: no planejamento de [[roadmap|RM-01.01]], as escolhas em aberto viraram as decisões de [[decisions#DE-16 — O módulo Go é gitlab.com/rg-dev/janus|DE-16]] a [[decisions#DE-22 — A versão vem do que o Go grava no binário|DE-22]], e o estudo das ferramentas parecidas resolveu [[technical-debts|DT-04]]. Mudanças nesta spec: a leitura do `user-dirs.dirs` ganhou as regras da GLib (DE-20); `janus new` passou a dizer que o identificador é procurado na listagem; as opções podem vir antes ou depois do identificador (DE-19); a estrutura ganhou `internal/messages/` e `internal/failure/` (DE-21) e `internal/testfixture/`. O contrato não mudou: só ficaram definidos casos que a spec deixava em aberto.
- **2026-11-16**: depois de [[roadmap|RM-01.01]], o autor executou o atalho do yazi ([[technical-debts|DT-03]], resolvida) e fixou a tecla em [[decisions#DE-24 — O atalho do yazi é c seguido de m|DE-24]]. Mudança de contrato em [[decisions#DE-23 — A pasta de destino nunca fica dentro da pasta de modelos|DE-23]]: a pasta de destino dentro da pasta de modelos passa a dar o código 10, em `janus new` e no modo interativo, que ganha o 10 na ordem de verificação. A implementação fica para [[roadmap|RM-01.02]] ([[technical-debts|DT-13]]).
- **2026-11-18**: no desenho de [[roadmap|RM-01.02]], a recusa da pasta de modelos ficou em `DestinationDir` ([[decisions#DE-26 — A recusa da pasta de modelos mora em DestinationDir|DE-26]]), e as entregas do roadmap passaram a usar a branch `feat/rm-NN.NN_<slug>` e o worktree do herdr ([[decisions#DE-25 — A branch de entrega do roadmap leva o ID e mora no worktree do herdr|DE-25]], que resolve [[technical-debts|DT-11]]). Os requisitos do yazi ganharam arquivo próprio, [[yazi|requisitos do yazi]], e o roteiro manual do yazi ganhou os passos 6, da pasta de modelos, e 7, do menu do `c`. O contrato não mudou.
- **2026-11-20**: no desenho de [[roadmap|RM-01.03]], o plugin do neovim ganhou as decisões de [[decisions#DE-27 — O :Janus completa pastas com uma função própria|DE-27]] a [[decisions#DE-31 — No neovim, o código 10 aparece depois do seletor|DE-31]] e um arquivo de requisitos, [[nvim|requisitos do neovim]]. Mudanças na seção do neovim: a completação de pastas é feita por uma função própria, porque `complete = 'dir'` expande o argumento antes do plugin e quebra o `:Janus %:h` num buffer sem nome (DE-27); o `janus` roda de forma síncrona (DE-28); o `new` recebe as opções com `=` e o identificador depois de `--`; os títulos terminam com dois-pontos; o plugin avisa quando falta o `janus`, quando a lista vem vazia ou não é JSON e quando o `:edit` falha (DE-30); e o código 10 aparece depois do seletor (DE-31). O plugin ganhou testes headless, que rodam também no neovim 0.10 (DE-29). O contrato do binário não mudou.
- **2026-11-21**: na revisão da primeira tarefa de [[roadmap|RM-01.03]], a completação do `:Janus` passou a escapar os espaços ([[decisions#DE-32 — A completação do :Janus escapa os espaços|DE-32]]): o neovim só passa à função de completar o trecho depois do último espaço sem escape, e sem o escape a completação não descia numa pasta com espaço. Na revisão da segunda tarefa, o escape passou a ser o do `fnameescape`, porque `$`, `[` e `\` no nome não voltavam iguais pelo `expand()`, e o `expand()` passou a ignorar o `'wildignore'`, que mandava o arquivo para o diretório de trabalho ([[decisions#DE-33 — A pasta do :Janus volta igual da completação e ignora o 'wildignore'|DE-33]]). Na revisão da terceira, as notificações passaram a levar só o motivo, o `janus` morto por um sinal passou a ser falha, e o `:edit` que falha com o buffer aberto passou a ser um aviso ([[decisions#DE-34 — As notificações do plugin dizem o motivo, sem o contexto interno do neovim|DE-34]]). O contrato do binário não mudou.
- **2026-11-26**: no desenho de [[roadmap|RM-02.01]], o contrato ganhou `janus show <id>`, que imprime o conteúdo do modelo byte a byte ([[decisions#DE-35 — O conteúdo do modelo sai por janus show, byte a byte|DE-35]]), e o plugin do neovim ganhou `:JanusFill`, que preenche o buffer vazio com esse conteúdo ([[decisions#DE-36 — O :JanusFill só preenche um buffer vazio|DE-36]], [[decisions#DE-37 — Modelo binário ou vazio não vai para o buffer|DE-37]]). Mudanças nesta spec: a tabela da linha de comando, a seção de `janus show`, a ordem de verificação do `show`, os cenários 24 a 26, a seção do `:JanusFill`, o fluxo do neovim e os passos 6 a 8 do roteiro manual do neovim. A prévia continua interna. Mudança de contrato: o subcomando novo; `list` e `new` não mudaram.
- **2026-11-26**: na revisão da TK-34 de [[roadmap|RM-02.01]], a troca de `\r\n` por `\n` no `:JanusFill` passou a ser feita pelo plugin, uma vez só, na saída crua do `janus`, porque o `text = true` do `vim.system` troca por pedaço lido: um `\r\n` partido entre dois pedaços de 64 KiB deixava um `\r` no buffer, e a troca repetida apagava o `\r` solto antes de um `\r\n` ([[decisions#DE-36 — O :JanusFill só preenche um buffer vazio|DE-36]]). O contrato do binário não mudou.
- **2026-12-02**: no desenho de [[roadmap|RM-02.02]], o fish ganhou a completação do `janus`: os subcomandos, as opções e, em `new` e `show`, os identificadores de `janus list` ([[decisions#DE-38 — O autocompletar do fish é um arquivo de completação que só usa janus list|DE-38]]), oferecidos só onde o `janus` os aceitaria e em silêncio na falha ([[decisions#DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha|DE-39]]), com testes headless no fish instalado e no 4.0 ([[decisions#DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado|DE-40]]) e, na máquina do autor, carregada da `main` pelo `fish_complete_path` ([[decisions#DE-41 — Na máquina do autor, o fish lê a completação da main pelo fish_complete_path|DE-41]]). Mudanças nesta spec: a seção do fish, o fluxo do fish, o roteiro manual do fish, a pasta `integrations/fish/` na estrutura, o fish no diagrama, nos componentes e nos dois níveis de integração, os testes das integrações e a linha da completação na tabela do que foi conferido. Os requisitos ganharam o módulo `FISH`, em [[fish|requisitos do fish]]. O contrato não mudou. No mesmo dia, o ensaio do plano acrescentou à falha o `janus` fora do `PATH`.
