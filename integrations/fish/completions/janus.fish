# Completação do janus no fish (DE-38). O fish carrega este arquivo pelo fish_complete_path
# no primeiro Tab depois de janus. Ele oferece os subcomandos, as opções e, em new e show,
# os identificadores de janus list, só onde o janus os aceitaria, e fica em silêncio quando
# o janus list falha (DE-39). Requer o fish 4.0, por causa do commandline -x (DE-40).

# __janus_parse lê as palavras já digitadas depois de janus, sem a que está sob o cursor, e
# imprime, uma por linha:
#   1. o subcomando: list, new ou show; start, se ainda não há palavra; none, se nada mais
#      pode vir: depois de uma opção de janus, de um subcomando desconhecido, do --help ou
#      de um uso incorreto;
#   2. quantas palavras vieram depois do subcomando;
#   3. quantos argumentos posicionais vieram depois dele;
#   4. 1, se o -- já veio, ou 0;
#   5. a opção cujo valor é a palavra sob o cursor, dir ou name, ou none;
#   6. em diante, as opções já usadas, sem os hífens.
# O commandline -x expande as palavras como o fish as passaria ao janus: Empty\ Bash e
# 'Empty Bash' são uma palavra só, e a variável vazia some. O commandline -o, que não
# expande as variáveis, está obsoleto desde o fish 4.0.
function __janus_parse
    set -l words (commandline -xpc)[2..]
    if not set -q words[1]
        printf '%s\n' start 0 0 0 none
        return
    end
    set -l sub $words[1]
    set -l options help
    set -l valued
    set -l max 1
    switch $sub
        case list
            set -a options json
            set max 0
        case new
            set -a options dir name
            set valued dir name
        case show
        case '*'
            printf '%s\n' none 0 0 0 none
            return
    end
    # A leitura segue a do janus (DE-19): --opção valor e --opção=valor em qualquer
    # posição, e o -- encerra as opções.
    set -l rest $words[2..]
    set -l positional 0
    set -l dashdash 0
    set -l pending none
    set -l used
    for word in $rest
        if test $pending != none
            # A palavra é o valor separado de --dir ou --name.
            set pending none
        else if test $dashdash = 1; or not string match -q -- '-*' $word
            set positional (math $positional + 1)
        else if test $word = --
            set dashdash 1
        else
            set -l option (string replace -r -- '^--([^=]*).*' '$1' $word)
            if not string match -q -- '--*' $word; or not contains -- $option $options; or contains -- $option $used
                # -x, opção desconhecida ou repetida (FR-CLI-01).
                set sub none
            else if contains -- $option $valued; and not string match -q -- '*=*' $word
                set pending $option
            end
            set -a used $option
        end
    end
    # Argumento a mais é uso incorreto, e depois do --help nada mais é aceito.
    if test $positional -gt $max; or contains -- help $used
        set sub none
    end
    printf '%s\n' $sub (count $rest) $positional $dashdash $pending $used
end

# __janus_offers SUBCOMANDO [OPÇÃO] diz, pelo código de saída, se o Tab oferece agora a
# OPÇÃO do SUBCOMANDO, sem os hífens, ou o valor dela. Com start e sem opção, diz se
# oferece os subcomandos e as opções de janus, que só vêm antes da primeira palavra.
function __janus_offers --argument-names sub option
    set -l state (__janus_parse)
    test $state[1] = $sub; or return 1
    test $sub = start; and return 0
    # Depois do --, o próprio fish já não oferece opções.
    if test $state[5] != none
        # A palavra sob o cursor é o valor da opção anterior, que o fish completa por ela.
        # Começada por -, não completa nada: senão, as opções sairiam de novo, como valor.
        not string match -q -- '-*' "$(commandline -ct)"
    else if test $option = help
        # --help, só como a única palavra depois do subcomando.
        test $state[2] = 0
    else
        # Cada opção sai uma vez.
        not contains -- $option $state[6..]
    end
end

# __janus_ids imprime os identificadores de janus list quando new ou show ainda esperam o
# identificador. A saída de erro é descartada: na falha, o Tab fica em silêncio, em vez de
# escrever por cima da linha. Antes do --, a palavra começada por - só completa opções, e
# o identificador começado por - fica de fora, porque o janus só o aceita depois do --
# (FR-CLI-02).
function __janus_ids
    set -l state (__janus_parse)
    contains -- $state[1] new show; and test $state[3] = 0; and test $state[5] = none; or return 0
    # Sem o janus no PATH, o fish escreveria "Unknown command" por cima da linha, e o
    # 2>/dev/null não pega esse erro, que é do próprio fish.
    command -q janus; or return 0
    if test $state[4] = 1
        janus list 2>/dev/null
    else if not string match -q -- '-*' "$(commandline -ct)"
        janus list 2>/dev/null | string match -v -- '-*'
    end
    return 0
end

# __janus_dirs imprime as pastas que completam o valor de --dir, nas formas --dir pasta e
# --dir=pasta.
function __janus_dirs
    __fish_complete_directories "$(commandline -ct | string replace -r -- '^--dir=' '')" pasta
end

complete -c janus -f

# Antes da primeira palavra: os subcomandos e as opções de janus. O __preview, interno,
# nunca aparece (DE-12).
complete -c janus -n '__janus_offers start' -a list -d 'lista os modelos'
complete -c janus -n '__janus_offers start' -a new -d 'cria um arquivo a partir de um modelo'
complete -c janus -n '__janus_offers start' -a show -d 'imprime o conteúdo de um modelo'
complete -c janus -n '__janus_offers start' -l hold -d 'depois de um erro, espera um Enter'
complete -c janus -n '__janus_offers start' -l help -d 'mostra a ajuda'
complete -c janus -n '__janus_offers start' -l version -d 'mostra a versão'

# As opções de cada subcomando.
complete -c janus -n '__janus_offers list json' -l json -d 'imprime a lista em JSON'
complete -c janus -n '__janus_offers list help' -l help -d 'mostra a ajuda do list'
complete -c janus -n '__janus_offers new dir' -l dir -x -a '(__janus_dirs)' -d 'pasta onde o arquivo nasce'
complete -c janus -n '__janus_offers new name' -l name -x -d 'nome do arquivo'
complete -c janus -n '__janus_offers new help' -l help -d 'mostra a ajuda do new'
complete -c janus -n '__janus_offers show help' -l help -d 'mostra a ajuda do show'

# Os identificadores, em new e show.
complete -c janus -a '(__janus_ids)'
