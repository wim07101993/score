package musicxml

import (
	"errors"
	"strings"
	"testing"
)

// documentWithIdentification is a document with the given lines in its
// identification, or without one when there are none.
func documentWithIdentification(lines ...string) string {
	identification := ""
	if len(lines) > 0 {
		identification = "  <identification>\n    " + strings.Join(lines, "\n    ") + "\n  </identification>\n"
	}
	return "<score-partwise version=\"4.0\">\n" + identification +
		"  <part-list>\n    <score-part id=\"P1\"><part-name>Voice</part-name></score-part>\n  </part-list>\n</score-partwise>"
}

func TestTheGenreIsReadFromTheFirstFieldThatSaysOne(t *testing.T) {
	document := documentWithIdentification(
		"<miscellaneous>",
		`  <miscellaneous-field name="mood">Dreamy</miscellaneous-field>`,
		`  <miscellaneous-field name="genre"> </miscellaneous-field>`,
		`  <miscellaneous-field name="genre">  Rhythm &amp; blues </miscellaneous-field>`,
		`  <miscellaneous-field name="genre">Funk</miscellaneous-field>`,
		"</miscellaneous>")

	if got := metadataOf(t, document).Genre; got != "Rhythm & blues" {
		t.Errorf("got %q", got)
	}
	if got := metadataOf(t, documentWithIdentification()).Genre; got != "" {
		t.Errorf("a document without an identification has genre %q", got)
	}
}

func TestChangingTheGenre(t *testing.T) {
	composer := `<creator type="composer">Clara Composer</creator>`
	mood := `  <miscellaneous-field name="mood">Dreamy</miscellaneous-field>`
	jazz := `  <miscellaneous-field name="genre">Jazz</miscellaneous-field>`
	funk := `  <miscellaneous-field name="genre">Funk</miscellaneous-field>`

	for name, tc := range map[string]struct {
		genre        string
		before, want []string
	}{
		"without an identification": {"Jazz", nil,
			[]string{"<miscellaneous>", jazz, "</miscellaneous>"}},
		"without a miscellaneous": {"Jazz", []string{composer, "<source>A book</source>"},
			[]string{composer, "<source>A book</source>", "<miscellaneous>", jazz, "</miscellaneous>"}},
		"in an empty miscellaneous": {"Jazz", []string{"<miscellaneous/>"},
			[]string{"<miscellaneous>", jazz, "</miscellaneous>"}},
		"next to another field": {"Jazz", []string{"<miscellaneous>", mood, "</miscellaneous>"},
			[]string{"<miscellaneous>", mood, jazz, "</miscellaneous>"}},
		"in an empty field": {"Jazz",
			[]string{"<miscellaneous>", `  <miscellaneous-field name="genre"/>`, mood, "</miscellaneous>"},
			[]string{"<miscellaneous>", jazz, mood, "</miscellaneous>"}},
		"in place of another": {"Funk",
			[]string{"<miscellaneous>", mood, jazz, "</miscellaneous>"},
			[]string{"<miscellaneous>", mood, funk, "</miscellaneous>"}},
		"to what it is already": {" Jazz ",
			[]string{"<miscellaneous>", jazz, "</miscellaneous>"},
			[]string{"<miscellaneous>", jazz, "</miscellaneous>"}},
		"to none, next to another field": {"",
			[]string{"<miscellaneous>", jazz, mood, funk, "</miscellaneous>"},
			[]string{"<miscellaneous>", mood, "</miscellaneous>"}},
		"to none, next to a creator": {"",
			[]string{composer, "<miscellaneous>", jazz, "</miscellaneous>"},
			[]string{composer}},
		"to none, with nothing else": {"",
			[]string{"<miscellaneous>", jazz, "</miscellaneous>"}, nil},
	} {
		t.Run(name, func(t *testing.T) {
			document := documentWithIdentification(tc.before...)
			metadata := metadataOf(t, document)
			metadata.Genre = strings.TrimSpace(tc.genre)

			written := mustChange(t, document, MetadataChanges{Genre: &tc.genre}, metadata)

			if want := documentWithIdentification(tc.want...); written != want {
				t.Errorf("got:\n%s\nwant:\n%s", written, want)
			}
		})
	}
}

func TestTheGenreIsWrittenAfterEverythingElseThatIsAdded(t *testing.T) {
	document := documentWithIdentification(`<creator type="composer">Old</creator>`)

	written := mustReplace(t, document, Metadata{
		Composers: []string{"New"}, Copyright: "Public domain", Genre: "R&B",
	})

	want := documentWithIdentification(
		`<creator type="composer">New</creator>`,
		"<rights>Public domain</rights>",
		"<miscellaneous>",
		`  <miscellaneous-field name="genre">R&amp;B</miscellaneous-field>`,
		"</miscellaneous>")
	if written != want {
		t.Errorf("got:\n%s\nwant:\n%s", written, want)
	}
}

func TestAGenreAnXmlDocumentCannotHoldIsRefused(t *testing.T) {
	genre := "Jazz\x01"

	_, err := ChangeMetadata(documentWithIdentification(), MetadataChanges{Genre: &genre})

	if !errors.Is(err, ErrNotWritableText) {
		t.Errorf("got %v, want ErrNotWritableText", err)
	}
}
