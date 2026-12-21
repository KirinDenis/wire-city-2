# pack-course.ps1 [-Playlist <tsv>] - the course page's disk and lesson list, into docs\.
#
# The course page (docs\course\) gives the student a DOS PC whose drive A:
# holds the course AS THE REPOSITORY HOLDS IT - the same folders, the same
# sources, the same MAKE.BAT and RUN.BAT - so every lesson, example and game
# is there to read, change and build from the commander, exactly as it was
# built. GitHub Pages serves docs\ alone, so this script puts it there:
#
#   docs\course\disk.zip     the course disk, unpacked once onto A: by the page:
#       TOOLS\FASM\          FASM.EXE and its licence
#       TOOLS\CWSDPMI\       CWSDPMI.EXE and its notice
#       TOOLS\KC\            Kirin Commander, the DOS commander the DOS PC
#                            starts into (docs\pull-kc.ps1 - see its README)
#       TOOLS\COMMANDR\      the commander the course started with (ours: a
#                            copy of an OWLOSUI example - see its README)
#       ENGINE\              every *.INC
#       LESSONS\Lnn\         sources, includes, batch files, notes
#       EXAMPLES\            the teaching machines: sources, batch files, notes
#       GAMES\OWLFLY\, OWLFLY2\, OWLFLY3\
#                            SRC\ and INSTALL\ (the data the build does not
#                            make, and the game as built), MAKE.BAT, RUN.BAT...
#       GAMES\WIRECITY\, TRAINER\, MULTSOKO\, MULTSOK2\
#                            the same, the game in its own folder; TRAINER\res\
#                            the models its MAKE.BAT packs with TOOLS\OBJ2DAT
#   docs\course\course.json  every lesson, its title and notes (its .INF), its
#                            main source, its video - and the disk's version
#
# Left out: the Windows-only batch files (*WIN.BAT, PUBLISH.BAT, CONVERT.BAT
# - they drive C# tools, not DOS), build logs, pictures, and the games'
# res\ folders (20 MB of artwork CONVERT.BAT turns into INSTALL\ - which IS
# on the disk).
#
# ONE CHANGE TO THE COPIES, and only to the copies: every line that runs
# FASM.EXE on a source gets `-m 4096`. In the page's DOS PC FASM without it
# grabs CWSDPMI's virtual memory and the emulator dies (measured; see
# docs\course\README.md). The repository's batch files are not touched.
#
# A video row whose folder carries a letter - L05B - is a second lecture on
# the same folder: its program is that folder's SECOND .build line (L05:
# TURN.ASM is lecture 5, PIVOT.ASM is lecture 5B).
param([string]$Playlist = "C:\DOSFiles\lecture-rig\youtube\playlist.tsv")

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
$root = Split-Path -Parent $PSScriptRoot
$course = Join-Path $root "docs\course"

# ---- the videos: folder -> { id, length, title } --------------------------
if (-not (Test-Path $Playlist)) { throw "No playlist at $Playlist - pass -Playlist." }
$videos = [ordered]@{}
foreach ($l in Get-Content $Playlist) {
  if ($l -match '^#' -or -not $l.Trim()) { continue }
  $p = $l -split "`t"
  if ($p[0] -ne '-') { $videos[$p[0]] = @{ id = $p[1]; length = $p[2]; title = $p[3] } }
}

# ---- the disk: which files of which folders ------------------------------
$TEXT = '\.(ASM|INC|BAT|INF|TXT|MD|C|H|PAS|CONF)$'
$NOT  = '(WIN\.BAT|^PUBLISH\.BAT|^CONVERT\.BAT|^MAKEINFO\.BAT|\.LOG$|^stdout\.txt$|^stderr\.txt$|^YOUTUBE\.txt$)'
function Pick([string]$dir, [string]$pattern, [switch]$recurse) {
  Get-ChildItem -File -Recurse:$recurse (Join-Path $root $dir) |
    Where-Object { $_.Name -match $pattern -and $_.Name -notmatch $NOT }
}
$picked = @()
$picked += Get-Item (Join-Path $root "TOOLS\FASM\FASM.EXE"), (Join-Path $root "TOOLS\FASM\LICENSE.TXT"),
                    (Join-Path $root "TOOLS\CWSDPMI\CWSDPMI.EXE"), (Join-Path $root "TOOLS\CWSDPMI\cwsdpmi.doc"),
                    (Join-Path $root "TOOLS\COMMANDR\COMMANDR.EXE"), (Join-Path $root "TOOLS\COMMANDR\COMMANDR.PAS"),
                    (Join-Path $root "TOOLS\COMMANDR\README.md")
# The commander the DOS PC starts into: Kirin Commander, as docs\pull-kc.ps1 copied it.
$picked += Get-ChildItem -File (Join-Path $root "TOOLS\KC")
$picked += Pick "ENGINE" '\.INC$'
foreach ($d in Get-ChildItem (Join-Path $root "LESSONS") -Directory | Where-Object { $_.Name -match '^L\d\d$' }) {
  $picked += Pick "LESSONS\$($d.Name)" $TEXT          # the lesson's own folder, not its WEB\ copies
  # ...and its maps: lesson 2A (L42) flies over a real place, DANANG.MAP,
  # 4096 bytes of height the program reads with DOS. No lesson has a
  # linker's .MAP - FASM writes none - so the extension is the map's.
  $picked += Pick "LESSONS\$($d.Name)" '\.MAP$'
  # ...and its models: lessons 2C and 2D (L44, L45) read Wavefront files at run time -
  # the .OBJ and .MTL text, and the .BMP picture an MTL names. Most lesson
  # folders hold another .OBJ, EGAVGA.OBJ: the notebook's linker object, not
  # a model. A model is text and opens with a '#' comment, so that is the test.
  $picked += Pick "LESSONS\$($d.Name)" '\.(OBJ|MTL|BMP)$' |
    Where-Object { $_.Extension -ne '.OBJ' -or [IO.File]::ReadAllBytes($_.FullName)[0] -eq 35 }
  # ...and its notebook, when the notebook carries its own BGI driver (lesson
  # 18 on). The older ones load EGAVGA.BGI from D:\BGI, which the course disk
  # does not have, so shipping them would only ship an error message.
  $deck = Join-Path $d.FullName "INFOGR.PAS"
  if ((Test-Path $deck) -and (Select-String -Path $deck -Pattern 'RegisterBGIdriver' -Quiet) -and
      (Test-Path (Join-Path $d.FullName "INFOGR.EXE"))) {
    $picked += Get-Item (Join-Path $d.FullName "INFOGR.EXE")
  }
}
$picked += Pick "EXAMPLES" $TEXT
foreach ($g in "OWLFLY", "OWLFLY2", "OWLFLY3") {
  $picked += Pick "GAMES\$g" $TEXT
  $picked += Pick "GAMES\$g\SRC" '.' -recurse | Where-Object { $_.Extension -notmatch '^\.(LST|MAP|LOG)$' }
  $picked += Pick "GAMES\$g\INSTALL" '.' -recurse
}
# The two small ones keep the game in their own folder, not in INSTALL\.
# The flight school's MAKE.BAT packs its models itself: res\ is 36 KB of
# .OBJ, and TOOLS\OBJ2DAT.COM packs them (the site's Sources, 2026-10-16).
$picked += Pick "GAMES\WIRECITY" $TEXT
$picked += Pick "GAMES\WIRECITY" '\.COM$'
$picked += Pick "GAMES\TRAINER" $TEXT
$picked += Pick "GAMES\TRAINER" '\.(COM|DAT|RAW)$'
$picked += Pick "GAMES\TRAINER\SRC" '.' -recurse | Where-Object { $_.Extension -notmatch '^\.(LST|MAP|LOG)$' }
$picked += Pick "GAMES\TRAINER\res" '\.(obj|mtl)$'
$picked += Pick "GAMES\MULTSOKO" $TEXT
$picked += Pick "GAMES\MULTSOKO" '\.COM$'
$picked += Pick "GAMES\MULTSOK2" $TEXT
$picked += Pick "GAMES\MULTSOK2" '\.(COM|DAT)$'
$picked += Pick "GAMES\STARRAID" $TEXT
$picked += Pick "GAMES\STARRAID" '\.COM$'
$picked += Get-Item (Join-Path $root "TOOLS\OBJ2DAT.COM")
# The KIT: proven blocks a model glues a game from (docs\guide\KIT.MD). Its
# sources, recipes, art and templates; the tests' data (a test clip and its
# sums) and the templates' INI files. Not its .ps1 helpers - they are Windows'.
$picked += Pick "KIT" '\.(TXT|BAT)$'
foreach ($d in Get-ChildItem (Join-Path $root "KIT") -Directory) {
  $picked += Pick "KIT\$($d.Name)" '\.(ASM|INC|BAT|INF|TXT|MD|INI|OWV|SUM)$'
}

# FASM gets -m 4096 on the disk's copies: a line that runs it ON something,
# not the "if not exist ...FASM.EXE goto" checks.
function Patch([string]$text) {
  [regex]::Replace($text, '(?im)^(\s*\S*FASM\.EXE)\s+(?!-m\b)(?=\S)', '$1 -m 4096 ')
}

$zipPath = Join-Path $course "disk.zip"
if (Test-Path $zipPath) { Remove-Item $zipPath }
$zip = [IO.Compression.ZipFile]::Open($zipPath, 'Create')
$patched = 0; $bytes = 0
try {
  foreach ($f in $picked) {
    $rel = $f.FullName.Substring($root.Length + 1).Replace('\', '/')    # forward slashes: a zip's own
    $data = [IO.File]::ReadAllBytes($f.FullName)
    if ($f.Extension -eq '.BAT' -or $f.Extension -eq '.bat') {
      $text = [Text.Encoding]::GetEncoding(437).GetString($data)
      $new = Patch $text
      if ($new -ne $text) { $data = [Text.Encoding]::GetEncoding(437).GetBytes($new); $patched++ }
    }
    $e = $zip.CreateEntry($rel, 'Optimal')
    $e.LastWriteTime = $f.LastWriteTime
    $s = $e.Open(); $s.Write($data, 0, $data.Length); $s.Close()
    $bytes += $data.Length
  }
} finally { $zip.Dispose() }
$hash = (Get-FileHash $zipPath -Algorithm SHA256).Hash.Substring(0, 12)

# ---- the lessons: every folder, and every lettered lecture on one --------
$ids = @(Get-ChildItem (Join-Path $root "LESSONS") -Directory | Where-Object { $_.Name -match '^L\d\d$' } | ForEach-Object Name)
$ids += @($videos.Keys | Where-Object { $_ -match '^L\d\d[A-Z]$' })
$ids = $ids | Sort-Object
$lessons = @()
foreach ($id in $ids) {
  $folder = $id.Substring(0, 3)
  $dir = Join-Path $root "LESSONS\$folder"
  $inf = Join-Path $dir "$folder.INF"
  $v = $videos[$id]
  $title = $null; $what = ''; $main = $null; $builds = @(); $cycles = $null
  if (Test-Path $inf) {
    foreach ($l in Get-Content $inf) {
      # .cycles N: the DOS PC's speed for this lesson's program, when the
      # course's one speed is too slow for it (lesson 2B's 640 x 480).
      if ($l -match '^\.cycles\s+(\d+)') { $cycles = [int]$Matches[1] }
      if ($l -match '^\.title\s+(.*)') { $title = $Matches[1].Trim() }
      if ($l -match '^\.what\s+(.*)')  { $what  = $Matches[1].Trim() }
      if ($l -match '^\.main\s+(.*)')  { $main  = $Matches[1].Trim() }
      if ($l -match '^\.build\s+(.*)') { $builds += $Matches[1].Trim() }
    }
  }
  # A lettered lecture: the folder's second program, and the video's title.
  $build = $builds | Select-Object -First 1
  if ($id.Length -gt 3) {
    $build = $builds | Select-Object -Skip 1 -First 1
    $main = if ($build) { ($build -split '\s+')[1] } else { $null }
    $title = $null; $what = ''
  }
  if (-not $title -and $v) { $title = $v.title -replace '^(Owl Fly II - )?Lecture [0-9A-F]+B?:\s*', '' }
  $lecture = if ($v -and $v.title -match 'Lecture ([0-9A-F]+B?)') { $Matches[1] } else { '' }
  $buildable = [bool]($main -and $build -like 'FASM*')
  $size = if ($main -and (Test-Path (Join-Path $dir $main))) { (Get-Item (Join-Path $dir $main)).Length } else { 0 }
  $entry = [ordered]@{
    id = $id; folder = $folder; lecture = $lecture; title = $title; about = $what
    main = $main; buildable = $buildable; size = $size
    video = if ($v) { $v.id } else { $null }; length = if ($v) { $v.length } else { $null }
  }
  if ($cycles) { $entry.cycles = $cycles }
  $lessons += $entry
}

$json = [ordered]@{
  playlist = 'PLYAv8-EdgIF8'
  disk = [ordered]@{ url = 'disk.zip'; version = $hash; files = $picked.Count; bytes = $bytes }
  lessons = $lessons
} | ConvertTo-Json -Depth 5
[IO.File]::WriteAllText((Join-Path $course "course.json"), $json)
$old = Join-Path $course "files"
if (Test-Path $old) { Remove-Item -Recurse -Force $old }      # the per-file copies this replaced

# ---- docs/llms.txt: the list of lessons, for a student's AI ---------------
# The rest of llms.txt is written by hand; only the block between the two
# markers is rewritten here, from the same rows as course.json, so the file a
# language model reads never lags behind the course.
$llms = Join-Path $PSScriptRoot "llms.txt"
if (Test-Path $llms) {
  $raw = 'https://raw.githubusercontent.com/KirinDenis/wire-city-2/main/LESSONS'
  $page = 'https://kirindenis.github.io/wire-city-2/course/?l='
  $rows = foreach ($l in $lessons) {
    $n = $l.id.Substring(1).TrimStart('0').ToLower()
    $lect = if ($l.lecture) { "lecture $($l.lecture)" } else { 'no video yet' }
    $line = "- **$($l.id)** ($lect) - $($l.title). Open: $page$n"
    if ($l.main) { $line += " - source: $raw/$($l.folder)/$($l.main)" }
    if ($l.video) { $line += " - video: https://www.youtube.com/watch?v=$($l.video)" }
    $line
  }
  $text = [IO.File]::ReadAllText($llms)
  $begin = '<!-- LESSONS BEGIN'; $end = '<!-- LESSONS END -->'
  $i = $text.IndexOf($begin); $j = $text.IndexOf($end)
  if ($i -ge 0 -and $j -gt $i) {
    $head = $text.Substring(0, $text.IndexOf("`n", $i) + 1)       # the BEGIN line itself is kept
    $text = $head + (($rows -join "`n") + "`n") + $text.Substring($j)
    [IO.File]::WriteAllText($llms, $text)
  }
}
"$($lessons.Count) lessons; disk.zip ${hash}: $($picked.Count) files, $bytes bytes ($((Get-Item $zipPath).Length) packed), FASM -m 4096 in $patched batch files"
