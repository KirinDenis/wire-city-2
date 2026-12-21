# The course page

`docs/course/` — every lesson of *Writing a DOS game from scratch* in one page:
its **source** in an editor that colours assembler, a **DOS PC** in the page
that assembles it with FASM and runs it, and its **video**. A prototype,
started 2026-10-02, live at `https://kirindenis.github.io/wire-city-2/course/`.

```
+-- DOS: BUILD.BAT --------------+-- PIXEL.ASM (editor) ------------+
|  the lesson, built and running |                                  |
+-- L03 - lecture 3 -------------+                                  |
|  its YouTube video             |                                  |
|                                +-- Build -------------------------+
|                                |  FASM's words, what to press     |
+--------------------------------+----------------------------------+
F1 Lessons  F2 Save  F9 Build+run  Ctrl-F9 Run  ...  Right Ctrl: keys back
```

The source is on the RIGHT on purpose: every window has a shadow (two
columns right, a row down), and a shadow over the video counts as covering
it, which hides the video. On the right, the editor's shadow falls off the
screen; DOS's and the video's fall on the editor, which does not mind.
DOS's shadow also falls on the video's title, which does not hide the video
and looks right. One row is left under the editor, so its shadow keeps off
the Build strip's title.

## Addresses — the videos link here, do not break them

| Address | Opens |
|---|---|
| `course/` | the list of lessons |
| `course/?l=7`, `?l=07`, `?l=L07` | lesson in folder `LESSONS\L07` — the FOLDER number, never the lecture's (lectures go hex at 0D) |
| `course/?l=5b` | lecture 5B: the second program in L05 (PIVOT.ASM) and its own video |
| `wbtest.html?l=N` | redirects to `course/?l=N` — **this is the link under lectures 1–17 on YouTube**. Its `?e=` / `?g=` still open the old workbench |
| `l02.html` `l03.html` `l05.html` `l21.html` `l22.html` `l23.html` | redirect to `course/?l=NN` (the old one-lesson pages; their text is in git history) |

The page writes the open lesson back into the address, so a reload or a
copied link lands on the same lesson. Lectures 18–23 have no link in their
YouTube descriptions yet; theirs would be `course/?l=18` … `?l=23`.

## Files

| File | What |
|---|---|
| `index.html`, `course.css` | the page: a canvas, and the module that runs `CourseApp` |
| `course.js` | the course: lessons list, layout of the four windows, open / build / run, the video window, the games, menus and keys - and the wiring of OWLOSUI's apps (below). **The new site, `../site/`, is built on it** (`SiteApp extends CourseApp`, 2026-10-16): it overrides `dosOptions()`, `buildMenus()`, `findGames()`, `start()` and `openLesson()`, and uses the exported `Cm` - change those with the site in mind (`Skill/SITETASK.md`) |
| `../owlosui/apps/` | OWLOSUI's LIBRARY, used as it is: `Documents` (editors: New, Open, Save, Save as), `CommanderTool` (the web commander's two panels; the course's Enter on `.ASM` builds and runs it), `DosTool` (a DOS PC and nothing more: C: with OWLOSRES, A:/B: floppies, settings, network, monitors), `ConsoleWindow` + `log` (Tools > Console) |
| `../../TOOLS/KC/` | the DOS commander the DOS PC starts into and comes back to - Kirin Commander, its own project, built there and copied here by `../pull-kc.ps1` (`VERSION.TXT` says from which commit); on the course disk as `A:\TOOLS\KC`, started by `C:\COMMANDR.BAT` (`COMMANDR_BAT` in course.js) with `/STEP` - it leaves `C:\RUNPROG.BAT` and `C:\KC.SAV` and is started again where it was |
| `../../TOOLS/COMMANDR/` | the commander the course started with - a copy of an OWLOSUI **example**, not library (see its README); still on the course disk as `A:\TOOLS\COMMANDR`, no longer started |
| `course.json` | **generated** by `../pack-course.ps1`: every lesson, title, notes, main source, files, video |
| `disk.zip` | **generated** by `../pack-course.ps1`: the course disk - TOOLS, ENGINE, LESSONS, EXAMPLES and five games (the three OWL FLYs; WIRE CITY and the flight school since 2026-10-16, for the site's Sources) - unpacked onto A: |
| `../owlosui/` | **a copy** of OWLOSUI's web library (windows, editor, js-dos host), by `../pull-owlosui.ps1`; never edited here — see its README |

Nothing outside `docs/` is used: GitHub Pages serves `docs/` alone, and the
page was checked to fetch nothing from elsewhere in the repository.

## Run it

`.claude/launch.json` has `course`: a plain static server on `docs/`, port
8770, the same shape as Pages — open `http://localhost:8770/course/`
(or `http://localhost:8770/wbtest.html?l=10` to test a video link). Any
static server on `docs/` works; the page needs no special headers.

After changing a lesson's source, a `.INF`, or the YouTube playlist table:

```
powershell -ExecutionPolicy Bypass -File docs\pack-course.ps1
```

To take a newer OWLOSUI (after it is built and, ideally, committed there):

```
powershell -ExecutionPolicy Bypass -File docs\pull-owlosui.ps1
```

## How a lesson runs

Drive A: of the DOS PC is the folder `DOS A Drive` of this browser's
storage (`DriveGates`): what the page writes DOS sees, what DOS writes comes
back in about 1.5 s. On the first visit the page unpacks **the course disk**
(`disk.zip`) onto it - the course as the repository holds it, every
`MAKE.BAT` and `RUN.BAT` where it is in the repository:

```
A:\TOOLS\FASM\     FASM.EXE          A:\EXAMPLES\       the teaching machines
A:\TOOLS\CWSDPMI\  CWSDPMI.EXE       A:\GAMES\OWLFLY\   SRC\, INSTALL\, MAKE.BAT,
A:\ENGINE\         the engine        A:\GAMES\OWLFLY2\  RUN.BAT... built and run
A:\LESSONS\Lnn\    every lesson      A:\GAMES\OWLFLY3\  as in the repository
```

So the games are THERE, next to the lessons that teach how they are made:
open `A:\GAMES\OWLFLY3\SRC\OWLFLY3.ASM`, press F9 (or Enter on it in the
commander) and its own `MAKE.BAT` builds it into `INSTALL\`; `RUN.BAT`
flies it. The disk's batch files differ from the repository's in one thing:
every FASM call carries `-m 4096` (below). Files already on A: are kept -
they may be the student's - and a newer disk adds only what is new
(`A:\COURSE.VER`); Lessons > Reset puts one lesson back as shipped.

F9 on a lesson's or an example's source saves the editors, boots the PC
fresh with `call BUILD.BAT` beside it: `A:\TOOLS\CWSDPMI\CWSDPMI`,
`A:\TOOLS\FASM\FASM -m 4096 X.ASM X.COM > BUILD.TXT`, then `call GO.BAT`,
which sets `cpu cycles=fixed 30000` and runs `X.COM`. The page polls
`BUILD.TXT` and shows FASM's last lines in the Build strip. When the
program ends, DOS goes on into its commander, on A: and C:.

The DOS window is sized to hold DOS's 640x400 at a whole scale
(`DosBox.insideFor`, picture `sharp`), as OWLOSUI's own DOS window is: text
exact, 320x200 graphics at x2. ('fill' stretched it to a fraction, and the
DOS commander's letters were hard to read.)

## What was measured, and why the code is the way it is

- **`core=normal`** (the DOS PC's default): on `auto` this DOSBox takes the dynamic core in
  protected mode and FASM dies on its first macro (`RuntimeError:
  unreachable`). Every course source is macros (E_8086.INC).
- **`FASM -m 4096`**: without `-m` FASM grabs CWSDPMI's virtual memory and
  js-dos dies; `-m 16384` dies; HOUSES.ASM died at 8192.
- **Build at `auto`, run at 30000.** `auto` runs FASM (protected mode) at full
  speed: HOUSES.ASM, 188 KB, in under a second. At fixed 30000 it did not
  finish in 40 s; `max` starves js-dos (FASM silent for 30 s). But real-mode
  programs on `auto` get DOSBox's slow default, and SQUARE (lesson 10), which
  wipes and redraws in one buffer, showed only its bottom rows. So GO.BAT
  switches to 30000 — the machine the lessons were made on — with DOSBox's
  own `config -set`, which works from a batch file.
- **Not cross-origin isolated, on purpose.** js-dos builds and runs without
  SharedArrayBuffer; and only a page that is not isolated can frame YouTube
  in Firefox and Safari (`<iframe credentialless>` is Chromium-only).
  **Beware `../coi-serviceworker.js`**: other pages of the site register it,
  its scope is the whole site, and it isolated this page too (live, Firefox,
  2026-10-03: no video, a popup blocked). It now passes `/course/`
  navigations through; `leaveIsolation()` in course.js updates an old copy
  of the worker and reloads once; and if the page is still isolated, the
  video window holds a link instead of a frame - never `window.open`.
- **The video is a window**: a YouTube iframe laid over an OWLOSUI window
  (`Style.Terminal`, black) after every paint, hidden while covered. While a
  mouse button is down outside it, the iframe lets the mouse through, or a
  window dragged across it would stick.
- **The key gate** (now in OWLOSUI's `dosbox.js`): js-dos 8 listens for keys on the whole `window`,
  so every key typed in the editor also went to DOS. Keys are stopped at
  `document` unless DOS has the focus. OWLOSUI's own DosBox still has this
  leak; the fix belongs there.
- **F9 is the page's even inside DOS** (capture listener, like Right Ctrl).
- **js-dos sometimes crashes** (`RuntimeError: unreachable`, right after
  FASM's banner, about 1 build in 10 at worst; cause not found). A dead js-dos
  never answers again, so everything that asks the old machine has a time
  limit; a crash is shown in the Build strip, and F9 drops the dead machine
  and boots a fresh one.
- **A file of any size opens in the editor** (OWLOSUI sends text in parts):
  HOUSES.ASM, 188 KB, opens, edits at its last line and saves byte-exact.

`?l=42&fresh` opens a lesson with its files as the course ships them - the
menu's Lessons > Reset, as a link. A new disk never overwrites a lesson's
files on A: (they may be the student's edits), so a lesson that changed
while someone already had it needs this. The address drops `fresh` as the
lesson opens: a reload keeps what was edited since.

## The tour - a video that presents the page

`?tour=NAME` makes the page play a script of its own features (`tour.js`),
for a presentation video - not a lesson. The script is a lecture-rig script,
`C:\DOSFiles\lecture-rig\scripts\W02-course.txt`: its `say` lines are the
narration, rendered by the rig as every lesson's is; its browser actions are
comments, `;@ action args`, which the rig skips and the page runs (the list
is in `tour.js`'s header). To take it:

```
Director.exe --render W02-course --voice=kokoro       (in lecture-rig)
copy scripts\W02-course.txt and voice\W02-course\ into docs\course\tour\
http://localhost:8770/course/?tour=W02-course - start OBS, click the page once
```

`docs/course/tour/` is in `.gitignore`: a take's files, not the site's.
W02 (43 says, narration 4 min 54 s, the take about 6 min 20 s; run end to
end three times 2026-10-04): the list, lesson 2 opened, its text changed
with the cursor while the whole file stays on screen, rebuilt, the editor's
File menu, the commander walked to `GAMES\OWLFLY3\SRC`, OWL FLY III built
by its MAKE.BAT and started at `auto` with its sound off (menu 3 - the
narration says why), DOS > Settings > CPU set to fixed 30000, taken off;
lesson 12's arms turned yellow (`VECC` 10 -> 14), the file shown on A: with
its save time, persistence and Reset explained; lesson 17's houses doubled
(`FLOORH` 32 -> 64) and its town reach widened (`HFULL`/`HMAX` 5120/6144).

**Lessons are taken this way too, from lesson 18 (L24-forces).** The script
opens the lesson (`lesson L24`), waits for its build, runs its notebook from
the course disk (`run L24 INFOGR.EXE` - the first notebook with its BGI
driver linked in), zooms the DOS window (`cmd 31`), reads the source with
`find`, builds with F9 and flies with `hold`. Live physics is timed by the
picture, not the clock: `waitred` / `waitnored` wait for the program's red
STALL warning to come and go. An action belongs to the say ABOVE it and
runs when that say starts - written above the say it meant, every action of
three chapters ran one say early in the first take. A watchdog resumes
js-dos when its cycle count stands still on a visible page.

`?tour=NAME&tourshots` checks a take without watching it: the page shoots
the DOS picture every 3 s and lays the shots out, numbered by say, when the
tour ends. Measured on the way: `auto` is 3000 cycles/ms for a real-mode
program; `max` starves js-dos here (the tour waited 3 minutes for a
picture), so the tour sets `fixed`. OWL FLY III opens in its WATCHING seat
("HOLDING, PRESS ENTER TO JOIN"), lit like flight - `fly` presses one more
Enter to take a jet, which starts on the concrete with the brakes set:
`doskeys b`, `hold w 3000`, `hold a 7000` take off. Lesson 17's island is
seeded from the BIOS clock, so every run is a new island: a before/after
shows the same CODE, never the same place.

## Testing it as an agent

- **A hidden browser pane freezes js-dos** (and throttles the page's
  timers): a build "hangs" at FASM's banner. Nothing measured with the pane
  hidden means anything about timing; check `document.hidden`.
- `window.course` is the app: `course.openLesson(course.course.lessons.find(l
  => l.id === 'L10'))`, `course.onCommand(601)` (F9), `course.dos.box.ci` is
  js-dos's command interface (`ci.screenshot()` gives the frame as pixels —
  bounding boxes of lit pixels found the SQUARE fault).
- `import('/owlosui/apps/log.js')` then `log.lines` is the log (Tools > Console shows it), DOSBox's own
  `[LOG_EXEC]` lines included.
- Wrap `course.dos.box.ci.sendKeyEvent` to count what reaches DOS.

## F9 builds what is in front

F9 builds the `.ASM` in the editor in front, under its own name and in its
own folder (`target()` in course.js) - so a file saved under another name
builds under that name: `MY.ASM` -> `MY.COM`. With anything else in front it
builds what it built last, and failing that the lesson's own program. F9
saves every open file first. `BUILD.BAT` and `GO.BAT` are written for the
file being built.

## The games

DOS > OWL FLY / OWL FLY II / OWL FLY III boots the DOS PC from the game's own
`.jsdos` bundle in `docs/`, exactly as its page does. The bundle's name is
read from the game's page (`owlfly3.html` names `owlfly3_v17.jsdos`),
because `docs/pack.ps1` renames it on every release. II and III join the
same sky as their pages on the relay (`wss://view.owlos.sk`, rooms `owlfly2`
/ `owlfly3`; `ws://localhost:1900` when served from localhost).

## On a phone

OWLOSUI does the phone itself (its commits of 2026-10-24, pulled with
`docs/pull-owlosui.ps1`): a finger is read as taps, drags and holds, a tap on
a caret opens the phone's keyboard, a key bar along the bottom gives Esc,
Tab, Ctrl, Alt, the arrows and the F keys, and while DOS runs a PC keyboard
lies under it whose keys stay down as long as the finger does - a game sees
an arrow held. The cells are smaller there: a phone held upright is about
46 columns. What the course adds (`course.js`):

- `waitForScreen` waited for 80 columns before opening a lesson, and a phone
  never has them: the page stood empty. On a touch screen 30 is enough.
- `layout()` on a phone held upright: one column. DOS on top across the
  width, as tall as its picture; the Build strip under it; under that the
  source, or the video in the same place, whichever was touched last. F5
  makes any of them the screen. The layout is for the screen as it is: when
  the PC keyboard comes up, OWLOSUI shrinks every window by the same
  proportion itself, and room kept for it in advance ended as an empty band.
- The Lessons dialog on a screen under 78 columns: the list on top, the
  chosen lesson's notes under it.
- `index.html`: `interactive-widget=resizes-visual`, as OWLOSUI's demo has:
  the phone's keyboard does not resize the page, OWLOSUI pans it instead.

Checked in the desktop app's browser pane with its phone emulation (375 by
812, touch): a lesson opens, builds and runs, the PC keyboard is there, the
source and the video show, and the 1024 by 700 desktop is as before. Real
fingers and a real phone keyboard only a person on a phone can check.

## Open

- Why js-dos crashes now and then.
- Go to a FASM error's line in the editor.
- **What is library and what is example** (2026-10-04, the pilot): the web
  commander, documents, the DOS PC, console and log are OWLOSUI's library
  (`lib/js/apps`), and the course pulls them. The DOS commander in Pascal is
  an OWLOSUI EXAMPLE: it was wrongly asked into OWLOSUI's library, OWLOSUI
  put it back, and the course keeps its own copy (`TOOLS/COMMANDR`). Never
  change OWLOSUI for the course; never ask for an example to become library.
- Would be nice in OWLOSUI, if its author agrees: Save as starting in the
  file's own folder, not the storage's root; a network room per start,
  instead of the course switching `settings.room` before a game.
