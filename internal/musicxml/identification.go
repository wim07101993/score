package musicxml

import (
	"encoding/xml"
	"strings"
)

type Identification struct {
	Creators []*TypedText
	Encoding *Encoding
	Rights   []*TypedText
	Relation []*TypedText
}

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
				err = ReadUntilClose(r, el) // IGNORE
			case "source":
				err = ReadUntilClose(r, el)
			default:
				// Not needed here; see ReadObject.
				err = ReadUntilClose(r, el)
			}
			return err
		})

	if id.Encoding == nil && len(id.Creators) == 0 && len(id.Rights) == 0 && len(id.Relation) == 0 {
		return nil, err
	}
	return id, err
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
