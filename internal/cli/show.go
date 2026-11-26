package cli

import (
	"gitlab.com/rg-dev/janus/internal/messages"
)

// runShow roda `janus show <id>`: imprime o conteúdo do modelo, byte a byte, e nada mais
// (FR-CLI-13). A ordem de verificação é 2, 3, 4, 5, 1 (FR-CLI-15). O conteúdo é lido
// inteiro antes da escrita, para que uma falha de leitura deixe a saída padrão vazia
// (DE-35).
func runShow(args []string, sys System) error {
	p, err := parseArgs("show", args, map[string]bool{"help": false})
	if err != nil {
		return err
	}
	if p.has("help") {
		return printAlone(sys, "show", "--help", args, messages.ShowHelp)
	}
	id, err := idArg("show", p.args)
	if err != nil {
		return err
	}
	cat, err := loadCatalog(sys)
	if err != nil {
		return err
	}
	tpl, err := cat.Find(id)
	if err != nil {
		return err
	}
	content, err := tpl.Content()
	if err != nil {
		return err
	}
	_, err = sys.Stdout.Write(content)
	return err
}
