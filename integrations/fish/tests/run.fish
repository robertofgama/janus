# Testes headless da completação do Janus no fish (DE-40). Rode a partir da raiz do
# repositório:
#
#   fish --no-config integrations/fish/tests/run.fish
#
# O script compila o janus da árvore numa pasta temporária, posta na frente do PATH, e monta
# um pedaço da pasta de modelos de teste da spec, com nomes que o fish precisa escapar, numa
# pasta temporária apontada por XDG_TEMPLATES_DIR. Cada linha é completada com complete -C
# num fish novo, sem configuração, com integrations/fish/completions no começo do
# fish_complete_path: é o único jeito de ver o que o fish escreve na saída de erro do
# processo, como o "Unknown command", que nenhum redirecionamento do complete -C pega. Sai
# com 1 se algum teste falhar, e com 2 se não conseguir montar o ambiente. A pasta
# temporária é apagada na saída.

set -g root (path resolve (status dirname)/../../..)
set -g completions $root/integrations/fish/completions
# O mesmo fish que roda este script, para que o teste no fish 4.0 complete no 4.0.
set -g fish (status fish-path)
set -g tmp (mktemp -d)

function quit --argument-names code
    rm -rf $tmp
    exit $code
end

function fail_setup
    printf '%s\n' $argv >&2
    quit 2
end

# O janus da árvore, e nunca o do ~/go/bin.
set -l build (cd $root; and go build -o $tmp/bin/janus ./cmd/janus 2>&1)
or fail_setup 'go build falhou:' $build
set -gx PATH $tmp/bin $PATH

# Um pedaço da pasta de modelos de teste da spec, com um identificador começado por -, e
# nomes com $, *, aspas, parênteses e ~ no começo, que o fish escapa ao inserir (FR-FISH-06).
set -g templates $tmp/modelos
set -g DASH -x.md
set -g IDS 'Empty Bash' 'direito/01.2. Civ. Contestação.tex' 'info.ai/agents/react.AGENTS.md' \
    'info.ai/ai-memory/default.ai-memory.toml' 'info.dev/react; script; simple.html' \
    'estranhos/$HOME.txt' 'estranhos/a*b.txt' \
    'estranhos/aspas "duplas" e \'retas\'.txt' 'estranhos/(parênteses).txt' '~til.txt'
for id in $IDS $DASH
    mkdir -p (path dirname $templates/$id); and echo modelo >$templates/$id
    or fail_setup "não consegui criar o modelo $id"
end
printf '[names]\n"info.ai/agents/*" = "AGENTS.md"\n' >$templates/.janus.toml
set -gx XDG_TEMPLATES_DIR $templates

# Os testes rodam numa pasta com duas subpastas e um arquivo, para o --dir.
set -g dest $tmp/dest
mkdir -p $dest/outra "$dest/sub a"; and touch $dest/arq.txt; and cd $dest
or fail_setup 'não consegui criar a pasta de trabalho'

set -g count 0
set -g failures 0

# result NOME [DETALHE...]: registra o teste NOME, que passou se não houver DETALHE.
function result --argument-names name
    set -g count (math $count + 1)
    if not set -q argv[2]
        echo "ok    $name"
        return
    end
    set -g failures (math $failures + 1)
    echo "FALHA $name"
    printf '      %s\n' $argv[2..]
end

# complete_line LINHA: o que o Tab oferece em LINHA, uma linha por candidato, com a
# descrição depois da tabulação, num fish novo sem configuração. O comando em $prelude, se
# houver, roda antes, no mesmo fish. A saída de erro do fish vai para $tmp/stderr.
set -g prelude
function complete_line --argument-names line
    $fish --no-config -c "set -g fish_complete_path \$argv[1] \$fish_complete_path
$prelude
complete -C \$argv[2]" $completions $line 2>$tmp/stderr
end

# check NOME LINHA [CANDIDATO...]: confere que o Tab em LINHA oferece exatamente os
# CANDIDATOS, em qualquer ordem e sem as descrições, sem escrever na saída de erro. O
# __preview, interno, nunca pode aparecer (FR-FISH-01).
function check --argument-names name line
    set -l want (string join \n -- $argv[3..] | sort)
    set -l got (complete_line $line | string split -f1 \t | sort)
    set -l details
    if test "$(string join \n -- $want)" != "$(string join \n -- $got)"
        set -a details "linha: $line" "esperado: $(string join ' | ' -- $want)" "obtido: $(string join ' | ' -- $got)"
    end
    if test -s $tmp/stderr
        set -a details "saída de erro em [$line]: $(cat $tmp/stderr)"
    end
    if contains -- __preview $got
        set -a details "o __preview apareceu em [$line]"
    end
    result $name $details
end

# FR-FISH-01: o começo da linha.

set -l raw (complete_line 'janus ')
set -l described (string match -r -- '^(?:list|new|show)\t\S' $raw)
if test (count $raw) = 3 -a (count $described) = 3
    result 'offers the subcommands with a description (FR-FISH-01)'
else
    result 'offers the subcommands with a description (FR-FISH-01)' "obtido: $(string join ' | ' -- $raw)"
end
check 'offers the janus options (FR-FISH-01)' 'janus -' --hold --help --version
check 'offers nothing after --hold (FR-FISH-01)' 'janus --hold '
check 'offers no option after --hold (FR-FISH-01)' 'janus --hold -'
check 'offers no option after --help (FR-FISH-01)' 'janus --help -'
check 'offers no option after --version (FR-FISH-01)' 'janus --version -'

# FR-FISH-04: as opções de cada subcomando.

check 'offers the list options (FR-FISH-04)' 'janus list -' --json --help
check 'offers no option after --json (FR-FISH-04)' 'janus list --json -'
check 'offers the new options left after the id (FR-FISH-04)' 'janus new x -' --dir --name
check 'offers --name after --dir and its value (FR-FISH-04)' 'janus new x --dir p -' --name
check 'offers --name after --dir= (FR-FISH-04)' 'janus new x --dir=p -' --name
check 'offers nothing after --help in new (FR-FISH-04)' 'janus new --help -'
check 'offers no option after an extra word in list (FR-FISH-04)' 'janus list new -'
check 'offers no option after an extra word in new (FR-FISH-04)' 'janus new x y -'
check 'offers nothing after a repeated option (FR-FISH-04)' 'janus new --dir a --dir b -'
check 'offers nothing after an unknown option (FR-FISH-04)' 'janus new --cor x -'
check 'offers the show option (FR-FISH-04)' 'janus show -' --help
check 'offers no option after the show id (FR-FISH-04)' 'janus show x -'
check 'completes only dirs after --dir (FR-FISH-04)' 'janus new x --dir ' outra/ 'sub a/'
check 'completes only dirs after --dir= (FR-FISH-04)' 'janus new x --dir=' --dir=outra/ '--dir=sub a/'
check 'completes nothing after --name (FR-FISH-04)' 'janus new x --name '
check 'offers no option as the --dir value (FR-FISH-04)' 'janus new x --dir -'
check 'offers no option as the --name value (FR-FISH-04)' 'janus new x --name -'

# NFR-FISH-01: o carregamento e a pasta.

set -l loaded ($fish --no-config -c 'set -g fish_complete_path $argv[1] $fish_complete_path
functions -q __janus_parse; and echo antes
complete -C "janus " >/dev/null
functions -q __janus_parse; and echo depois' $completions)
if test "$loaded" = depois
    result 'loads from fish_complete_path on the first Tab (NFR-FISH-01)'
else
    result 'loads from fish_complete_path on the first Tab (NFR-FISH-01)' "obtido: $loaded"
end
set -l files $completions/* $completions/.*
set files (path basename $files)
if test "$files" = janus.fish
    result 'keeps only janus.fish in the completions dir (NFR-FISH-01)'
else
    result 'keeps only janus.fish in the completions dir (NFR-FISH-01)' "obtido: $files"
end

echo "$count testes, $failures falhas"
test $failures = 0; and quit 0; or quit 1
