# Reopen folders after an update — plan (on hold)

Status: plan agreed in its details on 2026-12-02, **on hold**: Tom is still deciding whether
it's worth the effort. Nothing is built. Ask before starting.

## The wish

After an update (Sparkle's *Install and Relaunch*, or an App Store update), FITS Blaster
starts empty: folder access lasts for one run (`ImageStore.sessionBookmarks`), and flags
live only in memory. Tom wants the open folders back after an update, ideally with the
flagged frames and the current frame. **Only after an update**, not after a normal quit.

## How

- **Save at every quit** (`NSApplication.willTerminateNotification`), together with the
  app's build number.
- **Restore only on the first launch whose build number differs** from the saved one, then
  delete the saved session, so it's used at most once. A normal quit and relaunch of the
  same build starts empty, as now.
- This doesn't depend on Sparkle's delegate or on whether the App Store relaunches the
  app: both quit the app normally before updating, and the next launch sees a new build.

## What is saved

| Item | How |
|---|---|
| Each open action, in order: folders with their *include subfolders* and *include REJECTED* options; files opened or dropped one by one | Bookmarks. App Store build: app-scoped security-scoped bookmarks (the entitlement `com.apple.security.files.bookmarks.app-scope` is already there). Website build (no sandbox): a plain bookmark. |
| Flagged (orange) frames | File paths, matched again after loading |
| Current frame | File path |
| Frames removed with *Remove from List* | File paths; they stay out after restoring |

Not saved: measurements (recalculated as on every open), chart zoom, image zoom and
position. Rejected frames are on disk in REJECTED folders and come back as when a folder
is reopened by hand.

## Restoring

- Automatically, without asking (Tom's choice). The folders load the normal way with the
  progress bar; when loading has finished, the flags and the current frame are set and
  the removed frames are left out.
- A folder that's gone, or on a network share that isn't mounted, is **skipped without
  trying to mount it** (no login dialogs or waiting at launch). Afterwards a short note
  lists what wasn't reopened.

## Open points

- A batch reject still running when the app quits: untested what's on disk then; the
  restore reads the disk as it is.
- Whether a security-scoped bookmark can be made at all in the website build (no
  sandbox); otherwise a plain bookmark.
- Whether the App Store relaunches the app after an update (doesn't matter for the
  design, only for what the user sees).

## Testing

- Unit tests: writing and reading the saved session, the build-changed decision, matching
  flags, current frame and removed frames by path.
- By hand: a build with a higher build number started over an older one, for the website
  and the App Store build; with a moved folder and an unmounted network share.
- One real Sparkle update in a test VM.
- Performance: saving takes milliseconds; restoring costs what opening the folders by hand
  costs. Metal doesn't apply.
