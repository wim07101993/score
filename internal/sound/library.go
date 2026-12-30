// Package sound holds the recorded instruments playback plays with. They are
// files the server is given: it reads what they are when it starts, and hands
// them over as they are.
package sound

import (
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"slices"
	"strings"
)

const (
	fileExtension = ".sound"
	fileMagic     = "SNDS"

	// maxHeaderBytes is more than the header of a real file comes near. It is
	// there so that a file that is something else is not read into memory whole.
	maxHeaderBytes = 4 << 20
)

// ErrNotFound is an instrument the library has no sounds of.
var ErrNotFound = errors.New("no sounds found of the instrument")

// Credit is one source the sounds of an instrument were made from.
type Credit struct {
	Title       string   `json:"title"`
	Makers      []string `json:"makers"`
	Source      string   `json:"source"`
	Licence     string   `json:"licence"`
	LicenceText string   `json:"licenceText"`
	Changes     string   `json:"changes"`
}

// Sound is the sounds of one instrument, without the recordings.
type Sound struct {
	Name string
	Size int64
	// Digest is the SHA-256 of the file, in lower-case hex.
	Digest string
	// Format is the version of the format the file is written in.
	Format  int
	Credits []Credit
}

// Library is the sounds the server has. It does not change while the server
// runs.
type Library struct {
	directory string
	sounds    []Sound
}

// ReadLibrary reads which sounds are in the directory. When it is not there,
// there are none: playback is something a server can do without.
func ReadLibrary(directory string) (*Library, error) {
	library := &Library{directory: directory}
	entries, err := os.ReadDir(directory)
	if errors.Is(err, fs.ErrNotExist) {
		return library, nil
	}
	if err != nil {
		return nil, fmt.Errorf("failed to read the sounds directory: %w", err)
	}
	for _, entry := range entries {
		name, isSound := strings.CutSuffix(entry.Name(), fileExtension)
		if !isSound || entry.IsDir() {
			continue
		}
		sound, err := readSound(filepath.Join(directory, entry.Name()))
		if err != nil {
			return nil, fmt.Errorf("failed to read the sounds of %q: %w", name, err)
		}
		sound.Name = name
		library.sounds = append(library.sounds, *sound)
	}
	return library, nil
}

// List is every sound in the library, by name.
func (l *Library) List() []Sound {
	return slices.Clone(l.sounds)
}

// Get is the sounds of one instrument, or ErrNotFound.
func (l *Library) Get(name string) (Sound, error) {
	for _, sound := range l.sounds {
		if sound.Name == name {
			return sound, nil
		}
	}
	return Sound{}, ErrNotFound
}

// Open opens the file of a sound of this library. The caller closes it.
func (l *Library) Open(sound Sound) (io.ReadCloser, error) {
	file, err := os.Open(filepath.Join(l.directory, sound.Name+fileExtension))
	if err != nil {
		return nil, fmt.Errorf("failed to open the sounds of %q: %w", sound.Name, err)
	}
	return file, nil
}

func readSound(path string) (_ *Sound, err error) {
	file, err := os.Open(path)
	if err != nil {
		return nil, err
	}
	defer func() { err = errors.Join(err, file.Close()) }()

	digest := sha256.New()
	content := io.TeeReader(file, digest)

	start := make([]byte, len(fileMagic)+4)
	if _, err := io.ReadFull(content, start); err != nil {
		return nil, fmt.Errorf("the file is too short: %w", err)
	}
	if string(start[:len(fileMagic)]) != fileMagic {
		return nil, errors.New("the file does not hold sounds")
	}
	headerBytes := binary.LittleEndian.Uint32(start[len(fileMagic):])
	if headerBytes > maxHeaderBytes {
		return nil, fmt.Errorf("the header is %d bytes, more than the %d it can be", headerBytes, maxHeaderBytes)
	}

	headerJson := make([]byte, headerBytes)
	if _, err := io.ReadFull(content, headerJson); err != nil {
		return nil, fmt.Errorf("the header is cut short: %w", err)
	}
	var header struct {
		Format  int      `json:"format"`
		Credits []Credit `json:"credits"`
	}
	if err := json.Unmarshal(headerJson, &header); err != nil {
		return nil, fmt.Errorf("the header cannot be read: %w", err)
	}
	if header.Format < 1 {
		return nil, errors.New("the header does not say which format the file is in")
	}
	// Nobody can use recordings rightly without knowing whose they are.
	if len(header.Credits) == 0 {
		return nil, errors.New("the header does not say whose recordings these are")
	}

	rest, err := io.Copy(io.Discard, content)
	if err != nil {
		return nil, err
	}
	return &Sound{
		Size:    int64(len(start)) + int64(headerBytes) + rest,
		Digest:  hex.EncodeToString(digest.Sum(nil)),
		Format:  header.Format,
		Credits: header.Credits,
	}, nil
}
