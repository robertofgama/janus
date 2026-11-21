-- Registra o comando :Janus [pasta]. A lógica mora em lua/janus/init.lua e só é carregada
-- quando o comando roda, para que abrir o neovim não custe nada (NFR-NVIM-03).
if vim.g.loaded_janus then
	return
end
vim.g.loaded_janus = true

vim.api.nvim_create_user_command("Janus", function(opts)
	require("janus").run(opts.args)
end, {
	nargs = "?",
	-- Função própria, e não complete = "dir": com "dir", o neovim expande % e ~ antes de
	-- chamar o plugin, e :Janus %:h num buffer sem nome falharia com o E499 (DE-27). Os
	-- espaços saem escapados, como no :cd, porque o neovim só passa à função o trecho depois
	-- do último espaço sem escape; o expand() da lógica desfaz o escape (DE-32).
	complete = function(arg_lead)
		return vim.tbl_map(function(dir)
			return (dir:gsub(" ", "\\ "))
		end, vim.fn.getcompletion(arg_lead, "dir"))
	end,
	desc = "Cria um arquivo a partir de um modelo do Janus",
})
