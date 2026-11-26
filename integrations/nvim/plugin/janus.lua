-- Registra os comandos :Janus [pasta] e :JanusFill. A lógica mora em lua/janus/init.lua e
-- só é carregada quando um deles roda, para que abrir o neovim não custe nada (NFR-NVIM-03,
-- NFR-NVIM-04).
if vim.g.loaded_janus then
	return
end
vim.g.loaded_janus = true

vim.api.nvim_create_user_command("Janus", function(opts)
	require("janus").run(opts.args)
end, {
	nargs = "?",
	-- Função própria, e não complete = "dir": com "dir", o neovim expande % e ~ antes de
	-- chamar o plugin, e :Janus %:h num buffer sem nome falharia com o E499 (DE-27). Os nomes
	-- saem escapados pelo fnameescape: o neovim só passa à função o trecho depois do último
	-- espaço sem escape, e o expand() da lógica desfaz o escape de qualquer caractere, como
	-- $ e [, que um escape só dos espaços deixaria virar variável e curinga (DE-32, DE-33).
	complete = function(arg_lead)
		return vim.tbl_map(vim.fn.fnameescape, vim.fn.getcompletion(arg_lead, "dir"))
	end,
	desc = "Cria um arquivo a partir de um modelo do Janus",
})

vim.api.nvim_create_user_command("JanusFill", function()
	require("janus").fill()
end, {
	nargs = 0,
	desc = "Preenche o buffer vazio com um modelo do Janus",
})
