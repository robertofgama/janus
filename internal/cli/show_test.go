package cli

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"

	"gitlab.com/rg-dev/janus/internal/interactive"
	"gitlab.com/rg-dev/janus/internal/testfixture"
)

// failingWriter simula uma saída padrão que não aceita escrita, como um disco cheio.
type failingWriter struct{}

func (failingWriter) Write([]byte) (int, error) { return 0, errors.New("disco cheio") }

func TestShow(t *testing.T) {
	const react = "info.ai/agents/react.AGENTS.md"

	t.Run("prints only the content of the template (FR-CLI-13)", func(t *testing.T) {
		templates, dest := setup(t)
		r := run(t, "show", react)
		if want := testfixture.Read(t, filepath.Join(templates, react)); r.code != 0 || r.stdout != want || r.stderr != "" {
			t.Errorf("got %+v, want stdout %q", r, want)
		}
		wantEmpty(t, dest)
	})

	t.Run("prints nothing for an empty template and the bytes of a binary (FR-CLI-13)", func(t *testing.T) {
		setup(t)
		if r := run(t, "show", "Empty File"); r.code != 0 || r.stdout != "" || r.stderr != "" {
			t.Errorf("Empty File: got %+v", r)
		}
		if r := run(t, "show", "3d/fatiar.3mf"); r.code != 0 || r.stdout != testfixture.Binary || r.stderr != "" {
			t.Errorf("3d/fatiar.3mf: got %+v", r)
		}
	})

	t.Run("takes a dash-prefixed id after -- (FR-CLI-13)", func(t *testing.T) {
		templates, _ := setup(t)
		testfixture.Write(t, templates, "-x.md", "traço\n", 0o644)
		if r := run(t, "show", "--", "-x.md"); r.code != 0 || r.stdout != "traço\n" {
			t.Errorf("got %+v", r)
		}
	})

	t.Run("does not need fzf nor bat (FR-CLI-13)", func(t *testing.T) {
		templates, _ := setup(t)
		t.Setenv("PATH", t.TempDir())
		if r := run(t, "show", react); r.code != 0 || r.stdout != testfixture.Read(t, filepath.Join(templates, react)) {
			t.Errorf("got %+v", r)
		}
	})

	t.Run("rejects what the contract does not accept (FR-CLI-14)", func(t *testing.T) {
		templates, _ := setup(t)
		testfixture.Write(t, templates, "-x.md", "traço\n", 0o644)
		for _, c := range []struct {
			args []string
			item string
		}{
			{[]string{"show"}, "<id>"},
			{[]string{"show", react, "extra"}, "extra"},
			{[]string{"show", react, "--json"}, "--json"},
			{[]string{"show", "--dir", "x", react}, "--dir"},
			{[]string{"show", "-x.md"}, "-x.md"},
			{[]string{"show", "--help", react}, react},
		} {
			run(t, c.args...).wantFailure(t, 2, c.item, "janus show --help")
		}
	})

	t.Run("prints its help on stdout and is cited by janus --help (FR-CLI-14)", func(t *testing.T) {
		if r := run(t, "show", "--help"); r.code != 0 || r.stdout == "" || r.stderr != "" {
			t.Errorf("show --help: got %+v", r)
		}
		r := run(t, "--help")
		if !strings.Contains(r.stdout, "janus show") || strings.Contains(r.stdout, interactive.PreviewCommand) {
			t.Errorf("--help: got %q", r.stdout)
		}
	})

	t.Run("fails with 5 on an id that is not listed (FR-CLI-15)", func(t *testing.T) {
		setup(t)
		for _, id := range []string{"nao/existe", "../x", ".janus.toml"} {
			run(t, "show", id).wantFailure(t, 5, id)
		}
	})

	t.Run("fails with 1 and prints nothing when the template cannot be read (FR-CLI-15)", func(t *testing.T) {
		templates, _ := setup(t)
		if err := os.Chmod(filepath.Join(templates, react), 0); err != nil {
			t.Fatal(err)
		}
		run(t, "show", react).wantFailure(t, 1, react)
	})

	t.Run("fails with 1 when stdout cannot be written (FR-CLI-10)", func(t *testing.T) {
		setup(t)
		runWith(t, func(s *System) { s.Stdout = failingWriter{} }, "show", react).wantFailure(t, 1, "disco cheio")
	})

	t.Run("checks in the order 2, 3, 4, 5, 1 (FR-CLI-15)", func(t *testing.T) {
		t.Setenv("XDG_TEMPLATES_DIR", "/caminho/inexistente")
		run(t, "show", "nao/existe", "b").wantFailure(t, 2, "b")

		home := t.TempDir()
		testfixture.Write(t, home, ".janus.toml", "[outra]\n", 0o644)
		t.Setenv("HOME", home)
		t.Setenv("XDG_TEMPLATES_DIR", home)
		run(t, "show", "nao/existe").wantFailure(t, 3, home)

		templates, _ := setup(t)
		testfixture.Write(t, templates, ".janus.toml", "[outra]\n", 0o644)
		run(t, "show", "nao/existe").wantFailure(t, 4, "outra")
	})
}
