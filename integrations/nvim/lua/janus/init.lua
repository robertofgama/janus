-- Plugin do Janus para o neovim: :Janus [pasta] escolhe um modelo com vim.ui.select,
-- pergunta o nome com vim.ui.input quando o modelo é ask, cria o arquivo com janus new e o
-- abre. O plugin só usa o contrato, janus list --json e janus new: quem conhece a pasta de
-- modelos, o manifesto e as regras de nome é o binário (DE-03, NFR-NVIM-01).
local M = {}

-- Todo texto ao usuário fica aqui, como o do binário fica em internal/messages (DE-30).
local text = {
	title = "Janus",
	select_prompt = "Modelo: ",
	name_prompt = "Nome do arquivo: ",
	not_found = "janus não encontrado no PATH. Instale com go install ./cmd/janus, na raiz do repositório do Janus.",
	no_templates = "Nenhum modelo na pasta de modelos.",
	bad_list = "Saída inesperada de janus list --json: %s",
	exit_code = "janus terminou com o código %d.",
	not_opened = "Arquivo criado em %s, mas não foi aberto: %s",
}

local function notify(msg, level)
	vim.notify(msg, level, { title = text.title })
end

-- Roda o janus e espera o fim (DE-28): list e new levam milissegundos e não leem a entrada
-- padrão. Devolve a saída padrão, ou nil depois de notificar a falha: o executável ausente,
-- que o vim.system acusa com um erro do Lua (FR-NVIM-07), ou um código diferente de 0, com a
-- mensagem que o janus escreveu na saída de erro (FR-NVIM-04).
local function janus(args)
	local ok, proc = pcall(vim.system, vim.list_extend({ "janus" }, args), { text = true })
	if not ok then
		notify(text.not_found, vim.log.levels.ERROR)
		return nil
	end
	local result = proc:wait()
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
		-- O arquivo existe, e o usuário precisa saber onde (FR-NVIM-07).
		notify(text.not_opened:format(path, err), vim.log.levels.ERROR)
	end
end

-- Entrada do comando :Janus. arg é o texto digitado depois do comando, ou "".
function M.run(arg)
	local dir = destination_dir(arg or "")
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
		-- Cancelar o seletor ou o campo de nome não faz nada (FR-NVIM-05).
		if not template then
			return
		end
		if template.name.mode ~= "ask" then
			create(template.id, dir)
			return
		end
		vim.ui.input({ prompt = text.name_prompt, default = template.name.suggestion }, function(name)
			-- Só nil é cancelamento: o campo vazio vai ao janus, que julga o nome (DE-30).
			if name == nil then
				return
			end
			create(template.id, dir, name)
		end)
	end)
end

return M
