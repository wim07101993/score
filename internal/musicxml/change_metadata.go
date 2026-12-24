package musicxml

import (
	"encoding/xml"
	"errors"
	"fmt"
	"io"
	"regexp"
	"slices"
	"sort"
	"strings"
	"unicode/utf8"
)

// Metadata is what a score says about itself that an editor of the library
// may want it to say differently: what the piece is called and numbered, who
// wrote it, what its lyrics are in, its genres, and whose rights it is under. It
// is the part of the score header ChangeMetadata writes.
//
// What the score is played on is not here. It is read out of the parts, and a
// document that said otherwise in its header would only be a document that
// disagrees with itself.
type Metadata struct {
	Work           Work
	MovementNumber string
	MovementTitle  string
	Composers      []string
	Lyricists      []string
	// Languages are what the lyrics are in; see Defaults.LyricLanguages.
	Languages []string
	// Copyright is written as a rights element for each of its lines; see
	// Identification.Copyright.
	Copyright string
	// Genres are each written as a miscellaneous-field; see
	// Identification.Genres.
	Genres []string
}

// MetadataChanges is what an editor changed about the metadata of a score. A
// field left nil is one they did not touch, and a name in neither list of its
// kind is one they did not add or take out.
//
// It is the change rather than the metadata as it should read because what
// an editor saw is not always what the document says — a listing read by an
// older server, a name it did not know to read — and making the document say
// exactly what was on their screen would take out what they were never shown.
type MetadataChanges struct {
	WorkTitle        *string
	WorkNumber       *string
	MovementNumber   *string
	MovementTitle    *string
	AddedComposers   []string
	RemovedComposers []string
	AddedLyricists   []string
	RemovedLyricists []string
	AddedLanguages   []string
	RemovedLanguages []string
	AddedGenres      []string
	RemovedGenres    []string
	// Copyright is written as a rights element for each of its lines, in place
	// of the ones there were; see Identification.Copyright.
	Copyright *string
}

// MetadataChangesBetween is what changed from before to after. Every value is
// compared without the space around it, and the copyright line by line: a
// document that wrote a title with a space after it, and an editor whose
// field trims it, have not changed the title between them.
func MetadataChangesBetween(before, after Metadata) MetadataChanges {
	var changes MetadataChanges
	if strings.TrimSpace(after.Work.Title) != strings.TrimSpace(before.Work.Title) {
		changes.WorkTitle = &after.Work.Title
	}
	if strings.TrimSpace(after.Work.Number) != strings.TrimSpace(before.Work.Number) {
		changes.WorkNumber = &after.Work.Number
	}
	if strings.TrimSpace(after.MovementNumber) != strings.TrimSpace(before.MovementNumber) {
		changes.MovementNumber = &after.MovementNumber
	}
	if strings.TrimSpace(after.MovementTitle) != strings.TrimSpace(before.MovementTitle) {
		changes.MovementTitle = &after.MovementTitle
	}
	changes.AddedComposers, changes.RemovedComposers = addedAndRemoved(before.Composers, after.Composers)
	changes.AddedLyricists, changes.RemovedLyricists = addedAndRemoved(before.Lyricists, after.Lyricists)
	changes.AddedLanguages, changes.RemovedLanguages = addedAndRemoved(before.Languages, after.Languages)
	changes.AddedGenres, changes.RemovedGenres = addedAndRemoved(before.Genres, after.Genres)
	if !slices.Equal(CopyrightLines(after.Copyright), CopyrightLines(before.Copyright)) {
		changes.Copyright = &after.Copyright
	}
	return changes
}

// addedAndRemoved are the names in after that are not in before, and the ones
// in before that are not in after, trimmed, each once, in the order they come
// in. A blank name is no name.
func addedAndRemoved(before, after []string) (added, removed []string) {
	trimmed := func(names []string) []string {
		var out []string
		for _, name := range names {
			name = strings.TrimSpace(name)
			if name != "" && !slices.Contains(out, name) {
				out = append(out, name)
			}
		}
		return out
	}
	before, after = trimmed(before), trimmed(after)
	for _, name := range after {
		if !slices.Contains(before, name) {
			added = append(added, name)
		}
	}
	for _, name := range before {
		if !slices.Contains(after, name) {
			removed = append(removed, name)
		}
	}
	return added, removed
}

// ErrNotWritableText is a value that cannot be written into an XML document at
// all: a control character, or bytes that are not UTF-8. XML 1.0 has no way of
// escaping either — `&#1;` is as much an error as the character itself — so the
// only honest answer is to refuse it.
var ErrNotWritableText = errors.New("text holds a character an XML document cannot hold")

// ErrNotALanguage is a lyric language that is not written as the code
// MusicXML has for it.
var ErrNotALanguage = errors.New("not a language code, such as nl or pt-BR")

// languageCode is what the xml:lang of a lyric-language may hold: a language
// tag, starting with the two or three letters of an ISO 639 code. The schema
// also lets a longer first part through, but no language has one, and what is
// typed there is the name of the language rather than its code.
var languageCode = regexp.MustCompile(`^[a-zA-Z]{2,3}(-[a-zA-Z0-9]{1,8})*$`)

// byteOrderMark is what some programs start a UTF-8 file with. The decoder does
// not know it, so it is set aside before the document is read and put back in
// front of what is written: it is not this package's to take away.
const byteOrderMark = "\ufeff"

// The order MusicXML puts the elements ChangeMetadata writes in, and the ones
// around them, by the name of the element that holds them. A new element is put
// in front of the first one already there that comes after it, which is where
// the schema (musicxml.xsd) says it goes. A name that is not listed is an
// element the schema does not allow there; it is left where it is and nothing
// is lined up against it.
var (
	scoreHeaderOrder    = []string{"work", "movement-number", "movement-title", "identification", "defaults", "credit", "part-list", "part"}
	workOrder           = []string{"work-number", "work-title", "opus"}
	identificationOrder = []string{"creator", "rights", "encoding", "source", "relation", "miscellaneous"}
	miscellaneousOrder  = []string{"miscellaneous-field"}
	defaultsOrder       = []string{"scaling", "concert-score", "page-layout", "system-layout", "staff-layout", "appearance", "music-font", "word-font", "lyric-font", "lyric-language"}
)

// ChangeMetadata is the document with changes made to what it says about the
// work, the movement, the composers, the lyricists, the languages of the
// lyrics, the copyright and the genres, and with nothing else about it changed.
//
// It is an edit of the text rather than a document written back out of a
// model, and it is deliberately that. This package reads the handful of things
// the scores are listed by and skips everything else in a MusicXML file: the
// notes, the layout, the credits, and the leavings of every program the file
// has been through. Writing the document back out of what was read would be
// writing back the handful and losing the music. So the elements that change
// are found by byte offset and spliced, and every byte outside them is the byte
// it was — the declaration, the doctype, the indentation, the comments, and the
// way each attribute was quoted.
//
// Only what changes is touched. A field the changes leave alone leaves its
// element alone, whatever it says, and so does one that already says what it
// is changed to, even where it was written with a CDATA section or a comment
// in it. An empty value takes its element out, and a `work`, an
// `identification` or a `defaults` left with nothing in it goes with it; a value the document
// has no element for gets one, put where the schema says it goes and indented
// like the elements around it.
//
// A composer or lyricist that is taken out takes out the `creator` elements
// that name them, and nothing else. One that is added is given a `creator` of
// their own after the last one of their kind, or after the last creator when
// there is none of their kind yet, unless the document names them already; a
// creator of their kind that names nobody is filled in first. Every other
// creator — the ones not changed, an arranger, a translator, one with no type
// — is left as it was written. The copyright is written as a run of `rights`
// elements where the first one was, in place of all of them; a type one of
// them had is not kept, because the lines it is written from say nothing about
// which line was about what.
//
// A genre is added and taken out the way a composer is too, as a
// `miscellaneous-field` named genre. The other fields of the `miscellaneous`
// are left as they were.
//
// A language is added and taken out the way a composer is, as a
// `lyric-language` in the `defaults`. One that is added is about all of the
// lyrics; the ones that are left keep the verse they say they are about. Only
// an added language has to be a language code: one the document already had is
// not this change's to refuse.
//
// What comes out is read back the way an upload is read before it is handed
// over, and has to say what the document said with the changes made to it. A
// document that does not is this function's bug rather than the caller's, and
// is refused rather than stored.
func ChangeMetadata(document string, changes MetadataChanges) (string, error) {
	for _, value := range changes.values() {
		if !isWritableText(value) {
			return "", fmt.Errorf("%w: %q", ErrNotWritableText, value)
		}
	}
	for _, language := range changes.AddedLanguages {
		if !languageCode.MatchString(language) {
			return "", fmt.Errorf("%q is %w", language, ErrNotALanguage)
		}
	}

	body, hadMark := strings.CutPrefix(document, byteOrderMark)

	root, err := outline(body)
	if err != nil {
		return "", err
	}
	if root.name != "score-partwise" {
		return "", fmt.Errorf("document is a %s, not a score-partwise", root.name)
	}
	if root.isSelfClosing() {
		return "", errors.New("document is an empty score-partwise, with no part list to put anything in front of")
	}

	before, err := readMetadata(body)
	if err != nil {
		return "", err
	}

	r := rewrite{body: body, unit: indentationStep(body, root)}
	r.work(root, changes.WorkNumber, changes.WorkTitle)
	if changes.MovementNumber != nil {
		r.leaf(root, scoreHeaderOrder, "movement-number", *changes.MovementNumber)
	}
	if changes.MovementTitle != nil {
		r.leaf(root, scoreHeaderOrder, "movement-title", *changes.MovementTitle)
	}
	r.identification(root, changes)
	r.lyricLanguages(root, changes.AddedLanguages, changes.RemovedLanguages)

	written, err := apply(body, r.edits)
	if err != nil {
		return "", err
	}

	after, err := readMetadata(written)
	if err != nil {
		return "", fmt.Errorf("the rewritten document cannot be read: %w", err)
	}
	if want := changes.appliedTo(before); !sameMetadata(after, want) {
		return "", fmt.Errorf("the rewritten document does not say what was written into it: it reads as %+v, want %+v", after, want)
	}

	if hadMark {
		written = byteOrderMark + written
	}
	return written, nil
}

// values are every text the changes would write into a document. The languages
// are not among them: a language code is a stricter thing than text.
func (changes MetadataChanges) values() []string {
	var values []string
	for _, value := range []*string{
		changes.WorkTitle,
		changes.WorkNumber,
		changes.MovementNumber,
		changes.MovementTitle,
		changes.Copyright,
	} {
		if value != nil {
			values = append(values, *value)
		}
	}
	values = append(values, changes.AddedComposers...)
	values = append(values, changes.AddedGenres...)
	return append(values, changes.AddedLyricists...)
}

// appliedTo is metadata as it reads with the changes made to it: what
// ChangeMetadata has to make a document that said metadata say.
func (changes MetadataChanges) appliedTo(metadata Metadata) Metadata {
	if changes.WorkTitle != nil {
		metadata.Work.Title = *changes.WorkTitle
	}
	if changes.WorkNumber != nil {
		metadata.Work.Number = *changes.WorkNumber
	}
	if changes.MovementNumber != nil {
		metadata.MovementNumber = *changes.MovementNumber
	}
	if changes.MovementTitle != nil {
		metadata.MovementTitle = *changes.MovementTitle
	}
	if changes.Copyright != nil {
		metadata.Copyright = strings.Join(CopyrightLines(*changes.Copyright), "\n")
	}
	metadata.Composers = withNamesChanged(metadata.Composers, changes.AddedComposers, changes.RemovedComposers)
	metadata.Lyricists = withNamesChanged(metadata.Lyricists, changes.AddedLyricists, changes.RemovedLyricists)
	metadata.Languages = withNamesChanged(metadata.Languages, changes.AddedLanguages, changes.RemovedLanguages)
	metadata.Genres = withNamesChanged(metadata.Genres, changes.AddedGenres, changes.RemovedGenres)
	return metadata
}

// withNamesChanged is names with the removed ones taken out and the added ones
// that are not among them yet put at the end, compared without the space
// around them.
func withNamesChanged(names, added, removed []string) []string {
	var changed []string
	for _, name := range names {
		if !slices.Contains(removed, strings.TrimSpace(name)) {
			changed = append(changed, name)
		}
	}
	for _, name := range added {
		present := slices.ContainsFunc(changed, func(other string) bool {
			return strings.TrimSpace(other) == name
		})
		if !present {
			changed = append(changed, name)
		}
	}
	return changed
}

// isWritableText says whether every character of value is one XML 1.0 allows
// in a document.
func isWritableText(value string) bool {
	if !utf8.ValidString(value) {
		return false
	}
	for _, r := range value {
		switch {
		case r == '\t', r == '\n', r == '\r':
		case r < 0x20:
			return false
		case r >= 0xD800 && r <= 0xDFFF, r == 0xFFFE, r == 0xFFFF:
			return false
		}
	}
	return true
}

// node is an element of the document as ChangeMetadata needs to know it:
// where it is, rather than what is in it.
type node struct {
	name string
	// typ is the type attribute, which is what tells one creator from another.
	typ string
	// nameAttr is the name attribute, which is what tells one
	// miscellaneous-field from another.
	nameAttr string
	// lang is the xml:lang attribute, which is all a lyric-language says.
	lang string
	// lead is where the whitespace in front of the element starts, or start
	// when there is none. Cutting from here takes the line the element was on
	// with it rather than leaving a blank one behind.
	lead int
	// start is the `<` of the start tag, and openEnd the byte after its `>`.
	start   int
	openEnd int
	// closeFrom is the `<` of the end tag, and end the byte after its `>`. An
	// element written as `<a/>` has neither, and both are openEnd.
	closeFrom int
	end       int
	// text is what the element holds as text, put together the way ReadString
	// does, so that it is compared with what was read out of it on upload.
	text     string
	children []*node
}

func (n *node) isSelfClosing() bool {
	return n.closeFrom == n.end
}

func (n *node) child(name string) *node {
	for _, child := range n.children {
		if child.name == name {
			return child
		}
	}
	return nil
}

// outline walks the document as XML, recording the root, what is directly in
// it, what is in its work, its identification and its defaults, and the fields
// of the miscellaneous. Anything deeper — the notes, the encoding, the margins
// of a page — is read past.
//
// It walks it as XML rather than searching the text: `<work>` inside a comment,
// or a creator whose name reads like markup, is not something a string search
// can tell apart, and a wrong offset here is a document cut in half.
func outline(body string) (*node, error) {
	decoder := xml.NewDecoder(strings.NewReader(body))

	var root *node
	var stack []*node
	// Where the token about to be read starts: tokens run into one another, so
	// where one ended is where the next one begins.
	begins := 0
	// Where the whitespace in front of the token about to be read started, or
	// -1 when what came before it was not whitespace.
	blankFrom := -1

	for {
		token, err := decoder.Token()
		if errors.Is(err, io.EOF) {
			break
		}
		if err != nil {
			return nil, fmt.Errorf("failed to read the document: %w", err)
		}

		isBlank := false
		switch t := token.(type) {
		case xml.StartElement:
			n := &node{name: t.Name.Local, start: begins, lead: begins, openEnd: int(decoder.InputOffset())}
			if blankFrom >= 0 {
				n.lead = blankFrom
			}
			for _, attr := range t.Attr {
				switch attr.Name.Local {
				case "type":
					n.typ = attr.Value
				case "name":
					n.nameAttr = attr.Value
				case "lang":
					n.lang = attr.Value
				}
			}

			depth := len(stack)
			if depth == 0 {
				if root != nil {
					return nil, fmt.Errorf("document has a %s next to its %s", n.name, root.name)
				}
				root = n
			} else {
				parent := stack[depth-1]
				parent.children = append(parent.children, n)
			}

			if isOutlined(stack, n) {
				stack = append(stack, n)
				break
			}
			if err := decoder.Skip(); err != nil {
				return nil, fmt.Errorf("failed to read the document: %w", err)
			}
			n.closeFrom = int(decoder.InputOffset())
			n.end = n.closeFrom

		case xml.EndElement:
			n := stack[len(stack)-1]
			stack = stack[:len(stack)-1]
			n.closeFrom = begins
			n.end = int(decoder.InputOffset())

		case xml.CharData:
			if len(stack) > 0 {
				stack[len(stack)-1].text += string(t)
			}
			isBlank = strings.TrimSpace(string(t)) == ""
		}

		if !isBlank {
			blankFrom = -1
		} else if blankFrom < 0 {
			blankFrom = begins
		}
		begins = int(decoder.InputOffset())
	}

	if root == nil {
		return nil, errors.New("document has no root element")
	}
	return root, nil
}

// isOutlined says whether outline records what is in n, given the elements it
// is in: the root, the elements of the score header ChangeMetadata writes, the
// elements of the work and the identification, and the fields of the
// miscellaneous. The text of those is all that is read, so nothing in them is
// looked into any further. What is in the defaults is recorded as being there
// and not looked into at all: a lyric-language says what it says in its
// attributes.
func isOutlined(stack []*node, n *node) bool {
	switch len(stack) {
	case 0:
		return true
	case 1:
		return slices.Contains([]string{"work", "movement-number", "movement-title", "identification", "defaults"}, n.name)
	case 2:
		return stack[1].name == "work" || stack[1].name == "identification"
	case 3:
		return stack[2].name == "miscellaneous"
	default:
		return false
	}
}

// indentationStep is how much further in the document indents an element than
// the one it is in, judged by what is in the root, so that an element written
// into a work or an identification that has to be made first is indented the
// way its neighbours are. A document that is all on one line has none.
func indentationStep(body string, root *node) string {
	rootIndent, _ := indentation(body, root)
	for _, child := range root.children {
		if indent, laidOut := indentation(body, child); laidOut {
			return strings.TrimPrefix(indent, rootIndent)
		}
	}
	return ""
}

// indentation is the whitespace the line n starts on begins with, and whether
// n starts a line at all.
func indentation(body string, n *node) (string, bool) {
	blank := body[n.lead:n.start]
	at := strings.LastIndexByte(blank, '\n')
	if at < 0 {
		return "", false
	}
	return blank[at+1:], true
}

// edit is a stretch of the document to replace: for a cut a stretch replaced
// by nothing, for an insertion an empty stretch.
type edit struct {
	from int
	to   int
	text string
}

type rewrite struct {
	body  string
	unit  string
	edits []edit
}

func (r *rewrite) add(from, to int, text string) {
	r.edits = append(r.edits, edit{from: from, to: to, text: text})
}

func (r *rewrite) cut(n *node) {
	r.add(n.lead, n.end, "")
}

// leaf makes the element called name in parent hold value, and reports whether
// parent is left with one at all.
func (r *rewrite) leaf(parent *node, order []string, name string, value string) bool {
	existing := parent.child(name)
	switch {
	case existing == nil && value == "":
		return false
	case existing == nil:
		r.insert(parent, order, name, func(string, bool) string { return element(name, "", value) })
	case existing.text == value:
		// Already says it, however it was written down.
	case value == "":
		r.cut(existing)
		return false
	case existing.isSelfClosing():
		r.add(existing.start, existing.end, openTag(r.body, existing)+escape(value)+"</"+name+">")
	default:
		r.add(existing.openEnd, existing.closeFrom, escape(value))
	}
	return true
}

// work writes the work number and title that are changed, into the work the
// document has or into one made for them. A nil one is left as it is.
func (r *rewrite) work(root *node, number, title *string) {
	if number == nil && title == nil {
		return
	}

	existing := root.child("work")
	if existing == nil || existing.isSelfClosing() {
		var children []string
		if number != nil && *number != "" {
			children = append(children, element("work-number", "", *number))
		}
		if title != nil && *title != "" {
			children = append(children, element("work-title", "", *title))
		}
		r.container(root, existing, "work", children)
		return
	}

	before := len(r.edits)
	numberKept := existing.child("work-number") != nil
	if number != nil {
		numberKept = r.leaf(existing, workOrder, "work-number", *number)
	}
	titleKept := existing.child("work-title") != nil
	if title != nil {
		titleKept = r.leaf(existing, workOrder, "work-title", *title)
	}
	emptied := len(r.edits) > before && !numberKept && !titleKept
	if emptied && len(existing.children) == countNamed(existing.children, "work-number", "work-title") {
		// Nothing left in it but what was just taken out: a work that names
		// no work says nothing, and goes. One that was empty already is left
		// as the document had it.
		r.edits = r.edits[:before]
		r.cut(existing)
	}
}

// identification writes the changes to the composers, the lyricists, the
// copyright and the genres, into the identification the document has or into one
// made for them.
func (r *rewrite) identification(root *node, changes MetadataChanges) {
	var copyrightLines []string
	if changes.Copyright != nil {
		copyrightLines = CopyrightLines(*changes.Copyright)
	}

	existing := root.child("identification")
	if existing == nil || existing.isSelfClosing() {
		var children []string
		for _, composer := range changes.AddedComposers {
			children = append(children, element("creator", "composer", composer))
		}
		for _, lyricist := range changes.AddedLyricists {
			children = append(children, element("creator", "lyricist", lyricist))
		}
		for _, line := range copyrightLines {
			children = append(children, element("rights", "", line))
		}
		if len(changes.AddedGenres) > 0 {
			r.container(root, existing, "identification", children, r.miscellaneousWithGenres(changes.AddedGenres))
			return
		}
		r.container(root, existing, "identification", children)
		return
	}

	before := len(r.edits)
	cut := r.creators(existing, "composer", changes.AddedComposers, changes.RemovedComposers)
	cut += r.creators(existing, "lyricist", changes.AddedLyricists, changes.RemovedLyricists)
	if changes.Copyright != nil {
		cut += r.rights(existing, copyrightLines)
	}
	cut += r.genres(existing, changes.AddedGenres, changes.RemovedGenres)
	if cut > 0 && cut == len(existing.children) && len(r.edits)-before == cut {
		// Everything in it was cut and nothing put in its place: an
		// identification that is left with nothing in it says nothing, and
		// goes. One that was empty already is left as the document had it.
		r.edits = r.edits[:before]
		r.cut(existing)
	}
}

// creators takes the creators of one kind that name a removed name out of
// identification, and puts one in for each added name it does not name yet,
// and reports how many of its elements are cut out for it. The creators it
// does not take out are left as they were written.
//
// A creator of the kind that names nobody is filled in with the first added
// names, the way an empty element is filled in for any other field. The rest
// go after the last creator of the kind, or after the last creator of any
// kind when there is none of it, so that the creators stay together where the
// schema has them; with no creator at all, they go where the schema puts the
// first.
func (r *rewrite) creators(identification *node, kind string, added, removed []string) int {
	var ofKind, blank []*node
	var lastCreator *node
	var named []string
	cut := 0
	for _, child := range identification.children {
		if child.name != "creator" {
			continue
		}
		lastCreator = child
		if child.typ != kind {
			continue
		}
		ofKind = append(ofKind, child)
		name := strings.TrimSpace(child.text)
		switch {
		case name == "":
			// Not read out of the document on upload either; see AddOrUpdate.
			blank = append(blank, child)
		case slices.Contains(removed, name):
			r.cut(child)
			cut++
		default:
			named = append(named, name)
		}
	}

	var names []string
	for _, name := range added {
		if !slices.Contains(named, name) && !slices.Contains(names, name) {
			names = append(names, name)
		}
	}

	for len(names) > 0 && len(blank) > 0 {
		empty := blank[0]
		if empty.isSelfClosing() {
			r.add(empty.start, empty.end, openTag(r.body, empty)+escape(names[0])+"</creator>")
		} else {
			r.add(empty.openEnd, empty.closeFrom, escape(names[0]))
		}
		names, blank = names[1:], blank[1:]
	}
	if len(names) == 0 {
		return cut
	}

	run := func(indent string, laidOut bool) string {
		elements := make([]string, 0, len(names))
		for _, name := range names {
			elements = append(elements, element("creator", kind, name))
		}
		return strings.Join(elements, separator(indent, laidOut))
	}

	anchor := lastCreator
	if len(ofKind) > 0 {
		anchor = ofKind[len(ofKind)-1]
	}
	if anchor == nil {
		r.insert(identification, identificationOrder, "creator", run)
		return cut
	}
	// Right after it, as a line of its own indented the way it is. That holds
	// as well when it is being cut: the cut ends where this begins.
	indent, laidOut := indentation(r.body, anchor)
	r.add(anchor.end, anchor.end, separator(indent, laidOut)+run(indent, laidOut))
	return cut
}

// rights makes the rights elements in identification the given lines, one
// each, and reports how many of its elements are cut out for it. It is
// creators for the rights, with every rights element counted whatever its
// type, and the run written without one.
func (r *rewrite) rights(identification *node, lines []string) int {
	var existing []*node
	var current []string
	for _, child := range identification.children {
		if child.name != "rights" {
			continue
		}
		existing = append(existing, child)
		current = append(current, CopyrightLines(child.text)...)
	}
	if slices.Equal(current, lines) {
		return 0
	}

	run := func(indent string, laidOut bool) string {
		elements := make([]string, 0, len(lines))
		for _, line := range lines {
			elements = append(elements, element("rights", "", line))
		}
		return strings.Join(elements, separator(indent, laidOut))
	}

	if len(existing) == 0 {
		r.insert(identification, identificationOrder, "rights", run)
		return 0
	}

	first := existing[0]
	if len(lines) == 0 {
		r.cut(first)
	} else {
		indent, laidOut := indentation(r.body, first)
		r.add(first.start, first.end, run(indent, laidOut))
	}
	for _, other := range existing[1:] {
		r.cut(other)
	}
	if len(lines) == 0 {
		return len(existing)
	}
	return len(existing) - 1
}

// genres takes the genre fields that name a removed genre out of
// identification, and puts one in for each added genre it does not name yet.
// It reports how many of the elements of identification are cut out for it: a
// miscellaneous that is left with no field in it goes.
//
// It is creators for the genres: a field that names no genre is filled in
// first, and the rest go after the last genre there is. Without any, they go
// after the other fields of the first miscellaneous, or into one made for them.
func (r *rewrite) genres(identification *node, added, removed []string) int {
	var miscellaneous, last *node
	var blank []*node
	var named []string
	cut := map[*node]bool{}
	for _, child := range identification.children {
		if child.name != "miscellaneous" {
			continue
		}
		if miscellaneous == nil {
			miscellaneous = child
		}
		for _, field := range child.children {
			if field.name != "miscellaneous-field" || field.nameAttr != genreFieldName {
				continue
			}
			last = field
			genre := strings.TrimSpace(field.text)
			switch {
			case genre == "":
				blank = append(blank, field)
			case slices.Contains(removed, genre):
				cut[field] = true
			default:
				named = append(named, genre)
			}
		}
	}

	var genres []string
	for _, genre := range added {
		if !slices.Contains(named, genre) {
			genres = append(genres, genre)
		}
	}
	for len(genres) > 0 && len(blank) > 0 {
		empty := blank[0]
		if empty.isSelfClosing() {
			r.add(empty.start, empty.end, openTag(r.body, empty)+escape(genres[0])+"</miscellaneous-field>")
		} else {
			r.add(empty.openEnd, empty.closeFrom, escape(genres[0]))
		}
		genres, blank = genres[1:], blank[1:]
	}

	run := func(indent string, laidOut bool) string {
		return strings.Join(genreFields(genres), separator(indent, laidOut))
	}
	switch {
	case len(genres) == 0:
	case last != nil:
		// Right after the last one, whether or not that is cut; see creators.
		indent, laidOut := indentation(r.body, last)
		r.add(last.end, last.end, separator(indent, laidOut)+run(indent, laidOut))
	case miscellaneous == nil:
		r.insert(identification, identificationOrder, "miscellaneous", r.miscellaneousWithGenres(genres))
	case miscellaneous.isSelfClosing():
		indent, laidOut := indentation(r.body, miscellaneous)
		r.add(miscellaneous.start, miscellaneous.end, r.miscellaneousWithGenres(genres)(indent, laidOut))
	default:
		r.insert(miscellaneous, miscellaneousOrder, "miscellaneous-field", run)
	}

	emptied := 0
	for _, child := range identification.children {
		if child.name != "miscellaneous" {
			continue
		}
		var fields []*node
		for _, field := range child.children {
			if cut[field] {
				fields = append(fields, field)
			}
		}
		filled := len(genres) > 0 && slices.Contains(child.children, last)
		if len(fields) > 0 && len(fields) == len(child.children) && !filled {
			r.cut(child)
			emptied++
			continue
		}
		for _, field := range fields {
			r.cut(field)
		}
	}
	return emptied
}

// genreFields are whole miscellaneous-fields, one for each genre.
func genreFields(genres []string) []string {
	fields := make([]string, 0, len(genres))
	for _, genre := range genres {
		fields = append(fields, `<miscellaneous-field name="`+genreFieldName+`">`+escape(genre)+"</miscellaneous-field>")
	}
	return fields
}

// miscellaneousWithGenres writes a miscellaneous with nothing but the genres
// in it, given what insert gives.
func (r *rewrite) miscellaneousWithGenres(genres []string) func(indent string, laidOut bool) string {
	return func(indent string, laidOut bool) string {
		inner := separator(indent+r.unit, laidOut)
		return "<miscellaneous>" +
			inner + strings.Join(genreFields(genres), inner) +
			separator(indent, laidOut) + "</miscellaneous>"
	}
}

// lyricLanguages takes the lyric-languages that name a removed language out of
// the defaults, and puts one in for each added language they do not name yet,
// making the defaults when the document has none. The ones it does not take out
// are left as they were written.
func (r *rewrite) lyricLanguages(root *node, added, removed []string) {
	existing := root.child("defaults")
	if existing == nil || existing.isSelfClosing() {
		var children []string
		for _, language := range added {
			children = append(children, lyricLanguage(language))
		}
		r.container(root, existing, "defaults", children)
		return
	}

	var last *node
	var named []string
	var cut []*node
	for _, child := range existing.children {
		if child.name != "lyric-language" {
			continue
		}
		last = child
		language := strings.TrimSpace(child.lang)
		if slices.Contains(removed, language) {
			cut = append(cut, child)
		} else {
			named = append(named, language)
		}
	}

	var elements []string
	for _, language := range added {
		if !slices.Contains(named, language) {
			elements = append(elements, lyricLanguage(language))
		}
	}

	if len(cut) > 0 && len(cut) == len(existing.children) && len(elements) == 0 {
		// Nothing left in it but what is taken out; see work.
		r.cut(existing)
		return
	}
	for _, child := range cut {
		r.cut(child)
	}
	if len(elements) == 0 {
		return
	}

	run := func(indent string, laidOut bool) string {
		return strings.Join(elements, separator(indent, laidOut))
	}
	if last == nil {
		r.insert(existing, defaultsOrder, "lyric-language", run)
		return
	}
	// Right after the last one, whether or not that is cut; see creators.
	indent, laidOut := indentation(r.body, last)
	r.add(last.end, last.end, separator(indent, laidOut)+run(indent, laidOut))
}

// container writes a work, an identification or defaults the document did not
// have, or had only as an empty `<name/>`, holding the given children, and
// after them the nested ones: elements that hold others, and are written given
// what insert gives. Nothing to put in one is no reason to make it.
func (r *rewrite) container(root *node, empty *node, name string, children []string, nested ...func(indent string, laidOut bool) string) {
	if len(children) == 0 && len(nested) == 0 {
		return
	}

	build := func(indent string, laidOut bool) string {
		inner := indent + r.unit
		var text strings.Builder
		text.WriteString("<" + name + ">")
		for _, child := range children {
			text.WriteString(separator(inner, laidOut))
			text.WriteString(child)
		}
		for _, build := range nested {
			text.WriteString(separator(inner, laidOut))
			text.WriteString(build(inner, laidOut))
		}
		text.WriteString(separator(indent, laidOut))
		text.WriteString("</" + name + ">")
		return text.String()
	}

	if empty != nil {
		indent, laidOut := indentation(r.body, empty)
		r.add(empty.start, empty.end, build(indent, laidOut))
		return
	}
	r.insert(root, scoreHeaderOrder, name, build)
}

// insert puts a new element into parent, in front of the first element already
// there that the schema has after it, or after the last one when there is
// none. build writes the element given the indentation of the line it starts
// on and whether it starts one, since an element that holds others has to
// indent those too.
//
// It goes in at the start of the whitespace in front of that element, as a
// line of its own indented the way that element is. That leaves the element it
// went in front of exactly as it was — and means it lands in the right place
// even when that element is being cut out.
func (r *rewrite) insert(parent *node, order []string, name string, build func(indent string, laidOut bool) string) {
	rank := slices.Index(order, name)
	for _, child := range parent.children {
		if slices.Index(order, child.name) > rank {
			indent, laidOut := indentation(r.body, child)
			r.add(child.lead, child.lead, separator(indent, laidOut)+build(indent, laidOut))
			return
		}
	}

	// Last in the parent. It is indented like the elements already in it, or a
	// step further in than the parent itself when there are none.
	after := parent.openEnd
	if len(parent.children) > 0 {
		after = parent.children[len(parent.children)-1].end
	}
	laidOut := strings.Contains(r.body[after:parent.closeFrom], "\n")
	parentIndent, _ := indentation(r.body, parent)
	indent := parentIndent + r.unit
	for _, child := range parent.children {
		if childIndent, childLaidOut := indentation(r.body, child); childLaidOut {
			indent = childIndent
			break
		}
	}
	r.add(after, after, separator(indent, laidOut)+build(indent, laidOut))
}

// separator is what goes between two elements on the same level: a new line
// indented the way they are, or nothing in a document that is all on one line.
func separator(indent string, laidOut bool) string {
	if !laidOut {
		return ""
	}
	return "\n" + indent
}

func countNamed(nodes []*node, names ...string) int {
	count := 0
	for _, n := range nodes {
		if slices.Contains(names, n.name) {
			count++
		}
	}
	return count
}

// element is a whole element holding text, with a type attribute when typ is
// not empty.
func element(name string, typ string, text string) string {
	open := "<" + name + ">"
	if typ != "" {
		open = "<" + name + ` type="` + escape(typ) + `">`
	}
	return open + escape(text) + "</" + name + ">"
}

// lyricLanguage is a whole lyric-language element naming language.
func lyricLanguage(language string) string {
	return `<lyric-language xml:lang="` + escape(language) + `"/>`
}

// openTag is the start tag of an element written as `<a/>`, as the start tag
// of one that is about to be given something to hold: its attributes as they
// were written, without the slash.
func openTag(body string, n *node) string {
	tag := strings.TrimSuffix(body[n.start:n.openEnd], "/>")
	return strings.TrimRight(tag, " \t\r\n") + ">"
}

// escape writes text the way it has to be written inside an element or an
// attribute. Only what has to be escaped is: `encoding/xml` would also write
// every quote and line break out as a character reference, which is valid and
// which nobody opening the file in an editor wants to read.
func escape(text string) string {
	return strings.NewReplacer("&", "&amp;", "<", "&lt;", ">", "&gt;", `"`, "&quot;").Replace(text)
}

// apply carries out the edits, which may come in any order but may not
// overlap. Two that start at the same place are carried out insertion first,
// in the order they were made: something put in front of an element that is
// also being cut out has to land in front of where it was.
func apply(body string, edits []edit) (string, error) {
	sort.SliceStable(edits, func(i, j int) bool {
		if edits[i].from != edits[j].from {
			return edits[i].from < edits[j].from
		}
		return edits[i].to == edits[i].from && edits[j].to != edits[j].from
	})

	var out strings.Builder
	at := 0
	for _, one := range edits {
		if one.from < at {
			// Every stretch above is a whole element, the inside of one or the
			// gap in front of one, and those do not overlap. Two that do are a
			// bug here, and splicing them anyway would be a document cut in
			// the wrong place.
			return "", fmt.Errorf("edits overlap at byte %d", one.from)
		}
		out.WriteString(body[at:one.from])
		out.WriteString(one.text)
		at = one.to
	}
	out.WriteString(body[at:])
	return out.String(), nil
}

// readMetadata reads the metadata out of document the way an upload reads
// it.
func readMetadata(document string) (Metadata, error) {
	score, err := DeserializeMusicXml(xml.NewDecoder(strings.NewReader(document)))
	if err != nil {
		return Metadata{}, err
	}

	var read Metadata
	if score.Work != nil {
		read.Work = *score.Work
	}
	read.MovementNumber = score.MovementNumber
	read.MovementTitle = score.MovementTitle
	if score.Identification != nil {
		for _, creator := range score.Identification.Creators {
			if strings.TrimSpace(creator.Value) == "" {
				continue
			}
			switch creator.Type {
			case "composer":
				read.Composers = append(read.Composers, creator.Value)
			case "lyricist":
				read.Lyricists = append(read.Lyricists, creator.Value)
			}
		}
	}
	if score.Defaults != nil {
		read.Languages = score.Defaults.LyricLanguages
	}
	read.Copyright = score.Identification.Copyright()
	read.Genres = score.Identification.Genres()
	return read, nil
}

// sameMetadata says whether a and b say the same. The composers, the
// lyricists, the languages and the genres are compared as what they are rather
// than in which order: a name that fills in an empty creator is read where that
// creator was.
func sameMetadata(a, b Metadata) bool {
	sameNames := func(a, b []string) bool {
		return slices.Equal(slices.Sorted(slices.Values(a)), slices.Sorted(slices.Values(b)))
	}
	return a.Work == b.Work &&
		a.MovementNumber == b.MovementNumber &&
		a.MovementTitle == b.MovementTitle &&
		sameNames(a.Composers, b.Composers) &&
		sameNames(a.Lyricists, b.Lyricists) &&
		sameNames(a.Languages, b.Languages) &&
		sameNames(a.Genres, b.Genres) &&
		slices.Equal(CopyrightLines(a.Copyright), CopyrightLines(b.Copyright))
}
