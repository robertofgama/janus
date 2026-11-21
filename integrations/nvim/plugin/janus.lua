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
	-- chamar o plugin, e :Janus %:h num buffer sem nome falharia com o E499 (DE-27).
	complete = function(arg_lead)
		return vim.fn.getcompletion(arg_lead, "dir")
	end,
	desc = "Cria um arquivo a partir de um modelo do Janus",
})
