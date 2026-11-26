-- Plugin do Janus para o neovim: :Janus [pasta] escolhe um modelo com vim.ui.select,
-- pergunta o nome com vim.ui.input quando o modelo é ask, cria o arquivo com janus new e o
-- abre; :JanusFill escolhe um modelo do mesmo jeito e põe o conteúdo dele, lido com janus
-- show, no buffer vazio. O plugin só usa o contrato, janus list --json, janus new e janus
-- show: quem conhece a pasta de modelos, o manifesto e as regras de nome é o binário (DE-03,
-- NFR-NVIM-01, NFR-NVIM-04).
local M = {}

-- Todo texto ao usuário fica aqui, como o do binário fica em internal/messages (DE-30).
local text = {
	title = "Janus",
	select_prompt = "Modelo: ",
	name_prompt = "Nome do arquivo: ",
	not_found = "janus não encontrado no PATH. Instale com go install ./cmd/janus, na raiz do repositório do Janus.",
	not_run = "Não foi possível rodar o janus: %s.",
	no_templates = "Nenhum modelo na pasta de modelos.",
	bad_list = "Saída inesperada de janus list --json: %s",
	exit_code = "janus terminou com o código %d.",
	signal = "janus foi interrompido pelo sinal %d.",
	not_opened = "Arquivo criado em %s, mas não foi aberto: %s",
	opened_anyway = "Arquivo criado e aberto em %s, mas um autocomando falhou: %s",
	buf_not_empty = "O buffer não está vazio, e o :JanusFill só preenche um buffer vazio.",
	buf_not_modifiable = "O buffer não pode ser modificado, e o :JanusFill não o preenche.",
	buf_changed = "O buffer mudou durante a escolha do modelo, e o :JanusFill não o preencheu.",
	buf_closed = "O buffer foi fechado durante a escolha do modelo.",
	template_binary = "O modelo %s é binário e não vai para o buffer.",
	template_empty = "O modelo %s está vazio, e o buffer não mudou.",
	not_filled = "O buffer não foi preenchido: %s",
}

local function notify(msg, level)
	vim.notify(msg, level, { title = text.title })
end

-- O erro que o Lua recebe do vim.system e do vim.cmd traz o contexto interno do neovim,
-- como "vim/_core/system:324:" e "nvim_exec2()". Fica só o trecho que casa com pattern: o
-- código do sistema ou o erro do Vim (DE-34).
local function reason(err, pattern)
	return vim.trim(tostring(err):match(pattern) or tostring(err))
end

-- Roda o janus e espera o fim (DE-28): list, new e show levam milissegundos e não leem a
-- entrada padrão. Devolve a saída padrão, ou nil depois de notificar a falha: o executável
-- que não roda, que o vim.system acusa com um erro do Lua, e o janus morto por um sinal
-- (FR-NVIM-07, DE-34), ou um código diferente de 0, com a mensagem que o janus escreveu na
-- saída de erro (FR-NVIM-04). A saída vem crua, sem o text = true: ele troca \r\n por \n em
-- cada pedaço lido do pipe, e o janus só escreve \n; quem troca o \r\n do conteúdo de um
-- modelo é o :JanusFill, uma vez só (DE-36).
local function janus(args)
	local ok, proc = pcall(vim.system, vim.list_extend({ "janus" }, args))
	if not ok then
		local why = reason(proc, "(E%u+: [^(\n]*)")
		notify(why:find("^ENOENT") and text.not_found or text.not_run:format(why), vim.log.levels.ERROR)
		return nil
	end
	local result = proc:wait()
	-- Morto por um sinal, o janus sai com o código 0, e a saída vazia viraria um :edit sem
	-- argumento, que recarregaria o buffer atual em silêncio.
	if result.signal ~= 0 then
		notify(text.signal:format(result.signal), vim.log.levels.ERROR)
		return nil
	end
	if result.code ~= 0 then
		local msg = (result.stderr or ""):gsub("\n$", "")
		notify(msg ~= "" and msg or text.exit_code:format(result.code), vim.log.levels.ERROR)
		return nil
	end
	return result.stdout
end

-- Pasta de destino (FR-NVIM-02): sem argumento, o diretório de trabalho; com argumento, o
-- valor passa por expand(), o que permite :Janus %:h e desfaz o escape da completação, e a
-- expansão vazia, como a de %:h num buffer sem nome, cai no diretório de trabalho. O true
-- desliga o 'wildignore' no expand(): com */build/* nele, build/sub expandiria para vazio,
-- e o arquivo nasceria no diretório de trabalho sem aviso (DE-33). O caminho absoluto não
-- depende do diretório do processo quando há :lcd ou :tcd.
local function destination_dir(arg)
	local dir = arg ~= "" and vim.fn.expand(arg, true) or ""
	if dir == "" then
		dir = vim.fn.getcwd()
	end
	return vim.fn.fnamemodify(dir, ":p")
end

-- Cria o arquivo e o abre. A forma --opção=valor e o -- antes do identificador impedem que
-- uma pasta, um nome ou um identificador começado por - seja lido como opção (NFR-NVIM-01).
local function create(id, dir, name)
	local args = { "new", "--dir=" .. dir }
	if name then
		table.insert(args, "--name=" .. name)
	end
	vim.list_extend(args, { "--", id })
	local out = janus(args)
	if not out then
		return
	end
	-- O janus imprime o caminho seguido de uma quebra de linha, e o :edit interpreta %, # e
	-- |, que podem estar no caminho (FR-NVIM-06, DT-10).
	local path = out:gsub("\n$", "")
	local ok, err = pcall(vim.cmd, "edit " .. vim.fn.fnameescape(path))
	if not ok then
		-- O arquivo existe, e o usuário precisa saber onde. Um autocomando de outro plugin pode
		-- falhar com o buffer já aberto, e aí é só um aviso (FR-NVIM-07, DE-34).
		local why = reason(err, "Vim%b():([^\n]*)")
		if vim.api.nvim_buf_get_name(0) == path then
			notify(text.opened_anyway:format(path, why), vim.log.levels.WARN)
		else
			notify(text.not_opened:format(path, why), vim.log.levels.ERROR)
		end
	end
end

-- Abre o seletor com os modelos de janus list --json e chama on_choice com o escolhido. O
-- :Janus e o :JanusFill oferecem os mesmos modelos, do mesmo jeito (DE-36). Cancelar o
-- seletor não faz nada (FR-NVIM-05).
local function choose(on_choice)
	local out = janus({ "list", "--json" })
	if not out then
		return
	end
	local ok, templates = pcall(vim.json.decode, out)
	if not ok or type(templates) ~= "table" then
		notify(text.bad_list:format(vim.trim(out)), vim.log.levels.ERROR)
		return
	end
	if #templates == 0 then
		notify(text.no_templates, vim.log.levels.WARN)
		return
	end
	vim.ui.select(templates, {
		prompt = text.select_prompt,
		format_item = function(template)
			return template.id
		end,
	}, function(template)
		if template then
			on_choice(template)
		end
	end)
end

-- Entrada do comando :Janus. arg é o texto digitado depois do comando, ou "".
function M.run(arg)
	local dir = destination_dir(arg or "")
	choose(function(template)
		if template.name.mode ~= "ask" then
			create(template.id, dir)
			return
		end
		vim.ui.input({ prompt = text.name_prompt, default = template.name.suggestion }, function(name)
			-- Cancelar o campo não faz nada (FR-NVIM-05). Só nil é cancelamento: o campo vazio
			-- vai ao janus, que julga o nome (DE-30).
			if name == nil then
				return
			end
			create(template.id, dir, name)
		end)
	end)
end

-- Por que o buffer buf não pode receber o modelo, ou nil quando pode (FR-NVIM-09): só o
-- buffer vazio, com uma linha e nenhum caractere, e modificável recebe o modelo, para que o
-- :JanusFill nunca apague o que o usuário escreveu (DE-36).
local function refusal(buf)
	if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_buf_is_loaded(buf) then
		return text.buf_closed
	end
	if vim.api.nvim_buf_line_count(buf) > 1 or vim.api.nvim_buf_get_lines(buf, 0, 1, false)[1] ~= "" then
		return text.buf_not_empty
	end
	if not vim.bo[buf].modifiable then
		return text.buf_not_modifiable
	end
end

-- Entrada do comando :JanusFill: troca o conteúdo do buffer atual, vazio, pelo do modelo
-- escolhido, lido com janus show, sem perguntar nome (DE-36).
function M.fill()
	local buf = vim.api.nvim_get_current_buf()
	-- Antes do seletor, para ninguém escolher um modelo à toa. Ao contrário do código 10
	-- (DE-31), a regra é sobre o neovim, que o plugin conhece.
	local why = refusal(buf)
	if why then
		notify(why, vim.log.levels.WARN)
		return
	end
	choose(function(template)
		local out = janus({ "show", "--", template.id })
		if not out then
			return
		end
		-- Texto com byte nulo não serve como linhas de um buffer, e o modelo vazio não tem o
		-- que pôr nele. A saída inteira é conferida, e não só o começo, como na prévia (DE-37).
		if out:find("\0", 1, true) then
			notify(text.template_binary:format(template.id), vim.log.levels.WARN)
			return
		end
		if out == "" then
			notify(text.template_empty:format(template.id), vim.log.levels.WARN)
			return
		end
		-- O seletor pode ser uma janela flutuante, e o buffer pode ter mudado ou fechado
		-- enquanto ela estava aberta.
		why = refusal(buf)
		if why then
			-- Aqui, um buffer que não está vazio ganhou conteúdo durante a escolha.
			notify(why == text.buf_not_empty and text.buf_changed or why, vim.log.levels.WARN)
			return
		end
		-- A quebra de linha final termina a última linha, e não abre uma linha vazia. O \r\n
		-- vira \n uma vez só, na saída inteira, que a função janus lê crua: o text = true do
		-- vim.system troca por pedaço lido do pipe e partiria um \r\n na divisa entre dois
		-- pedaços. Ao salvar, quem decide o formato é o buffer (DE-36).
		local lines = vim.split((out:gsub("\r\n", "\n"):gsub("\n$", "")), "\n", { plain = true })
		local ok, err = pcall(vim.api.nvim_buf_set_lines, buf, 0, -1, false, lines)
		if not ok then
			notify(text.not_filled:format(vim.trim(tostring(err))), vim.log.levels.ERROR)
		end
	end)
end

return M
