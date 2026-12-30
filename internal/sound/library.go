// Package sound holds the recorded instruments playback plays with. They are
// sound fonts the server is given: it looks which ones there are when it starts,
// and hands them over as they are.
package sound

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"slices"
	"strings"
)

const fileExtension = ".sf3"

// ErrNotFound is an instrument the library has no sounds of.
var ErrNotFound = errors.New("no sounds found of the instrument")

// Sound is the sounds of one instrument, without the recordings.
type Sound struct {
	Name string
	Size int64
	// Digest is the SHA-256 of the file, in lower-case hex.
	Digest string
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
		size, digest, err := measure(filepath.Join(directory, entry.Name()))
		if err != nil {
			return nil, fmt.Errorf("failed to read the sounds of %q: %w", name, err)
		}
		library.sounds = append(library.sounds, Sound{Name: name, Size: size, Digest: digest})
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

func measure(path string) (size int64, digest string, err error) {
	file, err := os.Open(path)
	if err != nil {
		return 0, "", err
	}
	defer func() { err = errors.Join(err, file.Close()) }()

	hash := sha256.New()
	if size, err = io.Copy(hash, file); err != nil {
		return 0, "", err
	}
	return size, hex.EncodeToString(hash.Sum(nil)), nil
}
