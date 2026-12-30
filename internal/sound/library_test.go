package sound_test

import (
	"crypto/sha256"
	"encoding/binary"
	"encoding/hex"
	"io"
	"os"
	"path/filepath"
	"testing"

	"score/internal/sound"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

const header = `{"format": 1, "credits": [{"title": "VSCO", "makers": ["Someone"], "source": "https://example.com", "licence": "CC0-1.0", "licenceText": "Free.", "changes": "Cut."}]}`

func file(header string, recordings string) []byte {
	content := binary.LittleEndian.AppendUint32([]byte("SNDS"), uint32(len(header)))
	return append(append(content, header...), recordings...)
}

func directoryOf(t *testing.T, files map[string][]byte) string {
	t.Helper()
	directory := t.TempDir()
	for name, content := range files {
		require.NoError(t, os.WriteFile(filepath.Join(directory, name), content, 0o600))
	}
	return directory
}

func TestALibraryKnowsTheSoundsInItsDirectory(t *testing.T) {
	violin := file(header, "a violin")
	library, err := sound.ReadLibrary(directoryOf(t, map[string][]byte{
		"violin.sound": violin,
		"flute.sound":  file(header, "a flute"),
		"CREDITS.md":   []byte("not a sound"),
	}))
	require.NoError(t, err)

	sounds := library.List()
	require.Len(t, sounds, 2)
	assert.Equal(t, "flute", sounds[0].Name)
	assert.Equal(t, "violin", sounds[1].Name)

	digest := sha256.Sum256(violin)
	assert.Equal(t, hex.EncodeToString(digest[:]), sounds[1].Digest)
	assert.Equal(t, int64(len(violin)), sounds[1].Size)
	assert.Equal(t, 1, sounds[1].Format)
	require.Len(t, sounds[1].Credits, 1)
	assert.Equal(t, "Free.", sounds[1].Credits[0].LicenceText)

	opened, err := library.Open(sounds[1])
	require.NoError(t, err)
	content, err := io.ReadAll(opened)
	require.NoError(t, err)
	require.NoError(t, opened.Close())
	assert.Equal(t, violin, content)
}

func TestALibraryWhoseDirectoryIsNotThereIsEmpty(t *testing.T) {
	library, err := sound.ReadLibrary(filepath.Join(t.TempDir(), "nowhere"))
	require.NoError(t, err)
	assert.Empty(t, library.List())

	_, err = library.Get("violin")
	assert.ErrorIs(t, err, sound.ErrNotFound)
}

func TestAnInstrumentIsNotAPath(t *testing.T) {
	directory := directoryOf(t, map[string][]byte{"secret.sound": file(header, "")})
	require.NoError(t, os.Mkdir(filepath.Join(directory, "sounds"), 0o700))
	library, err := sound.ReadLibrary(filepath.Join(directory, "sounds"))
	require.NoError(t, err)

	_, err = library.Get("../secret")
	assert.ErrorIs(t, err, sound.ErrNotFound)
}

func TestALibraryRefusesWhatItCannotServeRightly(t *testing.T) {
	tooLong := binary.LittleEndian.AppendUint32([]byte("SNDS"), 1<<30)
	tests := map[string][]byte{
		"an empty file":           {},
		"something else":          []byte("RIFF    a sound of another kind"),
		"a header cut short":      file(header, "")[:20],
		"a header without an end": tooLong,
		"a header that is broken": file(`{"format": `, ""),
		"no format":               file(`{"credits": [{"title": "VSCO"}]}`, ""),
		"no credits":              file(`{"format": 1}`, ""),
	}
	for name, content := range tests {
		t.Run(name, func(t *testing.T) {
			_, err := sound.ReadLibrary(directoryOf(t, map[string][]byte{"violin.sound": content}))
			assert.ErrorContains(t, err, `"violin"`)
		})
	}

	directory := directoryOf(t, map[string][]byte{"not a directory": {}})
	_, err := sound.ReadLibrary(filepath.Join(directory, "not a directory"))
	assert.Error(t, err)
}
