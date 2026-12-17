package musicxml

import (
	"encoding/xml"
	"errors"
	"fmt"
	"io"
	"slices"
	"sort"
	"strings"
	"unicode/utf8"
)

// Metadata is what a score says about itself that an editor of the library
// may want it to say differently: what the piece is called and numbered, who
// wrote it, and whose rights it is under. It is the part of the score header
// ReplaceMetadata writes.
//
// What the score is played on and what its lyrics are in are not here. They
// are read out of the parts and the lyrics, and a document that said otherwise
// in its header would only be a document that disagrees with itself.
type Metadata struct {
	Work           Work
	MovementNumber string
	MovementTitle  string
	Composers      []string
	Lyricists      []string
	// Copyright is written as a rights element for each of its lines; see
	// Identification.Copyright. Nil leaves the rights the document has as
	// they are: a client that does not know there is a copyright cannot be
	// taken to say there is none.
	Copyright *string
}

// ErrNotWritableText is a value that cannot be written into an XML document at
// all: a control character, or bytes that are not UTF-8. XML 1.0 has no way of
// escaping either — `&#1;` is as much an error as the character itself — so the
// only honest answer is to refuse it.
var ErrNotWritableText = errors.New("text holds a character an XML document cannot hold")

// byteOrderMark is what some programs start a UTF-8 file with. The decoder does
// not know it, so it is set aside before the document is read and put back in
// front of what is written: it is not this package's to take away.
const byteOrderMark = "\ufeff"

// The order MusicXML puts the elements ReplaceMetadata writes in, and the ones
// around them, by the name of the element that holds them. A new element is put
// in front of the first one already there that comes after it, which is where
// the schema (musicxml.xsd) says it goes. A name that is not listed is an
// element the schema does not allow there; it is left where it is and nothing
// is lined up against it.
var (
	scoreHeaderOrder    = []string{"work", "movement-number", "movement-title", "identification", "defaults", "credit", "part-list", "part"}
	workOrder           = []string{"work-number", "work-title", "opus"}
	identificationOrder = []string{"creator", "rights", "encoding", "source", "relation", "miscellaneous"}
)

// ReplaceMetadata is the document, saying what metadata says about the work,
// the movement, the composers, the lyricists and the copyright, and with
// nothing else about it changed.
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
// Only what differs is touched. A field that already says what metadata says
// leaves its element as it was, even where it was written with a CDATA section
// or a comment in it. An empty value takes its element out, and a `work` or an
// `identification` left with nothing in it goes with it; a value the document
// has no element for gets one, put where the schema says it goes and indented
// like the elements around it. The composers and the lyricists are written as
// a run of `creator` elements where the first of their kind was; any other
// creator — an arranger, a translator, one with no type — is left alone. The
// copyright is written as a run of `rights` elements where the first one was,
// in place of all of them; a type one of them had is not kept, because the
// lines it is written from say nothing about which line was about what.
//
// What comes out is read back the way an upload is read before it is handed
// over, and has to say what metadata says. A document that does not is this
// function's bug rather than the caller's, and is refused rather than stored.
func ReplaceMetadata(document string, metadata Metadata) (string, error) {
	for _, value := range metadataValues(metadata) {
		if !isWritableText(value) {
			return "", fmt.Errorf("%w: %q", ErrNotWritableText, value)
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

	r := rewrite{body: body, unit: indentationStep(body, root)}
	r.work(root, metadata.Work)
	r.leaf(root, scoreHeaderOrder, "movement-number", metadata.MovementNumber)
	r.leaf(root, scoreHeaderOrder, "movement-title", metadata.MovementTitle)
	r.identification(root, metadata.Composers, metadata.Lyricists, metadata.Copyright)

	written, err := apply(body, r.edits)
	if err != nil {
		return "", err
	}
	if hadMark {
		written = byteOrderMark + written
	}

	if err := readsAs(strings.TrimPrefix(written, byteOrderMark), metadata); err != nil {
		return "", fmt.Errorf("the rewritten document does not say what was written into it: %w", err)
	}
	return written, nil
}

func metadataValues(metadata Metadata) []string {
	values := []string{
		metadata.Work.Title,
		metadata.Work.Number,
		metadata.MovementNumber,
		metadata.MovementTitle,
	}
	values = append(values, metadata.Composers...)
	values = append(values, metadata.Lyricists...)
	if metadata.Copyright != nil {
		values = append(values, *metadata.Copyright)
	}
	return values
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

// node is an element of the document as ReplaceMetadata needs to know it:
// where it is, rather than what is in it.
type node struct {
	name string
	// typ is the type attribute, which is what tells one creator from another.
	typ string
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
// it, and what is in its work and its identification. Anything deeper — the
// notes, the encoding — is read past.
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
				if attr.Name.Local == "type" {
					n.typ = attr.Value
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
// is in: the root, the elements of the score header ReplaceMetadata writes, and
// the elements of the work and the identification. The text of those is all
// that is read, so nothing in them is looked into any further.
func isOutlined(stack []*node, n *node) bool {
	switch len(stack) {
	case 0:
		return true
	case 1:
		return slices.Contains([]string{"work", "movement-number", "movement-title", "identification"}, n.name)
	case 2:
		return stack[1].name == "work" || stack[1].name == "identification"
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

// work writes the work number and title, into the work the document has or
// into one made for them.
func (r *rewrite) work(root *node, work Work) {
	existing := root.child("work")
	if existing == nil || existing.isSelfClosing() {
		var children []string
		if work.Number != "" {
			children = append(children, element("work-number", "", work.Number))
		}
		if work.Title != "" {
			children = append(children, element("work-title", "", work.Title))
		}
		r.container(root, existing, "work", children)
		return
	}

	before := len(r.edits)
	kept := r.leaf(existing, workOrder, "work-number", work.Number)
	kept = r.leaf(existing, workOrder, "work-title", work.Title) || kept
	emptied := len(r.edits) > before && !kept
	if emptied && len(existing.children) == countNamed(existing.children, "work-number", "work-title") {
		// Nothing left in it but what was just taken out: a work that names
		// no work says nothing, and goes. One that was empty already is left
		// as the document had it.
		r.edits = r.edits[:before]
		r.cut(existing)
	}
}

// identification writes the composers and the lyricists, into the
// identification the document has or into one made for them.
func (r *rewrite) identification(root *node, composers []string, lyricists []string, copyright *string) {
	var copyrightLines []string
	if copyright != nil {
		copyrightLines = CopyrightLines(*copyright)
	}

	existing := root.child("identification")
	if existing == nil || existing.isSelfClosing() {
		var children []string
		for _, composer := range composers {
			children = append(children, element("creator", "composer", composer))
		}
		for _, lyricist := range lyricists {
			children = append(children, element("creator", "lyricist", lyricist))
		}
		for _, line := range copyrightLines {
			children = append(children, element("rights", "", line))
		}
		r.container(root, existing, "identification", children)
		return
	}

	before := len(r.edits)
	cut := r.creators(existing, "composer", composers)
	cut += r.creators(existing, "lyricist", lyricists)
	if copyright != nil {
		cut += r.rights(existing, copyrightLines)
	}
	if cut > 0 && cut == len(existing.children) && len(composers) == 0 && len(lyricists) == 0 && len(copyrightLines) == 0 {
		// An identification that is left with nothing in it says nothing, and
		// goes. One that was empty already is left as the document had it.
		r.edits = r.edits[:before]
		r.cut(existing)
	}
}

// creators makes the creators of one kind in identification the given names,
// in that order, and reports how many of its elements are cut out for it.
func (r *rewrite) creators(identification *node, kind string, names []string) int {
	var existing []*node
	var current []string
	for _, child := range identification.children {
		if child.name != "creator" || child.typ != kind {
			continue
		}
		existing = append(existing, child)
		// A creator with no name is not one anybody could find a score by, and
		// is not read out of the document on upload either; see AddOrUpdate.
		if strings.TrimSpace(child.text) != "" {
			current = append(current, child.text)
		}
	}
	if slices.Equal(current, names) {
		return 0
	}

	run := func(indent string, laidOut bool) string {
		elements := make([]string, 0, len(names))
		for _, name := range names {
			elements = append(elements, element("creator", kind, name))
		}
		return strings.Join(elements, separator(indent, laidOut))
	}

	if len(existing) == 0 {
		r.insert(identification, identificationOrder, "creator", run)
		return 0
	}

	first := existing[0]
	if len(names) == 0 {
		r.cut(first)
	} else {
		indent, laidOut := indentation(r.body, first)
		r.add(first.start, first.end, run(indent, laidOut))
	}
	for _, other := range existing[1:] {
		r.cut(other)
	}
	if len(names) == 0 {
		return len(existing)
	}
	return len(existing) - 1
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

// container writes a work or an identification the document did not have, or
// had only as an empty `<name/>`, holding the given children. Nothing to put in
// one is no reason to make it.
func (r *rewrite) container(root *node, empty *node, name string, children []string) {
	if len(children) == 0 {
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

// readsAs reads document the way an upload is read, and says whether it holds
// metadata.
func readsAs(document string, metadata Metadata) error {
	score, err := DeserializeMusicXml(xml.NewDecoder(strings.NewReader(document)))
	if err != nil {
		return err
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

	copyright := score.Identification.Copyright()
	read.Copyright = &copyright

	if read.Work != metadata.Work ||
		read.MovementNumber != metadata.MovementNumber ||
		read.MovementTitle != metadata.MovementTitle ||
		!slices.Equal(read.Composers, metadata.Composers) ||
		!slices.Equal(read.Lyricists, metadata.Lyricists) ||
		(metadata.Copyright != nil && copyright != strings.Join(CopyrightLines(*metadata.Copyright), "\n")) {
		return fmt.Errorf("it reads as %+v, copyright %q", read, copyright)
	}
	return nil
}
