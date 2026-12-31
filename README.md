# Score

Application to manage sheet-music.

## Installing

The [latest release](https://github.com/wim07101993/score/releases/latest)
carries the app for each platform it is built for. `VERSION` below stands for
the release's tag, such as `v1.2.3`.

### Linux

There are two downloads, holding the same build: an AppImage
(`score-VERSION-linux-x64.AppImage`), one file that runs from wherever it is
put, and a tarball (`score-VERSION-linux-x64.tar.gz`) to unpack yourself.

Both need these from the system, which most desktops already have:

- **GTK 3.**
- **libsecret and a keyring running in the session**, such as GNOME Keyring or
  KWallet. The sign-in is kept there, so that the app does not ask for it again
  at every start. On Debian and Ubuntu libsecret is `libsecret-1-0`, on Fedora
  `libsecret`, on Arch `libsecret`.
- **FUSE, for the AppImage only**: `fusermount`, from the `fuse3` package on
  most distributions. Where there is none, start the AppImage with
  `--appimage-extract-and-run`, which unpacks it to a temporary directory
  first.

#### The AppImage

```bash
$ mkdir -p ~/.local/bin
$ mv ~/Downloads/score-VERSION-linux-x64.AppImage ~/.local/bin/score.AppImage
$ chmod +x ~/.local/bin/score.AppImage
$ ~/.local/bin/score.AppImage
```

An AppImage does not add itself to the application menu. A tool such as
[Gear Lever](https://flathub.org/apps/it.mijorus.gearlever) or
[AppImageLauncher](https://github.com/TheAssassin/AppImageLauncher) does that
for you; by hand, take the entry and the icon out of the AppImage and point the
entry at where the AppImage is:

```bash
$ cd "$(mktemp -d)"
$ ~/.local/bin/score.AppImage --appimage-extract app.wvl.score.desktop
$ ~/.local/bin/score.AppImage --appimage-extract app.wvl.score.png
$ install -Dm644 squashfs-root/app.wvl.score.png \
    ~/.local/share/icons/hicolor/256x256/apps/app.wvl.score.png
$ mkdir -p ~/.local/share/applications
$ sed "s|^Exec=.*|Exec=$HOME/.local/bin/score.AppImage|" \
    squashfs-root/app.wvl.score.desktop \
    > ~/.local/share/applications/app.wvl.score.desktop
```

The entry is named after the app's id, which is what the desktop matches the
running window to, so the dock and the task switcher show its icon too.

To update, replace `~/.local/bin/score.AppImage` with the new release's. The
entry keeps pointing at it. To remove the app, delete that file and, if you
added them, the entry and the icon.

#### The tarball

```bash
$ mkdir -p ~/.local/opt/score
$ tar -xzf ~/Downloads/score-VERSION-linux-x64.tar.gz -C ~/.local/opt/score
$ ~/.local/opt/score/score
```

The `score` binary has to stay next to the `lib/` and `data/` directories it
was unpacked with. To start it from anywhere, link it onto your `PATH` rather
than moving it:
`ln -s ~/.local/opt/score/score ~/.local/bin/score`. A menu entry is made the
same way as for the AppImage, with
[frontend/linux/packaging/app.wvl.score.desktop](frontend/linux/packaging/app.wvl.score.desktop)
and `~/.local/opt/score/data/app_icon.png`, and with `Exec=` pointing at the
binary.

### Windows

Unzip `score-VERSION-windows-x64.zip` anywhere, and start `score.exe` from
there. It needs nothing else installed.

### Android

Install `score-VERSION-android.apk` from the release. Android asks once to
allow installing apps from the browser or file manager you open it with.

### The web

The web app needs nothing installed. It can be installed from the browser
(the install button in the address bar, or *Add to Home Screen* on a phone),
and it works offline after it has been opened once with a network.

On every platform, only one copy of the app runs at a time: starting it again
brings the open window to the front.

## The API

The API is described in [api/openapi-spec.yaml](api/openapi-spec.yaml), and the
server that serves it is generated from that document by
[ogen](https://github.com/ogen-go/ogen) into [internal/api](internal/api). The
document is the source of truth: which paths there are, which methods they
answer, which parameters they read, which roles they ask for and what comes
back are all decided there, and the code that routes, reads and validates a
request follows from it.

It is one document spread over many files, a slice per endpoint:

```
api/
├── openapi-spec.yaml            the outline: which paths there are
├── endpoints/
│   ├── healthz/
│   │   ├── methods.yaml         what GET /healthz answers to
│   │   └── get_healthz_response.yaml
│   ├── scores/
│   │   ├── methods.yaml         what GET /scores answers to
│   │   ├── get_scores_response.yaml
│   │   ├── listed_score.yaml    a score, or what is left of a deleted one
│   │   ├── write_score_metadata.yaml
│   │   ├── metadata/
│   │   │   └── recalculations/
│   │   │       ├── methods.yaml what POST /scores/metadata/recalculations answers to
│   │   │       ├── recalculation.yaml
│   │   │       └── by_id/
│   │   │           └── methods.yaml what GET …/recalculations/{recalculationId} answers to
│   │   └── by_id/
│   │       ├── methods.yaml     what GET, PUT and DELETE /scores/{scoreId} answer to
│   │       ├── favourite/
│   │       │   └── methods.yaml the caller's own; sets and collections have one too
│   │       ├── metadata/
│   │       │   └── methods.yaml what PUT /scores/{scoreId}/metadata answers to
│   │       ├── get_score_response.yaml
│   │       ├── put_score_request.yaml
│   │       └── musicxml_document.yaml
│   ├── sets/
│   │   ├── methods.yaml         what GET /sets answers to
│   │   ├── set.yaml             what more than one of these is written in
│   │   ├── listed_set.yaml      a set, or what is left of a deleted one
│   │   ├── set_entry.yaml
│   │   ├── set_entry_annotations.yaml
│   │   ├── stroke.yaml
│   │   └── by_id/               a resource under a resource is a directory
│   │       ├── methods.yaml         under a directory: the path is the path
│   │       ├── poster/
│   │       │   ├── methods.yaml
│   │       │   ├── etag_header.yaml
│   │       │   └── poster_image.yaml
│   │       └── entries/
│   │           └── by_id/
│   │               ├── methods.yaml
│   │               ├── annotations/
│   │               │   └── methods.yaml
│   │               └── view/
│   │                   └── methods.yaml
│   ├── collections/             the same shape, less the running order
│   │   ├── methods.yaml
│   │   ├── collection.yaml
│   │   ├── listed_collection.yaml
│   │   ├── collection_entry.yaml
│   │   └── by_id/
│   │       ├── methods.yaml
│   │       ├── cover/
│   │       │   ├── methods.yaml     the cover art, and all there is about it
│   │       │   ├── cover_image.yaml
│   │       │   └── etag.yaml
│   │       └── entries/
│   │           └── by_id/
│   │               ├── methods.yaml
│   │               └── view/
│   │                   └── methods.yaml
│   └── sounds/                  the instruments scores are played back with
│       ├── methods.yaml         what GET /sounds answers to
│       ├── get_sounds_response.yaml
│       ├── sound.yaml
│       └── by_name/
│           ├── methods.yaml     what GET /sounds/{soundName} answers to
│           └── etag.yaml
├── parameters/                  what the endpoints read out of a request
├── responses/                   what a failure comes back as, a file per status
├── schemas/                     what more than one endpoint is written in
│   ├── problem_details.yaml
│   ├── deleted_resource.yaml    what a listing says about a deleted score, set or collection
│   ├── titled_resource.yaml     a set or collection named in an answer
│   ├── entry_view.yaml          a set and a collection are read the same way
│   └── write_entry_view.yaml
└── security/
    └── oauth2.yaml              how a caller proves who they are
```

Everything an endpoint alone uses lives in its directory; only what more than
one of them uses sits above them, a directory per kind. Adding an endpoint is
adding a directory and a line in the outline.

A request that could not be served is answered with
[RFC 9457](https://www.rfc-editor.org/rfc/rfc9457) problem details, whichever
endpoint it was aimed at and whether it was a handler or the generated server
that turned it down. On top of the five members the RFC names, every failure
carries an `errorCode`: the status code says how a request failed in the terms
http has, and that says which failure it was in the terms this API has. It is
the one an application should branch on — the set it comes from is in
[api/schemas/problem_details.yaml](api/schemas/problem_details.yaml), and it
only ever grows.

What is left to write by hand is what the operations do
([internal/score](internal/score)) and whether a token may perform them
([internal/auth](internal/auth)).

After a change to the document, generate the server again:

```bash
$ go generate ./...
```

The generator is a [tool dependency](https://go.dev/doc/modules/managing-source)
of the module, so nothing has to be installed for that. What it generates is
checked in, and CI fails when it does not match the document. Its settings —
which parts of ogen are used at all — are in [ogen.yml](ogen.yml).

The generator is happy with plenty a reader of the API would not be, so the
document is also linted as a document — every `$ref` lands, every operation says
who may call it and what it answers:

```bash
$ npx --yes @redocly/cli@2.44.1 lint
```

CI runs exactly that. Which rules it holds the document to, and why, is in
[redocly.yaml](redocly.yaml).

## The frontend

The frontend is a Flutter app in [frontend/](frontend), and it is one app: the
same code runs in a browser, on a Linux or Windows desktop and on Android, so
what a player reads off a phone at a gig is the same drawing they read off a
browser at home. How it is built — how a score is drawn, what the lamp on the
page is, and what has to be registered with the provider per platform — is in
[its own README](frontend/README.md).

Two things about it decide how the rest of this document reads:

- **A page reads what is stored and asks for a sync; it never waits on the
  network to draw.** A score is read on a stage and a set is written at a gig,
  and both of those are exactly where there is no network. That goes for the
  web app too: it can be installed from the browser, and once it has been opened
  with a network it opens without one, the app itself kept by a service worker
  and what it knows kept in the browser's storage.
- **What this device prefers is the device's and not the account's.** Which way
  round the app is, and how much light the page a score is drawn on throws, are
  kept on the device and never sent to the server: a player reads off a bright
  laptop at home and a dimmed tablet on a stand as the same person, and neither
  should decide the other.

It replaced a frontend of plain ES modules that drew sheet music with
[OpenSheetMusicDisplay](https://opensheetmusicdisplay.org) and therefore only
ever ran in a browser. That one is gone; the git history has it if something it
decided needs looking up.

### Sets are written online, and read offline

A set or a collection is written to the server first and kept on the device
once the server has taken it. There is no queue of edits waiting to be sent: a
write that cannot reach the server fails there and then, says so, and leaves
what was typed where it was, so that it can be tried again once there is a
network. The one exception is
[what a player draws](#a-player-draws-on-their-own-copy-of-the-music). What the device has is still there to read offline — every set, every
collection and every score it has synced — so a gig without a network is a gig
where the running order can be played, not changed.

A sync only ever brings in what is newer than what the device has, so it never
overwrites an edit the server has already taken with an older copy of it.

A deleted set is kept as a headstone rather than dropped, the same way the
server keeps it: a sync only asks about what changed since the last one, so a
set that was simply forgotten would be fetched straight back in as something
new.

### A set says what the band plays; a view says what one player looks at

An entry carries the key the band plays a song in, which is the arrangement and
the same for everybody. How far one player reads it from there, which parts they
have on screen, and how big it is drawn, is theirs: the saxophone player wants
their part a sixth up with the vocals next to it, the pianist wants the piano
staff alone in the written key, and the one with the tablet across the room
wants all of it twice the size. All of them are looking at the same entry of the
same set.

So an entry carries a `view` as well, and that view belongs to whoever asked for
the set. Everyone it is shared with has their own, everyone writes their own
without being the owner — `PUT /sets/{setId}/entries/{entryId}/view` asks no
more of a player than reading the set does — and nobody is told anything about
anybody else's. What ends up on screen is the two transpositions added, held to
the octave either way the player offers.

None of it touches the score. Both halves are applied to what is drawn, so two
sets can play the same score in different keys, and two players can read the
same set in different keys, without any of them changing anything. That is what
`ScoreView` is: a way of looking at a score, which an entry and a view together
describe and the score page opens with.

Which parts are off screen is set while playing rather than while writing the
set: the parts a score has are in its document, and the document is not read
until the score is drawn. The same goes for how big it is drawn, which is a
pinch on the music itself. So the score page writes the way it is being looked
at back into the view of the entry it was opened from — as that player's own
reading of it, never as the set's.

It writes it as the player changes it, the way everything else about a set is
written as it is changed. There is nothing to press: transposing a song at a
gig and then having to remember to say so is a way of losing it. The writes are
held back a moment, since dragging a transposition across an octave is a
handful of changes and what is worth storing is where they came to rest, and
anything still waiting goes out when the page is left. A score that is still
opening the way the set says it is played writes nothing at all — what is on
screen then is the page catching up, not the player reading.

A pinch is answered by drawing the score again rather than by stretching what is
on screen: the music is laid out to the width it has, so a score that is blown
up is broken over more systems and stays as wide as the screen. Music that had
to be scrolled sideways would be unreadable at a gig. While the fingers are
still down it is stretched, since redrawing every pixel of a pinch would leave
the music trailing behind them, and what is stretched is exactly what letting go
draws.

### A player draws on their own copy of the music

What a player pencils on the music of a set — a breath, a fingering, a circle
around the sharp they keep missing — is theirs the way their view is: everybody
who can read the set has their own, and
`PUT /sets/{setId}/entries/{entryId}/annotations` replaces all of it at once. It
comes along with the entry, so it is there offline, and it moves the set's
`last_changed_at` for the player who drew it and nobody else.

The music is laid out anew for every screen, zoom and choice of parts, so a
stroke is not kept as a place on a page. It is held to the note nearest to it —
a part, a staff, a measure and a moment in that measure — and its points are
measured from there in staff spaces. A circle around a note is around that note
on a phone as well, and goes off screen with its part. What does change is the
room between notes: a line over several measures keeps the length it was drawn
with, and does not stretch along when they are laid out wider.

It belongs to the entry and not to the score: the same score in another set is
clean. An entry that is given another score loses what was drawn on it, for
everybody, as it was on notes that are no longer there.

Drawing works without a network, unlike everything else about a set: it is done
at the gig, and as nobody else sees it there is nobody to disagree with. A device
remembers what was drawn and what was erased since the server last heard of it,
rather than all there is. To send it, it fetches the set, adds that to what is
drawn there by then, and writes the result, so that what was drawn on another
device in the meantime stays. What was drawn on an entry that is gone by then, or
has another score, is dropped. Somebody else signing in on the device drops what
was not sent as well.

### A set plays the music as it was rehearsed

A score belongs to the library, and an editor can correct it at any time: also
the day before the gig. So an entry keeps the music as it was when the score was
put in the set, and `GET /sets/{setId}/entries/{entryId}/score` is what is
played. Every entry has a copy of its own, in `set_entry_snapshots`. What the
score is called is not part of that, and follows the library.

An entry says which version it has by its digest (`score_digest`), and whether
the library has another by now (`has_newer_score`). A score that changes
therefore moves the `last_changed_at` of the sets it is in, so that their
players hear of it. Correcting a title changes the document as well, so that is
another version too.

Nothing changes until the owner of the set asks for it, with a button in the
details of the score that is only there when there is something newer:
`PUT /sets/{setId}/entries/{entryId}/score`. It is for everybody the set is
shared with, as what the band plays is the owner's to say, and the version
before is not kept. What the players drew stays, at the measures it was drawn
at: most changes are corrections, and losing every pencil mark over one wrong
note is worse than a mark that has to be drawn again.

A sync fetches the music of all the sets, so that it is on the device before the
gig. Music that is not, and cannot be fetched, is read from the version of the
score the device has, if any.

### Playback is asked for, and brings its instruments

Playing a score back takes about 60MB of recordings, and not everybody wants
that. So it is a switch in the settings, off until it is turned on, and the app
itself carries none of it: turning it on downloads the
[instruments](#instruments) from the server, all of them, and turning it off
takes them off the device. The switch is the device's own, not the player's.

The app stays usable while they come in. On Android the system downloads them,
which goes on when the app is left and shows one notification with the progress.
A browser and a desktop have nothing like that, so there the app downloads them
itself and shows a bar at the bottom, as Android does when it may not show
notifications. What has arrived is kept: a download that was interrupted fetches
only the rest the next time the app starts, unless it was cancelled, which is
remembered.

Recordings that changed on the server are offered in the settings, and not
fetched unasked. Whose recordings they are is under *Settings, About, Licences*,
read from the files that are on the device.

With playback on, every page that shows a score has a play button, also in a set
and in a collection. What is heard is what is on the screen: the key it is shown
in, without the parts that are hidden, and both follow while the music plays.
Only the instruments of the parts that are shown are loaded, as they take about
ten times their size in memory. The app makes the sound itself, from the notes
and the recordings, with a trimmed copy of a synthesizer in
[packages/dart_melty_soundfont](frontend/packages/dart_melty_soundfont/README.md).
Leaving the app pauses the music. The screen stays on while it plays, as it does
while performing.

### A favourite is the player's own

A player marks the scores, sets and collections they want to find back quickly
with a star, and the star next to the search of each list leaves only those. A
favourite says something about the player and nothing about what they marked, so
like a view it is theirs alone: it asks for no more than reading the thing does,
and nobody else is told.

```
PUT    /scores/{scoreId}/favourite    204, also when it was one already
DELETE /scores/{scoreId}/favourite    204, also when it was none
```

Sets and collections have the same two, and all three say `is_favourite` to
whoever asks. One that is no favourite any more is remembered as that, so that
the player's other devices hear of it at their next sync.

For a set or a collection, marking it moves its `last_changed_at` for the player
who did, as a view does. A score's stays where it is, although it does turn up
in the player's change window: a device tells by that moment whether the
document it kept is still the right one, and would fetch every favourite again.

The scores on a device stay there when somebody else signs in, since they are
everybody's. Whose favourites they are is not, so that is forgotten, and the
next sync asks for all of the scores again to learn it anew.

### Not every song has a score

Half of what a band plays is on paper, in a folder, on a stand. A running order
that could only name what has been uploaded is not the running order, so an
entry may have no score at all: a place in the gig with nothing to open, called
by whatever is written next to it. The way through a set steps to it like any
other song and says what it is when it gets there — stepping over it would have
the player looking at the wrong song when the band starts the next one. When
somebody gets round to uploading it, the same entry is given a score and keeps
its place and everything anybody said about it.

### What a score says about itself is corrected in the score

The title, the numbers and the names a score is listed by are read out of its
MusicXML when it is uploaded, and what a notation program wrote there is often
not what a library wants to be searched by: "Untitled score", a composer in the
lyricist's field, a page number in the title. An editor corrects them on the
score page, and `PUT /scores/{scoreId}/metadata` writes them into the document
as well as into the listing, so that a download, a re-upload elsewhere or the
next notation program to open it says the same as the library does.

The document is edited, not written again, and only with what the editor
changed. What they send is compared with what they started from — the app sends
that along as `before`: what it last wrote, or the score as it was opened — and
a field they left alone leaves its element alone, an added name is one `creator` more
after the others of its kind, and a name taken out takes out only its own. The
languages of the lyrics go the same way, as `lyric-language` elements holding a
language code such as `nl` or `pt-BR`. A
listing read by an older server can say less than its document, and correcting
the title of such a score does not take out the lyricist nobody was shown; the
listing is read out of the document again afterwards, and shows them. The rest
of the document, down to the byte, is what was uploaded, and an element that
was not there yet is put where the MusicXML schema has it. Before
it is stored the result is read back the way an upload is read, and a write
whose document would not say exactly what was asked is refused. MusicXML has no
element for a genre, so each is written as a `miscellaneous-field` named
`genre` in the `identification`. Tags are the exception: they are not in the
document at all, so they are the library's and live in the listing alone, and
replacing a score keeps them. The instruments are not editable at all: they are
read from the music — the parts — and changing what the listing says without
changing the music would make it say something the score does not.

Because the document is the source, the listing can always be read out of it
again. A recalculation does that for every score, the way an upload reads a
document today, and corrects each listing that says something else: one stored
by a server that read documents wrongly — that once put a lyricist among the
composers — or that did not read a kind of creator yet. Only the scores whose
listing changes move into the next sync window, the tags stay as they are, and
a document that cannot be read keeps its listing and is named.

It takes as long as the library is large, so it is a job rather than a request.
`POST /scores/metadata/recalculations` queues one and answers `202 Accepted`
with its id, and `GET /scores/metadata/recalculations/{recalculationId}` follows
it: waiting, running — how many documents of how many, and what it corrected so
far — or over. One runs at a time and at most one waits behind it; asking while
one waits is refused with `409` naming that one, since it has not started and
will read everything a second one would. The queue is a table rather than
something the server holds in memory, so a recalculation that was running when
the server stopped is run again from the start when it comes back, unless it is
started with `-skip-interrupted-recalculation`. That assumes one server: a
second one starting while the first runs a recalculation would take it for
interrupted.

It is written as it is changed, like a set: a field when it is left, a name
when it is added or taken out, held back a moment so a handful of changes is one
write. Like a set it is written online only; a write that cannot get through
says so and keeps what was typed. A device that kept the old document fetches
the new one the next time it opens the score with a network: what it kept
remembers which change of the score it was fetched at.

### A score is deleted for everybody, and only once nothing plays it

An editor deletes a score from its page, after saying yes to a question that
says it cannot be undone. `DELETE /scores/{scoreId}` takes the same role as
uploading one, and it needs the server: the score is gone from the library
everybody reads from, so a delete kept on one device to be sent later would
have it gone there and on every stand still.

A score that is in a set or a collection is not deleted, whoever's it is:
nothing is taken out of somebody's gig or book behind their back. The server
answers `409` with `score_in_use`, naming the collections and the sets the
editor can read, and counting the sets of other people, whose names are not
theirs to know, and the app says that and deletes nothing.

The server keeps the id of a deleted score with when it went, in
`deleted_scores`, the way it keeps deleted sets and collections, and the change
window of the scores lists it as nothing but that — to a client that asks with
`Include-Deleted=true`. Sets and collections list their deleted ones always;
scores could not be deleted at first, and the builds from then read every item
of the listing as a score, so without the parameter the listing is what it was
before. A device drops the score at its next sync, and the document it kept of
it along with it. Uploading a
document under the same id again makes it a score again, listed as changed.

### A set is a gig; a collection is a book

The other way a player groups music is not an order at all. A book the pieces
are printed in, the repertoire of a band you play with, everything you know in
one key — the pieces belong together, but nothing says which comes first, and a
piece is either in it or it is not. Writing that down as a set means inventing a
running order nobody means anything by, and a number nobody means anything by is
a number somebody will end up sorting on.

So a collection is its own resource, mirroring a set. These things differ:

- **It is there for everybody.** A gig is the business of the band that plays
  it, so a set is shared by address, and sharing it is letting somebody read it.
  A book is worth more to everybody who would want it than to the ones whose
  address somebody thought of, so every collection can be read by every
  `score_viewer`, always: there is nothing to switch on and nobody to add. All
  of them come down with everybody's sync, on the one list of collections, where
  a player's own are marked as theirs, and a deleted one is told to everybody as
  gone.

  What is shared by address is changing it. The people in `shared_with` can
  change the title, the description, the pieces and the cover, as the owner can;
  an address counts only once the identity provider has verified it is theirs.
  Deleting the collection and saying who is on that list stay the owner's. Only
  the owner is told who is on it; `can_edit` tells anybody else whether they
  are, and what they send as `shared_with` is left out. Taking somebody off
  takes changing it away from them, not reading it.
- **There is no position.** A collection comes back by title, which is not an
  order it has — it is the order a list somebody is looking through should be
  in. What a piece is called is in its score, unless the collection calls it
  something else: a book may print a piece under another title, and the entry
  has a `title` for that, which is empty for a piece called by its score. The
  server sorts by the title it stored and the pages sort by the title they draw,
  and a piece with no score is filed under what is written next to it, which is
  the only name it has.
- **A piece can have a title of its own.** A book may print a piece under
  another title than the score has, and somebody looking for it in that book
  looks for that one. The pages show it in place of the score's, with the
  score's own below it, and searching finds the piece by either.
- **A score is in a collection at most once.** That is the whole of what makes a
  collection a collection. It is held in the server, in a partial unique index,
  and on the device, so that a player who is offline is told they already have a
  piece at the moment they add it rather than at the next sync. The pieces that
  have no score are outside the rule: they are told apart by what is written
  next to them, and two lines of a book nobody has scanned are two pieces.

  Which is why one of those has to be called something, and a set does not. A
  blank line in a running order is a place in the gig, and where it comes is
  what it means; a collection has nowhere for a piece to come, so an unnamed one
  cannot be found, cannot be sorted, and cannot be told from the next unnamed
  one. The server refuses it, the device refuses to queue it, the Add button is
  off until there is a name, and clearing the box of a piece that has no score
  puts the name back rather than taking it away.

Being told a collection already holds a piece is not a refusal to show somebody.
What they wanted was the piece to be in the book, and it is — so the answer
carries `entryId`, the entry it is already in, and the page scrolls to it and
lights it for a moment instead of putting up a dialog. It is the one refusal
`CollectionsApiError` singles out.

Everything else is the same, because it is the same music read by the same
people: the entries of a collection carry the key the group plays a piece in,
every player has their own view of every entry, and all of it is written on the device first and pushed afterwards. A view is literally the
same schema in both — `api/schemas/entry_view.yaml` — because a piece read a
fourth up off a tablet at arm's length is read that way whether it was opened
out of a gig or out of a book. What a view belongs to is the entry, so a score
that is in a set and in a collection is two entries and two views: the band's
arrangement of it and the book's are two different things to read.

Each has its own score page, at the entry rather than the score:
`/sets/<id>/<entryId>` and `/collections/<id>/<entryId>`. A set can play the
same score twice and can have a song played from paper, and an entry of either
can be written to play another score; the page follows the entry. A set's page
also steps along the running order of the gig. Either is put on the stand with
`?isPerforming=true`, as a score on its own is at
`/scores/<id>?isPerforming=true`.

### A gig has a poster

The owner of a set can put up a picture as its poster — the gig poster, the
one on the wall of the bar — replace it, and take it down. Everyone the set is
shared with sees it: on the list of sets, beside or above the running order,
and on the whole screen with a tap.

```
GET    /sets/{setId}/poster     200 the picture and its ETag     everyone
                                304 when If-None-Match names it
PUT    /sets/{setId}/poster     204 and the new ETag             the owner
DELETE /sets/{setId}/poster     204, also when there was none
```

The picture is kept in the database, as a score's document is, in a table of
its own so that listing the sets never drags one along. A set says nothing
about its poster but `has_poster`: everything else is on the poster's own
path, and nothing about it is written with the set. Its entity tag is the
SHA-256 of the picture, quoted, so the same picture has the same tag and a
replaced one never has the tag of the one before.

That tag and the set's `last_changed_at` are what keep a sync cheap. Putting
up, replacing or taking down a poster is a change to the set, which is how
everybody hears about it; but a set also changes every time a song is moved,
and its poster about once per gig. So the device keeps each picture with its
tag and the `last_changed_at` of the set it was fetched for, and after a sync
of the sets asks again only for the sets with a poster whose `last_changed_at`
moved since — with the tag in `If-None-Match`, so that a poster that is still
the same is answered `304 Not Modified` and is not sent again. The pictures of
sets that no longer have one, or are gone, are forgotten. All of that happens
after the sync that brought the sets in, so that a poster is there before the
gig rather than when the set is opened at it.

A poster is a JPEG, a PNG or a WebP, the kinds every platform the app runs on
draws without help, and the server reads the picture to make sure it is the
kind it says it is. It is at most 10 MiB, and at most 8192 pixels on either
side: a picture is drawn from every pixel it has rather than from its file, and
a phone on a stand has only so much memory to unpack one into. The device
decodes it no larger than it is drawn for the same reason.

Like everything else about a set, it is written as it is picked: there is no
save button for it, and it needs a network, since the server has to take it
before the device keeps it. The set says nothing of the poster's shape, so it
is laid out in an upright A-size frame and the picture is cropped to it; held
up on the whole screen, it keeps its own shape.

### A collection can have a cover

A list of books is easier to look through by their covers than by their
titles, so a collection can have cover art: an image whoever can change it
uploads — the front of the book, a photo of the band — that everyone sees with
it in the list and on its page.

All there is about a cover is at a path of its own, and none of it is in what
`GET` and `PUT /collections/{id}` read and write — for the same reason a score's
MusicXML is not part of its metadata:

```
GET    /collections/{id}/cover                    the image      everyone
PUT    /collections/{id}/cover                                   its editors
DELETE /collections/{id}/cover
```

The collection itself says only whether it has one, `has_cover`. The image,
what kind of image it is, and which one it is, are the cover's: a `GET` answers
with the image and an `ETag`, the SHA-256 of the image in quotes, and a `PUT`
answers `204` with the tag the new cover is served under. A `DELETE` answers
`204` whether there was a cover or not.

A cover is a PNG or a JPEG, at most 8 MiB and at most 8192 pixels on either
side. The server reads as much of the image as it takes to know that — that it
is an image at all, and the kind it was sent as — and stores it in PostgreSQL
next to the collection, byte for byte as it was sent, the way a score's
MusicXML is. Giving a collection a cover, replacing it and taking it off are
changes to the collection, so everyone hears about them at their next sync.

A device keeps the cover of every collection it has that has one, next to the
scores it keeps (a directory of files on a device, the origin's private file
system in a browser), together with the tag it was served under and when the
collection had last changed at the time. Since changing a cover changes the
collection, that is enough to know when to ask: after every sync of the
collections, a cover kept for a collection that has not changed since is left
alone without a request, one kept for a collection that has is asked about with
`If-None-Match` — a corrected title costs a `304` and no image — and only a
cover that was replaced is downloaded again. A collection that has no cover any
more, or is gone, has its copy let go of, and so does everything kept for the
previous account when somebody else signs in. The device that uploaded a cover
keeps it under the tag the server answered with, and never downloads it.

There is nothing to save afterwards: picking an image uploads it there and
then, and like everything else about a collection it is written to the server
first, so without a network whoever changes it is told so and the cover stays
as it was.

### Three resources, not one

A set is what the gig is and who may read it. What is played in it is not part
of that: an entry is a resource of its own, and so is one player's view of an
entry. Each is written by itself, and by a different person for a different
reason.

```
PUT    /sets/{setId}                              the gig        the owner
PUT    /sets/{setId}/entries/{entryId}            a song         the owner
DELETE /sets/{setId}/entries/{entryId}
PUT    /sets/{setId}/entries/{entryId}/view       how I read it  everyone
```

A collection is the same three, and the same split for the same reasons:

```
PUT    /collections/{id}                          the book       its editors
PUT    /collections/{id}/entries/{entryId}        a piece        its editors
DELETE /collections/{id}/entries/{entryId}
PUT    /collections/{id}/entries/{entryId}/view   how I read it  everyone
```

A set is therefore created empty and filled afterwards, a song at a time. What
that buys is that correcting a title is correcting a title: a client that has not
looked at the running order in a while cannot undo it by saying nothing about
it, and a client that added one song sends one song. A read still hands the
whole thing over — `GET /sets/{setId}` returns the set with its entries in
playing order, each carrying the caller's own view — because reading a running
order is reading a running order.

Where a song is played is `position`, counting from zero. The set is closed up
around it: writing an entry at a place the set already has one in puts that one
and everything after it back by one, and an entry already in the set that is
written at another place moves there. What the rest are numbered afterwards is
the server's, and it is always nought upwards with no gaps. A place past the end
is the end rather than a refusal — a client catching up after a gig it spent
offline is saying where a song goes, and the nearest place it can go is a better
answer to that than a rejected write.

Two more things are worth knowing about:

- **An entry keeps its id for as long as it is in the set.** The id is the
  client's to name, which is what lets a player add a song at a gig and say how
  they read it before either has reached the server. An id belonging to another
  set's entry is refused rather than taken over. An entry that leaves the set
  takes every view of it along.
- **A set is last changed at the later of two moments**, and which two depends on
  who is asking: when the set or its running order was written, and when the
  caller last wrote a view of one of its entries. A sync asks for everything that
  changed *for the caller*, and a view they wrote on another device is exactly
  that — while somebody else writing theirs is not, and never turns up in their
  window.

On the client the same three-way split holds, and so does the queue. A set owes
the server three separate things: `pending_change` for what the set is,
`pending_entries` for the songs added, moved or taken out here, and
`pending_views` for how they are read. They go out in that order, because each
is written against the one before it — an entry against a set, a view against an
entry — so whatever did not get through keeps what depends on it queued behind
it. The editor reflects that: the save button writes what the set is, and
everything about the running order lands as it is done.

## Authentication

Authentication can be done using any OIDC provider. We use Zitadel in the 
docker-compose file but any OIDC server. Roles are checked using getting the 
user-info from the idp. 

`ROLES_KEY` names the user-info claim the roles are read from. It can name
several, separated by commas, and a caller has the roles of all of them. With
Zitadel that matters for service users: a token got with client credentials
carries its roles in the claim named after the project's id
(`urn:zitadel:iam:org:project:<project id>:roles`), not in the generic
`urn:zitadel:iam:org:project:roles` that sign-ins through the app fill. To let
both in:

```bash
$ export ROLES_KEY=urn:zitadel:iam:org:project:roles,urn:zitadel:iam:org:project:<project id>:roles
```

**A token that has run out takes away the API and nothing else.** The scores are
on the device and are drawn from the device, so nothing about signing in is
allowed to stop the app from starting: `App.updateAuth` never throws, and every
way of failing to ask — a provider that cannot be reached, one that will not
take the token, one that answers something unreadable — ends where having no
network at all ends, at the copy of the answer this device kept the last time it
could ask. The profile page says which of the two it is looking at.

A token also has to know when it runs out, and carry it. It used to be dropped
by a timer, and a timer dies with the page: a tab closed with time left on a
token and opened an hour later found the token still in the storage, sent it,
and was told 401 — which, before this, was an uncaught error at the top of every
page and an app that did not start. The moment it expires is now stored with it
and read every time it is fetched. A token that is refused anyway is thrown away
and the question asked once more with a fresh one, and once only: a provider
that refuses a token it has just issued will go on refusing, and a loop between
the two is worse than being told.

## Development

### Requirements

- GoLang version see go.mod file
    - SDK to develop go applications
  - https://go.dev/dl/
- Docker
  - Tool for running software containers
  - `$ go install github.com/golang-migrate/migrate/v4/cmd/migrate@latest`
- Flutter, for the frontend
  - CI is pinned to 3.50.3 (see `.github/workflows/flutter-test.yml`); the SDK
    decides what the analyzer complains about and what the engraving code
    renders, so it is worth matching
  - https://docs.flutter.dev/get-started/install

### Running

The dependencies (a PostgreSQL server on port 7432 with a `score` database on
it, and a Zitadel instance on port 7003) come from the docker-compose file:

```bash
$ docker compose -f docker-compose-dev.yml up -d
```

The server is configured from environment variables, from a JSON file, or from
both — the file wins over the environment:

```bash
$ export DB_CONNECTION_STRING=postgres://postgres:postgres@localhost:7432/score?sslmode=disable
$ export TOKEN_INTROSPECTION_URL=http://localhost:7003/oauth/v2/introspect
$ export TOKEN_INTROSPECTION_CLIENT_ID=...
$ export TOKEN_INTROSPECTION_CLIENT_SECRET=...
$ export USER_INFO_URL=http://localhost:7003/oidc/v1/userinfo
$ export ROLES_KEY=urn:zitadel:iam:org:project:roles
$ go run .
```

```bash
$ go run . -config ./config.json
```

`HTTP_SERVER_PORT` (`httpServerPort` in the file) defaults to 7001, and
`MAX_REQUEST_BODY_BYTES` (`maxRequestBodyBytes`) to 32MiB — the largest score
this server will read, and what keeps one upload from deciding how much memory
it uses. `SKIP_INTERRUPTED_RECALCULATION` (`skipInterruptedRecalculation`, or
the `-skip-interrupted-recalculation` flag) leaves a recalculation of the
metadata that was running when the server stopped interrupted rather than
running it again. `SOUNDS_DIRECTORY` (`soundsDirectory`) is the folder with the
[instruments](#instruments), `.sounds/instruments` unless it says otherwise. When
that folder is not there the server starts without instruments and warns about
it, and scores cannot be played back. Every other setting is required and the server refuses to start
without it. The server runs the migrations itself on start-up, so
`db/migrations` has to be reachable from the working directory.

The frontend is a Flutter app of its own, and on the web the port is not a
detail — the provider compares a redirect address exactly, and port 3000 is the
one [frontend/assets/config.json](frontend/assets/config.json) registers:

```bash
$ cd frontend
$ flutter run -d chrome --web-port=3000
$ flutter run -d linux
```

A desktop build needs no port lined up by hand; what each platform asks for is
in [frontend/README.md](frontend/README.md).

### Instruments

A score is played back with recordings of real instruments, which the server
has one file each of. They are not in this repository: they are a release of
their own on GitHub, which the server's image has inside. To have them on your
own machine, where the server finds them by itself when it starts:

```bash
$ scripts/sounds/download.sh
```

A server that is already running has to be restarted to see them.

Every instrument is a sound font with compressed recordings (`.sf3`), the kind
MuseScore uses, so other programs can open it as well. Its banks are how a note
is played: 0 sustained, 1 legato, 2 staccato and 3 pizzicato. Its comment says
who made the recordings and under which licence, which is what the app shows.
They are from:

- [VSCO 2: Community Edition](https://github.com/sgossner/VSCO-2-CE) and the
  [Versilian Community Sample Library](https://github.com/sgossner/VCSL), by
  Versilian Studios (CC0)
- [MuseScore General](https://github.com/musescore/MuseScore/tree/v4.7.0/share/sound),
  by Frank Wen, Michael Cowgill, S. Christian Collins, Ethan Winer and Michael
  Schorsch (MIT)

To publish a new version, put a `sounds.tar.gz` with all of them in a GitHub
release with the next number, not marked as the latest release, and put that
name and the sha256 of the archive in
[download.sh](scripts/sounds/download.sh). The script the instruments were made
with is in the release as well.

### Testing

Unit tests need nothing but a Go toolchain:

```bash
$ go test ./...
```

The integration tests drive the real API over HTTP against a real database, and
are behind a build tag:

```bash
$ go test -tags integration ./test/...
```

They need nothing installed either: they run a real PostgreSQL 16 of their own,
started as a child process on a free port and thrown away afterwards, so a
database you are running yourself is left alone. The first run downloads the
server binaries and caches them under `~/.embedded-postgres-go`; every run after
that starts from what is already there.

To use a database of your own instead — no download, and the tests write to it:

```bash
$ SCORE_TEST_DATABASE_URL=postgres://user:password@localhost:7432/score?sslmode=disable \
    go test -tags integration ./test/...
```

The API's own log is silenced during a test run. To see it:

```bash
$ SCORE_TEST_LOG=1 go test -tags integration ./test/...
```

The frontend has tests and an analyzer, and CI holds both to the same bar —
`--fatal-infos`, so an advisory lint is a failure too:

```bash
$ cd frontend
$ flutter analyze --fatal-infos
$ flutter test
```

### Database

The database is PostgreSQL. The schema lives in [db/migrations](db/migrations)
and is applied by the server itself on start-up; the scripts below are for
working on the migrations by hand.

#### Add migrations

```bash
$ scripts/create_migration.sh $NAME_OF_YOUR_MIGRATION
```

#### Run migrations

```bash
$ scripts/run_migrations.sh
```

## Deployment

### Frontend

Ensure [assets/config.json](frontend/assets/config.json) is modified to contain
the correct client-id and uri's. It is read at start-up rather than compiled in,
so the same build can be pointed at a development server and at a real one.

Client must be configured to use an Authorization code grant with PKCE with 
refresh tokens enabled. The redirect uri of the web-application is the root. A
device and a desktop each need one of their own — `nativeRedirectUri` and
`desktopRedirectUri` — because an app cannot be sent back to a web page.

The web build is published as a docker image by
[.github/workflows/release-dockerhub-web.yml](.github/workflows/release-dockerhub-web.yml),
which packages the build the release already produced behind nginx
([frontend/web.nginx.conf](frontend/web.nginx.conf)); the desktop and Android
builds are attached to the GitHub release as files
([.github/workflows/release-github.yml](.github/workflows/release-github.yml)),
and the Android app bundle is sent to Google Play
([.github/workflows/release-google-play.yml](.github/workflows/release-google-play.yml))
together with the store listing in
[frontend/android/fastlane/metadata](frontend/android/fastlane/metadata/android).
[.github/workflows/release.yml](.github/workflows/release.yml) builds every
platform from the tag and calls each of them. A web build made by hand has to be
made the same way for it to work offline —
`flutter build web --release --no-web-resources-cdn`, then
`dart run tool/precache.dart` — see
[frontend/README.md](frontend/README.md#the-web-app-works-without-a-network).
