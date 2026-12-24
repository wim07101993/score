package musicxml

import (
	"errors"
	"slices"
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

func TestTheGenresAreReadFromEveryFieldThatSaysOne(t *testing.T) {
	document := documentWithIdentification(
		"<miscellaneous>",
		`  <miscellaneous-field name="mood">Dreamy</miscellaneous-field>`,
		`  <miscellaneous-field name="genre"> </miscellaneous-field>`,
		`  <miscellaneous-field name="genre">  Rhythm &amp; blues </miscellaneous-field>`,
		`  <miscellaneous-field name="genre">Funk</miscellaneous-field>`,
		`  <miscellaneous-field name="genre">Rhythm &amp; blues</miscellaneous-field>`,
		"</miscellaneous>")

	if got := metadataOf(t, document).Genres; !slices.Equal(got, []string{"Rhythm & blues", "Funk"}) {
		t.Errorf("got %q", got)
	}
	if got := metadataOf(t, documentWithIdentification()).Genres; len(got) != 0 {
		t.Errorf("a document without an identification has genres %q", got)
	}
}

func TestChangingTheGenres(t *testing.T) {
	const open, end = "<miscellaneous>", "</miscellaneous>"
	composer := `<creator type="composer">Clara Composer</creator>`
	mood := `  <miscellaneous-field name="mood">Dreamy</miscellaneous-field>`
	jazz := `  <miscellaneous-field name="genre">Jazz</miscellaneous-field>`
	funk := `  <miscellaneous-field name="genre">Funk</miscellaneous-field>`
	soul := `  <miscellaneous-field name="genre">Soul</miscellaneous-field>`

	for name, tc := range map[string]struct {
		genres       []string
		before, want []string
	}{
		"without an identification": {[]string{"Jazz", "Funk"}, nil,
			[]string{open, jazz, funk, end}},
		"without a miscellaneous": {[]string{"Jazz", "Funk"},
			[]string{composer, "<source>A book</source>"},
			[]string{composer, "<source>A book</source>", open, jazz, funk, end}},
		"in an empty miscellaneous": {[]string{"Jazz", "Funk"},
			[]string{"<miscellaneous/>"},
			[]string{open, jazz, funk, end}},
		"next to another field": {[]string{"Jazz", "Funk"},
			[]string{open, mood, end},
			[]string{open, mood, jazz, funk, end}},
		"in an empty field first": {[]string{"Jazz", "Funk"},
			[]string{open, `  <miscellaneous-field name="genre"/>`, mood, end},
			[]string{open, jazz, funk, mood, end}},
		"one more, after the last": {[]string{"Jazz", "Funk", "Soul"},
			[]string{open, jazz, funk, mood, end},
			[]string{open, jazz, funk, soul, mood, end}},
		"one less": {[]string{"Funk"},
			[]string{open, jazz, mood, funk, end},
			[]string{open, mood, funk, end}},
		"one for another": {[]string{"Funk"},
			[]string{open, jazz, end},
			[]string{open, funk, end}},
		"not at all": {[]string{"Funk", "Jazz"},
			[]string{open, funk, jazz, end},
			[]string{open, funk, jazz, end}},
		"to none, next to another field": {nil,
			[]string{open, jazz, mood, funk, end},
			[]string{open, mood, end}},
		"to none, next to a creator": {nil,
			[]string{composer, open, jazz, funk, end},
			[]string{composer}},
		"to none, with nothing else": {nil,
			[]string{open, jazz, funk, end}, nil},
	} {
		t.Run(name, func(t *testing.T) {
			document := documentWithIdentification(tc.before...)
			metadata := metadataOf(t, document)
			metadata.Genres = tc.genres

			written := mustReplace(t, document, metadata)

			if want := documentWithIdentification(tc.want...); written != want {
				t.Errorf("got:\n%s\nwant:\n%s", written, want)
			}
		})
	}
}

// TestAGenreTheEditorWasNotShownIsKept is a listing that is behind its
// document: adding a genre to it does not take out the one it did not have.
func TestAGenreTheEditorWasNotShownIsKept(t *testing.T) {
	document := documentWithIdentification("<miscellaneous>",
		`  <miscellaneous-field name="genre">Jazz</miscellaneous-field>`, "</miscellaneous>")
	metadata := metadataOf(t, document)
	metadata.Genres = []string{"Jazz", "Funk"}

	mustChange(t, document, MetadataChangesBetween(Metadata{}, Metadata{Genres: []string{"Funk"}}), metadata)
}

func TestTheGenresAreWrittenAfterEverythingElseThatIsAdded(t *testing.T) {
	document := documentWithIdentification(`<creator type="composer">Old</creator>`)

	written := mustReplace(t, document, Metadata{
		Composers: []string{"New"}, Copyright: "Public domain", Genres: []string{"R&B"},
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
	_, err := ChangeMetadata(documentWithIdentification(), MetadataChanges{AddedGenres: []string{"Jazz\x01"}})

	if !errors.Is(err, ErrNotWritableText) {
		t.Errorf("got %v, want ErrNotWritableText", err)
	}
}
