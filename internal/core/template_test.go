package core

import (
	"os"
	"path/filepath"
	"testing"

	"gitlab.com/rg-dev/janus/internal/testfixture"
)

func TestContent(t *testing.T) {
	t.Run("reads the whole content byte by byte (DE-35)", func(t *testing.T) {
		dir := testfixture.New(t)
		if err := os.Symlink(filepath.Join(dir, "Empty Bash"), filepath.Join(dir, "link")); err != nil {
			t.Fatal(err)
		}
		cat, err := LoadCatalog(dir)
		if err != nil {
			t.Fatal(err)
		}
		const html = "info.dev/react; script; simple.html"
		for id, want := range map[string]string{
			html:            testfixture.Read(t, filepath.Join(dir, html)),
			"3d/fatiar.3mf": testfixture.Binary,
			"Empty File":    "",
			"link":          testfixture.Read(t, filepath.Join(dir, "Empty Bash")),
		} {
			tpl, err := cat.Find(id)
			if err != nil {
				t.Fatal(err)
			}
			got, err := tpl.Content()
			if err != nil || string(got) != want {
				t.Errorf("%s: got %q, %v; want %q", id, got, err, want)
			}
		}
	})

	t.Run("fails when the template cannot be read (DE-35)", func(t *testing.T) {
		dir := testfixture.New(t)
		path := filepath.Join(dir, "Empty Bash")
		if err := os.Chmod(path, 0); err != nil {
			t.Fatal(err)
		}
		if got, err := (Template{ID: "Empty Bash", Path: path}).Content(); err == nil {
			t.Errorf("got %q and no error", got)
		}
	})
}
