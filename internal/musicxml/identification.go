package musicxml

import (
	"encoding/xml"
	"slices"
	"strings"
)

type Identification struct {
	Creators []*TypedText
	Encoding *Encoding
	Rights   []*TypedText
	Relation []*TypedText
	// Miscellaneous is every miscellaneous-field, in the order of the document.
	Miscellaneous []*MiscellaneousField
}

// MiscellaneousField is something a document says about itself that MusicXML
// has no element for, under the name of what it is.
type MiscellaneousField struct {
	Name  string
	Value string
}

// genreFieldName is the name of the miscellaneous-field that says a genre of a
// score.
const genreFieldName = "genre"

func readIdentification(r xml.TokenReader, element xml.StartElement) (id *Identification, err error) {
	id = &Identification{}
	err = ReadObject(r, element,
		// None of its attributes are needed; see ReadObject.
		nil,
		func(el xml.StartElement) error {
			switch el.Name.Local {
			case "creator":
				creator, err := readTypedText(r, el)
				if err != nil {
					return err
				}
				id.Creators = append(id.Creators, creator)
			case "rights":
				rights, err := readTypedText(r, el)
				if err != nil {
					return err
				}
				id.Rights = append(id.Rights, rights)
			case "encoding":
				if id.Encoding != nil {
					return &FieldAlreadySet{element, el}
				}
				id.Encoding, err = readEncoding(r, el)
			case "relation":
				relation, err := readTypedText(r, el)
				if err != nil {
					return err
				}
				id.Relation = append(id.Relation, relation)
			case "miscellaneous":
				fields, err := readMiscellaneous(r, el)
				if err != nil {
					return err
				}
				id.Miscellaneous = append(id.Miscellaneous, fields...)
			case "source":
				err = ReadUntilClose(r, el)
			default:
				// Not needed here; see ReadObject.
				err = ReadUntilClose(r, el)
			}
			return err
		})

	if id.Encoding == nil && len(id.Creators) == 0 && len(id.Rights) == 0 && len(id.Relation) == 0 && len(id.Miscellaneous) == 0 {
		return nil, err
	}
	return id, err
}

func readMiscellaneous(r xml.TokenReader, element xml.StartElement) (fields []*MiscellaneousField, err error) {
	err = ReadObject(r, element, nil, func(el xml.StartElement) error {
		if el.Name.Local != "miscellaneous-field" {
			// Not needed here; see ReadObject.
			return ReadUntilClose(r, el)
		}
		field := &MiscellaneousField{}
		for _, attr := range el.Attr {
			if attr.Name.Local == "name" {
				field.Name = attr.Value
			}
		}
		value, err := ReadString(r, el)
		if err != nil {
			return err
		}
		field.Value = value
		fields = append(fields, field)
		return nil
	})
	return fields, err
}

// Genres is what every miscellaneous-field called genre says, once, in the
// order of the document and without the space around it. MusicXML has no
// element for a genre, and this is where it says what it has no element for
// goes. A field that says nothing names no genre.
func (id *Identification) Genres() []string {
	if id == nil {
		return nil
	}
	var genres []string
	for _, field := range id.Miscellaneous {
		if field.Name != genreFieldName {
			continue
		}
		genre := strings.TrimSpace(field.Value)
		if genre != "" && !slices.Contains(genres, genre) {
			genres = append(genres, genre)
		}
	}
	return genres
}

// Copyright is what the rights of the document say, as one text: the lines of
// every rights element after one another, each without the space around it,
// and without the blank ones. The type of a rights element — that it is about
// the music, or the words — is not part of it.
func (id *Identification) Copyright() string {
	if id == nil {
		return ""
	}
	var lines []string
	for _, rights := range id.Rights {
		lines = append(lines, CopyrightLines(rights.Value)...)
	}
	return strings.Join(lines, "\n")
}

// CopyrightLines is a copyright as the lines it is written in, each without
// the space around it, and without the blank ones: what a rights element is
// written for each of, and what two copyrights are compared by.
func CopyrightLines(text string) []string {
	var lines []string
	for _, line := range strings.Split(text, "\n") {
		if line = strings.TrimSpace(line); line != "" {
			lines = append(lines, line)
		}
	}
	return lines
}
