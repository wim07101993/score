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

func TestALibraryKnowsTheSoundsInItsDirectory(t *testing.T) {
	directory := t.TempDir()
	violin := []byte("a violin")
	require.NoError(t, os.WriteFile(filepath.Join(directory, "violin.sf3"), violin, 0o600))
	require.NoError(t, os.WriteFile(filepath.Join(directory, "flute.sf3"), []byte("a flute"), 0o600))
	require.NoError(t, os.WriteFile(filepath.Join(directory, "CREDITS.md"), []byte("not a sound"), 0o600))

	library, err := sound.ReadLibrary(t.Context(), directory)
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
	library, err := sound.ReadLibrary(t.Context(), filepath.Join(t.TempDir(), "nowhere"))
	require.NoError(t, err)
	assert.Empty(t, library.List())

	_, err = library.Get("violin")
	assert.ErrorIs(t, err, sound.ErrNotFound)
}

func TestAnInstrumentThatCannotBeReadIsLeftOut(t *testing.T) {
	directory := t.TempDir()
	require.NoError(t, os.WriteFile(filepath.Join(directory, "violin.sf3"), []byte("a violin"), 0o600))
	require.NoError(t, os.Symlink("nowhere", filepath.Join(directory, "flute.sf3")))

	library, err := sound.ReadLibrary(t.Context(), directory)
	require.NoError(t, err)
	require.Len(t, library.List(), 1)
	assert.Equal(t, "violin", library.List()[0].Name)
}

func TestAnInstrumentIsNotAPath(t *testing.T) {
	directory := t.TempDir()
	require.NoError(t, os.WriteFile(filepath.Join(directory, "secret.sf3"), []byte("a secret"), 0o600))
	require.NoError(t, os.Mkdir(filepath.Join(directory, "sounds"), 0o700))
	library, err := sound.ReadLibrary(t.Context(), filepath.Join(directory, "sounds"))
	require.NoError(t, err)

	_, err = library.Get("../secret")
	assert.ErrorIs(t, err, sound.ErrNotFound)
}

func TestADirectoryThatCannotBeReadIsTold(t *testing.T) {
	file := filepath.Join(t.TempDir(), "not a directory")
	require.NoError(t, os.WriteFile(file, nil, 0o600))
	_, err := sound.ReadLibrary(t.Context(), file)
	assert.Error(t, err)
}
