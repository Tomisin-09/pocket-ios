# SwiftData gotchas — a pre-flight checklist

SwiftData has bitten this project five separate times, and **most of these only
reproduce on device** — the in-memory test store and the simulator hide them.
Run this checklist whenever you touch a `@Model`, a `#Predicate`, or a
`.sheet`/navigation driven by a model. Each item links to the ADR that paid the
tuition.

## When you change a `@Model`

- [ ] **Never store a custom `enum` (or other non-primitive) as a stored
      attribute.** Back it with a primitive (`String`/`Int`) + a computed
      accessor that maps to the enum. Storing the enum directly crashes on
      **migration** on a device that has old data — the in-memory test store
      starts empty, so tests pass and the device traps.
      → [ADR 0011](decisions/0011-persistence-swiftdata.md),
      memory `swiftdata-enum-attr-migration-crash`
- [ ] **Device-test every model change** with *existing* data (build over an
      install that already has songs/loops), not a clean install. Migration
      crashes are invisible to a fresh launch.
- [ ] If you add/rename/retype a stored property, note whether it's a **lossy**
      migration and say so in the ADR (see the field-model audit, ADR 0036).

## When you add an entitlement, or touch the `ModelContainer`

- [ ] **Keep `groupContainer: .none` on the app's store** (`PocketStore.configuration`).
      SwiftData's default is `.automatic`: the store goes into the first App Group
      the app is entitled to. Adding one for the share extension (ADR 0264) made the
      first launch **copy the whole store into the group container and run from the
      copy**, with the original left unread in Application Support. It showed only on
      a signed simulator build: in-memory tests can't see it, and CI builds unsigned,
      with no group. `PocketStoreTests` pins the URL. The same goes for
      `cloudKitDatabase: .none` the day an iCloud entitlement appears.
      → [ADR 0264](decisions/0264-references-library-and-sharing.md) (slice 4 build notes)
- [ ] **Declare entitlements in `project.yml`'s `properties:`, not only in the file.**
      `xcodegen generate` rewrites the `.entitlements` file from `properties`, and a key
      written only in the file is wiped without a word, along with any comment.

## When you write a `#Predicate` / `@Query`

- [ ] **No optional comparisons in a `#Predicate`** (`x.foo == nil`,
      `x.foo != nil`, or reaching through an optional relationship). SwiftData
      compiles it to SQL that **starves the main thread** and freezes the UI.
      Fetch the broader set and filter in memory instead.
      → memory `swiftdata-optional-predicate-freeze`
- [ ] Keep predicates over indexed primitive columns; do derived/optional
      filtering in Swift after the fetch.

## When a sheet / navigation is driven by a model

- [ ] **Don't present with `.sheet(item:)` keyed on a freshly-inserted model's
      `persistentModelID`.** On first save the ID flips from temporary to
      permanent, SwiftUI sees the identity change, and the sheet **dismisses
      itself mid-edit**. Only session-new models hit this.
      Present by a stable `uid` via a `StableRef` wrapper instead. If the model has
      **no** stable `uid` to key on (e.g. `Song`), present by a `Bool`
      (`.sheet(isPresented:)`) rather than adding a stored `uid` just for this —
      the Bool, not the model's flipping id, becomes the presentation identity, and
      you avoid a migration on the central model. (`LibraryView`'s song editor and
      `SongDetailsSheet`'s nested Edit sheet both do this.)
      → [ADR 0090](decisions/0090-present-model-sheets-by-stable-uid.md),
      memory `swiftdata-sheet-item-persistentid-dismiss`
- [ ] **The same flip moves a `ForEach` row keyed on the model's own `id`.**
      `ForEach(models)` keys each row on `persistentModelID`, so a row for a model
      made this visit is replaced when autosave first saves it, and a tap landing
      then does nothing. Key on the stable `uid`: `ForEach(models, id: \.uid)`.
      Found as a CI flake in My tabs (`MyTabsUITests`, 2026-11-20): the tap on a
      tab just written opened nothing, on a list at rest.

- [ ] **Hand a sheet what it opens on: `.sheet(isPresented:) { [candidates] in … }`.** Where a tap sets a
      `@State` and opens the sheet, and only the sheet's closure reads it, the sheet opens on the value from
      before the tap: the body doesn't read it, so nothing says it changed. Capturing it makes the body read
      it. *Link exercises* opened on *No exercises in your library yet* over a full library that way, 75 times
      out of 76 on iOS 18.5 and 26.5. The list came once something else redrew the screen, so
      `SongExercisesUITests`, which waits for a drill, usually passed all the same. It asks for the empty
      message by name now.
- [ ] **Never hang a `.sheet` on a `Section`. Put it on the `Form` or `List`, or on one row.** SwiftUI gives
      what hangs on a section to its rows, its header and its footer alike, so one sheet has several
      presenters: it opens, then closes itself within about a second, on iOS 18.5 and 26.5. An `.alert`, a
      `.fileImporter` and a `.task` there behave. *Restore this copy?* closed itself that way from the day it
      was built, so no copy could be restored, and *Contact support*'s form did it too
      ([ADR 0350](decisions/0350-support-messages-go-through-our-own-server.md)). A test that only waits for
      the sheet passes: check that it's still there a few seconds later (`RestoreUITests`).

## When you attach a new row to a model the screen is showing

- [ ] **Attach it from the parent's side: `song.markers.append(marker)`, not
      `marker.song = song`.** Both persist the same. But on iOS 18 setting the
      child's to-one side doesn't announce the parent's to-many property to the
      views observing it, and nothing redraws. A marker dropped with the song
      stopped reached the Markers panel and the waveform 3 to 6 seconds late;
      on iOS 26 it showed at once, so only CI's iOS 18.5 iPad would have seen it.
      `createLoop` hides the same gap by also setting `activeLoopID`, which redraws
      the screen. Found 2026-12-22 by `IPadSongPlayerUITests` on iOS 18.5.

## When the player makes, changes or deletes something

- [ ] **Save it there, with `saveOrLog()`.** Autosave comes later: an app killed 5 seconds after *Create*
      came back without the exercise, and one killed after 16 had it.
      → [ADR 0318](decisions/0318-a-save-says-when-it-fails.md) D9
- [ ] **Off its parent first, then delete, then save.** A deleted row left in its parent's array is still
      drawn from it until something else redraws the list (`TakeMomentSheet`). Where a screen shows the very
      thing it deletes, delete it once the screen has gone (`MyChordDetailView`).
- [ ] **A model that another context has deleted and saved can't be read for the first time here.** It's a
      fatal error, *its backing data could no longer be found the store*. One that this context deleted and
      saved keeps its values and is safe to read. Both on iOS 18.5 and 26.5.

## When a screen has a context of its own

- [ ] **Make it when the screen opens, never in the view's `init`.** SwiftUI makes a page with every redraw of the
      screen it opens from: `navigationDestination(isPresented:)` and `NavigationLink { }` do before it's ever opened.
      `RoutineDetailView` made its context in `init`, and a whole routine in it, so *Song details* built one with every
      letter typed in its notes. Hold what's made with `@MadeOnce`, as `RoutineSandbox` is.
      → [ADR 0401](decisions/0401-a-routines-page-builds-its-routine-when-it-opens.md)

## When a save fails

- [ ] **Count before the next one, or it writes the new rows twice.** SwiftData's store keeps a copy of each new
      row at every save that fails, and the next save that works writes them all. A `rollback()` doesn't clear
      them, and neither does `processPendingChanges()`. A fetch or a count does, but not while there's no room at
      all, so do it just before the save. `saveOrLog()` does, and `clearRowsWhenAutosaveFails()` for autosave.
      → [ADR 0318](decisions/0318-a-save-says-when-it-fails.md) D10
- [ ] **Make it fail for real in a test, with `FullPhone`** (`SaveOrLogTests`). `-failSaveIn` never reaches
      SwiftData, and `ReadOnlyStore` never works again, so neither can show what a failure leaves behind.

## When two contexts write rows that point at the same model

- [ ] **Delete in the context that inserted the rows sharing a target, never a sibling.** A sandbox
      `ModelContext` saved a routine whose blocks pointed at drills and loops; the main context then
      deleted an older routine pointing at the same ones. Every shared block of the *new* routine came
      back with its unit `nil` (*Unit removed*); the one unshared block survived. The main context's
      view of each unit's inverse (`routineItems`) predated the sandbox's rows and was written back.
      Doing the delete in the sandbox, in the same save as the insert, kept them all.
      → [ADR 0243](decisions/0243-the-planners-sessions-are-temporary-until-you-save-them.md) D3,
      memory `swiftdata-sibling-context-save-stale-relationship`
- [ ] **The in-memory store won't settle this for you.** A test whose main context *fetched* the old
      rows passed where the app failed; one whose main context *inserted* them failed even on flows
      that work in the shipping app. Check the result in the app (a UI test reading the screen).

## When you write tests around models

- [ ] **Don't `context.insert(...)` a full sample object graph in a test** — it
      `SIGTRAP`s in the XCTest host. For property/logic tests, construct the
      `@Model` object **uninserted** and assert on its properties directly.
      → memory `swiftdata-insert-test-host-trap`
- [ ] Remember tests run against an **in-memory** store: they will **not** catch
      migration crashes, main-thread predicate freezes, or the sheet-dismiss
      identity flip. Those are device-only. Green tests ≠ safe model change.

## Debugging discipline (learned the hard way)

- [ ] Before blaming a model change for a "freeze/regression," **rule out the
      environment**: check Mac uptime/swap and re-run on a freshly-erased sim. A
      thrashing machine masqueraded as a run-screen freeze once and a feature got
      wrongly parked.
      → memory `ui-test-isolation-confound-cold-sim`,
      `fix-stuck-xcode-device-connection`
- [ ] Read the actual `.ips` crash report before theorizing about SwiftData
      traps — the stack frame names the culprit.

---
*Keep this in sync with the ADRs above. When SwiftData bites in a new way, add a
line here first, then write the ADR.*
