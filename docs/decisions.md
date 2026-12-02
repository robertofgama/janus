---
title: Decisões
aliases:
  - DE-NN
tags:
  - decisoes
---

# Decisões

Decisões do Janus, cada uma com o motivo e as alternativas rejeitadas. As de DE-01 a DE-12 foram tomadas na sessão de desenho de 2026-11-09; DE-13 e DE-14, na migração para este repositório, e DE-15, na escrita do `AGENTS.md`, no mesmo dia. As de DE-16 a DE-22 saíram do planejamento de [[roadmap|RM-01.01]], em 2026-11-16, e DE-23 e DE-24, da revisão que fechou essa entrega, no mesmo dia. DE-25 e DE-26 saíram do desenho de [[roadmap|RM-01.02]], em 2026-11-18; as de DE-27 a DE-31, do desenho de [[roadmap|RM-01.03]], em 2026-11-20, e as de DE-32 a DE-34, das revisões das três primeiras tarefas dessa entrega, em 2026-11-21. As de DE-35 a DE-37 saíram do desenho de [[roadmap|RM-02.01]], em 2026-11-26, e as de DE-38 a DE-41, do desenho de [[roadmap|RM-02.02]], em 2026-12-02. O desenho completo está em [[bootstrap]].

## Registro

### DE-01 — O escopo é só modelos de arquivo

- **Decisão:** o Janus cria arquivos inteiros a partir de modelos. Não gerencia snippets.
- **Por quê:** modelo é um arquivo criado numa pasta; snippet é um trecho inserido dentro de um arquivo ou da linha de comando. São problemas diferentes, com integrações diferentes, principalmente no neovim.
- **Rejeitadas:** uma ferramenta única para modelos e snippets. Dobraria o escopo antes de resolver a dor original. Snippets seguem como ideia separada na incubadora.

### DE-02 — A pasta XDG de modelos é a fonte única, compartilhada com o Nemo

- **Decisão:** o Janus lê a mesma pasta que o Nemo usa. Não renomeia, não reorganiza e não altera modelos, e nunca escreve nessa pasta. O único arquivo novo ali é o manifesto oculto, criado e mantido pelo autor.
- **Por quê:** um só lugar para manter, e o menu do botão direito continua funcionando igual.
- **Rejeitadas:** reorganizar os modelos para seguir uma convenção de nomes, o que mudaria o que aparece no menu do Nemo; migrar para um formato próprio, o que deixaria o Nemo para trás.

### DE-03 — Núcleo em linha de comando com adaptadores finos

- **Decisão:** um único binário concentra tudo o que se sabe sobre modelos e expõe um contrato pequeno. Cada programa se liga a ele por um adaptador de poucas linhas.
- **Por quê:** as regras ficam em um lugar só, e um programa novo custa apenas um adaptador.
- **Rejeitadas:** colar ferramentas prontas (um utilitário de terminal, um plugin de neovim, um atalho no yazi), o que daria três comportamentos diferentes, sem regra de nome fixo e sem peça para o yazi; uma convenção compartilhada com implementação nativa em cada programa, o que escreveria a lógica de nomes e de conflito três vezes.

### DE-04 — Nome perguntado por padrão, nome fixo por manifesto oculto

- **Decisão:** sem configuração, todo modelo pede o nome, sugerindo o nome do próprio modelo. Nomes fixos vêm de `.janus.toml`, na raiz da pasta de modelos.
- **Por quê:** o padrão funciona em qualquer pasta de modelos, e a regra de nome fixo descreve o modelo, então viaja com ele no mesmo repositório git.
- **Rejeitadas:** deduzir o nome fixo do nome do arquivo, porque os modelos atuais não seguem um padrão único (a variante é prefixo em `react.AGENTS.md` e sufixo em `package.json.monorepo`) e [[#DE-02 — A pasta XDG de modelos é a fonte única, compartilhada com o Nemo|DE-02]] proíbe renomeá-los; guardar as regras em `~/.config`, porque elas se separariam dos modelos.

### DE-05 — Conteúdo estático, sem variáveis

- **Decisão:** o modelo é copiado byte a byte. Não há marcadores de substituição.
- **Por quê:** o Nemo copiaria os marcadores crus, o que quebraria [[#DE-02 — A pasta XDG de modelos é a fonte única, compartilhada com o Nemo|DE-02]].
- **Rejeitadas:** variáveis com sintaxe própria, que exigiriam modelos separados para o Nemo e para o Janus.

### DE-06 — O seletor do terminal é o fzf

- **Decisão:** o modo interativo delega a escolha do modelo ao `fzf`. Só o modo interativo depende dele.
- **Por quê:** já está instalado e em uso pelo autor; busca aproximada, prévia e atalhos de teclado vêm prontos.
- **Rejeitadas:** um seletor embutido no binário, que traria uma biblioteca de interface de terminal para refazer o que o `fzf` já faz.

### DE-07 — No neovim, criar o arquivo e abrir

- **Decisão:** no MVP, o comando do neovim cria um arquivo novo a partir do modelo e o abre. Preencher o buffer atual com o conteúdo de um modelo é a primeira entrega depois do MVP ([[roadmap|RM-02.01]]).
- **Por quê:** é o mesmo comportamento do terminal, então o adaptador fica mínimo.
- **Rejeitadas:** entregar as duas formas no MVP.

### DE-08 — Projeto próprio, de uso pessoal primeiro

- **Decisão:** repositório próprio, comando instalável e testado. Feito para o ambiente do autor, mas sem depender dele: a pasta é descoberta pelo padrão XDG e nada é fixo no código.
- **Por quê:** publicar depois vira uma decisão barata.
- **Rejeitadas:** scripts em fish ou bash dentro dos dotfiles, frágeis com os nomes de arquivo do inventário e difíceis de testar; projeto público desde o início, com documentação para terceiros e pacote no AUR antes de existir algo funcionando.

### DE-09 — Go

- **Decisão:** o Janus é escrito em Go.
- **Por quê:** binário único e estático, partida instantânea (o comando roda a cada uso, inclusive chamado pelo neovim), biblioteca padrão que cobre quase tudo e testes embutidos.
- **Rejeitadas:** TypeScript com Bun, a linguagem dos outros projetos do autor, por gerar binário grande e partida mais lenta ou depender do Bun instalado; Python, por empacotamento e partida mais lenta; Rust, por mais esforço de escrita sem ganho para um programa deste tamanho.

### DE-10 — O nome é Janus

- **Decisão:** o comando é `janus`, o manifesto é `.janus.toml` e o comando do neovim é `:Janus`.
- **Por quê:** escolha do autor. O comando estava livre no `PATH` em 2026-11-09, e não há pacote `janus` nos repositórios oficiais do Manjaro.
- **Rejeitadas:** `molde`, `modelo`, `novo` e `tpl`.

### DE-11 — Contrato em inglês, mensagens em português

- **Decisão:** subcomandos, opções, chaves do JSON e chaves do manifesto são em inglês. Mensagens ao usuário (erros, perguntas, ajuda) são em português do Brasil, concentradas em um único lugar do código.
- **Por quê:** é o padrão de idioma da casa: a máquina e o schema leem inglês, o operador lê português. Concentrar as mensagens barateia uma tradução futura.
- **Rejeitadas:** a tabela do manifesto em português (`[nomes]`), que apareceu no primeiro rascunho e misturava idiomas no mesmo contrato.

### DE-12 — A prévia é produzida pelo próprio binário

- **Decisão:** a prévia mostrada pelo `fzf` vem de um subcomando interno do Janus, que recebe o identificador e imprime o que deve aparecer.
- **Por quê:** mantém a regra de que só o núcleo transforma identificador em arquivo, evita montar comandos de shell com nomes que têm espaço e `;`, e permite tratar binários e arquivos vazios de forma testável.
- **Rejeitadas:** passar o caminho do arquivo direto para o `bat` na linha de comando do `fzf`; antecipar o subcomando público `show` para o MVP só por causa da prévia.

### DE-13 — Código Go segue as convenções do Go; o resto, as da casa

- **Decisão:** arquivos `.go` e pastas de pacote usam a convenção do Go: minúsculas, sem hífen, testes em `_test.go` ao lado do código. Todo o resto do repositório (documentação, integrações, scripts) segue `kebab-case`, e as regras de idioma da casa valem para tudo.
- **Por quê:** os padrões da casa foram escritos para monorepos TypeScript e não têm referência para Go. O ferramental do Go exige o sufixo `_test.go` e não aceita hífen em nome de pacote.
- **Rejeitadas:** `kebab-case` também nas pastas de pacote, o que obrigaria o nome do pacote a diferir do nome da pasta.

### DE-14 — Escopos de commit dentro do vocabulário da casa

- **Decisão:** `core` para o código Go, `specs` e `plans` para a documentação correspondente, `deps` para dependências. Mudanças nas integrações (neovim, yazi) e mudanças gerais vão sem escopo.
- **Por quê:** o vocabulário de escopos da casa é fechado, e escopo inventado torna o histórico impossível de filtrar.
- **Rejeitadas:** criar escopos locais como `cli`, `nvim` e `yazi` sem antes acrescentá-los ao padrão da casa.

### DE-15 — O glossário fixa os nomes em inglês; modelo é template

- **Decisão:** o [[glossary|glossário]] do projeto, num arquivo próprio, tem uma coluna Inglês com o nome de cada termo do domínio, e o código, o JSON e os commits usam esse nome. Modelo é *template*. Campo de nome é *name prompt*. Integração (*integration*) e adaptador (*adapter*) são termos distintos: a integração é o conjunto em `integrations/<programa>/`, com as instruções de instalação, e o adaptador é o código que ela contém.
- **Por quê:** o padrão da casa pede um glossário PT → EN em `docs/`, e sem ele o mesmo conceito ganha nomes diferentes: a descrição do `catalog-info.yaml` chamava os modelos de *models*. O glossário tem arquivo próprio porque vale para o projeto inteiro, e não só para [[bootstrap]]. *Template* é o nome que o padrão XDG dá à pasta (`XDG_TEMPLATES_DIR`). *Prompt* é o termo comum em programas de terminal para pedir um texto ao usuário. A spec e o roadmap já usavam "integração" para o conjunto e "adaptador" para o código.
- **Rejeitadas:** *model*, que em inglês sugere modelo de dados ou de IA; um termo só, *adapter*, com a pasta renomeada para `adapters/`, o que obrigaria a reescrever a spec e o roadmap, onde "integração" já nomeia o conjunto; *name field*, a tradução literal, e *name input*, que nomeiam um elemento de formulário, e não o ato de pedir o nome; o glossário como seção de [[bootstrap]], onde nasceu, que prenderia à spec de partida um documento que os requisitos, os planos e o código também consultam.

### DE-16 — O módulo Go é gitlab.com/rg-dev/janus

- **Decisão:** o caminho do módulo é `gitlab.com/rg-dev/janus`, igual ao remoto `origin` (`git@gitlab.com:rg-dev/janus.git`). Trocar o remoto exige trocar o módulo no mesmo commit.
- **Por quê:** a proposta tinha sido descartada na migração ([[technical-debts|DT-05]]), mas em 2026-11-16 o remoto já estava configurado com esse endereço e com a `main` enviada. Com o caminho igual ao remoto, `go install gitlab.com/rg-dev/janus/cmd/janus@latest` funciona quando o repositório for publicado; enquanto for privado, isso pede `GOPRIVATE=gitlab.com/rg-dev/*` e acesso ao git por SSH, porque o proxy público do Go não enxerga repositório privado. Trocar depois custa pouco: `go mod edit -module` e a troca dos imports internos, num commit mecânico. Todo o código fica em `internal/`, que nenhum outro módulo pode importar, e os adaptadores chamam o binário, não o módulo.
- **Rejeitadas:** só `janus`, sem domínio, que impede instalar a partir do remoto e teria de mudar numa publicação; um caminho no domínio da casa, servido por uma página que redireciona ao repositório, que desliga o módulo do remoto mas exige domínio e hospedagem.

### DE-17 — O campo de nome é o próprio fzf

- **Decisão:** o campo de nome do modo interativo é o `fzf` com a lista vazia: `--query` traz o valor inicial, `--print-query` devolve o texto digitado, o cabeçalho mostra o aviso (destino existente, nome inválido) e `Ctrl-D` cancela sempre (`--bind ctrl-d:abort`). Fica atrás da interface do campo de nome, como o seletor fica atrás da dele.
- **Por quê:** o `fzf` já é obrigatório no modo interativo, então nenhuma dependência entra, e o campo tem a mesma aparência do seletor. Na configuração padrão do `fzf`, `Ctrl-D` só cancela com o campo vazio; a spec pede que cancele sempre. O custo aceito é usar o `fzf` para o que ele não foi feito: sobra uma área de lista vazia, reduzida com `--height`.
- **Rejeitadas:** uma biblioteca Go de edição de linha com texto inicial, que a spec autorizava, mas traria uma dependência e um visual diferente do seletor; um editor de linha próprio com o terminal em modo cru, que pediria `golang.org/x/term` e código nosso para cursor, acentos e largura de caracteres.

### DE-18 — O manifesto é lido com BurntSushi/toml

- **Decisão:** o `.janus.toml` é lido com `github.com/BurntSushi/toml`, versão 1.6.0. É a única dependência externa do projeto.
- **Por quê:** `MetaData.Keys()` devolve as chaves na ordem do arquivo, o que permite conferir cada uma e citar sempre a primeira errada, e o erro de sintaxe (`ParseError`), inclusive o de chave repetida, traz a linha para a mensagem. O manifesto é lido como tabela genérica e conferido chave a chave, porque o erro de tipo da biblioteca não diz a chave de forma estruturada; a primeira ideia, `MetaData.Undecoded()` com uma struct, esbarrava nisso. Conferido no código da versão 1.6.0 em 2026-11-16.
- **Rejeitadas:** `github.com/pelletier/go-toml/v2`, que também tem modo estrito; a vantagem dela é a velocidade, irrelevante para um arquivo de poucas linhas.

### DE-19 — Os argumentos são lidos por código próprio, sem o pacote flag

- **Decisão:** a linha de comando é lida por um leitor próprio e pequeno, em `internal/cli`. Ele aceita `--opcao valor`, `--opcao=valor` e `--`, com as opções antes ou depois do identificador.
- **Por quê:** o pacote `flag` para de ler opções no primeiro argumento que não é opção, e o contrato põe as opções depois do identificador (`janus new <id> --dir x`). Ele também aceita `-dir` com um hífen só e trata `-h`, formas que o contrato considera uso incorreto, e escreve as próprias mensagens em inglês.
- **Rejeitadas:** o `flag` com várias leituras seguidas, uma a cada argumento que não é opção, que perde o efeito do `--`; bibliotecas como a `cobra`, uma dependência grande demais para dois subcomandos, que a stack só aceitaria com um DE.

### DE-20 — O user-dirs.dirs é lido como a GLib lê

- **Decisão:** a linha de `XDG_TEMPLATES_DIR` no `user-dirs.dirs` é interpretada como na função `load_user_special_dirs_from_string` da GLib. Espaços e tabulações são aceitos no início da linha e em volta do `=`. Vale a última linha que define a variável. O valor vai da primeira aspa até a última aspa da linha, sem desfazer escapes. Ele começa por `/` ou por `$HOME` seguido de `/` ou da aspa final. Barras no fim são removidas. `"$HOME"` sozinho é a pasta pessoal e, como a spec manda, falha com o código 3.
- **Por quê:** o Nemo obtém a pasta pela GLib (`g_get_user_special_dir`), e o Janus deve achar a mesma pasta que ele. A spec não definia esses casos. O código foi lido em `glib/gutilsprivate.c` em 2026-11-16. Uma diferença é assumida: a GLib ignora uma linha com valor relativo e fica com a anterior; o Janus falha com o código 3, como a spec já pedia, para que o erro apareça.
- **Rejeitadas:** ler o arquivo como o shell lê (o `xdg-user-dir` faz `source` dele), desfazendo `\"` e `\$`, como sugeriu o [[similar-tools|estudo das ferramentas parecidas]], o que divergiria do Nemo justamente nesses casos; aceitar só a forma exata que a spec descrevia, o que recusaria um arquivo que o Nemo aceita.

### DE-21 — As mensagens moram em internal/messages

- **Decisão:** todo texto mostrado ao usuário fica no pacote `internal/messages`, que também transforma cada erro tipado em mensagem. O `cli` transforma o erro em código de saída, e o `interactive` usa o mesmo pacote para os avisos do laço de escolha e nome. Os erros que não vêm do núcleo (uso incorreto, programa ausente, pasta sem modelos no modo interativo, falha do `fzf` e cancelamento) moram em `internal/failure`, que `messages` e `cli` importam sem importar um ao outro.
- **Por quê:** a estrutura proposta em [[bootstrap]] punha as mensagens em `internal/cli`, mas o modo interativo também mostra avisos, e o `cli` importa o `interactive`. Com as mensagens no `cli`, os dois pacotes se importariam, o que o Go proíbe. Um pacote próprio mantém o lugar único de [[#DE-11 — Contrato em inglês, mensagens em português|DE-11]].
- **Rejeitadas:** o `cli` passar ao `interactive` uma função que formata mensagens, o que espalharia a montagem dos avisos por dois pacotes; mensagens em cada pacote de código, o que quebraria DE-11.

### DE-22 — A versão vem do que o Go grava no binário

- **Decisão:** `janus --version` imprime a versão do módulo principal, lida com `debug.ReadBuildInfo`. Desde o Go 1.24, o `go build` e o `go install` gravam essa versão a partir do git: a tag (`v0.1.0`) ou uma pseudoversão com data e commit, com `+dirty` quando há mudança não registrada. Sem essa informação, imprime `(devel)`.
- **Por quê:** não há constante de versão para esquecer de atualizar, e a versão aponta o commit exato do binário instalado.
- **Rejeitadas:** uma constante no código, que envelhece; injetar a versão com `-ldflags`, que exigiria um script de build no lugar do `go install ./cmd/janus` da spec.

### DE-23 — A pasta de destino nunca fica dentro da pasta de modelos

- **Decisão:** a pasta de destino não pode ser a pasta de modelos nem ficar dentro dela. A comparação usa os caminhos reais, com os links resolvidos, porque `~/Modelos` costuma ser um link. `janus new` falha com o código 10, depois do 5, e o modo interativo também, antes de abrir o seletor: a ordem dele passa a ser 2, 3, 4, 5, 9, 10. A mensagem explica que o Janus não escreve na pasta de modelos.
- **Por quê:** fecha a lacuna de [[technical-debts|DT-13]]: a [[#DE-02 — A pasta XDG de modelos é a fonte única, compartilhada com o Nemo|DE-02]] diz que o Janus nunca escreve na pasta de modelos, mas nada no contrato impedia criar o arquivo lá. No yazi, é fácil acionar o atalho com essa pasta aberta, e o arquivo novo apareceria sem querer como modelo, no menu do Nemo e em `janus list`.
- **Rejeitadas:** permitir e restringir a DE-02 a "não alterar os modelos existentes", o que deixaria o modelo acidental aparecer; um código de saída novo, porque o 10 já é o da pasta de destino e nenhum adaptador precisa distinguir os casos; perguntar antes de criar, porque `janus new` nunca pergunta.

### DE-24 — O atalho do yazi é c seguido de m

- **Decisão:** o trecho do `keymap.toml` do yazi usa `on = ["c", "m"]` com `run = 'shell "janus --hold" --block'`, em `[[mgr.prepend_keymap]]`.
- **Por quê:** o autor executou os cinco passos do roteiro manual na yazi 26.9.1 em 2026-11-16, com essa tecla, e aprovou ([[technical-debts|DT-03]]). A leitura é "criar a partir de modelo", e o `prepend_keymap` dá precedência sobre o mapa padrão do yazi, em que `c` abre as ações de copiar caminhos.
- **Rejeitadas:** manter a tecla como sugestão até a [[roadmap|RM-01.02]], o que deixaria em aberto uma escolha já testada; outra combinação, que ninguém pediu.

### DE-25 — A branch de entrega do roadmap leva o ID e mora no worktree do herdr

- **Decisão:** a branch de uma entrega do roadmap se chama `feat/rm-NN.NN_<slug>`, com o ID da entrega antes do `_` e o slug em `kebab-case` depois, e o worktree dela é o que o herdr cria em `~/.herdr/worktrees/janus/`. O resto do trabalho segue o padrão da casa: `feat/<slug>` e `fix/<slug>`, com o worktree irmão em `~/Projetos/dev/janus/`. Vale só para o Janus; o padrão da casa não muda.
- **Por quê:** as duas primeiras entregas nasceram assim, pelo herdr, que o autor usa para abrir as sessões de trabalho ([[technical-debts|DT-11]]). O ID na branch liga o histórico à entrega sem precisar abrir o roadmap. Mover o worktree obrigaria a trocar de pasta no meio da sessão e quebraria o vínculo com o herdr.
- **Rejeitadas:** seguir o padrão da casa também nas entregas, renomeando a branch e movendo o worktree para `~/Projetos/dev/janus/feat_<slug>`, o que pediria a troca de pasta no meio da sessão; adiar de novo a [[technical-debts|DT-11]], o que deixaria cada branch nova repetindo a divergência sem regra. O erro de digitação de `feat/rm-01.02_yazy-integration` fica, porque a branch some depois do merge e renomeá-la pode confundir o herdr.

### DE-26 — A recusa da pasta de modelos mora em DestinationDir

- **Decisão:** `core.DestinationDir` recebe a pasta de modelos e, além de conferir que a pasta de destino existe e é pasta, recusa a pasta de modelos e o que fica dentro dela ([[#DE-23 — A pasta de destino nunca fica dentro da pasta de modelos|DE-23]]). A comparação resolve os links dos dois caminhos com `filepath.EvalSymlinks` e usa `filepath.Rel`: a pasta é recusada quando o resultado é `.` ou não sobe com `..`. O erro continua o `DestinationDirError`, com um campo `Reason` que separa "inexistente ou não é pasta" de "dentro da pasta de modelos" para a mensagem; o código de saída continua 10. O caminho devolvido continua o absoluto, sem os links resolvidos, para o caminho impresso ser o que o usuário vê.
- **Por quê:** `new` e o modo interativo já passam por essa função, cada um no ponto que a ordem do contrato pede (no `new`, depois do 5 e antes do 6; no modo interativo, depois do 9 e antes do seletor). Assim a regra vale nos dois sem código novo nos chamadores, e a assinatura nova faz o compilador acusar qualquer chamador esquecido. O `filepath.Rel` evita o falso positivo da comparação por prefixo de texto, que recusaria `Modelos-antigo` com a pasta de modelos em `Modelos`.
- **Rejeitadas:** uma função separada, chamada por cada frontend depois de `DestinationDir`, em que esquecer uma chamada quebraria [[core|NFR-CORE-01]] sem aviso do compilador; a verificação dentro de `core.Create`, que chega tarde: o modo interativo já teria aberto o seletor, e no `new` o 10 viria depois do 6 e do 7; comparar com `os.SameFile` subindo da pasta de destino até a raiz, que pegaria até uma montagem com `mount --bind`, mas foge da comparação de caminhos decidida na DE-23 e custa um `Stat` por nível, por um caso que ninguém usa.

### DE-27 — O :Janus completa pastas com uma função própria

- **Decisão:** o comando `:Janus` é registrado com `nargs = '?'` e uma função de completar que devolve `vim.fn.getcompletion(arg, 'dir')`, e não com `complete = 'dir'`. O argumento chega ao plugin como foi digitado, e o plugin o passa por `expand()`, como a spec pede.
- **Por quê:** com `complete = 'dir'`, o neovim trata o argumento como nome de arquivo e expande `%`, `#` e `~` antes de chamar o plugin, como faz no `:edit`. Isso foi conferido no neovim 0.12.5, em modo headless, em 2026-11-19. Nesse caso, `:Janus %:h` num buffer sem nome falha com o E499 antes de chegar ao plugin, em vez de cair no diretório de trabalho, como a spec manda, e o `expand()` do plugin rodaria uma segunda vez sobre um texto já expandido. Com a função própria, o argumento chega cru, e a completação continua oferecendo só pastas.
- **Rejeitadas:** `complete = 'dir'` sem o `expand()` do plugin, que manteria o E499 no buffer sem nome e trocaria a regra da spec pela do `:edit`; `complete = 'file'`, que expande do mesmo jeito e ainda ofereceria arquivos.

### DE-28 — O plugin do neovim roda o janus de forma síncrona

- **Decisão:** uma única função de `lua/janus/init.lua` roda o `janus`, com `vim.system({'janus', …}):wait()` dentro de `pcall`, lendo a saída crua ([[#DE-36 — O :JanusFill só preenche um buffer vazio|DE-36]]). O fluxo segue pelos callbacks de `vim.ui.select` e `vim.ui.input`.
- **Por quê:** `list` e `new`, e desde [[roadmap|RM-02.01]] o `show`, levam milissegundos e não leem a entrada padrão. O código fica linear, e os testes respondem aos substitutos do seletor e do campo na hora, sem `vim.wait`. Se o neovim congelar a ponto de incomodar, como num sistema de arquivos lento, a troca para a forma assíncrona fica restrita a essa função.
- **Rejeitadas:** a forma assíncrona, com `vim.system(cmd, opts, on_exit)` e `vim.schedule` antes de tocar na interface, que só ganha num sistema de arquivos lento e aninha um callback a cada passo; o modo interativo num terminal flutuante (`:terminal janus`), que é o nível trivial de integração, quando o neovim existe para provar o nível nativo ([[bootstrap#Dois níveis de integração]]), e que ainda obrigaria o plugin a achar o caminho criado na saída do terminal.

### DE-29 — O plugin do neovim tem testes headless, sem framework

- **Decisão:** `integrations/nvim/tests/run.lua` roda com `nvim --clean --headless -l integrations/nvim/tests/run.lua`, a partir da raiz do repositório. O script compila o `janus` da árvore numa pasta temporária posta na frente do `PATH`, monta um pedaço da pasta de modelos de teste numa pasta temporária apontada por `XDG_TEMPLATES_DIR`, carrega `plugin/janus.lua` pelo `runtimepath` e troca `vim.ui.select`, `vim.ui.input` e `vim.notify` por substitutos. O harness é próprio, com `pcall`, e o script sai com 1 quando algum teste falha. Os testes rodam fora do `go test`, na versão instalada e no neovim 0.10.x. O roteiro manual continua, no neovim real do autor.
- **Por quê:** a spec previa só o roteiro manual para as integrações, mas a [[technical-debts|DT-10]] pede testar o `:edit` com `%`, `#` e `|`, e o plugin tem casos de borda que um roteiro de cinco passos não cobre. Sem framework, o teste não traz dependência nenhuma ao plugin. Rodar no 0.10 confere de fato a versão mínima, que a máquina do autor, com o 0.12.5, não confere.
- **Rejeitadas:** só o roteiro manual; plenary ou busted, que seriam uma dependência para poucas asserções; um teste Go que chama o nvim, que faria o `go test ./...` depender do neovim ou pular os testes em silêncio; conferir o 0.10 só pela documentação das APIs.

### DE-30 — O plugin do neovim avisa nos casos que o contrato não cobre

- **Decisão:** além da falha do `janus`, que a spec já manda notificar, o plugin trata quatro casos com `vim.notify`, sem erro do Lua: o `janus` fora do `PATH` (erro, com a dica do `go install`); o `list --json` vazio (aviso, sem abrir o seletor); a saída do `list --json` que não é JSON (erro); e o `:edit` que falha depois de o arquivo ser criado (erro, com o caminho criado). Só o `nil` do `vim.ui.input` é cancelamento: o campo confirmado vazio vai ao `janus` como `--name=`, que responde com o código 7. As mensagens do plugin, em português, ficam numa tabela no topo de `lua/janus/init.lua`, como as do binário ficam em `internal/messages` ([[#DE-21 — As mensagens moram em internal/messages|DE-21]]).
- **Por quê:** o `vim.system` e o `vim.json.decode` lançam um erro do Lua quando o executável não existe ou o texto não é JSON, e sem tratamento o usuário veria um *stack trace*. A lista vazia é o equivalente do código 5 do modo interativo, que avisa. O `:edit` pode falhar com o arquivo já criado, por exemplo com `nohidden` e o buffer atual modificado, e o usuário precisa saber que o arquivo existe. Quem julga o nome é o núcleo, então o campo vazio não ganha regra própria no plugin.
- **Rejeitadas:** deixar o erro do Lua aparecer; abrir o seletor vazio; tratar o campo vazio como cancelamento, o que daria ao plugin uma regra de nome que só o núcleo deve ter; apagar o arquivo quando o `:edit` falha, o que o `janus` nunca faz com um arquivo criado com sucesso.

### DE-31 — No neovim, o código 10 aparece depois do seletor

- **Decisão:** o plugin não confere a pasta de destino antes de abrir o seletor. A pasta inexistente, que não é pasta ou que fica dentro da pasta de modelos só é recusada pelo `janus new`, depois da escolha, com a notificação do código 10.
- **Por quê:** no modo interativo, o 10 vem antes do seletor ([[#DE-23 — A pasta de destino nunca fica dentro da pasta de modelos|DE-23]]), mas lá o núcleo roda no mesmo processo. No plugin, conferir antes exigiria que o adaptador conhecesse a pasta de modelos, o que fere a [[#DE-03 — Núcleo em linha de comando com adaptadores finos|DE-03]], ou que o `list` recebesse a pasta de destino, o que muda o contrato por um caso raro, em que o usuário só perde a escolha do modelo.
- **Rejeitadas:** o plugin conferir só a existência da pasta com `isdirectory`, que pegaria parte dos casos e deixaria a regra em dois lugares; um `janus list --dir`, que muda o contrato.

### DE-32 — A completação do :Janus escapa os espaços

- **Decisão:** a função de completar da [[#DE-27 — O :Janus completa pastas com uma função própria|DE-27]] devolve os nomes de pasta com cada espaço escapado por `\`, como a completação do `:cd`. O `expand()` da lógica desfaz o escape, então `:Janus nova\ pasta` e `:Janus nova pasta` dão a mesma pasta.
- **Por quê:** mesmo com `nargs = '?'`, o neovim passa à função de completar só o trecho depois do último espaço sem escape. Com o nome sem escape, `:Janus nova pasta/` seguido de `Tab` chegava à função como `pasta/` e não completava nada, e `:Janus nova p` completava `pasta-a/`, montando um caminho que não existe. A revisão de qualidade da primeira tarefa de [[roadmap|RM-01.03]] viu o problema, conferido no neovim 0.10.0 e no 0.12.5 em 2026-11-21. Nomes de pasta com espaço são comuns em português, como `Área de trabalho`. A `complete = 'dir'` nativa escapa os espaços, mas continua rejeitada pela DE-27.
- **Rejeitadas:** calcular o trecho a partir da linha de comando inteira, com `cmd_line` e `cursor_pos`, que dispensa o escape, mas pede mais código e se confunde com modificadores como `:silent Janus`; escapar com `fnameescape`, que escaparia também `%`, `#` e `|`, sem caso de uso nem teste; deixar a completação quebrada numa DT.

### DE-33 — A pasta do :Janus volta igual da completação e ignora o 'wildignore'

- **Decisão:** a função de completar do `:Janus` passa cada nome de pasta por `vim.fn.fnameescape`, no lugar do escape só dos espaços da [[#DE-32 — A completação do :Janus escapa os espaços|DE-32]], e a lógica expande o argumento com `expand(arg, true)`, que não aplica o `'wildignore'` nem o `'suffixes'`.
- **Por quê:** a revisão da segunda tarefa de [[roadmap|RM-01.03]], em 2026-11-21, achou dois casos em que o arquivo ia para outra pasta, conferidos no neovim 0.10.0 e no 0.12.5. O primeiro: com o escape só dos espaços, a completação oferecia `a$b/`, e o `expand()` dava `a/`, porque `$b` é uma variável indefinida; `pasta[1]/` virava `pasta1/` quando existia uma `pasta1`, porque `[1]` é curinga; e a barra invertida sumia. Com o `fnameescape`, os 14 nomes conferidos, com espaço, `$`, `[`, `*`, `?`, `%`, `#`, `|`, `~` no meio do nome, `\`, vírgula e aspas, voltam iguais pelo `expand()`. Uma pasta cujo nome começa com `~` pode não voltar ([[technical-debts|DT-17]]). O segundo: o `expand()` sem o segundo argumento aplica o `'wildignore'` do usuário, e com `*/build/*` nele, `:Janus build/sub` expandia para vazio e caía no diretório de trabalho. O `janus new` termina com sucesso nos dois casos, então nenhuma notificação avisaria.
- **Rejeitadas:** escapar só os espaços e o `$`, que deixaria de fora os curingas e a barra invertida; registrar os dois casos como DT, com o arquivo nascendo na pasta errada sem aviso.

### DE-34 — As notificações do plugin dizem o motivo, sem o contexto interno do neovim

- **Decisão:** o plugin tira dos erros do Lua só o motivo: do `vim.system`, o código do sistema, como `ENOENT` e `EACCES`; do `:edit`, o erro do Vim, o trecho depois de `Vim(…):`. Só o `ENOENT` vira "janus não encontrado no PATH", e outro código vai na mensagem. O `janus` morto por um sinal é uma falha, com o sinal na mensagem. E quando o `:edit` falha com o buffer já aberto, como quando um autocomando de outro plugin falha, a notificação é um aviso que diz que o arquivo foi aberto.
- **Por quê:** a revisão da terceira tarefa de [[roadmap|RM-01.03]], em 2026-11-21, achou três casos, conferidos no neovim 0.10.0 e no 0.12.5. A notificação do `:edit` que falha trazia o contexto interno do `nvim_exec2` (`[string "vim/_core/editor"]:353: nvim_exec2()…`), e dizia "não foi aberto" mesmo quando um autocomando falhava com o buffer aberto. Um `janus` sem permissão de execução aparecia como fora do `PATH`. E um `janus` morto por sinal sai com o código 0 no `vim.system`: a saída vazia virava um `:edit` sem argumento, que recarregava o buffer atual em silêncio.
- **Rejeitadas:** a mensagem crua do `pcall`, como estava no plano; tratar todo erro do `vim.system` como `janus` ausente; apagar o arquivo quando o `:edit` falha, já rejeitado na [[#DE-30 — O plugin do neovim avisa nos casos que o contrato não cobre|DE-30]].

### DE-35 — O conteúdo do modelo sai por janus show, byte a byte

- **Decisão:** o contrato ganha `janus show <id>`, que imprime na saída padrão o conteúdo do modelo, byte a byte, e nada mais: sem `bat`, sem aviso e sem quebra de linha acrescentada. O modelo vazio dá a saída vazia, e o binário sai como está. O subcomando aceita só o identificador e `--help`, com `--` antes de um identificador começado por `-`, e a ordem de verificação é 2, 3, 4, 5, 1. O arquivo é lido inteiro antes de qualquer escrita, para que a falha de leitura, com o código 1, deixe a saída padrão vazia ([[cli|NFR-CLI-01]]). A leitura mora em `Template.Content()`, no núcleo, que o subcomando de prévia passa a usar no trecho sem `bat`. A prévia continua interna, com o `bat` e os avisos ([[#DE-12 — A prévia é produzida pelo próprio binário|DE-12]]).
- **Por quê:** preencher o buffer no neovim ([[roadmap|RM-02.01]]) precisa do conteúdo, e o adaptador não pode ler a pasta de modelos ([[#DE-03 — Núcleo em linha de comando com adaptadores finos|DE-03]]). Um `show` que imprime os bytes como estão serve a qualquer programa, como o `cat`, e deixa ao adaptador decidir o que fazer com um binário. Os modelos são pequenos, e o maior do [[bootstrap#Inventário dos modelos|inventário]] tem 24 kB: ler tudo antes não custa nada e garante a saída vazia na falha.
- **Rejeitadas:** o `show` com o `bat` ou com os avisos da prévia, cuja saída deixaria de ser o conteúdo; o `show` recusar binário com um código próprio, o que mudaria o contrato por uma regra que é do adaptador; copiar em fluxo, com `io.Copy`, que deixaria parte do conteúdo na saída padrão numa falha de leitura; o plugin criar o arquivo numa pasta temporária com `janus new` e lê-lo, sem mudar o contrato, o que pede um nome nos modelos `ask`, exige limpeza e contraria o roadmap.

### DE-36 — O :JanusFill só preenche um buffer vazio

- **Decisão:** o plugin do neovim ganha `:JanusFill`, sem argumentos. Ele abre o mesmo seletor do `:Janus` e troca o conteúdo do buffer atual pelo do modelo escolhido, lido com `janus show -- <id>`, sem perguntar nome. Só recebe o modelo o buffer vazio, com uma linha e nenhum caractere, e modificável. Com conteúdo ou `nomodifiable`, o comando avisa antes do seletor, e nada muda. A conferência se repete antes de preencher, porque o seletor pode ser uma janela flutuante, e o buffer pode mudar ou fechar enquanto ela está aberta. A saída é quebrada em linhas, e a quebra de linha final não vira uma linha vazia. A troca é um único passo de desfazer, o cursor fica na linha 1 e o `filetype` não muda. Um erro do `nvim_buf_set_lines` vira uma notificação de erro com o motivo ([[#DE-34 — As notificações do plugin dizem o motivo, sem o contexto interno do neovim|DE-34]]). O plugin lê a saída do `janus` crua e troca `\r\n` por `\n` uma vez só, na saída inteira. Ao salvar, quem decide o formato é o buffer, com o `'fileformat'`, o `'fileencoding'` e o `'fixendofline'`: o buffer não é uma cópia byte a byte do modelo, que é o que o `:Janus` cria.
- **Por quê:** o caso de uso é o arquivo novo que já tem nome, como `nvim novo.tex`, e só precisa do modelo dentro. Preencher só o buffer vazio mantém o modelo como arquivo inteiro ([[#DE-01 — O escopo é só modelos de arquivo|DE-01]]) e nunca apaga o que o usuário escreveu. A conferência antes do seletor evita escolher um modelo à toa. Ao contrário da [[#DE-31 — No neovim, o código 10 aparece depois do seletor|DE-31]], a regra aqui é sobre o estado do neovim, que o plugin conhece, e não sobre a pasta de modelos. Um comando próprio aparece ao lado do `:Janus` no `Tab` e não mistura a pasta de destino com o buffer. No caso típico, o `filetype` já veio do nome do arquivo, e num buffer sem nome o próprio neovim o detecta no `:w nome.tex`, o que foi conferido no neovim 0.12.5, em modo headless, em 2026-11-26, junto com o único passo de desfazer, o cursor e os erros do `nvim_buf_set_lines` num buffer `nomodifiable` e num buffer que não existe. A troca de `\r\n` não fica com o `text = true` do `vim.system`, que troca em cada pedaço lido do pipe: a revisão da TK-34 viu um `\r\n` partido entre dois pedaços de 64 KiB deixar um `\r` no buffer, num modelo CRLF de 800 KiB, e, com a troca refeita no plugin sobre a saída já trocada, um `\r` solto antes de `\r\n` sumir, ao contrário do `:edit`.
- **Rejeitadas:** inserir abaixo do cursor, como o `:read`, o que faria do modelo um snippet ([[#DE-01 — O escopo é só modelos de arquivo|DE-01]]); trocar o conteúdo de qualquer buffer, o que apaga o que havia sem perguntar; `:Janus!`, em que o `!` sugere "forçar" e a pasta do argumento perde o sentido; `:JanusRead`, que sugere o comportamento do `:read`; `:read !janus show …`, que passa pelo shell identificadores com espaço e `;`; deduzir o `filetype` do nome do modelo, o que fixaria o tipo mesmo que o arquivo fosse salvo com outra extensão; conferir o buffer só antes do seletor, o que deixaria a troca apagar o que fosse escrito durante a escolha; deixar a troca de `\r\n` com o `text = true`, ou repeti-la sobre a saída já trocada.

### DE-37 — Modelo binário ou vazio não vai para o buffer

- **Decisão:** no `:JanusFill`, a saída do `janus show` com um byte nulo, ou vazia, vira um aviso, e o buffer não muda.
- **Por quê:** texto com byte nulo não serve como linhas de um buffer, e o modelo vazio não tem o que pôr num buffer que já está vazio: só o marcaria como modificado, sem mudar nada. A regra é sobre o que o buffer recebe, e não sobre a pasta de modelos. Por isso o plugin confere a saída inteira, e não os primeiros 8000 bytes, que são a regra da prévia ([[core|FR-CORE-23]]).
- **Rejeitadas:** inserir o binário, que enche o buffer de `^@`; esconder os binários do seletor com um campo novo no `list --json`, o que faria o `list` ler o começo de cada arquivo e o `:Janus` pagar por isso; preencher em silêncio com o modelo vazio, o que não muda nada e não diz por quê.

### DE-38 — O autocompletar do fish é um arquivo de completação que só usa janus list

- **Decisão:** a integração com o fish é o arquivo `integrations/fish/completions/janus.fish`, que o próprio fish carrega no primeiro `Tab` depois de `janus`. Ele completa os subcomandos `list`, `new` e `show`, as opções de cada um e, em `new` e `show`, o identificador, que vem de `janus list`. `--dir` completa só pastas, e `--name` não tem sugestão. Os identificadores vêm sem descrição; as descrições dos subcomandos e das opções, em português, moram no próprio arquivo. O contrato não muda.
- **Por quê:** [[roadmap|RM-02.02]] nasceu para `janus new`, mas o `janus show` entrou no contrato depois ([[#DE-35 — O conteúdo do modelo sai por janus show, byte a byte|DE-35]]) e recebe o mesmo identificador, e os subcomandos e as opções custam poucas linhas a mais. Um arquivo em `completions/` é a forma nativa do fish: carrega pelo nome do comando, só quando ele é completado, e não pesa na abertura do shell. Usar só `janus list` mantém o adaptador fino ([[#DE-03 — Núcleo em linha de comando com adaptadores finos|DE-03]]): ele não percorre a pasta de modelos nem lê o manifesto. O fish escapa o identificador ao inseri-lo e o casa por qualquer trecho, então `janus new contes` seguido de `Tab` acha `direito/01.2. Civ. Contestação.tex`, e o espaço, que quebra o autocompletar de ferramentas parecidas ([[similar-tools]]), não é problema. Conferido num protótipo, no fish 4.9.3, com `complete -C`, em 2026-12-02.
- **Rejeitadas:** só `janus new`, que deixaria o `show` de fora sem economia; sugerir em `--name` o nome do modelo, que pede ler o `list --json` no fish, sem `jq`, para um valor que o usuário quase sempre troca; descrever cada identificador com a categoria ou o nome fixo, pelo mesmo motivo; `janus completion fish`, um subcomando público que imprimiria o mesmo arquivo embutido no binário, o que muda o contrato e só muda a entrega; um subcomando interno `__complete`, que leria as palavras com o `parseArgs` do Go, mas poria no binário o conhecimento do shell e dividiria a regra com o fish, que ainda completaria as pastas.

### DE-39 — O Tab do fish só oferece o que o janus aceitaria, e fica em silêncio na falha

- **Decisão:** a completação lê as palavras já digitadas com `commandline -xpc` e oferece só o que o `janus` aceitaria naquela posição ([[cli|FR-CLI-01]], [[cli|FR-CLI-02]]). O subcomando é a primeira palavra depois de `janus` que não é opção. O identificador sai uma vez só, em `new` e `show`, e o valor de `--dir` e de `--name`, separado da opção, não conta como identificador. Cada opção sai uma vez; `--help`, só como a única palavra depois do subcomando; `--hold`, `--help` e `--version`, só como a única palavra depois de `janus`, e nada sai depois deles. Antes de `--`, a palavra começada por `-` só completa opções, e o identificador que começa com `-` não sai; depois de `--`, só saem identificadores, inclusive esse. O `__preview` nunca aparece. Quando o `janus list` falha ou não há modelos, nenhum identificador aparece, e nada vai para a saída de erro.
- **Por quê:** a completação que oferece o que o `janus` recusa leva ao código 2. O protótipo de 2026-12-02 mostrou três casos: sem a contagem, o fish oferecia um segundo identificador depois do primeiro, e `janus new a b` é uso incorreto; o identificador `-x.md` entrava sem o `--` e virava opção desconhecida; e o `--dir` oferecia arquivos além das pastas. Com a palavra `-`, o `-x.md` saía misturado às opções. A saída de erro escrita durante o `Tab` sai por cima da linha que está sendo digitada; o `janus list` rodado à mão mostra o erro, e o `README.md` da integração diz isso.
- **Rejeitadas:** oferecer todas as opções e todos os identificadores sempre, como a maioria das completações, o que leva ao código 2; esconder de vez os identificadores começados por `-`, que só seriam alcançados digitando o nome inteiro; mostrar o erro do `janus list` durante o `Tab`; o `__fish_seen_subcommand_from` do fish, que procura o subcomando em todas as palavras, e não só na primeira, e oferece identificadores em `janus list new`.

### DE-40 — A integração do fish tem testes headless, sem framework, no fish 4.0 e no instalado

- **Decisão:** os testes da completação são o script `integrations/fish/tests/run.fish`, rodado da raiz do repositório com `fish --no-config integrations/fish/tests/run.fish`. Ele compila o `janus` da árvore numa pasta temporária posta na frente do `PATH`, monta uma pasta de modelos temporária apontada por `XDG_TEMPLATES_DIR` e completa cada linha com `complete -C` num fish novo, o mesmo binário que roda os testes, com `integrations/fish/completions` no começo do `fish_complete_path`, conferindo o conjunto de candidatos e a saída de erro do processo. O harness é próprio, e o script sai com 1 quando algum teste falha e com 2 quando não consegue montar o ambiente. A versão mínima do fish é a 4.0, e os testes rodam no fish instalado e no 4.0.0, com o binário estático que o projeto do fish publica (`fish-static-amd64-4.0.0`), instalado numa pasta temporária com `fish --install=PASTA`, e com as pastas de configuração, dados e cache do fish também temporárias. A inserção do candidato na linha, que o `complete -C` não alcança, é conferida no roteiro manual, num fish interativo dentro do `tmux`.
- **Por quê:** é a forma dos testes do neovim ([[#DE-29 — O plugin do neovim tem testes headless, sem framework|DE-29]]): o próprio programa roda os testes, sem dependência nova, e o `janus` testado é o da árvore. O `complete -C` devolve o que o `Tab` ofereceria, com as mesmas condições, e o `--no-config` deixa a configuração do usuário de fora. A versão mínima vem do `commandline -x`, que entrou no fish 4.0.0, de 2025-02-27, no lugar do `commandline -o`, que ficou obsoleto (CHANGELOG do fish 4.9.3). O binário estático do 4.0.0 existe nos lançamentos do fish, conferido em 2026-12-02; rodá-lo confere de fato a versão mínima, que a máquina do autor, com o 4.9.3, não confere. A instalação numa pasta temporária existe porque o fish 4.0 passou a poder ser compilado como um binário que extrai os próprios arquivos de apoio na máquina em que roda (*self-installing*, no CHANGELOG), e essa extração não pode cair na pasta pessoal do autor. Com `--install=PASTA`, o binário copia a si mesmo para `PASTA/bin/fish` e passa a usar os arquivos de `PASTA/share/fish/install`; trocar o `HOME` não bastaria, porque o 4.0.0 acha a pasta pessoal pelo `getpwuid`, sem confiar no `$HOME`, e extrairia em `~/.local/share/fish/install` do autor (código-fonte do 4.0.0, `src/bin/fish.rs` e `src/env/environment.rs`, lido no ensaio do plano, em 2026-12-02). O fish novo para cada linha veio do ensaio do plano, em 2026-12-02: com a completação já carregada e o `janus` fora do `PATH`, o próprio fish escreve "Unknown command" na saída de erro do processo, e nenhum redirecionamento do `complete -C` pega essa mensagem.
- **Rejeitadas:** um framework como o fishtape, que seria uma dependência para poucas asserções; um teste Go que chama o fish, que faria o `go test ./...` depender do fish ou pular os testes em silêncio; o `commandline -o`, que aceitaria versões anteriores à 4.0, mas está obsoleto e não expande as palavras; conferir o 4.0 só pelo CHANGELOG; rodar o 4.0 com uma pasta pessoal temporária, que ele ignora.

### DE-41 — Na máquina do autor, o fish lê a completação da main pelo fish_complete_path

- **Decisão:** o pacote `terminal` do dotfiles ganha `conf.d/janus.fish`, que acrescenta `~/Projetos/dev/janus/janus/integrations/fish/completions`, a pasta da integração no worktree da `main`, ao começo do `fish_complete_path`, se ela existir (`test -d`). O caminho começa em `$HOME`. O commit no dotfiles segue o padrão de lá e não vai para o remoto sem pedido.
- **Por quê:** é o esquema do neovim, cujo `dir` do lazy.nvim aponta para a `main`, na instalação descrita na seção do `:Janus` em [[bootstrap]]: a completação acompanha a `main`, sem cópia que desatualize quando o contrato mudar. A pasta `completions/` só tem o `janus.fish`, então pode entrar inteira no `fish_complete_path`. Numa máquina sem o repositório, o `test -d` falha e nada muda.
- **Rejeitadas:** uma cópia de `janus.fish` em `completions/` do dotfiles, como a do `keymap.toml` do yazi, que desatualiza; um link simbólico em `completions/` do dotfiles para o arquivo do repositório, que põe um caminho absoluto no dotfiles, de onde os caminhos fixos acabaram de sair; acrescentar a pasta ao fim do `fish_complete_path`, onde uma completação de `janus` de outro pacote passaria à frente.
