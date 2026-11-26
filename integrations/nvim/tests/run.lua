-- Testes headless do plugin do Janus para o neovim (DE-29). Rode a partir da raiz do
-- repositório:
--
--   nvim --clean --headless -l integrations/nvim/tests/run.lua
--
-- O script compila o janus da árvore numa pasta temporária, posta na frente do PATH, monta
-- um pedaço da pasta de modelos de teste da spec numa pasta temporária apontada por
-- XDG_TEMPLATES_DIR e troca vim.ui.select, vim.ui.input e vim.notify por substitutos que
-- gravam o que recebem e respondem na hora. Sai com 1 se algum teste falhar, e com 2 se não
-- conseguir montar o ambiente. Tudo o que o script cria fica na pasta temporária do neovim.

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h:h:h")
local tmp = vim.fn.tempname()

-- Sai pelo :cquit, que apaga a pasta temporária do neovim. O os.exit a deixaria para trás,
-- com o janus compilado dentro.
local function quit(code)
	vim.cmd.cquit({ count = code })
end

local function fail_setup(msg)
	io.stderr:write(msg, "\n")
	quit(2)
end

local function write(path, content, perm)
	vim.fn.mkdir(vim.fn.fnamemodify(path, ":h"), "p")
	local f = assert(io.open(path, "wb"))
	f:write(content)
	f:close()
	if perm then
		vim.fn.setfperm(path, perm)
	end
end

local function read(path)
	local f = io.open(path, "rb")
	if not f then
		return nil
	end
	local content = f:read("*a")
	f:close()
	return content
end

-- print, no modo -l, só quebra a linha antes da mensagem seguinte; a última ficaria colada
-- no prompt do shell.
local function say(line)
	io.stdout:write(line, "\n")
end

local function ls(dir)
	local names = vim.fn.readdir(dir)
	table.sort(names)
	return names
end

-- As linhas do buffer atual.
local function buffer()
	return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end

-- O janus da árvore, e nunca o do ~/go/bin. Sem o go no PATH, o vim.system lança um erro do
-- Lua, que sem o pcall sairia como falha de teste (1), e não como falha do ambiente (2).
local bin = tmp .. "/bin"
local built, build = pcall(function()
	return vim.system({ "go", "build", "-o", bin .. "/janus", "./cmd/janus" }, { cwd = root, text = true }):wait()
end)
if not built or build.code ~= 0 then
	fail_setup("go build falhou:\n" .. (built and build.stderr or tostring(build)))
end
vim.env.PATH = bin .. ":" .. vim.env.PATH

-- Um pedaço da pasta de modelos de teste da spec: um modelo fixed, um ask e um identificador
-- começado por -, que confere o -- antes do identificador (NFR-NVIM-01).
local templates = tmp .. "/modelos"
write(templates .. "/.janus.toml", '[names]\n"info.ai/agents/*" = "AGENTS.md"\n')
write(templates .. "/info.ai/agents/react.AGENTS.md", "# AGENTS do react\n")
write(templates .. "/direito/01.2. Civ. Contestação.tex", "\\documentclass{article}\n")
write(templates .. "/-traço.txt", "traço\n")
-- Os modelos do :JanusFill: um binário, um com \r\n, um com linhas vazias no meio e no fim,
-- um sem a quebra de linha final e um vazio (FR-NVIM-08, FR-NVIM-10).
write(templates .. "/fill/binário.bin", "PK\3\4\0\0fatiar")
write(templates .. "/fill/crlf.txt", "linha 1\r\nlinha 2\r\n")
write(templates .. "/fill/linhas.txt", "um\n\ntrês\n\n")
write(templates .. "/fill/sem-quebra.txt", "linha 1\nlinha 2")
write(templates .. "/fill/vazio", "")
vim.env.XDG_TEMPLATES_DIR = templates

-- Substitutos. answers diz o que responder: answers.select é o id a escolher, e nil cancela;
-- answers.input é o texto confirmado, e nil cancela. answers.meanwhile, quando existe, roda
-- antes da resposta do seletor, como o que o usuário faria com o seletor aberto. calls grava
-- o que eles receberam.
local calls, answers

vim.ui.select = function(items, opts, on_choice)
	calls.select = { ids = vim.tbl_map(opts.format_item, items), prompt = opts.prompt }
	if answers.meanwhile then
		answers.meanwhile()
	end
	for i, item in ipairs(items) do
		if opts.format_item(item) == answers.select then
			return on_choice(item, i)
		end
	end
	on_choice(nil, nil)
end

vim.ui.input = function(opts, on_confirm)
	calls.input = { prompt = opts.prompt, default = opts.default }
	on_confirm(answers.input)
end

vim.notify = function(msg, level, opts)
	table.insert(calls.notify, { msg = msg, level = level, title = opts and opts.title })
end

local function eq(want, got, what)
	if not vim.deep_equal(want, got) then
		error(("%s: esperado %s, obtido %s"):format(what, vim.inspect(want), vim.inspect(got)), 2)
	end
end

-- Confere que houve uma única notificação, no nível dado, sem quebra de linha no fim e
-- citando cada trecho dado.
local function notified(level, ...)
	eq(1, #calls.notify, "número de notificações " .. vim.inspect(calls.notify))
	local n = calls.notify[1]
	eq(level, n.level, "nível da notificação " .. vim.inspect(n.msg))
	eq("Janus", n.title, "título da notificação")
	if n.msg:find("\n$") then
		error(("a notificação %q termina com quebra de linha"):format(n.msg), 2)
	end
	for _, excerpt in ipairs({ ... }) do
		if not n.msg:find(excerpt, 1, true) then
			error(("a notificação %q não cita %q"):format(n.msg, excerpt), 2)
		end
	end
end

local ERROR, WARN = vim.log.levels.ERROR, vim.log.levels.WARN
local FIXED, ASK, DASH = "info.ai/agents/react.AGENTS.md", "direito/01.2. Civ. Contestação.tex", "-traço.txt"
local BINARY, CRLF, LINES, NOEOL, EMPTY =
	"fill/binário.bin", "fill/crlf.txt", "fill/linhas.txt", "fill/sem-quebra.txt", "fill/vazio"
-- Os identificadores que o seletor recebe, na ordem da listagem.
local IDS = { DASH, ASK, BINARY, CRLF, LINES, NOEOL, EMPTY, FIXED }

-- Cada teste roda numa pasta de destino vazia, que é também o diretório de trabalho, sem
-- buffers, com o ambiente e as opções do começo, e com o grupo de autocomandos janus-test
-- vazio.
local failures, count = 0, 0
local env = { PATH = vim.env.PATH, XDG_TEMPLATES_DIR = vim.env.XDG_TEMPLATES_DIR }

local function test(name, fn)
	count = count + 1
	calls, answers = { notify = {} }, {}
	vim.cmd("silent! %bwipeout!")
	vim.o.hidden, vim.o.wildignore = true, ""
	vim.api.nvim_create_augroup("janus-test", { clear = true })
	local dest = ("%s/dest-%d"):format(tmp, count)
	vim.fn.mkdir(dest, "p")
	vim.fn.chdir(dest)
	local ok, err = pcall(fn, dest)
	vim.env.PATH, vim.env.XDG_TEMPLATES_DIR = env.PATH, env.XDG_TEMPLATES_DIR
	if ok then
		say("ok    " .. name)
	else
		failures = failures + 1
		say("FALHA " .. name .. "\n      " .. tostring(err))
	end
end

-- O plugin entra como entraria pelo lazy.nvim: pelo runtimepath. O estado logo depois de
-- carregá-lo fica guardado, porque qualquer :Janus de um teste carrega a lógica.
vim.opt.runtimepath:prepend(root .. "/integrations/nvim")
vim.cmd.runtime("plugin/janus.lua")
local logic_loaded_with_plugin = package.loaded.janus ~= nil

test("registers :Janus without loading the logic (NFR-NVIM-03)", function()
	eq(2, vim.fn.exists(":Janus"), "exists(':Janus')")
	eq(false, logic_loaded_with_plugin, "lógica carregada junto com o plugin")
end)

test("completes only dir names (FR-NVIM-02)", function(dest)
	vim.fn.mkdir(dest .. "/pasta-a", "p")
	vim.fn.mkdir(dest .. "/nova pasta/sub dir", "p")
	vim.fn.mkdir(dest .. "/a$b", "p")
	write(dest .. "/arquivo.txt", "")
	eq({ "a\\$b/", "nova\\ pasta/", "pasta-a/" }, vim.fn.getcompletion("Janus ", "cmdline"), "completação")
	eq({ "pasta-a/" }, vim.fn.getcompletion("Janus pa", "cmdline"), "completação com prefixo")
	-- O neovim só passa à função o trecho depois do último espaço sem escape (DE-32).
	local inside = vim.fn.getcompletion("Janus nova\\ pasta/", "cmdline")
	eq({ "nova\\ pasta/sub\\ dir/" }, inside, "completação dentro da pasta com espaço")
end)

test("creates a fixed template in the working dir and opens it (FR-NVIM-01)", function(dest)
	answers.select = FIXED
	vim.cmd("Janus")
	eq(IDS, calls.select.ids, "ids no seletor")
	eq("Modelo: ", calls.select.prompt, "título do seletor")
	eq(nil, calls.input, "campo de nome")
	eq({ "AGENTS.md" }, ls(dest), "pasta de destino")
	eq(read(templates .. "/" .. FIXED), read(dest .. "/AGENTS.md"), "conteúdo")
	eq(dest .. "/AGENTS.md", vim.api.nvim_buf_get_name(0), "buffer aberto")
	eq({}, calls.notify, "notificações")
end)

test("asks the name of an ask template with the suggestion (FR-NVIM-03)", function(dest)
	answers.select, answers.input = ASK, "Fulano"
	vim.cmd("Janus")
	eq({ prompt = "Nome do arquivo: ", default = "01.2. Civ. Contestação.tex" }, calls.input, "campo de nome")
	eq({ "Fulano.tex" }, ls(dest), "pasta de destino")
	eq(dest .. "/Fulano.tex", vim.api.nvim_buf_get_name(0), "buffer aberto")
	eq({}, calls.notify, "notificações")
end)

test("creates in the dir of the current file with %:h (FR-NVIM-02)", function(dest)
	vim.fn.mkdir(dest .. "/sub", "p")
	vim.cmd.edit("sub/arq.txt")
	answers.select = FIXED
	vim.cmd("Janus %:h")
	eq({ "AGENTS.md" }, ls(dest .. "/sub"), "subpasta")
	eq(dest .. "/sub/AGENTS.md", vim.api.nvim_buf_get_name(0), "buffer aberto")
end)

test("falls back to the working dir when %:h expands to nothing (FR-NVIM-02)", function(dest)
	answers.select = FIXED
	vim.cmd("Janus %:h")
	eq({ "AGENTS.md" }, ls(dest), "pasta de destino")
	eq({}, calls.notify, "notificações")
end)

test("accepts a dir with spaces as the argument, escaped or not (FR-NVIM-02, DE-32)", function(dest)
	vim.fn.mkdir(dest .. "/nova pasta", "p")
	vim.fn.mkdir(dest .. "/outra pasta", "p")
	answers.select = FIXED
	vim.cmd("Janus nova pasta")
	vim.cmd("Janus outra\\ pasta")
	eq({ "AGENTS.md" }, ls(dest .. "/nova pasta"), "pasta com espaço")
	eq({ "AGENTS.md" }, ls(dest .. "/outra pasta"), "pasta com espaço escapado")
end)

test("creates in the dirs the completion offers, special characters included (FR-NVIM-02, DE-33)", function(dest)
	vim.fn.mkdir(dest .. "/a$b", "p")
	vim.fn.mkdir(dest .. "/pasta[1]", "p")
	vim.fn.mkdir(dest .. "/pasta1", "p")
	answers.select = FIXED
	local offered = vim.fn.getcompletion("Janus ", "cmdline")
	eq({ "a\\$b/", "pasta1/", "pasta\\[1]/" }, offered, "completação")
	for _, dir in ipairs(offered) do
		vim.cmd("Janus " .. dir)
	end
	eq({ "AGENTS.md" }, ls(dest .. "/a$b"), "pasta com $")
	eq({ "AGENTS.md" }, ls(dest .. "/pasta[1]"), "pasta com [")
	eq({ "AGENTS.md" }, ls(dest .. "/pasta1"), "pasta1")
	eq({}, calls.notify, "notificações")
end)

test("ignores 'wildignore' when expanding the argument (FR-NVIM-02, DE-33)", function(dest)
	vim.fn.mkdir(dest .. "/build/sub", "p")
	vim.o.wildignore = "*/build/*,build"
	answers.select = FIXED
	vim.cmd("Janus build/sub")
	eq({ "AGENTS.md" }, ls(dest .. "/build/sub"), "pasta casada pelo wildignore")
	eq({ "build" }, ls(dest), "diretório de trabalho")
end)

test("escapes the created path before :edit (FR-NVIM-06, DT-10)", function(dest)
	local dir = dest .. "/a%b#c|d e"
	vim.fn.mkdir(dir, "p")
	vim.fn.chdir(dir)
	answers.select = FIXED
	vim.cmd("Janus")
	eq(dir .. "/AGENTS.md", vim.api.nvim_buf_get_name(0), "buffer aberto")
	eq({}, calls.notify, "notificações")
end)

test("passes a dash-prefixed id after -- (NFR-NVIM-01)", function(dest)
	answers.select, answers.input = DASH, "-nome"
	vim.cmd("Janus")
	eq("-traço.txt", calls.input.default, "sugestão")
	eq({ "-nome.txt" }, ls(dest), "pasta de destino")
end)

test("does nothing when the selector is cancelled (FR-NVIM-05)", function(dest)
	vim.cmd("Janus")
	eq(nil, calls.input, "campo de nome")
	eq({}, ls(dest), "pasta de destino")
	eq("", vim.api.nvim_buf_get_name(0), "buffer atual")
	eq({}, calls.notify, "notificações")
end)

test("does nothing when the name prompt is cancelled (FR-NVIM-05)", function(dest)
	answers.select = ASK
	vim.cmd("Janus")
	eq({}, ls(dest), "pasta de destino")
	eq("", vim.api.nvim_buf_get_name(0), "buffer atual")
	eq({}, calls.notify, "notificações")
end)

test("notifies the janus error when the destination exists (FR-NVIM-04)", function(dest)
	write(dest .. "/AGENTS.md", "existente\n")
	answers.select = FIXED
	vim.cmd("Janus")
	notified(ERROR, dest .. "/AGENTS.md")
	eq("existente\n", read(dest .. "/AGENTS.md"), "arquivo existente")
	eq("", vim.api.nvim_buf_get_name(0), "buffer atual")
end)

test("notifies the manifest error without opening the selector (FR-NVIM-04)", function()
	local invalid = tmp .. "/modelos-invalido"
	write(invalid .. "/.janus.toml", "[outra]\n")
	write(invalid .. "/Empty File", "")
	vim.env.XDG_TEMPLATES_DIR = invalid
	vim.cmd("Janus")
	notified(ERROR, "outra")
	eq(nil, calls.select, "seletor")
end)

test("notifies the invalid name when the field is confirmed empty (FR-NVIM-04)", function(dest)
	answers.select, answers.input = ASK, ""
	vim.cmd("Janus")
	notified(ERROR, '""')
	eq({}, ls(dest), "pasta de destino")
end)

test("notifies code 10 only after the selector (FR-NVIM-04, DE-31)", function(dest)
	answers.select = FIXED
	vim.cmd("Janus nao-existe")
	eq(IDS, calls.select.ids, "ids no seletor")
	notified(ERROR, dest .. "/nao-existe")
end)

test("notifies the exit code when janus fails without a message (FR-NVIM-04)", function()
	local fake = tmp .. "/janus-mudo"
	write(fake .. "/janus", "#!/bin/sh\nexit 42\n", "rwxr-xr-x")
	vim.env.PATH = fake .. ":" .. vim.env.PATH
	vim.cmd("Janus")
	notified(ERROR, "42")
	eq(nil, calls.select, "seletor")
end)

test("notifies when janus is killed by a signal (FR-NVIM-07, DE-34)", function()
	local fake = tmp .. "/janus-morto"
	write(fake .. "/janus", "#!/bin/sh\nkill -9 $$\n", "rwxr-xr-x")
	vim.env.PATH = fake .. ":" .. vim.env.PATH
	vim.cmd("Janus")
	notified(ERROR, "9")
	eq(nil, calls.select, "seletor")
end)

test("notifies when janus is not in the PATH (FR-NVIM-07)", function()
	local empty = tmp .. "/sem-janus"
	vim.fn.mkdir(empty, "p")
	vim.env.PATH = empty
	vim.cmd("Janus")
	notified(ERROR, "PATH")
	eq(nil, calls.select, "seletor")
end)

test("notifies the reason when janus cannot run (FR-NVIM-07, DE-34)", function()
	local fake = tmp .. "/janus-sem-permissao"
	write(fake .. "/janus", "#!/bin/sh\n", "rw-r--r--")
	vim.env.PATH = fake
	vim.cmd("Janus")
	notified(ERROR, "EACCES")
	eq(nil, calls.select, "seletor")
end)

test("warns and skips the selector when there are no templates (FR-NVIM-07)", function()
	local empty = tmp .. "/modelos-vazio"
	vim.fn.mkdir(empty, "p")
	vim.env.XDG_TEMPLATES_DIR = empty
	vim.cmd("Janus")
	notified(WARN, "modelo")
	eq(nil, calls.select, "seletor")
end)

test("notifies an error when list --json is not JSON (FR-NVIM-07)", function()
	local fake = tmp .. "/janus-falso"
	write(fake .. "/janus", "#!/bin/sh\necho 'isto não é JSON'\n", "rwxr-xr-x")
	vim.env.PATH = fake .. ":" .. vim.env.PATH
	vim.cmd("Janus")
	notified(ERROR, "isto não é JSON")
	eq(nil, calls.select, "seletor")
end)

test("notifies the created path when :edit fails (FR-NVIM-07)", function(dest)
	vim.o.hidden = false
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "texto não salvo" })
	answers.select = FIXED
	vim.cmd("Janus")
	notified(ERROR, dest .. "/AGENTS.md", "E37")
	eq(nil, calls.notify[1].msg:find("nvim_exec2", 1, true), "contexto interno na notificação")
	eq({ "AGENTS.md" }, ls(dest), "pasta de destino")
	eq("", vim.api.nvim_buf_get_name(0), "buffer atual")
end)

test("warns when an autocommand fails after opening the file (FR-NVIM-07, DE-34)", function(dest)
	vim.api.nvim_create_autocmd("BufEnter", {
		group = "janus-test",
		pattern = "AGENTS.md",
		command = "echoerr 'falha-do-autocomando'",
	})
	answers.select = FIXED
	vim.cmd("Janus")
	notified(WARN, dest .. "/AGENTS.md", "falha-do-autocomando")
	eq(dest .. "/AGENTS.md", vim.api.nvim_buf_get_name(0), "buffer aberto")
end)

test("registers :JanusFill without loading the logic (NFR-NVIM-04)", function()
	eq(2, vim.fn.exists(":JanusFill"), "exists(':JanusFill')")
	eq(false, logic_loaded_with_plugin, "lógica carregada junto com o plugin")
end)

test("fills the empty buffer with the chosen template, without asking the name (FR-NVIM-08)", function(dest)
	answers.select = FIXED
	vim.cmd("JanusFill")
	eq(IDS, calls.select.ids, "ids no seletor")
	eq("Modelo: ", calls.select.prompt, "título do seletor")
	eq(nil, calls.input, "campo de nome")
	eq({ "# AGENTS do react" }, buffer(), "buffer")
	eq({ 1, 0 }, vim.api.nvim_win_get_cursor(0), "cursor")
	eq(true, vim.bo.modified, "buffer modificado")
	eq("", vim.bo.filetype, "filetype")
	eq({}, ls(dest), "pasta de destino")
	eq({}, calls.notify, "notificações")
end)

test("fills with an ask template without the name prompt (FR-NVIM-08)", function()
	answers.select = ASK
	vim.cmd("JanusFill")
	eq(nil, calls.input, "campo de nome")
	eq({ "\\documentclass{article}" }, buffer(), "buffer")
	eq({}, calls.notify, "notificações")
end)

test("drops only the final line break and undoes in one step (FR-NVIM-08)", function()
	answers.select = LINES
	vim.cmd("JanusFill")
	eq({ "um", "", "três", "" }, buffer(), "modelo com linhas vazias")
	eq({ 1, 0 }, vim.api.nvim_win_get_cursor(0), "cursor")
	vim.cmd("silent undo")
	eq({ "" }, buffer(), "buffer depois de um undo")
	eq(false, vim.bo.modified, "buffer modificado depois de um undo")
	vim.cmd("enew")
	answers.select = NOEOL
	vim.cmd("JanusFill")
	eq({ "linha 1", "linha 2" }, buffer(), "modelo sem quebra de linha final")
end)

test("turns \\r\\n into lines without \\r (FR-NVIM-08)", function()
	answers.select = CRLF
	vim.cmd("JanusFill")
	eq({ "linha 1", "linha 2" }, buffer(), "buffer")
end)

test("drops every \\r of a \\r\\n output larger than one read of the pipe (FR-NVIM-08)", function()
	-- O vim.system lê a saída em pedaços de 64 KiB, e o text = true, que o plugin não usa,
	-- trocaria \r\n por \n em cada pedaço: com o \r no último byte de um pedaço, o \n fica no
	-- seguinte. A pasta de modelos é própria, para não mudar a lista do seletor dos outros
	-- testes.
	local big = tmp .. "/modelos-crlf-grande"
	write(big .. "/grande.txt", "a" .. string.rep(string.rep("a", 4094) .. "\r\n", 32))
	vim.env.XDG_TEMPLATES_DIR = big
	answers.select = "grande.txt"
	vim.cmd("JanusFill")
	local lines = buffer()
	eq(32, #lines, "número de linhas")
	for i, line in ipairs(lines) do
		if line:find("\r", 1, true) then
			error(("a linha %d termina com \\r"):format(i))
		end
	end
end)

test("keeps a lone \\r before \\r\\n, as :edit does (FR-NVIM-08)", function()
	-- A troca de \r\n por \n acontece uma vez só: repetida, x\r\r\n viraria x, e não x\r.
	local double = tmp .. "/modelos-crlf-duplo"
	write(double .. "/duplo.txt", "x\r\r\ny\r\n")
	vim.env.XDG_TEMPLATES_DIR = double
	answers.select = "duplo.txt"
	vim.cmd("JanusFill")
	eq({ "x\r", "y" }, buffer(), "buffer")
end)

test("fills with a dash-prefixed id after -- (NFR-NVIM-04)", function()
	answers.select = DASH
	vim.cmd("JanusFill")
	eq({ "traço" }, buffer(), "buffer")
	eq({}, calls.notify, "notificações")
end)

test("warns and skips the selector when the buffer has content (FR-NVIM-09)", function()
	for _, content in ipairs({ { "x" }, { " " }, { "", "x" } }) do
		calls.notify = {}
		vim.api.nvim_buf_set_lines(0, 0, -1, false, content)
		vim.cmd("JanusFill")
		notified(WARN, "vazio", ":JanusFill")
		eq(nil, calls.select, "seletor")
		eq(content, buffer(), "buffer")
	end
end)

test("warns and skips the selector when the buffer is not modifiable (FR-NVIM-09)", function()
	vim.bo.modifiable = false
	vim.cmd("JanusFill")
	notified(WARN, "modificado", ":JanusFill")
	eq(nil, calls.select, "seletor")
end)

test("warns and keeps what was written during the selection (FR-NVIM-09)", function()
	answers.select = FIXED
	answers.meanwhile = function()
		vim.api.nvim_buf_set_lines(0, 0, -1, false, { "escrito durante a escolha" })
	end
	vim.cmd("JanusFill")
	notified(WARN, "mudou")
	eq({ "escrito durante a escolha" }, buffer(), "buffer")
end)

test("warns when the buffer is closed during the selection (FR-NVIM-09)", function(dest)
	-- O :edit e o :enew reaproveitam o buffer vazio sem nome. Com outro.txt aberto antes, o
	-- :enew cria o buffer do :JanusFill, e o :bwipeout o apaga e põe outro.txt no lugar.
	vim.cmd.edit("outro.txt")
	vim.cmd.enew()
	answers.select = FIXED
	answers.meanwhile = function()
		vim.cmd("bwipeout!")
	end
	vim.cmd("JanusFill")
	notified(WARN, "fechado")
	eq(dest .. "/outro.txt", vim.api.nvim_buf_get_name(0), "buffer atual")
	eq({ "" }, buffer(), "buffer atual")
end)

test("warns when the buffer is unloaded during the selection (FR-NVIM-09)", function()
	-- O :bdelete deixa o buffer na lista, mas descarregado: para o :JanusFill, ele também foi
	-- fechado. Com outro.txt aberto antes, o :enew cria o buffer do :JanusFill.
	vim.cmd.edit("outro.txt")
	vim.cmd.enew()
	answers.select = FIXED
	answers.meanwhile = function()
		vim.cmd("bdelete!")
	end
	vim.cmd("JanusFill")
	notified(WARN, "fechado")
end)

test("warns and keeps the buffer empty for a binary template (FR-NVIM-10)", function()
	answers.select = BINARY
	vim.cmd("JanusFill")
	notified(WARN, BINARY)
	eq({ "" }, buffer(), "buffer")
	eq(false, vim.bo.modified, "buffer modificado")
end)

test("warns for a null byte past the first 8000 bytes (FR-NVIM-10)", function()
	-- A prévia só olha os primeiros 8000 bytes; o :JanusFill olha a saída inteira (DE-37). A
	-- pasta de modelos é própria, para não mudar a lista do seletor dos outros testes.
	local late = tmp .. "/modelos-nulo-tarde"
	write(late .. "/tarde.bin", string.rep("a", 9000) .. "\0")
	vim.env.XDG_TEMPLATES_DIR = late
	answers.select = "tarde.bin"
	vim.cmd("JanusFill")
	notified(WARN, "tarde.bin")
	eq({ "" }, buffer(), "buffer")
end)

test("warns and keeps the buffer empty for an empty template (FR-NVIM-10)", function()
	answers.select = EMPTY
	vim.cmd("JanusFill")
	notified(WARN, EMPTY)
	eq({ "" }, buffer(), "buffer")
	eq(false, vim.bo.modified, "buffer modificado")
end)

test("does nothing when the selector of :JanusFill is cancelled (FR-NVIM-11)", function()
	vim.cmd("JanusFill")
	eq({ "" }, buffer(), "buffer")
	eq(false, vim.bo.modified, "buffer modificado")
	eq({}, calls.notify, "notificações")
end)

test("notifies the manifest error of :JanusFill without opening the selector (FR-NVIM-11)", function()
	local invalid = tmp .. "/modelos-invalido-fill"
	write(invalid .. "/.janus.toml", "[outra]\n")
	write(invalid .. "/Empty File", "")
	vim.env.XDG_TEMPLATES_DIR = invalid
	vim.cmd("JanusFill")
	notified(ERROR, "outra")
	eq(nil, calls.select, "seletor")
end)

test("notifies the janus show error and keeps the buffer empty (FR-NVIM-11)", function()
	local gone = tmp .. "/modelos-apagado"
	write(gone .. "/sumiu.txt", "conteúdo\n")
	vim.env.XDG_TEMPLATES_DIR = gone
	answers.select = "sumiu.txt"
	answers.meanwhile = function()
		os.remove(gone .. "/sumiu.txt")
	end
	vim.cmd("JanusFill")
	notified(ERROR, "sumiu.txt")
	eq({ "" }, buffer(), "buffer")
end)

test("notifies when janus is not in the PATH for :JanusFill (FR-NVIM-11)", function()
	local empty = tmp .. "/sem-janus-fill"
	vim.fn.mkdir(empty, "p")
	vim.env.PATH = empty
	vim.cmd("JanusFill")
	notified(ERROR, "PATH")
	eq(nil, calls.select, "seletor")
end)

test("notifies the reason when the buffer cannot be filled (FR-NVIM-11)", function()
	local set_lines = vim.api.nvim_buf_set_lines
	vim.api.nvim_buf_set_lines = function()
		error("falha-do-set-lines", 0)
	end
	answers.select = FIXED
	local ok, err = pcall(vim.cmd, "JanusFill")
	vim.api.nvim_buf_set_lines = set_lines
	assert(ok, err)
	notified(ERROR, "falha-do-set-lines")
	eq({ "" }, buffer(), "buffer")
end)

say(("%d testes, %d falhas"):format(count, failures))
quit(failures > 0 and 1 or 0)
