package sound_test

import (
	"crypto/sha256"
	"encoding/hex"
	"io"
	"os"
	"path/filepath"
	"testing"

	"score/internal/sound"

	"github.com/stretchr/testify/assert"
	"github.com/stretchr/testify/require"
)

func directoryOf(t *testing.T, files map[string][]byte) string {
	t.Helper()
	directory := t.TempDir()
	for name, content := range files {
		require.NoError(t, os.WriteFile(filepath.Join(directory, name), content, 0o600))
	}
	return directory
}

func TestALibraryKnowsTheSoundsInItsDirectory(t *testing.T) {
	violin := []byte("a violin")
	library, err := sound.ReadLibrary(directoryOf(t, map[string][]byte{
		"violin.sf3": violin,
		"flute.sf3":  []byte("a flute"),
		"CREDITS.md": []byte("not a sound"),
	}))
	require.NoError(t, err)

	sounds := library.List()
	require.Len(t, sounds, 2)
	assert.Equal(t, "flute", sounds[0].Name)
	assert.Equal(t, "violin", sounds[1].Name)

	digest := sha256.Sum256(violin)
	assert.Equal(t, hex.EncodeToString(digest[:]), sounds[1].Digest)
	assert.Equal(t, int64(len(violin)), sounds[1].Size)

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
	directory := directoryOf(t, map[string][]byte{"secret.sf3": []byte("a secret")})
	require.NoError(t, os.Mkdir(filepath.Join(directory, "sounds"), 0o700))
	library, err := sound.ReadLibrary(filepath.Join(directory, "sounds"))
	require.NoError(t, err)

	_, err = library.Get("../secret")
	assert.ErrorIs(t, err, sound.ErrNotFound)
}

func TestADirectoryThatCannotBeReadIsTold(t *testing.T) {
	directory := directoryOf(t, map[string][]byte{"not a directory": {}})
	_, err := sound.ReadLibrary(filepath.Join(directory, "not a directory"))
	assert.Error(t, err)
}
