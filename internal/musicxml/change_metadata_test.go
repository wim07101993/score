package musicxml

import (
	"errors"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func readExample(t *testing.T, name string) string {
	t.Helper()
	bs, err := os.ReadFile(filepath.Join(exampleDataDir, name))
	if err != nil {
		t.Fatalf("failed to read example file %s: %v", name, err)
	}
	return string(bs)
}

// metadataOf is what the document says: the starting point every case below
// changes one thing about.
func metadataOf(t *testing.T, document string) Metadata {
	t.Helper()
	score, err := parseString(t, strings.TrimPrefix(document, byteOrderMark))
	if err != nil {
		t.Fatalf("failed to parse the document: %v", err)
	}
	var metadata Metadata
	if score.Work != nil {
		metadata.Work = *score.Work
	}
	metadata.MovementNumber = score.MovementNumber
	metadata.MovementTitle = score.MovementTitle
	for _, composer := range creatorsOfType(score, "composer") {
		if strings.TrimSpace(composer) != "" {
			metadata.Composers = append(metadata.Composers, composer)
		}
	}
	for _, lyricist := range creatorsOfType(score, "lyricist") {
		if strings.TrimSpace(lyricist) != "" {
			metadata.Lyricists = append(metadata.Lyricists, lyricist)
		}
	}
	if score.Defaults != nil {
		metadata.Languages = score.Defaults.LyricLanguages
	}
	metadata.Copyright = score.Identification.Copyright()
	metadata.Genres = score.Identification.Genres()
	return metadata
}

// mustReplace makes the document say metadata, by changing what it says now
// into it.
func mustReplace(t *testing.T, document string, metadata Metadata) string {
	t.Helper()
	return mustChange(t, document, MetadataChangesBetween(metadataOf(t, document), metadata), metadata)
}

// mustChange makes the changes to the document, which has to say metadata
// afterwards.
func mustChange(t *testing.T, document string, changes MetadataChanges, metadata Metadata) string {
	t.Helper()
	written, err := ChangeMetadata(document, changes)
	if err != nil {
		t.Fatalf("ChangeMetadata failed: %v", err)
	}
	// Whatever else a case checks, what comes out is a document an upload
	// would take, and one that says what was written into it.
	if got := metadataOf(t, written); !equalMetadata(got, metadata) {
		t.Errorf("the written document says %+v, want %+v", got, metadata)
	}
	return written
}

func equalMetadata(a, b Metadata) bool {
	return a.Work == b.Work &&
		a.MovementNumber == b.MovementNumber &&
		a.MovementTitle == b.MovementTitle &&
		strings.Join(a.Genres, "\x00") == strings.Join(b.Genres, "\x00") &&
		strings.Join(a.Composers, "\x00") == strings.Join(b.Composers, "\x00") &&
		strings.Join(a.Lyricists, "\x00") == strings.Join(b.Lyricists, "\x00") &&
		strings.Join(a.Languages, "\x00") == strings.Join(b.Languages, "\x00") &&
		strings.Join(CopyrightLines(a.Copyright), "\n") == strings.Join(CopyrightLines(b.Copyright), "\n")
}

// assertOnlyReplaced checks that written is document with exactly one stretch
// of it, old, written as new, and every other byte as it was.
func assertOnlyReplaced(t *testing.T, document, written, old, new string) {
	t.Helper()
	if strings.Count(document, old) != 1 {
		t.Fatalf("the case is wrong: %q is not in the document exactly once", old)
	}
	if want := strings.Replace(document, old, new, 1); written != want {
		t.Errorf("the document changed in more places than %q.\ngot:\n%s\nwant:\n%s", old, written, want)
	}
}

func TestReplacingMetadataWithWhatTheDocumentSaysChangesNothing(t *testing.T) {
	for _, name := range []string{"BeetAnGeSample.musicxml", "BrahWiMeSample.musicxml"} {
		t.Run(name, func(t *testing.T) {
			document := readExample(t, name)
			written := mustReplace(t, document, metadataOf(t, document))
			if written != document {
				t.Error("the document changed although nothing about it did")
			}
		})
	}
}

func TestReplacingTheWorkTitleOfARealScore(t *testing.T) {
	document := readExample(t, "BeetAnGeSample.musicxml")
	metadata := metadataOf(t, document)
	metadata.Work.Title = "An die ferne Geliebte"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"<work-title>An die ferne Geliebte (Page 1)</work-title>",
		"<work-title>An die ferne Geliebte</work-title>")
}

func TestReplacingEveryFieldOfARealScore(t *testing.T) {
	document := readExample(t, "BeetAnGeSample.musicxml")

	written := mustReplace(t, document, Metadata{
		Work:           Work{Title: "Liederkreis", Number: "Op. 98a"},
		MovementNumber: "1",
		MovementTitle:  "Auf dem Hügel sitz ich spähend",
		Composers:      []string{"L. van Beethoven"},
		Lyricists:      []string{"A. Jeitteles", "Somebody Else"},
		Languages:      []string{"de"},
		Copyright:      "Public domain",
	})

	assertOnlyReplaced(t, document, written, `  <work>
    <work-number>Op. 98</work-number>
    <work-title>An die ferne Geliebte (Page 1)</work-title>
  </work>
  <identification>
    <creator type="composer">Ludwig van Beethoven</creator>
    <creator type="lyricist">Aloys Jeitteles</creator>
    <rights>Copyright © 2002 MakeMusic, Inc.</rights>
`, `  <work>
    <work-number>Op. 98a</work-number>
    <work-title>Liederkreis</work-title>
  </work>
  <movement-number>1</movement-number>
  <movement-title>Auf dem Hügel sitz ich spähend</movement-title>
  <identification>
    <creator type="composer">L. van Beethoven</creator>
    <creator type="lyricist">A. Jeitteles</creator>
    <creator type="lyricist">Somebody Else</creator>
    <rights>Public domain</rights>
`)
}

func TestAWorkIsWrittenWhereTheSchemaPutsIt(t *testing.T) {
	document := readExample(t, "BrahWiMeSample.musicxml")
	metadata := metadataOf(t, document)
	metadata.Work = Work{Title: "Fünf Lieder", Number: "Op. 105"}
	metadata.MovementNumber = "1"

	written := mustReplace(t, document, metadata)

	// The work before everything, its number before its title, and the
	// movement number before the movement title.
	assertOnlyReplaced(t, document, written,
		`<score-partwise version="4.0">
  <movement-title>`,
		`<score-partwise version="4.0">
  <work>
    <work-number>Op. 105</work-number>
    <work-title>Fünf Lieder</work-title>
  </work>
  <movement-number>1</movement-number>
  <movement-title>`)
}

// creatorsDocument credits more than one composer, and somebody who is
// neither a composer nor a lyricist.
const creatorsDocument = `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work>
    <work-title>Collaboration</work-title>
  </work>
  <identification>
    <creator type="composer">First Composer</creator>
    <creator type="arranger">The Arranger</creator>
    <creator type="composer">Second Composer</creator>
    <creator type="lyricist">Only Lyricist</creator>
    <rights>Public domain</rights>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`

func TestAnAddedComposerGoesAfterTheLastOne(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Composers = append(metadata.Composers, "Third Composer")

	written := mustReplace(t, creatorsDocument, metadata)

	assertOnlyReplaced(t, creatorsDocument, written,
		"<creator type=\"composer\">Second Composer</creator>\n",
		"<creator type=\"composer\">Second Composer</creator>\n"+
			"    <creator type=\"composer\">Third Composer</creator>\n")
}

func TestTakingOneComposerOutLeavesTheOthers(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Composers = []string{"Second Composer"}

	written := mustReplace(t, creatorsDocument, metadata)

	assertOnlyReplaced(t, creatorsDocument, written,
		"\n    <creator type=\"composer\">First Composer</creator>", "")
}

// TestAddingALyricistAddsOneCreatorAndNothingElse is the change an editor
// makes most: one name more. It is one line in the document, and the
// creators that were there — however they were written — are the bytes they
// were.
func TestAddingALyricistAddsOneCreatorAndNothingElse(t *testing.T) {
	document := strings.Replace(creatorsDocument,
		`<creator type="lyricist">Only Lyricist</creator>`,
		`<creator type="lyricist" ><![CDATA[Only]]> Lyricist<!-- from the cover --></creator>`, 1)

	written := mustChange(t, document,
		MetadataChanges{AddedLyricists: []string{"Second Lyricist"}},
		func() Metadata {
			metadata := metadataOf(t, document)
			metadata.Lyricists = append(metadata.Lyricists, "Second Lyricist")
			return metadata
		}())

	assertOnlyReplaced(t, document, written,
		"<!-- from the cover --></creator>\n",
		"<!-- from the cover --></creator>\n"+
			"    <creator type=\"lyricist\">Second Lyricist</creator>\n")
}

// TestWhatTheChangesLeaveAloneIsNotTouched is a document that says something
// else than the editor was shown: a listing read by an older server. Only
// what the editor changed is written; the rest of what the document says
// stays, even though the editor never saw it.
func TestWhatTheChangesLeaveAloneIsNotTouched(t *testing.T) {
	shown := metadataOf(t, creatorsDocument)
	shown.Work.Title = "What an older server read"
	shown.Lyricists = nil
	shown.Composers = []string{"First Composer"}

	edited := shown
	edited.Lyricists = []string{"New Lyricist"}

	want := metadataOf(t, creatorsDocument)
	want.Lyricists = append(want.Lyricists, "New Lyricist")
	written := mustChange(t, creatorsDocument, MetadataChangesBetween(shown, edited), want)

	assertOnlyReplaced(t, creatorsDocument, written,
		"<creator type=\"lyricist\">Only Lyricist</creator>\n",
		"<creator type=\"lyricist\">Only Lyricist</creator>\n"+
			"    <creator type=\"lyricist\">New Lyricist</creator>\n")
}

func TestAddingANameTheDocumentHasChangesNothing(t *testing.T) {
	written := mustChange(t, creatorsDocument,
		MetadataChanges{AddedComposers: []string{"Second Composer"}},
		metadataOf(t, creatorsDocument))

	if written != creatorsDocument {
		t.Errorf("the document changed although it already named the composer:\n%s", written)
	}
}

func TestMetadataChangesBetweenIsOnlyWhatChanged(t *testing.T) {
	before := Metadata{
		Work:      Work{Title: "Title", Number: "Op. 1"},
		Composers: []string{"Clara Composer", " Second Composer "},
		Lyricists: []string{"Larry Lyricist"},
		Copyright: "Public domain",
	}
	after := before
	after.Work.Title = "Better title"
	after.Composers = []string{"Second Composer", "Third Composer", ""}
	after.Copyright = "Public domain\n"
	before.Work.Number = "Op. 1 "
	after.MovementTitle = " "

	changes := MetadataChangesBetween(before, after)

	if changes.WorkTitle == nil || *changes.WorkTitle != "Better title" {
		t.Errorf("work title = %v, want the new title", changes.WorkTitle)
	}
	for name, field := range map[string]*string{
		// A space around a value is how it was typed, not what it says.
		"work number":     changes.WorkNumber,
		"movement number": changes.MovementNumber,
		"movement title":  changes.MovementTitle,
		// The same lines, however the text around them was written.
		"copyright": changes.Copyright,
	} {
		if field != nil {
			t.Errorf("%s = %q, want it left alone", name, *field)
		}
	}
	if got := strings.Join(changes.AddedComposers, "|"); got != "Third Composer" {
		t.Errorf("added composers = %q", got)
	}
	if got := strings.Join(changes.RemovedComposers, "|"); got != "Clara Composer" {
		t.Errorf("removed composers = %q", got)
	}
	if len(changes.AddedLyricists) != 0 || len(changes.RemovedLyricists) != 0 {
		t.Errorf("lyricists changed: added %q, removed %q", changes.AddedLyricists, changes.RemovedLyricists)
	}
}

func TestTakingTheComposersOutLeavesEveryOtherCreator(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Composers = nil

	written := mustReplace(t, creatorsDocument, metadata)

	assertOnlyReplaced(t, creatorsDocument, written, `
    <creator type="composer">First Composer</creator>
    <creator type="arranger">The Arranger</creator>
    <creator type="composer">Second Composer</creator>
`, `
    <creator type="arranger">The Arranger</creator>
`)
}

func TestTheFirstLyricistIsWrittenAfterTheOtherCreators(t *testing.T) {
	document := strings.Replace(creatorsDocument,
		"\n    <creator type=\"lyricist\">Only Lyricist</creator>", "", 1)
	metadata := metadataOf(t, document)
	metadata.Lyricists = []string{"New Lyricist"}

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n    <rights>",
		"\n    <creator type=\"lyricist\">New Lyricist</creator>\n    <rights>")
}

func TestAnIdentificationIsWrittenWhereTheSchemaPutsIt(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
	<movement-title>Untitled</movement-title>
	<defaults>
		<lyric-language xml:lang="nl"/>
	</defaults>
	<part-list>
		<score-part id="P1"><part-name>Voice</part-name></score-part>
	</part-list>
</score-partwise>`
	metadata := metadataOf(t, document)
	metadata.Composers = []string{"Clara Composer"}
	metadata.Lyricists = []string{"Larry Lyricist"}

	written := mustReplace(t, document, metadata)

	// After the movement, before the defaults, and indented with the tabs the
	// rest of the document is indented with.
	assertOnlyReplaced(t, document, written,
		"\n\t<defaults>",
		"\n\t<identification>"+
			"\n\t\t<creator type=\"composer\">Clara Composer</creator>"+
			"\n\t\t<creator type=\"lyricist\">Larry Lyricist</creator>"+
			"\n\t</identification>"+
			"\n\t<defaults>")
}

func TestClearingAFieldTakesItsElementOut(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work>
    <work-number>Op. 1</work-number>
    <work-title>Title</work-title>
  </work>
  <movement-number>2</movement-number>
  <movement-title>Movement</movement-title>
  <identification>
    <creator type="composer">Clara Composer</creator>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`

	t.Run("one of two in the work", func(t *testing.T) {
		metadata := metadataOf(t, document)
		metadata.Work.Number = ""
		written := mustReplace(t, document, metadata)
		assertOnlyReplaced(t, document, written, "\n    <work-number>Op. 1</work-number>", "")
	})

	t.Run("everything", func(t *testing.T) {
		written := mustReplace(t, document, Metadata{})
		// A work and an identification with nothing left in them go too.
		want := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`
		if written != want {
			t.Errorf("got:\n%s\nwant:\n%s", written, want)
		}
	})

	t.Run("an identification that holds more than the creators stays", func(t *testing.T) {
		withRights := strings.Replace(document,
			"</creator>\n", "</creator>\n    <rights>Public domain</rights>\n", 1)
		metadata := metadataOf(t, withRights)
		metadata.Composers = nil
		written := mustReplace(t, withRights, metadata)
		assertOnlyReplaced(t, withRights, written,
			"\n    <creator type=\"composer\">Clara Composer</creator>", "")
	})

	t.Run("a work that holds an opus stays", func(t *testing.T) {
		withOpus := strings.Replace(document,
			"</work-title>\n", "</work-title>\n    <opus xmlns:xlink=\"http://www.w3.org/1999/xlink\" xlink:href=\"opus.musicxml\"/>\n", 1)
		metadata := metadataOf(t, withOpus)
		metadata.Work = Work{}
		written := mustReplace(t, withOpus, metadata)
		assertOnlyReplaced(t, withOpus, written,
			"\n    <work-number>Op. 1</work-number>\n    <work-title>Title</work-title>", "")
	})
}

func TestEmptyElementsAreFilledIn(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work/>
  <movement-title />
  <identification>
    <creator type="composer"/>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`

	t.Run("left empty, they are left alone", func(t *testing.T) {
		written := mustReplace(t, document, Metadata{})
		if written != document {
			t.Errorf("the document changed although nothing about it did:\n%s", written)
		}
	})

	t.Run("given something to hold", func(t *testing.T) {
		written := mustReplace(t, document, Metadata{
			Work:          Work{Title: "Title"},
			MovementTitle: "Movement",
			Composers:     []string{"Clara Composer"},
		})
		want := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <work>
    <work-title>Title</work-title>
  </work>
  <movement-title>Movement</movement-title>
  <identification>
    <creator type="composer">Clara Composer</creator>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`
		if written != want {
			t.Errorf("got:\n%s\nwant:\n%s", written, want)
		}
	})
}

func TestADocumentOnOneLineStaysOnOneLine(t *testing.T) {
	document := `<score-partwise version="4.0"><movement-title>M</movement-title><part-list><score-part id="P1"><part-name>V</part-name></score-part></part-list></score-partwise>`

	written := mustReplace(t, document, Metadata{
		Work:          Work{Title: "W"},
		MovementTitle: "M",
		Composers:     []string{"C"},
	})

	want := `<score-partwise version="4.0"><work><work-title>W</work-title></work><movement-title>M</movement-title><identification><creator type="composer">C</creator></identification><part-list><score-part id="P1"><part-name>V</part-name></score-part></part-list></score-partwise>`
	if written != want {
		t.Errorf("got:\n%s\nwant:\n%s", written, want)
	}
}

func TestWhatIsNotChangedIsLeftAsItWasWritten(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<!-- <work><work-title>Not the title</work-title></work> -->
<score-partwise version='4.0'>
  <work>
    <work-number><![CDATA[Op. 1 & 2]]></work-number>
    <work-title>Romeo<!-- and --> and Juliet</work-title>
  </work>
  <identification>
    <creator type="composer">Clara <![CDATA[&]]> Co</creator>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
  <part id="P1"><measure number="1"><note><rest/><duration>4</duration></note></measure></part>
</score-partwise>
`
	metadata := metadataOf(t, document)
	if metadata.Work.Title != "Romeo and Juliet" {
		t.Fatalf("the comment before the score was read as its work: %+v", metadata.Work)
	}
	metadata.MovementTitle = "Act 1"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n  <identification>",
		"\n  <movement-title>Act 1</movement-title>\n  <identification>")
}

func TestTextIsEscaped(t *testing.T) {
	document := readExample(t, "BrahWiMeSample.musicxml")
	metadata := metadataOf(t, document)
	metadata.MovementTitle = `Rock & roll <live> "encore"`

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"<movement-title>Wie Melodien zieht es mir (Page 1)</movement-title>",
		"<movement-title>Rock &amp; roll &lt;live&gt; &quot;encore&quot;</movement-title>")
}

func TestAByteOrderMarkIsKept(t *testing.T) {
	document := byteOrderMark + readExample(t, "BrahWiMeSample.musicxml")
	metadata := metadataOf(t, document)
	metadata.MovementTitle = "Wie Melodien zieht es mir"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		" (Page 1)</movement-title>", "</movement-title>")
}

func TestTextAnXmlDocumentCannotHoldIsRefused(t *testing.T) {
	document := readExample(t, "BrahWiMeSample.musicxml")

	for name, value := range map[string]string{
		"a control character": "Bell\x07",
		"not UTF-8":           "\xff\xfe",
		"a lone surrogate":    "\xed\xa0\x80",
	} {
		t.Run(name, func(t *testing.T) {
			metadata := metadataOf(t, document)
			metadata.Composers = []string{value}
			_, err := ChangeMetadata(document, MetadataChangesBetween(metadataOf(t, document), metadata))
			if !errors.Is(err, ErrNotWritableText) {
				t.Errorf("err = %v, want ErrNotWritableText", err)
			}
		})
	}
}

func TestWhatIsNotAScoreIsRefused(t *testing.T) {
	for name, document := range map[string]string{
		"not XML":                  `<score-partwise version="4.0"><work>`,
		"another kind of document": `<html><body/></html>`,
		"an empty score":           `<score-partwise version="4.0"/>`,
		"nothing at all":           ``,
	} {
		t.Run(name, func(t *testing.T) {
			title := "M"
			if _, err := ChangeMetadata(document, MetadataChanges{MovementTitle: &title}); err == nil {
				t.Error("ChangeMetadata succeeded, want an error")
			}
		})
	}
}

func TestTheCopyrightIsReadFromEveryRightsElement(t *testing.T) {
	score, err := parseString(t, `<score-partwise version="4.0">
  <identification>
    <rights>  © 1958 Peer International  </rights>
    <rights type="words">Words © 1960
       Someone &amp; Co</rights>
    <rights>   </rights>
  </identification>
  <part-list/>
</score-partwise>`)
	if err != nil {
		t.Fatalf("failed to parse the document: %v", err)
	}

	got := score.Identification.Copyright()

	want := "© 1958 Peer International\nWords © 1960\nSomeone & Co"
	if got != want {
		t.Errorf("got %q, want %q", got, want)
	}
}

func TestTheRightsAreLeftAloneWhenTheCopyrightIsAsItWas(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Composers = []string{"Other Composer"}

	written := mustReplace(t, creatorsDocument, metadata)

	if !strings.Contains(written, "<rights>Public domain</rights>") {
		t.Errorf("the rights were touched:\n%s", written)
	}
}

func TestTheSameCopyrightChangesNothing(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Copyright = "  Public domain \n\n"

	written := mustReplace(t, creatorsDocument, metadata)

	if written != creatorsDocument {
		t.Errorf("the document changed:\n%s", written)
	}
}

func TestTheCopyrightIsWrittenWhereTheRightsWere(t *testing.T) {
	document := strings.Replace(creatorsDocument,
		"\n    <rights>Public domain</rights>",
		"\n    <rights type=\"music\">Old music</rights>\n    <rights type=\"words\">Old words</rights>", 1)
	metadata := metadataOf(t, document)
	metadata.Copyright = "© 2026 New Music\n© 2026 New Words"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n    <rights type=\"music\">Old music</rights>\n    <rights type=\"words\">Old words</rights>",
		"\n    <rights>© 2026 New Music</rights>\n    <rights>© 2026 New Words</rights>")
}

func TestTheFirstCopyrightIsWrittenAfterTheCreators(t *testing.T) {
	document := strings.Replace(creatorsDocument, "\n    <rights>Public domain</rights>", "", 1)
	metadata := metadataOf(t, document)
	metadata.Copyright = "© 2026 & after"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n    <creator type=\"lyricist\">Only Lyricist</creator>",
		"\n    <creator type=\"lyricist\">Only Lyricist</creator>\n    <rights>© 2026 &amp; after</rights>")
}

func TestAnEmptyCopyrightTakesTheRightsOut(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Copyright = ""

	written := mustReplace(t, creatorsDocument, metadata)

	assertOnlyReplaced(t, creatorsDocument, written, "\n    <rights>Public domain</rights>", "")
}

func TestAnIdentificationIsWrittenForACopyright(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <movement-title>Untitled</movement-title>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`
	metadata := metadataOf(t, document)
	metadata.Composers = []string{"Clara Composer"}
	metadata.Copyright = "Public domain"

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n  <part-list>",
		"\n  <identification>"+
			"\n    <creator type=\"composer\">Clara Composer</creator>"+
			"\n    <rights>Public domain</rights>"+
			"\n  </identification>"+
			"\n  <part-list>")
}

func TestAnIdentificationWithOnlyACopyrightGoesWhenItIsTakenOut(t *testing.T) {
	document := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <identification>
    <rights>Public domain</rights>
  </identification>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`
	metadata := metadataOf(t, document)
	metadata.Copyright = ""

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"\n  <identification>\n    <rights>Public domain</rights>\n  </identification>", "")
}

func TestACopyrightAnXmlDocumentCannotHoldIsRefused(t *testing.T) {
	metadata := metadataOf(t, creatorsDocument)
	metadata.Copyright = "© \x01"

	_, err := ChangeMetadata(creatorsDocument, MetadataChangesBetween(metadataOf(t, creatorsDocument), metadata))

	if !errors.Is(err, ErrNotWritableText) {
		t.Errorf("got %v, want ErrNotWritableText", err)
	}
}

// languagesDocument sings its first verse in Dutch and its second in English.
const languagesDocument = `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <defaults>
    <page-layout>
      <page-height>1545</page-height>
    </page-layout>
    <lyric-font font-family="Times New Roman" font-size="10"/>
    <lyric-language number='1' xml:lang='nl'/>
    <lyric-language number='2' xml:lang='en'></lyric-language>
  </defaults>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`

func TestAnAddedLanguageGoesAfterTheLastOne(t *testing.T) {
	metadata := metadataOf(t, languagesDocument)
	metadata.Languages = append(metadata.Languages, "pt-BR")

	written := mustReplace(t, languagesDocument, metadata)

	assertOnlyReplaced(t, languagesDocument, written,
		"</lyric-language>\n",
		"</lyric-language>\n    <lyric-language xml:lang=\"pt-BR\"/>\n")
}

func TestTakingOneLanguageOutLeavesTheOthers(t *testing.T) {
	metadata := metadataOf(t, languagesDocument)
	metadata.Languages = []string{"en"}

	written := mustReplace(t, languagesDocument, metadata)

	assertOnlyReplaced(t, languagesDocument, written,
		"\n    <lyric-language number='1' xml:lang='nl'/>", "")
}

func TestReplacingALanguage(t *testing.T) {
	metadata := metadataOf(t, languagesDocument)
	metadata.Languages = []string{"nl", "fr"}

	written := mustReplace(t, languagesDocument, metadata)

	assertOnlyReplaced(t, languagesDocument, written,
		"<lyric-language number='2' xml:lang='en'></lyric-language>",
		"<lyric-language xml:lang=\"fr\"/>")
}

func TestTakingALanguageOutTakesItOutOfEveryVerse(t *testing.T) {
	document := strings.Replace(languagesDocument, "xml:lang='en'", "xml:lang='nl'", 1)
	metadata := metadataOf(t, document)
	metadata.Languages = nil

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written, `
    <lyric-language number='1' xml:lang='nl'/>
    <lyric-language number='2' xml:lang='nl'></lyric-language>`, "")
}

func TestTheFirstLanguageIsWrittenAtTheEndOfTheDefaults(t *testing.T) {
	document := strings.Replace(languagesDocument, `
    <lyric-language number='1' xml:lang='nl'/>
    <lyric-language number='2' xml:lang='en'></lyric-language>`, "", 1)
	metadata := metadataOf(t, document)
	metadata.Languages = []string{"nl"}

	written := mustReplace(t, document, metadata)

	assertOnlyReplaced(t, document, written,
		"font-size=\"10\"/>\n",
		"font-size=\"10\"/>\n    <lyric-language xml:lang=\"nl\"/>\n")
}

func TestDefaultsAreMadeForALanguageAndGoWithIt(t *testing.T) {
	without := `<?xml version="1.0" encoding="UTF-8"?>
<score-partwise version="4.0">
  <movement-title>Untitled</movement-title>
  <part-list>
    <score-part id="P1"><part-name>Voice</part-name></score-part>
  </part-list>
</score-partwise>`
	metadata := metadataOf(t, without)
	metadata.Languages = []string{"nl", "en"}
	metadata.Composers = []string{"Clara Composer"}

	with := mustReplace(t, without, metadata)

	// After the identification that is made along with them.
	assertOnlyReplaced(t, without, with,
		"\n  <part-list>",
		"\n  <identification>"+
			"\n    <creator type=\"composer\">Clara Composer</creator>"+
			"\n  </identification>"+
			"\n  <defaults>"+
			"\n    <lyric-language xml:lang=\"nl\"/>"+
			"\n    <lyric-language xml:lang=\"en\"/>"+
			"\n  </defaults>"+
			"\n  <part-list>")

	metadata.Languages = nil
	metadata.Composers = nil
	if written := mustReplace(t, with, metadata); written != without {
		t.Errorf("got:\n%s\nwant:\n%s", written, without)
	}

	metadata.Languages = []string{"nl"}
	empty := strings.Replace(without, "\n  <part-list>", "\n  <defaults/>\n  <part-list>", 1)
	assertOnlyReplaced(t, empty, mustReplace(t, empty, metadata),
		"<defaults/>", "<defaults>\n    <lyric-language xml:lang=\"nl\"/>\n  </defaults>")
}

func TestOnlyAnAddedLanguageHasToBeALanguageCode(t *testing.T) {
	for _, language := range []string{"Dutch", "nl_BE", "n", "nl-", `nl"/>`, "nl\x01", "Old Norse"} {
		_, err := ChangeMetadata(languagesDocument, MetadataChanges{AddedLanguages: []string{language}})
		if !errors.Is(err, ErrNotALanguage) {
			t.Errorf("adding %q: got %v, want ErrNotALanguage", language, err)
		}
	}

	// What the document said already can stay, and can be taken out.
	document := strings.Replace(languagesDocument, "xml:lang='nl'", "xml:lang='Dutch'", 1)
	metadata := metadataOf(t, document)
	metadata.Languages = append(metadata.Languages, "fr")
	document = mustReplace(t, document, metadata)
	metadata.Languages = []string{"en", "fr"}
	mustReplace(t, document, metadata)
}
