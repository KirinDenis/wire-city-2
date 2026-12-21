; ============================================================================
;  FLYCKP.ASM - Lesson 2E: the cockpit. Lesson 2D's FLYOBJ, flown from
;  inside OWL FLY III's cockpit - COCKPIT.INC, all of it:
;
;      FASM FLYCKP.ASM FLYCKP.EXE
;      beside it: DANANG.MAP, COCKPIT.BMP (TOOLS\SkinBmp), and FIGHTER
;      BOMBER PICKET TRANSPRT TANKER, .OBJ and .MTL each - made by
;      TOOLS\PlaneGen, or by Blender
;
;  A COCKPIT IS THREE THINGS. A SKIN: a picture, COCKPIT.BMP, colour nought
;  its window, carried up by the host like the aeroplanes' files. PLACES:
;  the dark screens, the strip, the plates, where the instruments are drawn
;  over the skin. A MASK: the world is drawn only as far down as the window
;  goes, and the eye looks out of the window's middle.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER: what is not drawn costs
;  nothing. The panel hides 182 of the screen's 480 rows; a program that
;  draws the ground there and paints over it pays for every pixel twice.
;  The fillers here stop at the window's last row (wymax).
;
;  F2 takes the cockpit down, and the HUD flies alone, as in lesson 2D.
;  Lesson 2D's notes follow.
;
;  THE HOST (PLANEH.INC) carries the ten files up into HIMEM's as they are,
;  letters and all. THE GAME (PLANEG.INC) reads them at its first frame -
;  v, f, usemtl; newmtl, Kd - works out every triangle's normal, and draws
;  each aeroplane turned by its heading (ours by its pitch and roll too),
;  lit by the sun in its own frame, a pixel kept only where it is nearer
;  than what is there: a depth buffer, because an aeroplane is not a cube -
;  its wing hides its own body. A type whose OBJ is not there keeps its old
;  table. Everything else is FLY480 as it was, and the notes below are
;  lesson 2B's.
;
;  THE PHYSICAL FACT THIS LESSON HANDS OVER: the screen has no depth. The
;  card keeps one colour a pixel and nothing of how far away it was, so the
;  "nearer" a picture needs is ours to keep - a double word a pixel, 1200 KB
;  of HIMEM's beside the picture, written and compared by the program.
;
;  Step 2 found the mode by its size, set it with the bit that asks for the
;  linear frame buffer, and copied a picture into the card's memory a line
;  at a time, by the pitch. This step flies in it.
;
;  TWO LAYERS. REAL drew everything in one 64K back buffer, 320 x 200, and
;  "y * 320" is written into forty routines. Two of them make the WORLD -
;  the ground's triangles (GTRI, SCANPOLY) and the lines of the rounds, the
;  missiles and the markers (WLINE) - and those now draw into a buffer of
;  their own, 640 x 480, 307200 bytes of HIMEM's above 1 MB, with 32-bit
;  offsets. Everything else is the GLASS - the tapes, the ladder, the
;  letters, the map - and it is left exactly as it was: 320 x 200, in the
;  old buffer. A frame is:
;
;      bufseg = the world   the sky, the ground, the traffic, the rounds
;      bufseg = the glass   nought everywhere - see-through - and the HUD
;      COMPOSE              every glass pixel that is not nought onto the
;                           world, twice as wide and twice as tall: 2 x 2
;                           pixels, 40 rows down, so the glass's middle
;                           (160, 100) lands on the world's (320, 240)
;      BLIT                 the world into the card, a line at a time, by
;                           the PITCH - step 2's copy
;
;  One variable does the switching: every routine that loads ES from
;  [bufseg] draws into whichever layer bufseg names at that moment.
;
;  THE LENS DOUBLES WITH THE SCREEN. FOCAL is 440 for the world and 220
;  for the glass (HFOCAL): the ladder's rungs, drawn twice the size, stand
;  where the world's horizon is. 640 x 480 are square pixels, so the same
;  FOCAL across and down is right now - mode 13h's were 1.2 times taller
;  than wide, and REAL's picture was stretched that much. The view is 72
;  degrees across and 57 down. The ground's cull (NODECODE) widens to the
;  taller screen: 9/16 of the distance up and down, 15/16 banked.
;
;  THE HOST asks VBE for the mode as step 2 did, sets it instead of mode
;  13h, and hands the game the frame buffer's address and the pitch; the
;  game writes the card through SEL_FLAT, all 4 GB from nought.
;
;  WHAT IT COSTS. Step 2 copied a whole screen in under 3 ms: the copy is
;  not the price. The ground is - four and four fifths times the pixels to
;  fill - so this lesson runs the DOS PC faster (L43.INF's .cycles).
;
;  THE DATA: Terrain Tiles on AWS Open Data. SRTM data courtesy of the
;  U.S. Geological Survey.
;
;  THE PHYSICAL FACT is step 2's: the picture is in the card's memory, and
;  the bus puts that memory at an address the card chooses.
;
;  Owlos - legacy software modernization - https://owlos.sk
; ============================================================================
format MZ
entry host:Boot               ; the .EXE starts in the host, in real mode
stack 1000h                   ; and real mode's stack: 4K of its own


FOCAL   = 440                 ; the WORLD's lens: 72 degrees across 640 pixels
HFOCAL  = 220                 ; the GLASS's lens: the same, across its 320
SCRW    = 640                 ; THE SCREEN, VESA's: pixels across...
SCRH    = 480                 ;  ...and down
SCRCX   = 320                 ; its middle column - the engine's PROJPT and
                              ;  APPLYROLL read it (E_M3D.INC)
HUDTOP  = 40                  ; the glass, 320 x 200 doubled, starts this far
                              ;  down: (480 - 400) / 2
NEARZ   = 40                  ; the game's near clip plane
BIAS    = 8192                ; world->cell bias, keeps the cell shift unsigned
NOMUL   = 1                   ; THIS PROGRAM BRINGS ITS OWN PITCH4 AND APPLYROLL:
                              ;  the engine leaves its two out when it sees this
; ---- HOW FAR YOU CAN SEE, and it is a measured number ---------------------
;  Lesson 15 stopped at twelve nodes because a wireframe at thirteen
;  missed the retrace and halved. A filled world is a different account
;  altogether, and this is it, measured with the retrace wait off, a fixed
;  island and the aeroplane parked so the picture holds still:
;
;      NR      squares    plain    with the side cull
;      12        625        38            54
;      16       1089        23            36
;      20       1681        17            25
;      24       2401        12            19
;
;  And then, at twenty four nodes, one change at a time, each measured on
;  the same parked picture of the same island:
;
;      the square, as above                          19
;      the CIRCLE - a quarter fewer squares          22
;      + the outcode cull, an AND of four bytes      23
;      + each edge drawn once, by its owner          26
;      + the pitch taken out of the engine           27
;
;  THE THIRD LINE IS THE HONEST ONE. The outcode cull is five times
;  cheaper per square than the test it replaced, and it bought ONE frame.
;  The old test was already throwing away the same squares; all the new
;  one saves is the cost of throwing them away, and that was never where
;  the time went. The time is in the squares that are DRAWN - and the two
;  lines under it are both about those: half the lines, and no pitch.
;  Measure before you believe the instruction count.
;
;  READ THE FIRST TWO COLUMNS TOGETHER. Multiply them: 38 x 625 is about
;  twenty four thousand, and so is 12 x 2401. THE COST IS THE NUMBER OF
;  SQUARES, almost exactly, and it does not care how big they are on the
;  screen. That is the opposite of what you would guess about a filler,
;  and it is worth knowing why: a far square is a handful of pixels, but
;  it still gets four corners lifted out of the cache, a near-plane clip,
;  four perspective divides and a polygon walk. The fixed cost per square
;  swamps its paint.
;
;  Which is why the FOURTH COLUMN is where the distance came from. Doubling
;  the reach is FOUR times the squares, and the naive version pays all of
;  it. The side cull throws away the ones that are in front of you but
;  past the edge of the screen, and that is most of the corners of the
;  block: it buys a third of the frame rate back at twelve nodes and more
;  than half at twenty four. See the cull itself in DRAWQUAD.
NR      = 24                  ; TWENTY FOUR NODES, twice lesson 15's reach...
NSIDE   = 2*NR+1              ; ...so it is forty nine SQUARES across...
TSIDE   = 2*NR+2              ; ...and fifty NODES, because every
                              ;  square draws the edge to its neighbour and
                              ;  the last one still needs a neighbour to
                              ;  draw to. One more row, one more column.
; ---- WHERE THE AEROPLANE APPEARS, and it is NOT a constant ---------------
;  Lesson 15 wrote CAMY0 = 500 and that was fine, because flying into a
;  hill only carried you up over it. The moment the ground can kill you,
;  a fixed starting height is a bug with a fuse on it: the island is made
;  fresh every run and the spot you appear on is whatever that run put
;  there. Land on a peak and you are dead before the first frame.
;
;  Work out what 500 means and you see how small the margin was. Ordinary
;  grass at map byte 130 is (130-88)*5, doubled by VEXAG, which is 420 -
;  and the clearance is 96. At 500 you are a few seconds from a field.
;
;  So the program ASKS. TOPOFMAP reads all four thousand and ninety six
;  bytes of the island once, at the boot, finds the tallest, and puts it
;  through the same WORLDH the ground is drawn with. Everything below is
;  measured from that, so it is right for an island nobody has seen yet.
;
;  A CONSTANT THAT HAS TO BE RIGHT FOR EVERY MAP CANNOT BE A CONSTANT.
SPAWNUP = 150                 ; how far ABOVE the highest point of the whole
                              ;  island the aeroplane appears, on an island
                              ;  with no town to fly at. Not above the
                              ;  ground under it - above the WORST ground
                              ;  there is, so no run can start inside a
                              ;  mountain however the dice fell
TOWNUP  = 300                 ; ...but TOWNSPOT puts you this far above the
                              ;  tallest ground on the way into a town...
TOWNBACK = 5                  ; ...this many squares short of it
CEILUP  = 27000               ; ...and how far above it the ceiling sits, so
                              ;  there is somewhere to climb to: 10.8 km over
                              ;  the top of the map - and camy is a word

; ---- THE SCALE. A whole block of sixteen houses stands in one square of
;      the lattice, and the aeroplane is smaller than one house. So
;      everything that the aeroplane is measured against - the houses,
;      the storeys, the hills - is divided down, and the squares of the
;      island are twice the size they were beside it.
;
;      Why not simply make the squares bigger? Because the map is 64
;      squares of 1024 and that is 65536 - exactly one word. Squares of
;      2048 need a seventeenth bit for every position on the island. So
;      the island stays the size a word can hold, and everything ELSE -
;      the aeroplane, the houses, the storeys, the heights of the hills -
;      is halved. To the eye it is the same thing.
CAMYCL  = 48                  ; HOW CLOSE TO THE GROUND you may get. Not a
                              ;  height any more - a clearance, measured
                              ;  from whatever happens to be underneath.
                              ;  One and a half storeys

; ---- THE FORCES. Out of OWLFLY3.ASM's "jet flight model" block, and every
;      one is PER TICK of the BIOS clock - 18.2 a second - not per frame.
;      What is not the game's number says so, and says why.
;
;      THE SPEED IS vel, AND IT IS NOT IN UNITS A TICK. The aeroplane moves
;      vel/64 units a tick: vel is the speed in 64ths, so it can change by
;      less than a unit and still change. CRUISE, 736, is eleven and a half
;      units a tick - two hundred a second, which is lesson 17's eleven a
;      frame at the frame rate lesson 17 had. The same aeroplane; this time
;      the speed has a reason.
;
;      REAL NUMBERS FROM LESSON 2A ON. A vel is 1/64 of a unit a tick, and a
;      unit is 0.4 m, a tick 1/18.2 s: one vel is 0.114 m/s, 0.41 km/h. The
;      game's numbers flew at a third of a jet's speed, and turned three
;      times too sharply for the speed they had. Here they are a jet's.
THRUST  = 2400                ; the engine at full throttle in sea-level air,
                              ;  in force units - and with DRAGK it is the top
                              ;  speed dry: vel 2400, 263 m/s, 950 km/h
DRAGK   = 256                 ; drag = vel*rho/DRAGK. At sea level rho is 256,
                              ;  so drag IS vel - and full throttle runs out
                              ;  where they are equal
MEMPTY  = 16000               ; the empty aeroplane, in mass units: heavy
                              ;  enough that the speed builds over seconds -
                              ;  63 per cent of the way to the top in 14 s
FUELMAX = 12000               ; a full tank. One unit burns a tick: eleven
                              ;  minutes. The game's
CRUISE  = 2200                ; handed over at 250 m/s, 900 km/h
VS1     = 620                 ; THE WING: the speed at which it gives exactly
                              ;  one G at the critical angle, in sea-level
                              ;  air - the 1G stall speed: 71 m/s, 254 km/h,
                              ;  a fighter's. Up high, faster
ACRIT   = 85                  ; the critical angle of attack: 15 degrees,
                              ;  in eighths of a step (85/8 = 10.6 of 256)
VNE     = 5400                ; never exceed: 615 m/s, about Mach 1.8 up high
                              ;  - and vel*4 stays inside a word
NMAXCMD = 90                  ; THE FLIGHT COMPUTER'S LIMITS: no more than 9 G
NMINCMD = -30                 ;  asked for, and no more than -3
TURNDRG = 6                   ; what a turn costs, in vel, a tick
GTICK   = 1211                ; A CLIMB COSTS vel, AND THIS IS HOW MUCH: g in
                              ;  256ths of a vel a tick. 9.8 m/s^2 is 0.0296 m
                              ;  a tick a tick, 0.074 units, 4.73 vel - 1211
                              ;  256ths. At a nose angle a: GTICK*sin(a)
ROLLV   = 3                   ; THE AILERONS: roll a tick, of 256 - a whole
                              ;  barrel roll in 85 ticks, 4.7 seconds. The game's
QRAMP   = 2                   ; THE STICK: how fast a held pull builds, in
QMAX    = 16                  ;  eighths of a step a tick, and its full rate:
                              ;  two steps a tick, 50 degrees a second. The game's
RUDDV   = 8                   ; THE PEDALS: eighths a tick - one step, a whole
                              ;  circle in fourteen seconds. The game's
PSTALL  = -48                 ; how far down a stalled nose falls on its own,
                              ;  of 256 - 67 degrees. The game's
WINDX   = 2                   ; THE WIND, in units a tick, east and north, at
WINDZ   = -1                  ;  WINDH above the ground and over. Below it
WINDH   = 512                 ;  it dies away to nothing at the surface. All
                              ;  three are the game's
PITDIV  = 16384               ; THE CLOCK: 1193182 / 16384 = 72.8 ticks a second
OWNSCAN = 1                   ; E_RAST: this file brings its own SCANPOLY
OWNWORLDH = 1                 ; E_TERR: and its own WORLDH - the map is REAL
MSTEP   = 16                  ; ONE MAP STEP: 16 units, 6.4 m (TOOLS\RealMap)
DNGX    = 32*1024 - 8192      ; DA NANG'S AIRFIELD, 16.044 N 108.199 E: node
DNGZ    = 20*1024 - 8192      ;  (32, 22) of the map, and the start two
DNGY    = 1500                ;  nodes south of it, 1500 units = 600 m up
SPANS   = SCRW*SCRH           ; its list of rows: the world buffer's tail
LERPFAR = 512                 ; further than this in a step is no flight
MAXSTEP = 6                   ; at most this many ticks of physics before the
                              ;  next frame - a third of a second - so a
                              ;  stall of the machine is not paid back as a
                              ;  lurch. The game's

; ---- THE ONE NUMBER IN THIS FILE THAT IS NOT THE GAME'S --------------------
;  VEXAG - vertical exaggeration, as a shift count. 1 doubles every height.
;
;  WORLDH gives five units of height for one step of the map, and the nodes
;  stand a thousand and twenty four apart. So the real landscape is gentle:
;  a hundred and sixty units of climb across a thousand of ground, which is
;  a slope of about nine degrees. The game gets away with that because it
;  FILLS its quads, and a filled slope reads even when it is shallow. A
;  wireframe does not - the lines simply look straight.
;
;  So the heights are doubled here, once, where TERRPREP writes them. It is
;  a decision about the PICTURE and not about the world, every map that ever
;  showed a mountain has made it, and it is written down here in one place
;  with its reason - because a map that quietly lies about its own scale is
;  a map that lies.
RH      = 6                   ; THE TOWN'S REACH, in squares: the ones HOUSES4
                              ;  looks at. The ground goes on to NR; past the
                              ;  town it is a landscape without people
HFULL   = 3072                ; a house nearer than this has all its storeys;
HMAX    = 4096                ;  between the two it rises out of the ground,
                              ;  and past HMAX it is not built. Three squares
                              ;  of town and one of horizon
FLOORH  = 32                  ; one storey, in world units. A house is two
                              ;  sixteenths of a square wide, 128, so four
                              ;  storeys make a cube
FLATH   = 6                   ; a square is flat enough to build on if its
                              ;  four corners differ by at most six map steps.
                              ;  Gentle slopes get houses: their walls follow
                              ;  the ground down - see HOUSES4
WMINPX  = 3                   ; a wall narrower or lower than this many
                              ;  pixels on the screen gets no windows
OCOL    = 48                  ; THE RING'S COLOUR: a grey of its own, in DAYNIGHT
HINK    = 49                  ; ...and the letters': an off-white, beside it
SKY     = 16                  ; THE SKY'S COLOUR NUMBER. Every frame starts
                              ;  as a sheet of it; the DAC says what it is
BACKOFF = 64                 ; how far the camera steps back on a crash.
                              ;  The game's is 100 on a 256-unit cell; ours
                              ;  is a 1024-unit node, so four times it
VEXAG   = 0                   ; 0: the game's own heights. Lesson 16
                              ;  doubled them for the look of the thing;
                              ;  with houses standing on the hills there is
                              ;  a ruler in every picture now, and halving
                              ;  the hills is part of halving everything
                              ;  but the island - see THE SCALE

; ---- scan codes. Not ASCII: these are what the keyboard hardware itself
;      sends, and what KBINT stores. A released key arrives as the same
;      number with bit 7 set.
SC_ESC  = 01h
SC_SP   = 39h
SC_N    = 31h
SC_T    = 14h                 ; T: the next kind of letters
SC_UP   = 48h                 ; THE UP AND DOWN ARROWS. Not PgUp and PgDn,
SC_DN   = 50h                 ;  which are 49h and 51h - an easy hour to lose
SC_LF   = 4Bh
SC_RT   = 4Dh
SC_W    = 11h                 ; throttle up
SC_S    = 1Fh                 ; throttle down
SC_A    = 1Eh                 ; the afterburner, while it is held
SC_1    = 02h                 ; the left pedal (the top row's 1)
SC_3    = 04h                 ; the right pedal (3)
SC_NP7  = 47h                 ; ...and 7 and 9 on the number pad. Home and
SC_NP9  = 49h                 ;  PgUp share these codes, and do the same
SC_F2   = 3Ch                 ; F2: the cockpit, up or down - the game's key
SC_F3   = 3Dh                ; F3: the eye outside, aeroplane by aeroplane
SC_F4   = 3Eh                 ; F4: the eye on the locked one - the game's key
SC_F5   = 3Fh                 ; F5: the missile's eye
SC_ENT  = 1Ch                 ; Enter: the lock, on to the next aeroplane
SC_BS   = 0Eh                 ; Backspace: a missile off the rail
SC_Z    = 2Ch                 ; Z: the eye in, while F3 or F4 is on
SC_X    = 2Dh                 ; X: the eye out

; ---- THE TRAFFIC --------------------------------------------------------
NPLANE  = 5                   ; five aeroplanes, one of each of 1E's types
LEASH   = 9000                ; one further than this, east or north, comes
                              ;  back in front of you - the game's leash
TGRMIN  = 40                  ; F4: the eye no nearer than this...
TGRMAX  = 2000                ; ...and no further
PLIT    = 56                  ; THE AEROPLANES' COLOURS, set in DAYNIGHT: the
PSHD    = 57                  ;  top in the sun, the belly in shade, the
PSID    = 58                  ;  sides and the fin, the wings...
PWNG    = 59
PMARK   = 60                  ; ...the marker's green...
PNOZ    = 94                  ; ...and the nozzle, which GLOW turns
SC_B    = 30h                 ; B: a target to practise on
PTRC    = 61                  ; your rounds: yellow
ATRC    = 62                  ; theirs: red
PFOE    = PTRC                ; A FOE'S DIAMOND: the yellow of your rounds
PLOCK   = ATRC                ; THE LOCK'S BOX: red - the colour that means
                              ;  "this one", as the game's does
NOLOCK  = 0FFh                ; lock = NOLOCK: nothing is locked
LOCKR   = 8500                ; the lock lets go past this - the markers'
                              ;  own range, the farthest a box is drawn

; ---- THE MISSILES. A unit is 0.4 m and a tick 1/18.2 s (THE GUNS' TGRAV):
;      a unit a tick is 7.3 m/s, and a unit a tick a tick is 132 m/s^2,
;      13.5 g. Speeds and pushes are in 256ths of those, as a round's are.
NMSL    = 4                   ; four on the rails
MKICK   = 4*256               ; off the rail: 4 units a tick along the nose,
                              ;  on top of your own velocity
MACC    = 474                 ; THE MOTOR: 1.85 units a tick more, every tick -
                              ;  25 g along the path, a real one's
MSPD    = 117*256             ; ...up to 117 a tick: 850 m/s, Mach 2.5, REAL
MBURN   = 45                  ; ticks the motor burns: 2.5 s
MLIFE   = 120                 ; ticks it flies before it destroys itself
MTURN   = 3*256               ; THE FIN: the velocity may change by 3 units
                              ;  a tick, a tick - 40 g across the path
MLEAD   = 60                  ; the most ticks of lead the head will take
MFUSE   = 16                  ; the fuse: this much past a round's own RADT
PMSL    = HINK                ; the missile: off-white, the HUD's own ink
MCAM    = NPLANE+2            ; cammode 7: the eye rides a missile
MGONE   = 30                  ; frames the eye stays where its missile ended

; ---- THE GUNS -----------------------------------------------------------
NTRC    = 64                  ; rounds in the air at once: a ring. 36 a
                              ;  second for 1.8 s each is 65 - the game's 16
                              ;  held nine a second
TRLIFE  = 33                  ; ticks a round flies: 137*33, 4500 units, 1.8 km
TGRAV   = 19                  ; gravity, 256ths of a unit a tick a tick: the
                              ;  real 9.8 at 0.4 m a unit and 18.2 ticks a s
MUZZLE  = 137                 ; THE GUN, REAL: 1000 m/s out of the muzzle, 137
                              ;  units a tick. With the aeroplane's own 34 that
                              ;  is 171 - and in 256ths of a unit it is 43776,
                              ;  past a word. So A ROUND'S VELOCITY IS KEPT IN
                              ;  128THS: 255 units a tick fit, and gravity is
                              ;  9.5 of them a tick, given as 9 and 10 by turns
AMMO    = 150                 ; THE BELT, a real 30 mm gun's: 150 rounds,
                              ;  four seconds of fire
HULL    = 3                   ; the hits you take: you are a fighter, and a
                              ;  fighter takes two or three 30 mm shells
YOUR    = 14                  ; how near a round must pass you
ROUNDM  = 8                   ; a round's mass, in squares of the paper - 4,
                              ;  doubled: SHATTER multiplies it by a velocity
                              ;  in 128ths now, half the number it was
KBLAST2 = 157500              ; lesson 21's blast, in the sky's units and ticks
SPINMAX = 180                 ; the fastest a piece turns, 16ths a tick
MAXP    = 12                  ; pieces in a wreck at most
WKEEP   = 550                 ; ticks a wreck is kept: half a minute
RESPAWNT = 360                ; ticks before a lost aeroplane is replaced

RHOLD   = 20                  ; how many frames a key fed from outside is
                              ;  held - about a third of a second, and the
                              ;  bank needs ten frames in a row to build,
                              ;  so one frame would show nothing at all

ISEED   = 1                   ; the island's seed, fixed: see START
CELLW   = 3                   ; the map view: 3x3 pixels a node
ORGX    = 64
ORGY    = 4
; ============================================================================
;  THE SELECTORS. In real mode a segment register held a paragraph; here it
;  holds the number of a line in the GDT below. Every place the game used to
;  reach by a paragraph has a line of its own now, and the game loads these
;  numbers where it loaded paragraphs.
; ============================================================================
SEL_CODE = 08h                ; the game's code, 32-bit, from its first byte
SEL_DATA = 10h                ; the game's data: the same bytes, to read and write
SEL_FLAT = 18h                ; all memory from nought: the BIOS's data at 400h
SEL_C16  = 20h                ; the host's code, 16-bit, 64K  \  the way back
SEL_D16  = 28h                ; the host's data, 16-bit, 64K  /  to real mode
SEL_BUF  = 30h                ; THE BACK BUFFER: 64K of HIMEM's, above 1 MB -
                              ;  was cs + 1000h
SEL_TAB  = 38h                ; THE TABLES: the next 64K of it - was cs + 2000h
SEL_SCR  = 40h                ; the screen, 0A0000h - was the paragraph 0A000h
SEL_ROM  = 48h                ; the BIOS ROM, 0F0000h, for its letters - was F000h
SEL_WB   = 50h                ; THE WORLD: 640 x 480 of HIMEM's, past its first
                              ;  128 KB, and the polygon filler's list after it
WBLEN    = SCRW*SCRH + SCRH*4 - 1   ; its length less one: the picture and a
                              ;  double word of the list for every row
SEL_HANG = 58h                ; THE HANGAR: the OBJ and MTL files as the host
                              ;  read them, the aeroplanes made from them, and
                              ;  the frame's corners
SEL_ZB   = 60h                ; THE DEPTHS: a double word for every pixel
HANGKB   = 576                ; HIMEM's for the hangar...
ZBKB     = 1200               ; ...and for the depths: 640 x 480 x 4
HANGOFF  = 432*1024           ; where the hangar starts in our block
XMSKB    = 432+HANGKB+ZBKB    ; HIMEM's: glass, tables, world, hangar, depths
NGDT     = 13                 ; thirteen lines
NIDT     = 48                 ; 48 gates: the processor's 32, the 16 IRQs

; ============================================================================
;  THE HOST - 16-bit, real mode, FLAT3's checks and trip cut to what the
;  game needs. It asks HIMEM for 128 KB, opens the 21st address wire, writes
;  the two tables, moves the interrupt controller and the timer, sets mode
;  13h - and jumps into the game's 32-bit segment. When the game is done it
;  jumps back here, and the host gives everything back.
; ============================================================================
segment host use16

Boot:   mov  ax, host           ; an .EXE starts with DS = the PSP, not us:
        mov  ds, ax             ;  DS = this segment
        call NEED386            ; an 8086 or 286 is told, and goes back to DOS

        ; ---- THE MAP, read by DOS while we still have it ------------------
        ;  4096 bytes, straight into the game's HMAP: the game's segment is
        ;  a paragraph in real mode, and HMAP an offset in it.
        mov  dx, MapName        ; DS:DX = 'DANANG.MAP'
        mov  ax, 3D00h          ; AH = 3Dh open, AL = 0 to read
        int  21h                ; CF = 1: not there
        mov  dx, TNoMap
        jc   SaidNow
        mov  bx, ax             ; BX = the handle
        push ds
        mov  ax, game
        mov  ds, ax             ; DS:DX = game:HMAP
        mov  dx, HMAP
        mov  cx, 4096           ; 64 x 64 bytes
        mov  ah, 3Fh            ; AH = 3Fh: read
        int  21h                ; AX = the bytes read
        pop  ds
        push ax
        mov  ah, 3Eh            ; close it
        int  21h
        pop  ax
        cmp  ax, 4096           ; all of it?
        mov  dx, TNoMap
        jne  SaidNow

        ; ---- THE MODE: 640 x 480 x 8 with a frame buffer, by its size -----
        ;  Step 2's walk down the card's list, while the BIOS is still ours.
        ;  Nothing is taken yet: a card without it is told, and that is all.
        push ds
        pop  es                 ; ES = the host: VBE writes into ES:DI
        mov  dword [VbeInfo], 'VBE2'    ; "answer as VBE 2"
        mov  di, VbeInfo
        mov  ax, 4F00h          ; VBE: the card, and its list of modes
        int  10h
        cmp  ax, 004Fh
        mov  dx, TNoVbe
        jne  SaidNow
        mov  eax, dword [VbeInfo+0Eh]   ; the list's far address
        mov  [ListPtr], eax
.find:  lfs  si, [ListPtr]      ; FS:SI = the next number
        mov  cx, [fs:si]        ; CX = a mode
        cmp  cx, 0FFFFh         ; the end, and none was ours?
        mov  dx, TNoVbe
        je   SaidNow
        add  word [ListPtr], 2
        push cx
        mov  di, ModeInfo
        mov  ax, 4F01h          ; VBE: tell me about mode CX
        int  10h
        pop  cx
        cmp  ax, 004Fh
        jne  .find
        mov  al, byte [ModeInfo+00h]    ; the attributes
        and  al, 91h            ; supported, graphics, a frame buffer
        cmp  al, 91h
        jne  .find
        cmp  word [ModeInfo+12h], SCRW  ; 640 across
        jne  .find
        cmp  word [ModeInfo+14h], SCRH  ; 480 down
        jne  .find
        cmp  byte [ModeInfo+19h], 8     ; a byte a pixel
        jne  .find
        or   cx, 4000h          ; + the bit that asks for the frame buffer
        mov  [VMode], cx
        push es
        mov  ax, game
        mov  es, ax             ; ES = the game's segment, a paragraph still
        mov  eax, dword [ModeInfo+28h]  ; where the frame buffer is...
        mov  [es:VLfb], eax     ;  ...handed to the game
        movzx eax, word [ModeInfo+10h]  ; and the pitch
        mov  [es:VPitch], eax
        pop  es

        smsw ax                 ; AX = the low half of CR0
        test al, 1              ; PE = 1: virtual 8086 - not ours to switch
        jnz  NoGo
        mov  ax, 4300h          ; HIMEM, are you there?
        int  2Fh
        cmp  al, 80h
        jne  NoGo
        push es
        mov  ax, 4310h          ; where do I call you?
        int  2Fh
        mov  word [Xms], bx
        mov  word [Xms+2], es
        pop  es
        mov  ah, 08h            ; how much is free?
        call dword [Xms]        ; AX = the largest block, KB
        cmp  ax, XMSKB          ; 432 KB: the glass, the tables, the world
        jb   NoGo
        mov  ah, 09h            ; a block, please
        mov  dx, XMSKB          ; of 432 KB
        call dword [Xms]
        cmp  ax, 1
        jne  NoGo
        mov  [Handle], dx
        mov  ah, 0Ch            ; lock it, and say where it is
        call dword [Xms]        ; DX:BX = its address
        mov  word [Phys], bx    ; kept FIRST: the next line needs DX
        mov  word [Phys+2], dx
        cmp  ax, 1
        mov  dx, TNoLock        ; (MOV leaves the flags alone)
        jne  Said               ; not locked: say so, and give it back

        call A20Test            ; the gate as we found it
        mov  [Shut], bl
        mov  ah, 0DFh           ; open it, the reset line kept at 1
        call A20Set
        call A20Test
        cmp  bl, 0FFh           ; still shut?
        mov  dx, TNoGate
        je   Said               ;   yes: say so, and give it back

        include 'PLANEH.INC'

; ---- the GDT's starts: three of them known only now --------------------------
        xor  eax, eax
        mov  ax, game           ; EAX = the game's segment...
        shl  eax, 4             ; ...* 16: its first byte, an address
        mov  esi, SEL_CODE      ; the game's code
        call SetBase
        mov  esi, SEL_DATA      ; the game's data: the same bytes
        call SetBase
        xor  eax, eax
        mov  ax, host
        shl  eax, 4             ; EAX = the host's first byte
        mov  esi, SEL_C16
        call SetBase
        mov  esi, SEL_D16
        call SetBase
        mov  eax, [Phys]        ; EAX = HIMEM's 128 KB
        mov  esi, SEL_BUF       ; the first 64K: the back buffer
        call SetBase
        add  eax, 65536         ; the second 64K
        mov  esi, SEL_TAB       ; the tables
        call SetBase
        add  eax, 65536         ; and from 128 KB on
        mov  esi, SEL_WB        ; the world, 640 x 480, and the filler's list
        call SetBase
        mov  eax, [Phys]
        add  eax, HANGOFF
        mov  esi, SEL_HANG      ; the hangar
        call SetBase
        add  eax, HANGKB*1024
        mov  esi, SEL_ZB        ; the depths
        call SetBase
        xor  eax, eax
        mov  ax, host
        shl  eax, 4             ; EAX = the host's first byte
        mov  ebx, eax
        add  eax, Gdt           ; + the table's offset
        mov  dword [GdtPtr+2], eax
        add  ebx, Idt
        mov  dword [IdtPtr+2], ebx

; ---- the IDT: 48 gates, into the game's code ---------------------------------
;  Where each routine is, the game's offsets, come from Hand: 0 is the
;  game's own divide trap, 1 to 31 the stubs that bring a fault home, 32 the
;  clock, 33 the keys, the rest a plain IRETD.
        xor  ebx, ebx           ; EBX = the vector, 0..47
.g:     mov  eax, [Hand+ebx*4]  ; EAX = the routine, an offset in the game
        mov  [Idt+ebx*8], ax            ; the offset, bits 0-15
        mov  word [Idt+ebx*8+2], SEL_CODE       ; the game's code
        mov  word [Idt+ebx*8+4], 8E00h  ; a 32-bit interrupt gate
        shr  eax, 16
        mov  [Idt+ebx*8+6], ax          ; the offset, bits 16-31
        inc  bx
        cmp  bx, NIDT
        jb   .g

; ---- the machine: the picture, the controller, the timer, the bit ------------
        mov  ax, 4F02h          ; VESA's 640 x 480, while the BIOS is still
        mov  bx, [VMode]        ;  ours: the mode found above, + 4000h
        int  10h
        cli
        in   al, 21h
        mov  [Mask1], al        ; the masks, as found
        in   al, 0A1h
        mov  [Mask2], al
        mov  al, 32             ; IRQ 0..7 as INT 32..39
        call PicMap
        mov  al, 11111100b      ; only the timer and the keys
        out  21h, al
        mov  al, 11111111b      ; the second controller: nothing
        out  0A1h, al
        mov  al, 36h            ; lesson 26's timer: 72.8 ticks a second
        out  43h, al
        mov  ax, PITDIV
        out  40h, al
        mov  al, ah
        out  40h, al
        mov  [RealSs], ss       ; the .EXE's own stack, to come back to
        mov  [RealSp], sp
        lgdt [GdtPtr]
        lidt [IdtPtr]
        mov  eax, cr0
        or   al, 1              ; PE = 1
        mov  cr0, eax
        jmp  pword SEL_CODE:GO32        ; into the game: a 48-bit far jump,
                                ;  because its offsets do not fit in 16 bits

; ---- HOME, from the game's ToReal --------------------------------------------
Back16: mov  eax, cr0
        and  al, 0FEh           ; PE = 0
        mov  cr0, eax
        push host               ; a far jump to our own paragraph
        push Rm
        retf
Rm:     mov  ax, host
        mov  ds, ax
        mov  es, ax
        mov  ss, [RealSs]       ; the .EXE's stack as it was
        mov  sp, [RealSp]
        xor  ax, ax
        mov  fs, ax
        mov  gs, ax
        lidt [RealIdt]          ; real mode's 256 vectors at nought
        mov  al, 8              ; IRQ 0..7 as INT 8..15 again
        call PicMap
        mov  al, [Mask1]
        out  21h, al
        mov  al, [Mask2]
        out  0A1h, al
        mov  al, 36h            ; the timer: 65536, 18.2 a second
        out  43h, al
        xor  al, al
        out  40h, al
        out  40h, al
        sti
        mov  ax, 3              ; text mode
        int  10h
        push es
        mov  ax, game
        mov  es, ax             ; ES = the game's segment, a paragraph again
        mov  eax, [es:Fault]    ; did the processor complain?
        pop  es
        cmp  eax, -1
        je   Gate
        push eax
        mov  dx, TFault         ; 'The processor stopped the game: exception '
        mov  ah, 9
        int  21h
        pop  eax
        call Dec32
        mov  dx, CrLf
        mov  ah, 9
        int  21h

Gate:   cmp  byte [Shut], 0FFh  ; the gate as it was found
        jne  Unlock
        mov  ah, 0DDh
        call A20Set
Unlock: mov  ah, 0Dh            ; HIMEM's 128 KB: unlocked...
        mov  dx, [Handle]
        call dword [Xms]
Free:   mov  ah, 0Ah            ; ...and given back
        mov  dx, [Handle]
        call dword [Xms]
        mov  ax, 4C00h
        int  21h

NoGo:   mov  dx, TNoGo
        mov  ah, 9
        int  21h
        mov  ax, 4C01h          ; exit(1): not this machine
        int  21h

SaidNow: mov  ah, 9             ; DX = why we stop, before anything was taken
        int  21h
        mov  ax, 4C01h
        int  21h

Said:   mov  ah, 9              ; DX = why we stop, before the processor was
        int  21h                ;  touched: say it...
        jmp  Gate               ; ...and give back what was taken

; ---- EAX = a start, ESI = a selector: written into that line of the GDT -------
SetBase:
        push eax
        mov  [Gdt+esi+2], ax    ; bits 0-15
        shr  eax, 16
        mov  byte [Gdt+esi+4], al   ; bits 16-23
        mov  byte [Gdt+esi+7], ah   ; bits 24-31: HIMEM's block may be high
        pop  eax
        ret

; ---- FLAT3's routines: the controller's numbers, the wire, the gate, a number --
PicMap: mov  bl, al             ; BL = the first INT number for IRQ 0
        mov  al, 11h            ; ICW1: start, edge, two chips, ICW4 coming
        out  20h, al
        mov  al, bl             ; ICW2: the number for IRQ 0
        out  21h, al
        mov  al, 04h            ; ICW3: the second chip on IRQ 2
        out  21h, al
        mov  al, 01h            ; ICW4: 8086 mode
        out  21h, al
        ret

A20Test:
        cli
        push ds
        push es
        xor  ax, ax
        mov  ds, ax             ; DS = 0000h
        dec  ax
        mov  es, ax             ; ES = FFFFh
        mov  si, 0500h          ; 00500h
        mov  di, 0510h          ; 100500h, if the wire is let through
        mov  al, [si]
        push ax
        mov  al, [es:di]
        push ax
        mov  byte [si], 00h
        mov  byte [es:di], 0FFh
        mov  bl, [si]           ; BL = FFh: one byte - the gate is shut
        pop  ax
        mov  [es:di], al
        pop  ax
        mov  [si], al
        pop  es
        pop  ds
        sti
        ret

KbcWait:
        in   al, 64h            ; the keyboard controller's status
        test al, 2              ; its input still full?
        jnz  KbcWait
        ret

A20Set: cli                     ; AH = DFh open, DDh shut
        call KbcWait
        mov  al, 0D1h           ; the next byte is for the output port
        out  64h, al
        call KbcWait
        mov  al, ah
        out  60h, al            ; bit 1: the gate; bit 0: reset, kept at 1
        call KbcWait
        sti
        ret

Dec32:  xor  cx, cx             ; FLAT1's: a number in decimal, no DIV
.d:     mov  ebx, eax
        mov  edx, 0CCCCCCCDh    ; 2^35 / 10, rounded up
        mul  edx                ; EDX:EAX = n * 2^35 / 10
        shr  edx, 3             ; EDX = n / 10
        lea  eax, [edx*4+edx]   ; q * 5
        add  eax, eax           ; q * 10
        sub  ebx, eax           ; the last digit
        push bx
        inc  cx
        mov  eax, edx
        test eax, eax
        jnz  .d
.p:     pop  dx
        add  dl, '0'
        mov  ah, 2
        int  21h
        loop .p
        ret

        include '..\..\ENGINE\E_CPU.INC'

; ---- the host's data -----------------------------------------------------------
CrLf    db 13, 10, '$'
TNoLock db 'HIMEM gave 432 KB but would not lock it.', 13, 10, '$'
TNoVbe  db 'This card offers no 640 x 480 x 8 with a linear frame buffer.', 13, 10
        db 'VESAINFO, step 1, lists what it does offer.', 13, 10, '$'
TNoMap  db 'DANANG.MAP is not here, or not 4096 bytes: make it with TOOLS\RealMap.', 13, 10, '$'
MapName db 'DANANG.MAP', 0
HNames  db 'FIGHTER.OBJ', 0, 0     ; THE HANGAR'S FILES, 13 bytes a name: each
        db 'FIGHTER.MTL', 0, 0     ;  type's OBJ and its MTL, in the order of
        db 'BOMBER.OBJ', 0, 0, 0   ;  the types - slot 0 is type 0
        db 'BOMBER.MTL', 0, 0, 0
        db 'PICKET.OBJ', 0, 0, 0
        db 'PICKET.MTL', 0, 0, 0
        db 'TRANSPRT.OBJ', 0
        db 'TRANSPRT.MTL', 0
        db 'TANKER.OBJ', 0, 0, 0
        db 'TANKER.MTL', 0, 0, 0
        db 'COCKPIT.BMP', 0, 0     ; and the cockpit's skin: COCKPIT.INC
HNFILE  = 11
HDir    rd HNFILE*2             ; where each landed, and how long it is
HNum    dw 0                    ; the file being read
TFh     dw 0
TGot    dw 0
TPos    dd 0
XMove   rb 16
TNoGate db 'The A20 gate would not open: no flight.', 13, 10, '$'
TNoGo   db 'FLY needs a 386 in real mode - not under a memory manager - and', 13, 10
        db 'HIMEM with 432 KB free above 1 MB.', 13, 10, '$'
TFault  db 'The processor stopped the game: exception $'
Shut    db 0                    ; FFh if the gate was shut when we came
Mask1   db 0                    ; the interrupt controllers' masks, as found
Mask2   db 0
Xms     dd 0                    ; HIMEM's entry
Handle  dw 0                    ; HIMEM's number for our 432 KB
Phys    dd 0                    ; where it is
RealSs  dw 0                    ; the .EXE's stack, for the way back
RealSp  dw 0
ListPtr dd 0                    ; VBE's list of modes: offset, then segment
VMode   dw 0                    ; ours, + 4000h
VbeInfo  rb 512                 ; 4F00h's answer
ModeInfo rb 256                 ; 4F01h's

; ---- the routines the gates point at, in the game's segment ----------------------
Hand    dd TRAP0                ; 0: a divide by nought - the game's own trap
        dd Exc1, Exc2, Exc3, Exc4, Exc5, Exc6, Exc7, Exc8, Exc9
        dd Exc10, Exc11, Exc12, Exc13, Exc14, Exc15, Exc16, Exc17, Exc18
        dd Exc19, Exc20, Exc21, Exc22, Exc23, Exc24, Exc25, Exc26, Exc27
        dd Exc28, Exc29, Exc30, Exc31
        dd T8                   ; 32: IRQ 0, the game's clock
        dd KBINT                ; 33: IRQ 1, the game's keys
        dd 14 dup(Spur)         ; 34..47: masked; a spurious one gets IRETD

; ---- the GDT: ten lines --------------------------------------------------------
;  bytes 0-1 the length less one, 0-15; 2-3 the start, 0-15; 4 the start,
;  16-23; 5 what it is (9Ah code, 92h data); 6 G and D/B, and the length,
;  16-19; 7 the start, 24-31. The starts left nought are written at run time.
        align 8
Gdt     dw 0, 0, 0, 0                   ; 00h: empty, by the rules
        dw 0FFFFh, 0                    ; 08h: the game's code, 32-bit, 4 GB
        db 0, 9Ah, 0CFh, 0
        dw 0FFFFh, 0                    ; 10h: the game's data, 32-bit, 4 GB
        db 0, 92h, 0CFh, 0
        dw 0FFFFh, 0                    ; 18h: FLAT, from nought, 4 GB
        db 0, 92h, 0CFh, 0
        dw 0FFFFh, 0                    ; 20h: the host's code, 16-bit, 64K
        db 0, 9Ah, 00h, 0
        dw 0FFFFh, 0                    ; 28h: the host's data, 16-bit, 64K
        db 0, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 30h: the back buffer, 64K
        db 0, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 38h: the tables, 64K
        db 0, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 40h: the screen, 0A0000h, 64K
        db 0Ah, 92h, 00h, 0
        dw 0FFFFh, 0                    ; 48h: the ROM, 0F0000h, 64K
        db 0Fh, 92h, 00h, 0
        dw WBLEN and 0FFFFh, 0          ; 50h: the world, 640 x 480 and the
        db 0, 92h, WBLEN shr 16, 0      ;  filler's list: 309120 bytes, by the byte
        dw (HANGKB*1024-1) and 0FFFFh, 0    ; 58h: the hangar, by the byte
        db 0, 92h, (HANGKB*1024-1) shr 16, 0
        dw ZBKB/4-1, 0                  ; 60h: the depths, by the 4K page
        db 0, 92h, 80h, 0               ;  (G = 1: the length counts pages)
GdtPtr: dw NGDT*8-1
        dd 0
IdtPtr: dw NIDT*8-1
        dd 0
RealIdt:dw 256*4-1
        dd 0
        align 8
Idt:    rb NIDT*8
TBuf    rb 16384                ; the hangar's files pass through here, 16K
                                ;  at a time

; ============================================================================
;  THE GAME - 32-bit. Its offsets count from its own first byte, as the
;  .COM's counted from 100h; selectors 08h and 10h start right here.
;
;  THE DATA COMES FIRST. A 16-bit instruction assembled for 32 bits grows a
;  byte - a 66h in front of AX, a 67h in front of [BX] - and the code grew
;  past 64K. An address that a 16-bit register makes, [TEDGE+BX], still
;  stops at 64K: so every table the code reaches that way lives down here,
;  under it, and the code that grows is above.
; ============================================================================
segment game use32

; ============================================================================
;  State: the lesson's own, then the contract the engine modules expect.
; ============================================================================
camx    dw 0                    ; where the eye stands, in world units
rawh    db 0                    ; TERRPREP: one node's raw map height, kept
                                ;  across WORLDH, which does not spare BX
tgi     dw 0                    ; TOWNSPOT: the biggest town's square...
tgj     dw 0
tbest   dw 0                    ; ...how many built squares round it
tcnt    dw 0                    ; ...the count for the square being looked at
tmax    db 0                    ; ...the tallest byte on the way in
townx   dw 0                    ; ...and where you appear: AIRBORNE reads it
townz   dw 0
towny   dw 0
camxf   db 0                    ; THE FRACTION of camx, in 1/256ths
camzf   db 0                    ; ...and of camz. Carried in by ADC
camyf   db 0                    ; ...and of camy, now the height has a climb
gtop    dw 0                    ; THE HIGHEST GROUND ON THIS ISLAND, in
                                ;  world units. TOPOFMAP works it out once
camy0   dw 0                    ; ...where the aeroplane appears, over it...
camymax dw 0                    ; ...and the ceiling, over that
camy    dw 0                    ; how high over the plane
camz    dw 0
camgi   dw 0                    ; ...and which node that is
camgj   dw 0
gi      dw 0                    ; the lattice's own counters
gj      dw 0
ta      dw 0                    ; ...and the cache's: which node, east
tb      dw 0                    ; ...and north, counted from the far corner
tsi     dw 0                    ; the slot GRIDC is working on, kept across
                                ;  DRAWEDGE3D because that eats SI
ordk    dw 0                    ; which entry of TORD is being drawn
ordn    dw 0                    ; ORDPREP: how many are in the list so far
ordd    dw 0                    ; ORDPREP: the distance it is filling in
qor     db 0                    ; DRAWQUAD: the OR of the four outcodes
qedge   db 0                    ; ...the edges still to look at
qe      dw 0                    ; ...and which one it is on, in bytes
orddisk dw 0                    ; ...and how many squares lie inside the
                                ;  circle of radius NR: all GROUND draws
ordhouse dw 0                   ; ...and inside RH: the ones with houses
qband   db 0                    ; DRAWQUAD: the square's band, unfolded

; ---- the houses ----------------------------------------------------------
hfx     dw 0                    ; HPREP: the eye, inside its own square
hfz     dw 0
HAX     dw 17 dup(0)            ; k/16 of a square east, turned: x...
HAZ     dw 17 dup(0)            ; ...and z
HBX     dw 17 dup(0)            ; k/16 of a square north, turned: x...
HBZ     dw 17 dup(0)            ; ...and z
hc0x    dw 0                    ; HOUSES4: the square's corner 0, turned
hc0z    dw 0
hrx     dw 0                    ; ...the eye, from that corner, in the world
hrz     dw 0
hgi     dw 0                    ; ...the square's place on the map
hgj     dw 0
hh      dw 0                    ; ...and its hash: the town plan
hy0     dw 0                    ; ...corner 0's ground, from the eye
gl      dw 0                    ; ...the west side, down the lattice...
gls     dw 0
gr      dw 0                    ; ...and the east
grs     dw 0
GY      dw 64 dup(0)            ; ...the ground at the 64 house corners
HCOL    db 4 dup(0)             ; ...the columns, farthest first
HROW    db 4 dup(0)             ; ...and the rows
hci     db 0                    ; ...which of them it is on
hri     db 0
oeye    dw 0                    ; HORD: the eye along its axis
olo     db 0                    ; ...and the two ends still left
ohi     db 0
hc      db 0                    ; HOUSE: its column, 0..3
hr      db 0                    ; ...its row
hn      db 0                    ; ...its place in the block, 0..15
hd      dw 0                    ; ...how far it is from the eye
hs      dw 0                    ; ...its own number
ha0     dw 0                    ; ...its walls, in sixteenths times two
ha1     dw 0
hb0     dw 0
hb1     dw 0
hfl     dw 0                    ; ...its storeys
bry0    dw 0                    ; ...its floor and its roof, from the eye
bry1    dw 0
FRY     dw 4 dup(0)             ; ...the ground at its four corners
fa      dw 0                    ; FACEV: the wall's two corners
fb      dw 0
FRX     dw 4 dup(0)             ; the four corners, turned: x...
FRZ     dw 4 dup(0)             ; ...and z
fbx0    dw 0                    ; HWALL: the wall's box on the screen
fbx1    dw 0
fby0    dw 0
fby1    dw 0
wux     dw 0                    ; ...the near way: an eighth of the wall
wuz     dw 0
HWX     dw 4 dup(0)             ; ...1, 3, 5 and 7 eighths along it
HWZ     dw 4 dup(0)
wy      dw 0                    ; ...the bottom of this row of glass
wf      dw 0                    ; ...and how many rows are left
wta     dw 0,0                  ; WSCREEN: the roof line, A and B...
wtb     dw 0,0
wfa     dw 0,0                  ; ...and the floor line
wfb     dw 0,0
wr      dw 0                    ; WFLOOR: how far down the floor is
wrow    dw 0                    ; ...the row of panes being drawn
wkl     dw 0                    ; WLAT: the columns' list...
wnk     dw 0                    ; ...and how many
wll     dw 0                    ; ...the rows' list...
wnl     dw 0                    ; ...and how many
wza     dw 0                    ; ...the two depths, quartered
wzb     dw 0
wci     dw 0                    ; ...which column, which row
wli     dw 0
wk      dw 0                    ; ...this column, in eighths
wnum    dw 0                    ; ...the top of its fraction
cfx     dw 0                    ; ...its floor point
cfy     dw 0
ctx     dw 0                    ; ...its roof point
cty     dw 0
LX      dw 32 dup(0)            ; ...and the lattice: eight rows of four
LY      dw 32 dup(0)

savesp  dw 0                    ; where TRAP0 puts the stack back to
faults  dw 0                    ; ...and how many times it had to, this frame
oldi0   dw 0,0                  ; the INT 0 vector we borrowed...
oldi9   dw 0,0                  ; ...and the INT 9 one. Both go back at QUIT

dying   db 0                    ; 1 = a wreck. The flight model is skipped,
                                ;  everything else carries on
dytick  dw 0                    ; frames since the impact - the message
                                ;  blinks on bit 3 of it
turn    dw 0                    ; which way the stick is held: -1, 0 or +1
night   db 0                    ; 0 = day, 1 = night. N flips it
nwas    db 0                    ; was N held last frame?
twas    db 0                    ; ...and T
tmode   db 2                    ; WHICH LETTERS: 0 the ROM's, 1 ours, 2 ours ringed
rlen    dw 0                    ; RUNG: how long each side...
rgap    dw 0                    ; ...how much of the middle is left empty...
rdash   db 0                    ; ...and dashed or not
lnx     dw 0                    ; RUNG: the line's centre on the screen...
lny     dw 0
lnt     dw 0                    ; ...the pixel being walked...
rx8     dw 0                    ; ...and its offset from the centre, 8.8
ry8     dw 0
f0      dw 0                    ; MIDHUD: the horizon, below the nose
lk      dw 0                    ; ...the rung being drawn...
lke     dw 0                    ; ...and the last
tlx     dw 0                    ; ...where its number goes
tly     dw 0
LBUF    db ' 10',0              ; ...and the number itself
hpass   db 1                    ; TAPES: 0 the ring pass, 1 the ink pass
bcol    db 0                    ; BAR's colour
tmark   dw 0                    ; TAPES: the mark being drawn...
trow    dw 0                    ; ...its row...
tdist   dw 0                    ; ...and how far it is from the value
tx      dw 0                    ; ...and the compass tick's x
NBUF    db 6 dup(0)             ; NUMSTR and NUMK write here; NBUF+5 stays 0
HCMP    db '000',0              ; a compass number
GBUF    db ' 1.0G',0            ; the G meter: sign, digit, point, tenth
gq      db 10 dup(0)            ; TXT46O: a letter's rows, shifted, and padded
rkey    db 0                    ; REMOTE: the code fed from outside, 0 = none
rhold   db 0                    ; ...and how many frames it is still held for

fpsn    dw 0                    ; frames counted this second...
fpst    dw 0                    ; ...since this BIOS tick...
fpsv    dw 0                    ; ...and the number the HUD shows
tcol    db HINK                 ; TXT's colour: the HUD's ink
nfill   db ' '                  ; NUMOUT: what goes in front of a short number

; ---- THE FORCES: what PHYS keeps from one tick to the next -----------------
vel     dw 0                    ; THE SPEED, in 64ths of a unit a tick
velf    db 0                    ; ...and its fraction, in 256ths of a vel
throt   dw 0                    ; the throttle lever, 0..64
fuel    dw 0                    ; the tank: FUELMAX full, one unit a tick
alpha   dw 0                    ; THE WING: the angle of attack, eighths
ncmd    dw 10                   ; ...the load the stick asks for, tenths of G
nmax    dw 10                   ; ...the most the wing can give, tenths
nload   dw 10                   ; ...the load it carries
stalled db 0                    ; ...1 past the critical angle
vstl    dw VS1                  ; ...the stall speed for this pull
vdiv    dw 64                   ; step 7: the speed to divide by
pcosw   dw 256                  ; step 7: cos(pitch)*256
tlo     dw 0                    ; step 9: T, the stall speed squared
thi     dw 0
ppath   dw 0                    ; NOSEIN: the path, kept for one frame
hpath   dw 0
rpath   dw 0
noffp   dw 0                    ; NSTEP: the nose's pitch offset, as drawn
noffh   dw 0                    ; ...and its heading offset
fpy     dw 0                    ; FPM: the marker's row
q       dw 0                    ; the pull on the stick, signed, in eighths
rud     dw 0                    ; ...and the push on the pedals
qramp   dw 0                    ; ...and how far a held pull has built
pfrac   dw 0                    ; eighths of a step of pitch not yet turned
hfrac   dw 0                    ; ...and of heading
abon    db 0                    ; 1 while the afterburner is lit
; ...and what one tick works out on its way, kept where a reader can see it
rho     dw 256                  ; the air: 256 at the sea
thrust  dw 0                    ; the engine's pull, this tick (THRUST is
                                ;  the constant: FASM tells the two apart
                                ;  by their capitals)
drag    dw 0                    ; the air's push back
nsin    dw 0                    ; sin(nose)*256
ncos    dw 256                  ; cos(nose)*256
step    dw 0                    ; this tick's travel, in 256ths of a unit
fwd     dw 0                    ; ...the part of it along the ground
wdy     dw 0                    ; ...and the part of it up
agl     dw 0                    ; height above the ground, for the wind
steps   dw 0                    ; FLY: the ticks owed this frame...
lasttk  dw 0                    ; ...counted from the tick of the last one
WIY     dw 4 dup(0)             ; HWALL: the wall's corners, y and z, as the
WIZ     dw 4 dup(0)             ;  heading left them - before PITCH4
ty      dw 0                    ; TERRPREP: a node's y' as the camera sees it...
tz      dw 0                    ; ...and its z'
tcode   db 0                    ; ...and the ground point's five bits

; THE TWO FENCES ARE NOT BYTES ANY MORE. Lesson 13 made donear and doside
; switchable so a stage could take one down and let you look at what it was
; holding back; lesson 14 left them standing at 1. On the polygon path they
; are not optional and there is nowhere to put a switch: the near-plane clip
; is INSIDE FACEFILL, and the scanline filler clips to the screen as it
; goes, one span at a time. The fence became part of the wall.

KEYS    db 128 dup(0)           ; THE KEY TABLE. KBINT writes it, PHYS reads
                                ;  it, and nothing else in the program knows
                                ;  the keyboard exists. One byte a scan code:
                                ;  1 while held, 0 when let go
KHIT    db 128 dup(0)           ; THE PRESSES. KBINT writes 1 when a key goes
                                ;  down; only the reader writes the 0 - so a
                                ;  tap between two frames is still there
lockt   db NOLOCK               ; THE LOCK: the slot 0..4, or NOLOCK
FRIEND  db 0,0,0,1,1            ; by slot: the fighter, the bomber and the
                                ;  radar picket are foes; the transport and
                                ;  the tanker are ours
camtgt  db 0                    ; 1 while F4 keeps the eye on the lock
lrange  dw 0                    ; the lock's range, units: LOCKCHK's root
hkmh    dw 0                    ; THE TAPES' NUMBERS: the speed in km/h...
hstlk   dw 0                    ; ...the stall speed in km/h...
halt    dw 0                    ; ...and the height in metres
mdy     dw 0                    ; MARKER's diamond: -1 the top, 1 the bottom

; ---- THE MISSILES, in C. A missile is k = 0..3; the word arrays are indexed
;      by k*2, the double words by k*4:
;          char mact[4];    1 flying           char mtgt[4];   its lock, or NOLOCK
;          char mlife[4];   ticks it has left  char mburn[4];  ticks of motor left
;          int  mx[4], my[4], mz[4];     where, units...
;          char mfx[4], mfy[4], mfz[4];  ...and 256ths of a unit
;          long mvx[4], mvy[4], mvz[4];  velocity, 256ths of a unit a tick
;          long mspd[4];                 the speed it is held to, the same
msls    db NMSL                 ; on the rails
mact    db NMSL dup(0)
mtgt    db NMSL dup(NOLOCK)
mlife   db NMSL dup(0)
mburn   db NMSL dup(0)
mx      dw NMSL dup(0)
my      dw NMSL dup(0)
mz      dw NMSL dup(0)
mfx     db NMSL dup(0)
mfy     db NMSL dup(0)
mfz     db NMSL dup(0)
mvx     dd NMSL dup(0)
mvy     dd NMSL dup(0)
mvz     dd NMSL dup(0)
mspd    dd NMSL dup(0)
mlast   db 0                    ; the missile fired last: F5 rides it
mride   db 0                    ; the missile the eye is on
mgone   dw 0                    ; frames since the ridden one ended
mk      dd 0                    ; MSL1: the missile, k
mrx     dd 0                    ; THE HEAD: the target from the missile,
mry     dd 0                    ;  units - and then the lead point
mrz     dd 0
mdx     dd 0                    ; THE TURN: the velocity wanted, minus the
mdy2    dd 0                    ;  velocity it has - 256ths
mdz     dd 0
mqs     db 0                    ; quarter steps left this tick
mti     dd 0                    ; MSL1: the target's word index, kept
ATANT   db 65 dup(0)            ; ATANPREP: the step whose tangent is t/64

; ---- engine contract: E_MATH + E_TERR ------------------------------------
rseed   dw 1                    ; LCG state
dss     dw 0                    ; DS: current side length
dsh     dw 0                    ; DS: half side
dsx     dw 0                    ; DS: loop x / scratch
dsy     dw 0                    ; DS: loop y / scratch
dsamp   dw 0                    ; DS: noise amplitude (power of two)
dsac    dw 0                    ; DS: accumulator / scratch

; ---- engine contract: E_M3D + E_RAST -------------------------------------
bufseg  dw 0
tabseg  dw 0                    ; NOMUL: the tables' segment, cs + 2000h
heading dw 0                    ; the camera: turned by the arrows...
pitch   dw 0                    ; ...level...
roll    dw 0                    ; ...and not banked
hsin    dw 0
hcos    dw 256
rsin    dw 0
rcos    dw 256
psin    dw 0
pcos    dw 256
pofs    dw 0
horiz   dw SCRH/2               ; where the eye's axis meets the WORLD: row 240
VLfb    dd 0                    ; the card's frame buffer - the host wrote it
VPitch  dd 0                    ; bytes from one of its lines to the next
clipx0  dw 0                    ; the line clipper's rectangle: the world's.
clipx1  dw SCRW-1               ;  Declared, the engine's CLIPLINE clips to
clipy0  dw 0                    ;  these instead of 0..319 x 0..199
clipy1  dw SCRH-1
wymax   dd SCRH-1               ; THE WORLD'S LAST ROW: 479, or in the cockpit
                                ;  the window's last - the fillers stop there
gcy     dw 100                  ; THE GLASS'S MIDDLE ROW, where the nose is: 100,
                                ;  or 69 in the cockpit - its window's middle
gly0    dw GLY0                 ; the ladder's rows on the glass: 40..172, or
gly1    dw GLY1                 ;  the cockpit window's
ckshow  db 0                    ; 1: the cockpit is up this frame (CKVIEW)
swayx   dw 0
swayy   dw 0
wdx     dw 0                    ; ROTXZ in...
wdz     dw 0
rc_x    dw 0                    ; ...and out
rc_z    dw 0
ptmp    dw 0                    ; projection scratch
rddx    dw 0
rddy    dw 0
rsxo    dw 0
tnum    dw 0                    ; clip interpolation scratch
tden    dw 0
cdx     dw 0                    ; line clip deltas / new point
cdy     dw 0
nx      dw 0
ny      dw 0
IX      dw 4 dup(0)             ; the polygon path's face buffers. This
IY      dw 4 dup(0)             ;  lesson draws no faces - the relief in
IZ      dw 4 dup(0)             ;  the next one does - but E_RAST.INC is
OX      dw 6 dup(0)             ;  one file and it is assembled whole, so
OY      dw 6 dup(0)             ;  the names it uses have to exist
OZ      dw 6 dup(0)
PX      dw 6 dup(0)
PY      dw 6 dup(0)
NPOLY   dw 0
oc      dw 0
ci      dw 0
ni      dw 0
pk      dw 0
pminy   dw 0
pmaxy   dw 0
scy     dw 0                    ; scanline filler state
scymax  dw 0
oc0     db 0                    ; Cohen-Sutherland outcodes
oc1     db 0
ocsel   db 0
lx      dw 0                    ; Bresenham state (LINE)
ly      dw 0
ldx     dw 0
ldy     dw 0
lsx     dw 0
lsy     dw 0
lerr    dw 0
sx0     dw 0
sy0     dw 0
sx1     dw 0
sy1     dw 0
COLOR   db 0

; ---- THE GUNS' state -------------------------------------------------------
tact    db NTRC dup(0)          ; each round: 0 none, 1 yours, 2 theirs
tlife   db NTRC dup(0)          ; ...ticks left
tfx     db NTRC dup(0)          ; ...its fractions
tfy     db NTRC dup(0)
tfz     db NTRC dup(0)
gtx      dw NTRC dup(0)          ; ...where
gty      dw NTRC dup(0)
gtz      dw NTRC dup(0)
tvx     dw NTRC dup(0)          ; ...its velocity, 256ths of a unit a tick
tvy     dw NTRC dup(0)
tvz     dw NTRC dup(0)
trnext  dw 0                    ; the next slot of the ring
tstep   db 0                    ; TRCMOVE's quarter steps
pst     db (NPLANE+1) dup(0)    ; each aeroplane: 0 flying, 1 a wreck
php     db NPLANE dup(0)        ; ...hits left in it
pursue  db NPLANE dup(0)        ; ...chasing you (the fighter)
pcool   dw NPLANE dup(0)        ; ...ticks till its gun may fire
pdead   dw NPLANE dup(0)        ; ...ticks till a wreck is replaced
ammo    dw AMMO                 ; your belt
hull    db HULL                 ; your hits left
pflash  db 0                    ; frames of red sky left
bwas    db 0                    ; B held last tick: DRILL's one press
spup    db 0                    ; SPACE let go since the crash: only then
                                ;  is it "another aeroplane" and not the gun
trnd    dw 0                    ; TRCDRAW: this round's random word
spark   db 0                    ; frames of the hit's spark left
hpx2    dw 0                    ; where your last hit struck
hpy2    dw 0
hpz2    dw 0
adx     dw 0                    ; AIM: you, from it
ady     dw 0
adz     dw 0
ash     dw 0                    ; ...its heading's sine and cosine
ach     dw 0
ahead32 dw 0,0                  ; ...how far in front, *256
side32  dw 0,0                  ; ...how far aside, *256
ahd     dw 0                    ; ...in front, units
npit    dw 0                    ; NOSEKEEP: the nose's pitch...
nhdg    dw 0                    ; ...and heading, this frame
fps     dw 0                    ; FIRE1: your nose's sines
fpc     dw 0
fhs     dw 0
fhc     dw 0
fhm     dw 0                    ; ...the flat part of the muzzle speed
wnext   db 0                    ; BREAK: the next wreck slot
wslot   dw 0
wbase   dw 0                    ; a slot's first piece, bytes into the pool
wcnt    dw 0                    ; ...its pieces
wn      db 2 dup(0)             ; each slot: how many pieces
wact    db 2 dup(0)             ; ...in use
wtime   dw 2 dup(0)             ; ...ticks since the hit
bcx     dw 0                    ; the aeroplane broken: where...
bcy     dw 0
bcz     dw 0
bvx     dw 0                    ; ...how fast
bvz     dw 0
bpx     dw 0                    ; ...where the round struck, from its centre
bpy     dw 0
bpz     dw 0
brx     dw 0                    ; ...the round's velocity against it
bry     dw 0
brz     dw 0
msum    dw 0                    ; ...its mass
fptr    dw 0                    ; ...the face
wpi     dw 0                    ; ...the piece, bytes into the pool
sumx    dw 0                    ; ...a centre being summed...
sumy    dw 0
sumz    dw 0
cenx    dw 0                    ; ...and found
ceny    dw 0
cenz    dw 0
vwx     dw 0                    ; VERTW's x
d1x     dw 0                    ; AREA's diagonals...
d1y     dw 0
d1z     dw 0
d2x     dw 0
d2y     dw 0
d2z     dw 0
nxx     dw 0                    ; ...their cross product...
nyy     dw 0
nzz     dw 0
t32     dw 0,0                  ; ...its length squared
sjx     dw 0,0                  ; the pushes, summed
sjy     dw 0,0
sjz     dw 0,0
cjx     dw 0                    ; ...over M
cjy     dw 0
cjz     dw 0
shx     dw 0                    ; the round's share
shy     dw 0
shz     dw 0
sa      dw 0                    ; WRK1: a piece's angles
ca      dw 0
sb      dw 0
cb      dw 0
ry1     dw 0                    ; ...a corner on its way round
rz1     dw 0
rx2     dw 0
rz2     dw 0
wdk     dw 0                    ; WRKDRAW's slot
; ---- the pool of pieces: two wrecks of twelve -------------------------------
WX      dw 2*MAXP dup(0)        ; where, units...
WY      dw 2*MAXP dup(0)
WZ      dw 2*MAXP dup(0)
WFX     db 2*MAXP dup(0)        ; ...and 256ths
WFY     db 2*MAXP dup(0)
WFZ     db 2*MAXP dup(0)
WVX     dw 2*MAXP dup(0)        ; velocity, 256ths a tick
WVY     dw 2*MAXP dup(0)
WVZ     dw 2*MAXP dup(0)
WA      dw 2*MAXP dup(0)        ; two angles, 16ths of a step
WB      dw 2*MAXP dup(0)
WWA     dw 2*MAXP dup(0)        ; ...and their spins
WWB     dw 2*MAXP dup(0)
WM      dw 2*MAXP dup(0)        ; mass: area
WSZ     dw 2*MAXP dup(0)        ; size: its root
WRX     dw 2*MAXP dup(0)        ; centre, from the aeroplane's, at the hit
WRY     dw 2*MAXP dup(0)
WRZ     dw 2*MAXP dup(0)
DJX     dw 2*MAXP dup(0)        ; d, then the push J
DJY     dw 2*MAXP dup(0)
DJZ     dw 2*MAXP dup(0)
WLAND   db 2*MAXP dup(0)        ; on the ground
WCOL    db 2*MAXP dup(0)        ; colour
WOX     dw 2*MAXP*4 dup(0)      ; four corners from the centre
WOY     dw 2*MAXP*4 dup(0)
WOZ     dw 2*MAXP*4 dup(0)
CAX     dw 2*MAXP*4 dup(0)      ; ...and in the eye's space, this frame
CAY     dw 2*MAXP*4 dup(0)
CAZ     dw 2*MAXP*4 dup(0)

; ---- THE TRAFFIC's state ---------------------------------------------------
pax     dw (NPLANE+1) dup(0)    ; each aeroplane: east...
pay     dw (NPLANE+1) dup(0)    ; ...up...
paz     dw (NPLANE+1) dup(0)    ; ...north...
pah     dw (NPLANE+1) dup(0)    ; ...and its heading. The sixth is your own,
                                ;  copied in while F4 is on
ptick   dw 0                    ; PLANESUPD's own count of ticks
plh     dw NPLANE dup(0)        ; each one's heading a tick ago (BANKUPD)...
psum    dw NPLANE dup(0)        ; ...its steps turned in the last eight ticks...
prm     db NPLANE dup(0)        ; ...which of them right, a bit a tick...
plm     db NPLANE dup(0)        ; ...which left...
prol    dw NPLANE dup(0)        ; ...and its bank, in sixteenths of a step
ptim    dw NPLANE dup(0)        ; MANEUVER: ticks left of what it is doing...
pdir    db NPLANE dup(0)        ; ...its turn: 1 right, -1 left, 0 straight...
pmsk    db NPLANE dup(0)        ; ...how hard: a step when (ptick & this) == 0
ptp     dw NPLANE dup(0)        ; ...the pitch it wants, in sixteenths...
ppit    dw NPLANE dup(0)        ; ...and the pitch it has (PITCHUPD)
MKMASK  db 0,0,0,7,7,3,3,1      ; a manoeuvre's turn by its kind 0..7: three
                                ;  straight, two gentle, two standard, a hard
pidx    dw 0                   ; PLANESDRAW: the slot, in bytes
plim    dw 0                    ; ...and how far to go
pdx     dw 0                    ; MODELDRAW's stand: right of the eye...
pdy     dw 0                    ; ...above it...
pdz     dw 0                    ; ...in front of it
myaw    dw 0                    ; the model's turn to the eye
msin    dw 0                    ; ...its sine and cosine
mcos    dw 0
mvb     dw MVERT                ; the type's vertex table...
mvn     dw 13*6                 ; ...its bytes...
mfb     dw MFACE                ; ...its face table...
nfc     dw 8                    ; ...its faces
pfc     dw 0                    ; the face being painted
PVX     dw 25 dup(0)            ; every vertex, turned and placed
PVY     dw 25 dup(0)
PVZ     dw 25 dup(0)
FCD     dw 12 dup(0)            ; every face's depth
FCO     db 12 dup(0)            ; the painter's order
msx     dw 0                    ; MARKER: the centre on the screen...
msy     dw 0
mhalf   dw 0                    ; ...and the half size
ppx     dw 0                    ; PPOINT: the point...
ppy     dw 0
ppz     dw 0
ppy2    dw 0                    ; ...pitched
pdz2    dw 0                    ; ...and how far, pitched
gcnt    dw 0                    ; GLOW: frames...
gph     dw 0                    ; ...and the phase
cammode db 0                    ; F4: 0 the cockpit, 1..6 the slot watched
f4was   db 0                    ; F4 held last frame
tgaz    dw 0                    ; the eye on its sphere: the way round...
tgel    dw 12                   ; ...how high...
tgrad   dw 100                  ; ...how far
tslot   dw 0                    ; CAMSET: the slot watched, in bytes
cth     dw 0                    ; ...the eye's height over it
ctr     dw 0                    ; ...and its distance along the ground
svx     dw 0                    ; the pilot's eye, put aside
svy     dw 0
svz     dw 0
svh     dw 0
svp     dw 0
svr     dw 0

; quarter sine table: SINT[i] = round(256*sin(i*90/64 deg)), i=0..64
SINT    dw 0,6,13,19,25,31,38,44,50,56,62,68,74,80,86,92,98,104,109,115
        dw 121,126,132,137,142,147,153,157,162,167,172,177,181,185,190,194
        dw 198,202,206,209,213,216,220,223,226,229,231,234,237,239,241,243
        dw 245,247,248,250,251,252,253,254,255,255,256,256,256

clk     dw 0                    ; THE GAME'S CLOCK: 72.8 ticks a second
edgt    dw 0                    ; SCANPOLY: the top row of an edge...
edgb    dw 0                    ; ...the row it stops before...
edgx    dw 0                    ; ...and x at its top
col4    dd 0                    ; the colour, four times: a double word
lerped  db 0                    ; 1 = the frame is showing a story
lfr     dw 0                    ; f: our ticks since the last step, 0..3
ldh     dw 0                    ; the heading's short way round
l8h     dw 0                    ; THE PATH IN EIGHTHS OF A STEP: heading...
l8p     dw 0                    ; ...pitch...
l8r     dw 0                    ; ...roll...
lal     dw 0                    ; ...and alpha, as this frame draws them
o8h     dw 0                    ; the same, one step ago
o8p     dw 0
o8r     dw 0
oal     dw 0
f8h     dw 0                    ; THE NOSE IN EIGHTHS: what the frame looks along
f8p     dw 0
f8r     dw 0
s8      dw 0                    ; SIN8: this step's sine
oldi8   dw 0,0                  ; INT 8 as we found it: offset, segment
ocx     dw 0                    ; where the aeroplane was before the step...
ocy     dw 0
ocz     dw 0
ohd     dw 0
opt     dw 0
orl     dw 0
lvx     dw 0                    ; ...and the truth, parked for one frame
lvy     dw 0
lvz     dw 0
lvh     dw 0
lvp     dw 0
lvr     dw 0

; ============================================================================
;  THE TABLES THAT LIVED AMONG THE CODE. CLOCK kept each beside the routine
;  that reads it; a 16-bit address cannot reach past 64K, so here they all
;  are, under it. Each says where it came from.
; ============================================================================
; ---- HUDF, from beside AIRBORNE
HUDF    db '00 FPS',0
; ---- MSGCRASH, from beside AIRBORNE
MSGCRASH db '*** CRASH ***',0   ; the game's own words, DATA.INC line 2044
; ---- MSGSPACE, from beside AIRBORNE
MSGSPACE db 'PRESS SPACE',0
; ---- HTHR, from beside AIRBORNE
HTHR    db 'THR 100%   ',0  ; the throttle: digits at 4..6, AB at 9 and 10
; ---- HPIT, from beside AIRBORNE
HPIT    db 'PIT +  0',0     ; the pitch: the sign at 4, digits at 5..7
; ---- HBNK, from beside AIRBORNE
HBNK    db 'BNK +  0',0     ; the bank: the same
; ---- MSGSTALL, from beside AIRBORNE
MSGSTALL db 'STALL',0
; ---- HTMODE, from beside AIRBORNE
HTMODE  dw HTM0,HTM1,HTM2      ; the names of the three kinds of letters
; ---- HTM0, from beside AIRBORNE
HTM0    db 'T: ROM 8X8',0
; ---- HTM1, from beside AIRBORNE
HTM1    db 'T: OUR 4X6',0
; ---- HTM2, from beside AIRBORNE
HTM2    db 'T: OUR 4X6 RINGED',0
; ---- FPMPTS, from beside CLAMP64
FPMPTS  db  3,0, -3,0, 0,3, 0,-3, 2,2, 2,-2, -2,2, -2,-2   ; the circle
        db  4,0, 5,0, 6,0, 7,0, -4,0, -5,0, -6,0, -7,0      ; the wings
        db  0,-4, 0,-5, 0,-6                                ; the fin
        db  80h                                             ; the end
; ---- PUNCT, from beside SNUMOUT
PUNCT   db '+-:%.()*',0         ; glyphs 36, 37, ... in this order
; ---- FONT46, from beside SNUMOUT
FONT46: db 11100000b,10100000b,10100000b,10100000b,11100000b,00000000b ; 0
        db 01000000b,11000000b,01000000b,01000000b,11100000b,00000000b ; 1
        db 11100000b,00100000b,11100000b,10000000b,11100000b,00000000b ; 2
        db 11100000b,00100000b,11100000b,00100000b,11100000b,00000000b ; 3
        db 10100000b,10100000b,11100000b,00100000b,00100000b,00000000b ; 4
        db 11100000b,10000000b,11100000b,00100000b,11100000b,00000000b ; 5
        db 11100000b,10000000b,11100000b,10100000b,11100000b,00000000b ; 6
        db 11100000b,00100000b,01000000b,01000000b,01000000b,00000000b ; 7
        db 11100000b,10100000b,11100000b,10100000b,11100000b,00000000b ; 8
        db 11100000b,10100000b,11100000b,00100000b,11100000b,00000000b ; 9
        db 01000000b,10100000b,11100000b,10100000b,10100000b,00000000b ; A
        db 11000000b,10100000b,11000000b,10100000b,11000000b,00000000b ; B
        db 01100000b,10000000b,10000000b,10000000b,01100000b,00000000b ; C
        db 11000000b,10100000b,10100000b,10100000b,11000000b,00000000b ; D
        db 11100000b,10000000b,11000000b,10000000b,11100000b,00000000b ; E
        db 11100000b,10000000b,11000000b,10000000b,10000000b,00000000b ; F
        db 01100000b,10000000b,10100000b,10100000b,01100000b,00000000b ; G
        db 10100000b,10100000b,11100000b,10100000b,10100000b,00000000b ; H
        db 11100000b,01000000b,01000000b,01000000b,11100000b,00000000b ; I
        db 00100000b,00100000b,00100000b,10100000b,01000000b,00000000b ; J
        db 10100000b,11000000b,10000000b,11000000b,10100000b,00000000b ; K
        db 10000000b,10000000b,10000000b,10000000b,11100000b,00000000b ; L
        db 10100000b,11100000b,10100000b,10100000b,10100000b,00000000b ; M
        db 11100000b,10100000b,10100000b,10100000b,10100000b,00000000b ; N
        db 11100000b,10100000b,10100000b,10100000b,11100000b,00000000b ; O
        db 11100000b,10100000b,11100000b,10000000b,10000000b,00000000b ; P
        db 11100000b,10100000b,10100000b,11100000b,00100000b,00000000b ; Q
        db 11000000b,10100000b,11000000b,10100000b,10100000b,00000000b ; R
        db 11100000b,10000000b,11100000b,00100000b,11100000b,00000000b ; S
        db 11100000b,01000000b,01000000b,01000000b,01000000b,00000000b ; T
        db 10100000b,10100000b,10100000b,10100000b,11100000b,00000000b ; U
        db 10100000b,10100000b,10100000b,10100000b,01000000b,00000000b ; V
        db 10100000b,10100000b,10100000b,11100000b,10100000b,00000000b ; W
        db 10100000b,10100000b,01000000b,10100000b,10100000b,00000000b ; X
        db 10100000b,10100000b,01000000b,01000000b,01000000b,00000000b ; Y
        db 11100000b,00100000b,01000000b,10000000b,11100000b,00000000b ; Z
        db 00000000b,01000000b,11100000b,01000000b,00000000b,00000000b ; +
        db 00000000b,00000000b,11100000b,00000000b,00000000b,00000000b ; -
        db 00000000b,01000000b,00000000b,01000000b,00000000b,00000000b ; :
        db 10100000b,00100000b,01000000b,10000000b,10100000b,00000000b ; %
        db 00000000b,00000000b,00000000b,00000000b,01000000b,00000000b ; .
        db 00100000b,01000000b,01000000b,01000000b,00100000b,00000000b ; ( - NEW
        db 10000000b,01000000b,01000000b,01000000b,10000000b,00000000b ; ) - NEW
        db 00000000b,10100000b,01000000b,10100000b,00000000b,00000000b ; * - NEW
; ---- HKQ, from beside WSCREEN
HKQ     db 1, 3, 5, 7
; ---- HLEVQ, from beside WSCREEN
HLEVQ   db  64,192,  0,  0,  0,  0,  0,  0   ; one storey
        db  32, 96,160,224,  0,  0,  0,  0   ; two
        db  21, 64,107,149,192,235,  0,  0   ; three
        db  16, 48, 80,112,144,176,208,240   ; four
; ---- PALDAY, from beside DAYNIGHT
PALDAY  db 1, 14                ; ---- the ground, by day ----
        db  4,10,28             ; 1 sea
        db 46,42,26             ; 2 sand
        db 16,38,10             ; 3 grass
        db 10,26, 8             ; 4 woods
        db 26,24,22             ; 5 rock
        db 46,48,50             ; 6 snow
        db 60,12, 8             ; 7 the crash message - its own entry,
                                ;  because this is not the BIOS palette
        db  0, 0, 0             ; 8 empty: the gap that makes the ADD free
        db  3, 8,22             ; 9  sea, folded: four fifths of 1
        db 37,34,21             ; 10 sand
        db 13,30, 8             ; 11 grass
        db  8,21, 6             ; 12 woods
        db 21,19,18             ; 13 rock
        db 37,38,40             ; 14 snow
        db 16, 1                ; ---- the sky, by day ----
        db 32,46,60             ; 16 a plain blue sheet
        db 32, 12               ; ---- the houses, by day ----
        db 46,44,40             ; 32 a wall facing north or south
        db 32,31,29             ; 33 a wall facing east or west: shaded
        db 30,16,12             ; 34 the roof
        db 12,18,28             ; 35 the window: dark glass
        db 12,18,28             ; 36 ANOTHER window, and the same glass: by
                                ;  day nobody can tell 35 and 36 apart
        db  0, 0, 0, 0,0,0, 0,0,0          ; 37-39 empty
        db 37,35,32             ; 40 the folds, eight up, a fifth darker
        db 26,25,23             ; 41
        db 24,13,10             ; 42
        db  6, 9,14             ; 43
        db 48, 3                ; ---- THE HUD'S OWN THREE ----
        db 22,23,25             ; 48 the ring: a grey, not black - black
                                ;  shouted louder than the game
        db 54,54,52             ; 49 the ink: a warm off-white
        db 20,52,60             ; 50 the IVV: a cyan
        db 56, 7                ; ---- THE AEROPLANES, by day ----
        db 52,52,56             ; 56 the top, in the sun
        db 20,20,22             ; 57 the belly, in shade
        db 34,34,38             ; 58 the sides and the fin
        db 44,44,46             ; 59 the wings
        db 16,56,16             ; 60 the marker: green
        db 63,60,20             ; 61 your rounds: yellow
        db 63,16, 8             ; 62 theirs: red
        db 0, 0                 ; end
; ---- PALNIGHT, from beside DAYNIGHT
PALNIGHT db 1, 14               ; ---- the ground, by night: a third, and
        db  1, 2, 8             ; 1 sea                 bluer - moonlight
        db 11,10, 9             ; 2 sand
        db  3, 8, 4             ; 3 grass
        db  2, 5, 3             ; 4 woods
        db  7, 7, 8             ; 5 rock
        db 14,15,18             ; 6 snow
        db 60,12, 8             ; 7 the crash red, the same by night
        db  0, 0, 0             ; 8
        db  1, 1, 6             ; 9  folds, a fifth darker
        db  9, 8, 7             ; 10
        db  2, 6, 3             ; 11
        db  1, 4, 2             ; 12
        db  5, 5, 6             ; 13
        db 11,12,14             ; 14
        db 16, 1                ; ---- the sky, by night ----
        db  1, 2, 9             ; 16 not black: a very dark blue
        db 32, 12               ; ---- the houses, by night ----
        db  6, 6, 8             ; 32 walls, nearly gone
        db  4, 4, 6             ; 33
        db  3, 3, 4             ; 34 roof
        db 34,52,63             ; 35 THE WINDOW: a lit room, and blue -
                                ;  the television, perhaps
        db  3, 4, 7             ; 36 ...and here they part: nobody home
        db  0, 0, 0, 0,0,0, 0,0,0          ; 37-39 empty
        db  5, 5, 6             ; 40 a fifth darker, as by day
        db  3, 3, 5             ; 41
        db  2, 2, 3             ; 42
        db 40,30, 8             ; 43 a lit window's frame
        db 48, 3                ; ---- the HUD, by night ----
        db 12,12,14             ; 48 the ring: dimmer, as everything is
        db 44,44,42             ; 49 the ink: dimmer too, or it glares
        db 10,28,34             ; 50 the IVV: a dim cyan
        db 56, 7                ; ---- the aeroplanes, by night ----
        db 16,16,20             ; 56
        db  5, 5, 7             ; 57
        db 10,10,13             ; 58
        db 13,13,16             ; 59
        db  8,36, 8             ; 60 the marker, dimmer
        db 63,60,20             ; 61 rounds glow by night too
        db 63,16, 8             ; 62
        db 0, 0                 ; end
; ---- SPAX, from beside PLANESINIT
SPAX    dw  -600,  900, -1500,  400, 1600   ; east of you
; ---- SPAY, from beside PLANESINIT
SPAY    dw    60,  200,   120,   40,  260   ; above you
; ---- SPAZ, from beside PLANESINIT
SPAZ    dw  1500, 2600,  3200, 4200, 5200   ; north: ahead of you
; ---- SPAH, from beside PLANESINIT
SPAH    dw    64,  192,     0,  128,   32   ; a fighter crossing east, the
                                            ;  bomber west, the radar picket
                                            ;  away, the transport at you
; ---- SPEEDS, from beside PLANESINIT
SPEEDS  dw    34,   30,    23,   22,   27, 34   ; units a tick, REAL: 250, 220,
                                            ;  170, 160 and 200 m/s - a
                                            ;  fighter, a bomber, a radar
                                            ;  picket, a transport, a tanker.
                                            ;  The game's were 15 and 10 - its
                                            ;  fighters 15, the big ones 10
; ---- GLOWT, from beside MODELDRAW
GLOWT   db 63,52,12             ; yellow
        db 63,34, 6             ; orange
        db 56,14, 4             ; red
; ---- TGRADS, from beside CAMKEYS
TGRADS  dw 100,200,280,375,360,100  ; how far F4 starts from each - the three
                                    ;  big ones grown by MSCALE, and so is this.
                                    ;  It was 100,200,140,150,160: a jet is
                                    ;  small, the game's 100; the big ones
                                    ;  further, so they fit the screen
; ---- CAMNAMES, from beside CAMWORDS
CAMNAMES dw CN0,CN1,CN2,CN3,CN4,CN5
; ---- CN0, from beside CAMWORDS
CN0     db 'F3: FIGHTER',0
; ---- CN1, from beside CAMWORDS
CN1     db 'F3: BOMBER',0
; ---- CN2, from beside CAMWORDS
CN2     db 'F3: RADAR PICKET',0
; ---- CN3, from beside CAMWORDS
CN3     db 'F3: TRANSPORT',0
; ---- CN4, from beside CAMWORDS
CN4     db 'F3: TANKER',0
; ---- CN5, from beside CAMWORDS
CN5     db 'F3: YOU',0
; ---- THE LOCK'S NAMES: which side, and what - LOCKWORDS and F4 say them
LKNAMES dw LN0,LN1,LN2,LN3,LN4
LN0     db 'FOE  FIGHTER',0
LN1     db 'FOE  BOMBER',0
LN2     db 'FOE  RADAR PICKET',0
LN3     db 'OURS TRANSPORT',0
LN4     db 'OURS TANKER',0
MSGF4   db 'F4: THE LOCK',0
HRNG    db 'RANGE 00000',0      ; LOCKWORDS writes the digits
; ---- MSGCAMK, from beside CAMWORDS
MSGCAMK db 'ARROWS TURN  Z X ZOOM  F3 NEXT',0
MSGCAM4 db 'ARROWS TURN  Z X ZOOM  ENTER NEXT',0
; ---- MVTAB, from beside CAMWORDS
MVTAB   dw MVERT,MVERT1,MVERT2,MVERT3,MVERT4
; ---- MVNTAB, from beside CAMWORDS
MVNTAB  dw 13*6,25*6,19*6,13*6,19*6
; ---- MFTAB, from beside CAMWORDS
MFTAB   dw MFACE,MFACE1,MFACE2,MFACE3,MFACE4
; ---- NFCTAB, from beside CAMWORDS
NFCTAB  dw 8,12,10,8,10
; ---- MVERT, from beside CAMWORDS
MVERT   dw   0,  1, 16          ; FIGHTER
        dw  -2,  2,-11
        dw   2,  2,-11
        dw  -2, -2,-11
        dw   2, -2,-11
        dw -13,  1, -8
        dw  13,  1, -8
        dw   0,  1,  6
        dw  -2,  1,-11
        dw   2,  1,-11
        dw   0,  2, -5
        dw   0,  7,-13
        dw   0,  2,-11
; ---- MFACE, from beside CAMWORDS
MFACE   db 0,1,2,0, PLIT        ; the top
        db 0,3,4,0, PSHD        ; the belly
        db 0,1,3,0, PSID        ; the left side
        db 0,2,4,0, PSID        ; the right side
        db 7,5,8,7, PWNG        ; the left wing
        db 7,6,9,7, PWNG        ; the right wing
        db 10,11,12,10, PSID    ; the fin
        db 1,2,4,3, PNOZ        ; the nozzle
; ---- MVERT1, from beside CAMWORDS
MVERT1  dw   0,  1, 34          ; BOMBER
        dw  -5,  5,-22
        dw   5,  5,-22
        dw  -5, -4,-22
        dw   5, -4,-22
        dw -28,  1, -6
        dw  28,  1, -6
        dw   0,  1, 10
        dw  -5,  1,-20
        dw   5,  1,-20
        dw   0,  5,-10
        dw   0, 13,-26
        dw   0,  5,-22
        dw -10,  0,  6
        dw -10,  0, -2
        dw -10, -4,  2
        dw -19,  0,  2
        dw -19,  0, -6
        dw -19, -4, -2
        dw  10,  0,  6
        dw  10,  0, -2
        dw  10, -4,  2
        dw  19,  0,  2
        dw  19,  0, -6
        dw  19, -4, -2
; ---- MFACE1, from beside CAMWORDS
MFACE1  db 0,1,2,0, PLIT
        db 0,3,4,0, PSHD
        db 0,1,3,0, PSID
        db 0,2,4,0, PSID
        db 7,5,8,7, PWNG
        db 7,6,9,7, PWNG
        db 10,11,12,10, PSID
        db 1,2,4,3, PNOZ
        db 13,14,15,13, PSHD    ; the four engines
        db 16,17,18,16, PSHD
        db 19,20,21,19, PSHD
        db 22,23,24,22, PSHD
; ---- MVERT2, from beside CAMWORDS
MVERT2  dw   0,  2, 20          ; RADAR PICKET
        dw  -4,  5,-14
        dw   4,  5,-14
        dw  -4, -3,-14
        dw   4, -3,-14
        dw -18,  2, -2
        dw  18,  2, -2
        dw   0,  2,  6
        dw  -4,  2,-12
        dw   4,  2,-12
        dw   0,  5, -6
        dw   0,  9,-14
        dw   0,  5,-14
        dw   0, 10,  2
        dw   4, 10, -4
        dw   0, 10,-10
        dw  -4, 10, -4
        dw   0, 12, -4
        dw   0,  8, -4
; ---- MFACE2, from beside CAMWORDS
MFACE2  db 0,1,2,0, PLIT
        db 0,3,4,0, PSHD
        db 0,1,3,0, PSID
        db 0,2,4,0, PSID
        db 7,5,8,7, PWNG
        db 7,6,9,7, PWNG
        db 10,11,12,10, PSID
        db 1,2,4,3, PNOZ
        db 13,14,15,16, PLIT    ; the dome
        db 13,17,15,18, PSHD
; ---- MVERT3, from beside CAMWORDS
MVERT3  dw   0,  2, 18          ; TRANSPORT
        dw  -5,  6,-14
        dw   5,  6,-14
        dw  -5, -4,-14
        dw   5, -4,-14
        dw -20,  3, -2
        dw  20,  3, -2
        dw   0,  3,  6
        dw  -5,  3,-12
        dw   5,  3,-12
        dw   0,  6, -6
        dw   0, 12,-16
        dw   0,  6,-14
; ---- MFACE3, from beside CAMWORDS
MFACE3  db 0,1,2,0, PLIT
        db 0,3,4,0, PSHD
        db 0,1,3,0, PSID
        db 0,2,4,0, PSID
        db 7,5,8,7, PWNG
        db 7,6,9,7, PWNG
        db 10,11,12,10, PSID
        db 1,2,4,3, PNOZ
; ---- MVERT4, from beside CAMWORDS
MVERT4  dw   0,  2, 26          ; TANKER
        dw  -7,  7,-18
        dw   7,  7,-18
        dw  -7, -5,-18
        dw   7, -5,-18
        dw -22,  2, -4
        dw  22,  2, -4
        dw   0,  2,  8
        dw  -7,  2,-16
        dw   7,  2,-16
        dw   0,  7, -8
        dw   0, 13,-20
        dw   0,  7,-18
        dw -11,  1,  6
        dw -11,  1, -2
        dw -11, -4,  2
        dw  11,  1,  6
        dw  11,  1, -2
        dw  11, -4,  2
; ---- MFACE4, from beside CAMWORDS
MFACE4  db 0,1,2,0, PLIT
        db 0,3,4,0, PSHD
        db 0,1,3,0, PSID
        db 0,2,4,0, PSID
        db 7,5,8,7, PWNG
        db 7,6,9,7, PWNG
        db 10,11,12,10, PSID
        db 1,2,4,3, PNOZ
        db 13,14,15,13, PSHD    ; the two engines
        db 16,17,18,16, PSHD
; ---- HULLT, from beside GUNINIT
HULLT     db 2,6,6,8,8            ; hits each type takes, by 30 mm shells:
                                  ;  a fighter 2, the big ones 6 and 8
; ---- RADT, from beside TRCMOVE
RADT    dw 14,28,36,50,50       ; how near a round must pass, by type: about
                                ;  half the wingspan, and the height the same -
                                ;  the big three at their real size (MSCALE).
                                ;  It was 14,28,18,20,22
; ---- HGUN, from beside GUNWORDS
HGUN    db 'GUN 150  HULL 3  MSL 4',0
MSGF5   db 'F5: THE MISSILE',0
MSGF5G  db 'F5: WHERE IT ENDED',0
MSGCAM5 db 'F5 AGAIN: THE COCKPIT',0
; ---- the cockpit's words, from beside CKINST (COCKPIT.INC)
CKNUM   db '00000',0            ; a readout's digits, NUMOUT's
CKNAV   db '00.0',0             ; the distance home, km and tenths
CKSGUN  db 'GUN 150',0          ; the right screen: the belt...
CKSHUL  db 'HULL 3',0           ;  ...the hull...
CKSMSL  db 'MSL 4',0            ;  ...the rails...
CKSTHR  db 'THR 100',0          ;  ...and the lever
CKLAMPS db 'STAL',0,'AB',0,'LOCK',0,'HIT',0,'MSL',0     ; left column
        db 'GEAR',0,'BRK',0,'FLAP',0,'WOW',0,'RWY',0    ; right column

Fault   dd -1                   ; the processor's complaint, for the host
eschit  db 0                    ; 1 once Esc has gone down: KBINT sets it
StackLo rb 2048                 ; THE STACK, here: under 64K, so that SP
StackTop:                       ;  - which TRAP0 saves and puts back - and
                                ;  ESP are the same number
TOWNB   db 4096 dup(0)          ; TOWNSPOT: 1 where a square has houses
HMAP    db 4096 dup(0)          ; the 64x64 heightmap DSGEN fills

; ---- the node cache TERRPREP fills, and GRIDC reads ------------------------
;  Four hundred and eighty four nodes, three words each: where the node is
;  after the heading has turned it, and how high the ground is there. Not
;  quite three kilobytes, and it buys three rotations out of every four.
TRX     dw TSIDE*TSIDE dup(0)   ; the node, rotated: east of the eye
TRZ     dw TSIDE*TSIDE dup(0)   ; ...and in front of it
TWY     dw TSIDE*TSIDE dup(0)   ; ...and the world height of the ground
TOUT    db TSIDE*TSIDE dup(0)   ; ...and each node's OUTCODE: behind, off
                                ;  the right, off the left, one bit each
TH      db TSIDE*TSIDE dup(0)   ; ...and the RAW map byte, so the drawing
                                ;  loop never touches the map at all
TSH     db TSIDE*TSIDE dup(0)   ; ...and its LIGHT, 0..15, from VSHADE

; ---- THE LIGHT. The sun does not move, so how bright the ground is at every
;      node is worked out ONCE, at the start, by SHADEPREP ------------------
VSHADE  db 4096 dup(0)          ; one byte a map node, HMAP's order: 0..15
qslot   dw 0                    ; DRAWQUAD: the square's first slot, kept
tsum    dw 0                    ; TRIFILL: the three lights, added
RMPBASE = 128                   ; THE RAMPS: colour 128 + (band-1)*16 + light
RAMPDAY db  4,10,28             ; 1 sea      the lit colour of each band:
        db 46,42,26             ; 2 sand      light 15 is this, light 0 is
        db 22,46,14             ; 3 grass     four nineteenths of it
        db 14,34,10             ; 4 woods
        db 34,31,28             ; 5 rock
RAMPNGT db  1, 2, 8             ; ...and by night: a third, and bluer
        db 11,10, 9
        db  4,10, 5
        db  3, 7, 4
        db  9, 9,10

; ---- the drawing order, nearest square first. ORDPREP fills it once -------
TORD    dw NSIDE*NSIDE dup(0)   ; each entry is a slot, ready to use
TDA     db NSIDE*NSIDE dup(0)   ; ...where each square is: squares east
TDB     db NSIDE*NSIDE dup(0)   ;  and north of the eye's own
TEDGE   db NSIDE*NSIDE dup(0)   ; ...and beside each one, the edges that
                                ;  square owns: bit i = corner i to i+1

        include '..\..\ENGINE\E_MATH.INC'
        include '..\..\ENGINE\E_TERR.INC'
        include '..\..\ENGINE\E_M3D.INC'
        include '..\..\ENGINE\E_RAST.INC'

; ============================================================================
;  INTO THE GAME, from the host's jump. Every segment register gets a line
;  of the GDT, the stack gets its own place, and the top halves of the
;  registers the 16-bit code counts with are cleared: see THE TRAP in the
;  header - LOOP and REP count with ECX here, and all 32 bits of it.
; ============================================================================
GO32:   mov  ax, SEL_DATA       ; DS = ES = FS = GS = SS = the game's data:
        mov  ds, ax             ;  every offset in this file means what it
        mov  es, ax             ;  meant in CLOCK.COM
        mov  fs, ax
        mov  gs, ax
        mov  ss, ax
        mov  esp, StackTop      ; the stack: below 64K, so SP and ESP agree
        xor  eax, eax           ; the top halves nought, every one
        xor  ebx, ebx
        xor  ecx, ecx
        xor  edx, edx
        xor  esi, esi
        xor  edi, edi
        xor  ebp, ebp
        sti                     ; our gates are in: interrupts on
        jmp  START

; ---- INT 32, IRQ 0: THE GAME'S CLOCK - lesson 26's T8, in protected mode ------
;  Every tick counts on our clock. Every fourth was handed to the BIOS's own
;  INT 8; there is no BIOS to hand it to now, so we do its one job that
;  matters: one more on its count at 0040:006C - address 46Ch - and at a
;  whole day of ticks, nought and the midnight flag.
T8:     push eax
        push ds
        mov  ax, SEL_DATA
        mov  ds, ax             ; DS = our data, whatever was running
        inc  word [clk]         ; clk++: 72.8 a second
        test byte [clk], 3      ; the low two bits nought: every fourth tick
        jnz  .eoi
        mov  ax, SEL_FLAT
        mov  ds, ax             ; DS = flat: the BIOS's data is at 400h
        inc  dword [46Ch]       ; the BIOS's clock, one more
        cmp  dword [46Ch], 1800B0h      ; a whole day of its ticks?
        jb   .eoi
        mov  dword [46Ch], 0    ;   midnight: nought,
        mov  byte [470h], 1     ;   and the flag that says so
.eoi:   mov  al, 20h            ; to the controller: done
        out  20h, al
        pop  ds
        pop  eax
        iretd

; ---- INT 34..47: masked IRQs. Only a spurious one could come ------------------
Spur:   iretd

; ---- INT 1..31: THE PROCESSOR COMPLAINS - FLAT3's stubs -----------------------
;  INT 0 is the game's own TRAP0. Any other fault comes home with its number,
;  and the host prints it, in text mode, with DOS.
rept 31 n:1
{
Exc#n:  push n                  ; the vector's number
        jmp  ExcAll
}
ExcAll: mov  ax, SEL_DATA
        mov  ds, ax             ; DS = our data
        pop  eax                ; EAX = the number the stub pushed
        mov  [Fault], eax       ; kept, for the host to print
        jmp  ToReal

; ---- HOME: the host's 64K lines into every segment, then its 16-bit code -------
ToReal: cli
        mov  ax, SEL_D16        ; selector 28h: 64K, real mode's shape
        mov  ds, ax
        mov  es, ax
        mov  fs, ax
        mov  gs, ax
        mov  ss, ax
        jmp  SEL_C16:Back16     ; CS = the host's 16-bit code


;  In C, the boot is - the host has done NEED386, the vectors, the timer and
;  the mode already, the way the machine is set up for protected mode:
;
;      int main(void)
;      {
;          bufseg  = SEL_BUF;                     /* HIMEM's, above 1 MB     */
;          tabseg  = SEL_TAB;  wyprep();          /* the next 64K of it      */
;          rseed   = ISEED;                       /* the SAME island, always */
;          dsgen();                               /* the island              */
;          setpal();  settrig();
;          camx = 32*1024;  camz = 26*1024;  camy = camy0;  heading = 0;
;          ...the five stages...
;      }
START:  cld                     ; string ops count UP (STOSD, MOVSD, LODSB)
        call ATANPREP           ; atanprep(): the sine table read backwards, once
        call MSCALE             ; mscale(): the big aeroplanes, their real size
        mov  word [bufseg],SEL_BUF  ; bufseg = a SELECTOR: the back buffer,
                                ;  64K of HIMEM's above one megabyte. Every
                                ;  `mov es,[bufseg]` below is as it was
        mov  word [tabseg],SEL_TAB  ; tabseg = the tables, the next 64K
        call WYPREP             ; wyprep(): every map byte's world height,
                                ;  once - WORLDH's IMUL, never again

        mov  [rseed],ISEED      ; rseed = ISEED: THE SAME ISLAND EVERY RUN.
                                ;  The lessons fly over one island: what
                                ;  the tour says about it stays true
                                ; NO DSGEN: the map is Da Nang's, and the
                                ;  host has read it into HMAP already
        call ORDPREP            ; ordprep()   - the drawing order, once
        call SHADEPREP          ; shadeprep() - the light on every node, once
        ; ---- THE PITCH IS BACK IN THE ENGINE -----------------------------
        ; Lessons 16 to 18 overwrote the first three bytes of CLIPNEAR - its
        ; `call PITCH4` - with three NOPs at this point, because their eye
        ; never pitched and the call multiplied every corner by 256 and
        ; divided it back. This one pitches: a loop points the nose at the
        ; sky and the picture has to follow it. So the patch is GONE, and
        ; the engine is left exactly as the game has it. What it costs is
        ; measured in the header: the patch bought lesson 16 one frame a
        ; second, and that is what this gives back.
        call TOPOFMAP           ; topofmap()  - and how high this island is,
                                ;  which decides where the aeroplane appears.
                                ;  AFTER dsgen, obviously: there is nothing
                                ;  to measure until the island exists
        call TOWNSPOT           ; townspot()  - and where its biggest town
                                ;  is: that is where you will fly in
        mov  word [townx],DNGX  ; ...but this is a real place, and it has
        mov  word [townz],DNGZ  ;  an airfield: you come in over Da Nang's
        mov  word [towny],DNGY  ;  runway, from the south, 600 m up

        ; INT 0 and INT 9 are not taken here any more, and the timer is not
        ; set: the host wrote the IDT - gate 0 is TRAP0, gate 33 KBINT, gate
        ; 32 T8 - and set mode 13h while it still had the BIOS.
        call DAYNIGHT           ; daynight() - the palette, day to start
        call SETTRIG            ; settrig()  - hsin/hcos for heading 0

        call AIRBORNE               ; airborne(): the camera, the bank and
                                    ;  the crash flag, all in one place

; ---- 1. the island from above, and SPACE to take off ---------------------
;      The wait is on OUR key table: there is no BIOS in protected mode.
        call MAPVIEW            ; mapview()   - the island from above
        call SHOW               ; show()      - onto the screen
.wsp:   cmp  byte [KEYS+SC_SP],0    ; is SPACE held?
        je   .wsp                   ;   no: wait for it
        mov  byte [KEYS+SC_SP],0    ; taken. Cleared by hand, or the flight
                                    ;  would see the same press again - and
                                    ;  SPACE does nothing once you are up

        ; ---- AND THE CLOCK STARTS NOW. Not at the boot: the map may have
        ;      been on the screen for a minute, and a first frame that owed a
        ;      minute of physics would be clamped to MAXSTEP and lurch.
        mov  ax,[clk]           ; AX = our clock, now
        shr  ax,2               ; AX /= 4: in steps of the physics
        mov  [lasttk],ax        ; lasttk = now: nothing is owed yet

; ---- 2. the flight. Both fences up, and they stay up ---------------------
        call FLY                ; fly()  until escape

;  In C:  while (KEYS[SC_ESC]) ;  to_real();   - the host gives the rest back
;  Esc's UP code must come to us, not to a BIOS that never saw it go down:
;  FLAT3 measured what happens when it does not.
QUIT:   cmp  byte [KEYS+SC_ESC],0   ; Esc still held?
        jne  QUIT                   ;   yes: wait for it to come up
        jmp  ToReal                 ; home: the host's 16-bit code

; ============================================================================
;  FLY - the flight loop. It draws a frame, lets the CLOCK say how much time
;  went by, and runs the physics that many times.
;
;  UP TO LESSON 17 the model ran once a frame. Count what that means: over
;  bare ground the frame rate was 23, over a lit town 14, so the aeroplane
;  flew at 23 paces a second over a field and at 14 over a town. Nobody
;  noticed, because there was nothing to notice it against. The moment the
;  model has a SPEED - a number in the HUD that says how fast you go - it
;  is a lie: the number says 736 and the town crawls past.
;
;  SO THE PHYSICS RUNS ON THE CLOCK. 0040:006C is a word the BIOS adds one
;  to on every tick of the timer chip, 18.2 times a second, whatever the
;  program is doing. Read it once a frame, subtract the last reading, and
;  that is how many steps of physics are owed. A slow frame owes two, a
;  fast one may owe none at all - and the aeroplane covers the same ground
;  in a second either way. This is GAMELOOP in GAMES\OWLFLY3\SRC\OWLFLY3.ASM,
;  line 717, and it is all of it except one thing: the game also SMOOTHS
;  the picture between two ticks (LERPSET), and this program does not. So
;  at more than 18 frames a second, now and then a frame repeats the
;  position of the one before. That is the honest cost of a coarse clock.
;
;  MAXSTEP caps the debt. If the machine stalls for a whole second - a disk,
;  an emulator switching windows - the next frame would owe eighteen steps
;  and fire them all at once. Six is a third of a second, and past that the
;  time is simply forgotten.
;
;  SETTRIG AT THE TOP, once a frame: the picture wants the heading and the
;  roll the way they are NOW, not the way they were six ticks ago.
; ============================================================================
;  In C:
;
;      void fly(void)
;      {
;          for (;;) {
;              lerpset();                               /* between the steps  */
;              lerpset();                               /* between the steps  */
;              settrig();                               /* heading AND roll */
;              frame();
;              lerprst();                               /* the truth back     */
;              fpsn++;                                  /* frames this second */
;              unsigned tick = bios_tick();             /* 0040:006C          */
;              unsigned steps = (clk >> 2) - lasttk;    /* steps owed         */
;              lasttk = clk >> 2;
;              if (steps > MAXSTEP) steps = MAXSTEP;
;              if (tick - fpst >= 18) {                 /* ~one second        */
;                  fpst = tick;  fpsv = fpsn;  fpsn = 0;
;              }
;              while (steps-- && !dying) phys();        /* the forces         */
;              if (KEYS[SC_ESC]) return;
;          }
;      }
FLY:    call LERPSET            ; lerpset(): the picture, between two steps
        call NOSEIN             ; nosein(): the picture looks along the NOSE
        call NOSEKEEP           ; nosekeep(): where the gun points
        call FINEANG            ; fineang(): the picture's angles, in eighths
        call CAMSET             ; camset(): with F4, the eye goes outside
        call SETTRIG            ; settrig(): hsin/hcos from heading, and
                                ;  rsin/rcos from roll - the bank
        call FINETRIG           ; finetrig(): and the sines of the eighths
        call FRAME              ; frame()
        call CAMRST             ; camrst(): and comes back, before physics
        call NOSEOUT            ; noseout(): and the physics flies the PATH
        call LERPRST            ; lerprst(): the truth, for the physics
        inc  word [fpsn]        ; fpsn++      ---- the frame counter ------
        push es                 ; (ES is the buffer; borrow it for a moment)
        mov  ax,SEL_FLAT        ; AX = the flat selector: MOV AX,40h here is
        mov  es,ax              ;  a selector the GDT has no line for, and
                                ;  the processor stops us: exception 13
        mov  ax,[es:46Ch]       ; AX = tick, 0040:006C: the address 46Ch
        pop  es                 ; ES = the buffer again

        ; ---- HOW MUCH TIME WENT BY ----------------------------------------
        ; A plain SUB of two words, and it is right even when the count
        ; wraps past 65535 back to 0: 2 - 65534 is 4 in sixteen bits, which
        ; is exactly the four ticks between them. Unsigned arithmetic is
        ; arithmetic on a circle, and the clock is a circle.
        mov  bx,[clk]           ; BX = our clock
        shr  bx,2               ; BX /= 4: in steps of the physics
        mov  dx,bx              ; DX = it
        sub  bx,[lasttk]        ; BX = the steps owed
        and  bx,3FFFh           ; (the clock's top two bits went in the shift)
        mov  [lasttk],dx        ; lasttk = now
        cmp  bx,MAXSTEP         ; more than MAXSTEP owed?  (JBE: unsigned -
        jbe  .owed              ;   a debt is never negative)
        mov  bx,MAXSTEP         ;   yes: the rest is forgotten
.owed:  mov  [steps],bx         ; steps = BX

        mov  bx,ax              ; BX = tick   (kept: fpst may take it)
        sub  ax,[fpst]          ; AX = tick - fpst
        cmp  ax,18              ; a second gone by? (18.2 ticks a second)
        jb   .move              ;   no: on with the flight
        mov  [fpst],bx          ; fpst = tick    - a new second starts
        mov  ax,[fpsn]          ; AX = fpsn
        mov  [fpsv],ax          ; fpsv = fpsn    - the number the HUD shows
        mov  word [fpsn],0      ; fpsn = 0

.move:  call CAMKEYS            ; camkeys(): F4, and the eye's own keys

        ; ---- N: day or night, ON THE WAY DOWN, like F ---------------------
        ; Before the wreck test on purpose: night falls on a crash site too.
        cmp  byte [KEYS+SC_N],0 ; is N held?
        je   .nup               ;   no: remember that
        cmp  byte [nwas],0      ; held last frame too?
        jne  .nok               ;   yes: one press, one change
        xor  byte [night],1     ; night ^= 1
        call DAYNIGHT           ; daynight(): the DAC, and nothing else
        mov  byte [nwas],1      ; nwas = 1
        jmp  .nok
.nup:   mov  byte [nwas],0      ; nwas = 0: the next press counts
.nok:

        ; ---- T: the next kind of letters, ON THE WAY DOWN, like N and F ---
        cmp  byte [KEYS+SC_T],0 ; is T held?
        je   .tup               ;   no: remember that
        cmp  byte [twas],0      ; held last frame too?
        jne  .tok               ;   yes: one press, one change
        mov  al,[tmode]         ; AL = tmode
        inc  al                 ; the next one
        cmp  al,3               ; past the last?
        jb   .tm                ;   no
        xor  al,al              ;   yes: back to the first
.tm:    mov  [tmode],al         ; tmode = AL
        mov  byte [twas],1      ; twas = 1
        jmp  .tok
.tup:   mov  byte [twas],0      ; twas = 0: the next press counts
.tok:

        ; ---- A WRECK DOES NOT FLY -----------------------------------------
        cmp  byte [dying],0     ; are we a wreck?
        je   .live              ;   no: fly it
        inc  word [dytick]      ; dytick++ - the message blinks on this
        mov  cx,[steps]         ; THE WORLD GOES ON WITHOUT YOU: the traffic,
        test cx,cx              ;  the rounds, the wrecks - your own falling
        jz   .dw                ; JCXZ: 127 bytes at most, and the code grew
.dt:    push cx                 ;  among them, by the same laws. In C:
        call PLANESUPD          ;    for (n = steps; n; n--) {
        call GUNS               ;        planesupd();  guns();  }
        pop  cx                 ; CX = the ticks still owed
        loop .dt                ; CX--, and again while it is not nought
.dw:    cmp  byte [KEYS+SC_SP],0    ; SPACE UP since the crash? Held, it is
        jne  .dsp               ;  still the trigger: shot down with a
        mov  byte [spup],1      ;  thumb on the gun, the pilot got a new
.dsp:   cmp  byte [spup],0      ;  aeroplane at once and never saw the
        je   .esc               ;  fall.     if (!KEYS[SC_SP]) spup = 1;
                                ;             if (!spup) goto esc;
        cmp  byte [KEYS+SC_SP],0    ; is SPACE held?
        je   .esc                   ;   no: go on lying in the hill
        mov  byte [KEYS+SC_SP],0    ; taken - cleared by hand, or the new
                                    ;  aeroplane would see the same press
                                    ;  again on its first frame
        call AIRBORNE           ; airborne(): a new one, in the air
        jmp  .esc               ; on to the escape test

        ; ---- THE PHYSICS, AS MANY TIMES AS THE CLOCK SAYS ------------------
        ; Often once, sometimes twice, now and then not at all. If a step
        ; crashes the aeroplane, the steps still owed are not flown: a
        ; wreck does not fly, not even for the rest of this frame.
.live:  mov  cx,[steps]         ; CX = the ticks owed
        test cx,cx              ; none: this frame shows the last position
        jz   .ffly              ; JCXZ: 127 bytes at most, and the code grew
.tick:  call KEEPOLD            ; keepold(): where it was, ONE step back -
                                ;  before every step, not once a frame: LERPSET
                                ;  counts one step between old and new, and a
                                ;  frame that owes two would stall, then leap
        push cx                 ; PHYS uses CX - keep the count
        call PHYS               ; phys(): one tick of the forces
        call PLANESUPD          ; planesupd(): one tick of the traffic
        call GUNS               ; guns(): the rounds, the guns, the wrecks
        pop  cx                 ; CX = the count again
        cmp  byte [dying],0     ; did that tick end the flight?
        jne  .ffly              ;   yes: no more ticks
        loop .tick              ; CX--, and again while CX is not nought

.ffly:

.esc:   cmp  byte [eschit],0        ; was ESC pressed, however briefly?
        je   FLY                    ;   no: another frame
        ret                         ;   yes: land

; ============================================================================
;  PHYS - ONE TICK OF THE FORCES. Out of INPUT in GAMES\OWLFLY3\SRC\
;  FLIGHT.INC, line 12, in its order, and with its numbers - see THE FORCES
;  at the top for the four that are not.
;
;  ELEVEN STEPS, and every one of them is a short sum:
;
;      1  the air        rho = 256 - camy/8, never under 64
;      2  the throttle   W and S move the lever, four sixty fourths a tick
;      3  the engine     thrust = THRUST*(rho+256)/512 * throttle/64,
;                        four times that with the burner; fuel burns
;      4  the drag       drag = vel*rho/256
;      5  Newton         vel += (thrust - drag)*64 / mass
;      6  the ailerons   roll about the nose, the whole circle
;      7  the stick      the nose towards the pilot's head: pitch and
;                        heading, split by the bank - and over the top
;      8  the energy     vel -= ENERGYK*sin(pitch): a climb is paid for
;      9  the stall      too slow, and the nose falls on its own
;     10  the advance    vel/64 units along the nose, split by its sine
;                        and cosine into a climb and a run
;     11  the wind       pushes the run sideways, less near the ground
;
;  THE DIVIDES. This routine runs eighteen times a second, not two thousand
;  times a frame, so a DIV here costs nothing anybody could measure. There
;  are still only two, and both are the kind that cannot be a shift: a
;  mass is not a power of two, and neither is three. Everything that CAN be
;  a shift is one - lesson 4 argued for it, and the series keeps its word.
; ============================================================================
;  In C:
;
;      void phys(void)
;      {
;          rho = 256 - camy/8;  if (rho < 64) rho = 64;          /* 1 */
;          if (KEYS[SC_W]) throt = min(throt + 4, 64);             /* 2 */
;          if (KEYS[SC_S]) throt = max(throt - 4, 0);
;          thrust = 0;  abon = 0;                                  /* 3 */
;          if (fuel) {
;              fuel--;
;              thrust = THRUST/2*(rho+256)/256 * throt/64;
;              if (KEYS[SC_A] && fuel >= 7) { fuel -= 7; thrust *= 4; abon = 1; }
;          }
;          drag = vel*rho/256;                                     /* 4 */
;          vel += (thrust - drag)*64 / (MEMPTY + fuel/3);          /* 5 */
;          if (vel < 0) vel = 0;
;          if (KEYS[SC_LF]) roll = (roll - ROLLV) & 255;           /* 6 */
;          if (KEYS[SC_RT]) roll = (roll + ROLLV) & 255;
;          q = stick * ramp;                       /* eighths    7 */
;          if (q) { vel -= TURNDRG;
;                   pitch   += q*cos(roll)/256 / 8;   /* + pfrac */
;                   heading += q*sin(roll)/256 / 8; } /* + hfrac */
;          if (pitch >  64) { pitch =  128 - pitch; heading += 128; roll += 128; }
;          if (pitch < -64) { pitch = -128 - pitch; heading += 128; roll += 128; }
;          nsin = sin(pitch)*256;  ncos = cos(pitch)*256;
;          vel -= ENERGYK*nsin/256;                                /* 8 */
;          vel = clamp(vel, 0, VNE);
;          if (vel < VSTALL && pitch > PSTALL) pitch--;            /* 9 */
;          step = vel*4;                         /* 256ths a tick  10 */
;          wdy = step*nsin/256;  fwd = step*ncos/256;
;          step_xz();                            /* fwd along the heading */
;          agl = clamp(camy - ground, 0, WINDH);                  /* 11 */
;          wdx += WINDX*agl/2;  wdz += WINDZ*agl/2;
;          camy += wdy;  ...the ground, the ceiling...
;          camx += wdx;  camz += wdz;            /* all three with ADC */
;      }
PHYS:
        ; ---- 1. THE AIR -----------------------------------------------------
        ; NOT HONEST, AND SAID SO: real air thins exponentially - half of it
        ; is gone at five and a half kilometres. A straight line is one
        ; shift and one SUB, and over the heights this island has it is
        ; close enough that no pilot can tell. The floor at 64 stops thrust
        ; and drag from vanishing altogether at the ceiling.
        mov  ax,[camy]          ; AX = height above the sea
        mov  cl,7               ; CL = 7: REAL AIR - 0.6 of it at 5 km, 0.34
        sar  ax,cl              ;  at 10 km: a line through those. AX = camy/128
        mov  bx,256             ; BX = 256: sea-level air
        sub  bx,ax              ; BX = 256 - camy/128: rho
        cmp  bx,64              ; thinner than 64?
        jge  .r1                ;   no
        mov  bx,64              ;   yes: 64, and no thinner
.r1:    mov  [rho],bx           ; rho = BX

        ; ---- 2. THE THROTTLE ------------------------------------------------
        ; A lever from 0 to 64, and a held key moves it four a tick: idle to
        ; full in nine tenths of a second. The game's own rate, and its own
        ; reason: a lever you count to while holding is not a throttle.
        cmp  byte [KEYS+SC_W],0 ; is W held?
        je   .nw                ;   no
        mov  ax,[throt]         ; AX = throt
        add  ax,4               ; AX = throt + 4
        cmp  ax,64              ; past the stop?
        jle  .tw                ;   no
        mov  ax,64              ;   yes: at the stop
.tw:    mov  [throt],ax         ; throt = AX
.nw:    cmp  byte [KEYS+SC_S],0 ; is S held?
        je   .ns                ;   no
        mov  ax,[throt]         ; AX = throt
        sub  ax,4               ; AX = throt - 4
        jns  .ts                ; still nought or more?  (SUB set the sign)
        xor  ax,ax              ;   no: idle, and no lower
.ts:    mov  [throt],ax         ; throt = AX
.ns:

        ; ---- 3. THE ENGINE --------------------------------------------------
        ; A jet breathes the air it flies in, so thin air is less thrust:
        ; (rho+256)/512 is 1 at the sea and five eighths at the ceiling.
        ; THE GAME DIVIDES BY 512, here THRUST is halved and the product
        ; divided by 256 - the same number, and a divide by 256 is no divide
        ; at all: MUL leaves 32 bits in DX:AX, and their middle two bytes are
        ; the answer. Lesson 0x10's trick, and ROTXZ does it four times a
        ; node.
        xor  cx,cx              ; CX = thrust = 0: a dry tank is a glider
        mov  byte [abon],0      ; and no burner, until it is lit below
        mov  ax,[fuel]          ; AX = fuel
        or   ax,ax              ; any left?
        jz   .noth              ;   no: no thrust at all
        dec  ax                 ; AX = fuel - 1: a unit a tick
        mov  [fuel],ax          ; fuel = AX
        push edx                ; THRUST * (rho+256)/512 * throttle/64, in a
        movzx eax,word [rho]    ;  double word: 2400 * 64 is past a word, so
        add  eax,256            ;  the 16-bit way of the game's 720 would
        imul eax,eax,THRUST/2   ;  overflow. EAX = (rho+256) * 1200
        shr  eax,8              ; /256: 1500 up high, 2400 at the sea
        movzx edx,word [throt]
        imul eax,edx            ; * throttle
        shr  eax,6              ; /64: THE THRUST
        pop  edx
        mov  cx,ax              ; CX = thrust
        cmp  byte [KEYS+SC_A],0 ; THE BURNER: is A held?
        je   .noth              ;   no
        cmp  word [fuel],7      ; seven more units to pour into it?
        jb   .noth              ;   no: it does not light
        sub  word [fuel],7      ; fuel -= 7: eight a tick in all
        mov  ax,cx              ; THE BURNER: half as much again - a real
        shr  ax,1               ;  afterburner's share. The game's was four
        add  cx,ax              ;  times: a rocket. CX = thrust * 1.5
        mov  byte [abon],1      ; abon = 1: the HUD says so
.noth:  mov  [thrust],cx        ; thrust = CX

        ; ---- 4. THE DRAG ----------------------------------------------------
        ; NOT HONEST, AND SAID SO: real drag grows with the SQUARE of the
        ; speed. vel*vel at 2600 is six and three quarter million - two
        ; words, and then a divide of two words, eighteen times a second,
        ; for an air the pilot cannot see. Straight drag still does the one
        ; thing drag is for: the faster you go, the harder the air pushes
        ; back, until it pushes back as hard as the engine pulls - and
        ; that is the top speed.
        mov  ax,[vel]           ; AX = vel
        mul  word [rho]         ; DX:AX = vel*rho: up to 2600*256 = 665600
        mov  al,ah              ; AX = DX:AX / 256: the drag. The middle
        mov  ah,dl              ;  bytes again
        mov  [drag],ax          ; drag = AX

        ; ---- 5. NEWTON ------------------------------------------------------
        ; a = F/m. The force is what the engine has left after the air has
        ; taken its share; the mass is the airframe and a third of the fuel,
        ; so the aeroplane is livelier at the end of a sortie than at the
        ; start.
        ;
        ; THE *64 IS THE GAME'S SCALE: a force of 64 on a mass of 64 is one
        ; vel a tick. AND THE ANSWER IS SMALL. Cruising at full throttle the
        ; engine and the air nearly cancel: a force of 58 on a mass of 8000
        ; is 58*64/8000, not even half a vel a tick. In whole numbers that
        ; is nought, every tick, for ever - and the aeroplane never speeds
        ; up at all. The first build of this lesson did exactly that: SPD
        ; 736, and it stayed 736.
        ;
        ; It is lesson 17's problem again, in another variable, and it gets
        ; lesson 17's answer: vel gets a BYTE of 256ths beside it, velf.
        ; The force is multiplied by 256 MORE before the divide - 64*256 is
        ; 16384 - so the quotient comes out in 256ths of a vel; its low byte
        ; goes into velf, its high byte into vel, and ADC carries the
        ; overflow across. Half a vel a tick is 118 256ths, and nothing of
        ; it is lost.
        mov  ax,[thrust]        ; AX = thrust
        sub  ax,[drag]          ; AX = thrust - drag: THE NET FORCE, + or -
        mov  bx,16384           ; BX = 64*256: the game's scale, and 256ths
        imul bx                 ; DX:AX = force*16384: up to 47 million -
                                ;  still well inside 32 signed bits
        push ax                 ; keep it: the mass needs DX and AX
        push dx
        mov  ax,[fuel]          ; AX = fuel
        xor  dx,dx              ; DX:AX = fuel, for a 32-bit divide
        mov  bx,3               ; BX = 3
        div  bx                 ; AX = fuel/3 - THE FIRST DIVIDE
        add  ax,MEMPTY          ; AX = MEMPTY + fuel/3: THE MASS, 4000..8000
        mov  bx,ax              ; BX = mass
        pop  dx                 ; DX:AX = force*16384 again
        pop  ax
        idiv bx                 ; AX = force*16384/mass - THE SECOND DIVIDE,
                                ;  and IDIV, because the force can be
                                ;  negative. The acceleration, in 256ths of
                                ;  a vel a tick: at most 11796, a word
        mov  bl,al              ; BL = its fraction
        mov  al,ah              ; AL = its whole vels...
        cbw                     ; AX = ...signed: slowing down is negative
        add  [velf],bl          ; the fraction accumulates; past 255, CF
        adc  [vel],ax           ; vel += whole + CF - and ADC sets the sign
        jns  .v0                ; still nought or more?
        mov  word [vel],0       ;   no: an aeroplane does not fly backwards
        mov  byte [velf],0
.v0:

        ; ---- 6. THE AILERONS: a roll about the aeroplane's own nose ---------
        ; Lesson 14 turned the heading with the arrows and leaned the picture
        ; so it looked like a turn. That is not how an aeroplane turns. LEFT
        ; and RIGHT ROLL it - ROLLV 256ths of a circle a tick, a whole barrel
        ; roll in under five seconds - and nothing else. Let go and the bank
        ; STAYS: in free air nothing rights the wings. GAMES\OWLFLY3\SRC\
        ; FLIGHT.INC, ROLL, line 262.
        ;
        ; roll is a byte of circle, like heading: AND 255 and it goes round
        ; and round, past upside down and back, and never out of range. The
        ; game also rights the wings by itself near the ground (a "cushion");
        ; this lesson leaves that out - low and inverted is the pilot's
        ; business.
        cmp  byte [cammode],0       ; F4 on? Then the arrows are the eye's,
        jne  .nrr                   ;  and the hands are off the stick
        cmp  byte [KEYS+SC_LF],0    ; is LEFT held?
        je   .nrl                   ;   no
        mov  ax,[roll]              ; AX = roll
        sub  ax,ROLLV               ; AX = roll - ROLLV
        and  ax,255                 ; AX &= 255: a byte IS the whole circle
        mov  [roll],ax              ; roll = AX
.nrl:   cmp  byte [KEYS+SC_RT],0    ; is RIGHT held?
        je   .nrr                   ;   no
        mov  ax,[roll]              ; AX = roll
        add  ax,ROLLV               ; AX = roll + ROLLV
        and  ax,255                 ; AX &= 255
        mov  [roll],ax              ; roll = AX
.nrr:

        ; ---- 6b. THE RUDDER: the nose swings flat, about the canopy's axis --
        ; The third axis gets its own control: the pedals, 1 and 3 (and 7 and
        ; 9 on the number pad), the game's keys. Slow, as a real rudder is -
        ; RUDDV eighths, one step a tick, a whole circle in fourteen seconds -
        ; and good for lining the nose up on something without dropping a
        ; wing. GAMES\OWLFLY3\SRC\FLIGHT.INC, RUDDER, line 316.
        ;
        ; And the pedals are in the aeroplane too, so they swing the nose
        ; about the aeroplane's OWN vertical, which leans with the bank:
        ;
        ;     heading += r * cos(roll)       wings level: all of it is a yaw
        ;     pitch   -= r * sin(roll)       on a wing: the top pedal lifts
        ;                                    the nose
        ;
        ; Step 7's pair, with the sine and the cosine changing places. The
        ; eighths left over join step 7's in hfrac and pfrac.
        xor  cx,cx              ; CX = r: no pedal
        cmp  byte [KEYS+SC_1],0     ; the left pedal: 1...
        jne  .rl                    ;   held
        cmp  byte [KEYS+SC_NP7],0   ; ...or 7 on the number pad
        je   .rq                    ;   neither
.rl:    sub  cx,RUDDV               ; r = -RUDDV: the nose to the left
.rq:    cmp  byte [KEYS+SC_3],0     ; the right pedal: 3...
        jne  .rr                    ;   held
        cmp  byte [KEYS+SC_NP9],0   ; ...or 9
        je   .rz                    ;   neither
.rr:    add  cx,RUDDV               ; r += RUDDV (both pedals: nought)
.rz:    test cx,cx              ; no pedal: on to the stick
        jz   .nrud              ; JCXZ: 127 bytes at most, and the code grew
        mov  [rud],cx            ; rud = r, in eighths
        mov  ax,[roll]          ; heading += r*cos(roll):
        add  ax,64              ; AX = roll + a quarter
        call SINQ               ; AX = cos(roll)*256
        imul word [rud]          ; DX:AX = r*cos*256
        mov  al,ah              ; AX = r*cos(roll), in eighths
        mov  ah,dl
        add  ax,[hfrac]         ; AX += the eighths waiting
        mov  bx,ax              ; BX = AX
        and  bx,7               ; BX = what does not make a step...
        mov  [hfrac],bx         ;  ...waits
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = whole steps
        add  ax,[heading]       ; AX = heading + them
        and  ax,255             ; AX &= 255
        mov  [heading],ax       ; heading = AX
        mov  ax,[roll]          ; pitch -= r*sin(roll):
        call SINQ               ; AX = sin(roll)*256
        imul word [rud]          ; DX:AX = r*sin*256
        mov  al,ah              ; AX = r*sin(roll), in eighths
        mov  ah,dl
        neg  ax                 ; AX = -it: the TOP pedal lifts the nose
        add  ax,[pfrac]         ; AX += the eighths waiting
        mov  bx,ax              ; BX = AX
        and  bx,7               ; BX = the eighths left
        mov  [pfrac],bx         ; pfrac = them
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = whole steps
        add  [pitch],ax         ; pitch += them
.nrud:

        ; ---- 7. THE WING: the stick asks for G, the wing finds the angle -----
        ; Up to lesson 1C the stick turned the nose and the aeroplane went
        ; where the nose pointed. A real one does not: the nose points, and
        ; the WING bends the path. From this lesson pitch and heading are the
        ; PATH - where the aeroplane is going - and the nose is the path plus
        ; the ANGLE OF ATTACK, alpha. See NOSEIN.
        ;
        ; THE STICK ASKS FOR A LOAD - the way a modern fighter's flight
        ; computer reads it. Hands off holds the path: one G times the cosine
        ; of the climb. A pull asks for more, by lesson 1B's G formula:
        ;
        ;     Ncmd = 10*cos(pitch) + q*vel/512         in tenths of a G
        ;
        ; THE WING FINDS THE ANGLE. Lift grows with the air, the square of the
        ; speed and the angle: L = k * rho * vel^2 * alpha. At the critical
        ; angle, ACRIT, the wing gives the most it can - Nmax - and a wing in
        ; sea-level air gives exactly one G of it at VS1:
        ;
        ;     Nmax  = 10 * (vel/VS1)^2 * rho/256
        ;     alpha = ACRIT * Ncmd / Nmax
        ;
        ; PAST ACRIT THE WING STALLS. The air comes off its top, and the lift
        ; falls instead of rising: at twice ACRIT it is gone. Hold the pull
        ; and the nose stays high while the aeroplane drops - lesson 18's
        ; stall was a speed; this one is an ANGLE, and it comes at any speed
        ; if you ask for more G than the wing has.
        ;
        ; AND THE LIFT BENDS THE PATH. Along the aeroplane's own vertical,
        ; tilted by the bank, against the weight, which is always down:
        ;
        ;     dpitch   = 2 * (N*cos(roll) - 10*cos(pitch)) / vel
        ;     dheading = 2 * N*sin(roll) / vel / cos(pitch)
        ;
        ; in eighths of a step a tick. The 2 is the game's scale: with the
        ; wings level and the climb small, the pull q is exactly the eighths
        ; the old stick gave - the feel of lessons 19 to 1C is kept. What is
        ; NEW is the 10*cos(pitch), the weight: banked, the lift tilts away
        ; and a hands-off turn sinks; upside down, one G pulls you at the
        ; ground, and only a push holds the height - and the meter says -1.0.
        xor  cx,cx              ; CX = the stick: 0 centred
        cmp  byte [cammode],0   ; F4 on? Hands off: the stick stays centred
        jne  .q2
        cmp  byte [KEYS+SC_DN],0    ; is DOWN held?      (the stick, back)
        je   .q1                    ;   no
        mov  cx,1                   ;   yes: +1, a pull
.q1:    cmp  byte [KEYS+SC_UP],0    ; is UP held?     (the stick, forward)
        je   .q2                    ;   no
        sub  cx,1                   ;   yes: -1, a push (both: nought)
.q2:    test cx,cx              ; centred: no pull, and the ramp lets go
        jz   .nostk             ; JCXZ: 127 bytes at most, and the code grew
        mov  ax,[qramp]         ; AX = the ramp
        add  ax,QRAMP           ; AX += QRAMP: the hold builds
        cmp  ax,QMAX            ; past full rate?
        jle  .qr1               ;   no
        mov  ax,QMAX            ;   yes: full rate
.qr1:   mov  [qramp],ax         ; qramp = AX
        or   cx,cx              ; a push?
        jns  .qr2               ;   no: q = +ramp
        neg  ax                 ;   yes: q = -ramp
.qr2:   mov  [q],ax             ; q = the pull, signed, in eighths

        mov  ax,[vel]           ; A PULL COSTS SPEED: the wing drags more air
        sub  ax,TURNDRG         ;  pulling the aeroplane round than flying
        jns  .td                ;  straight. TURNDRG a tick, the game's
        xor  ax,ax              ;  charge - while the stick is anywhere but
.td:    mov  [vel],ax           ;  in the middle
        jmp  .wing

.nostk: mov  word [qramp],0     ; stick centred: the ramp starts again
        mov  word [q],0         ; ...and q is nought: one G asked for

        ; ---- what the pilot asks for: Ncmd = 10*cos(pitch) + q*vel/512 -----
        ; HANDS OFF HOLDS THE PATH. The first build asked for one G with the
        ; stick centred - and in a climb only cos(pitch) of the weight is
        ; across the path, so the spare lift kept bending it up: let go at
        ; fifty degrees and the aeroplane looped by itself, over the top and
        ; into the ground. A fly-by-wire fighter asks for one G TIMES the
        ; cosine of the climb with the stick centred, and so does this one.
        ; It does NOT allow for the bank: a hands-off turn still sinks.
.wing:  mov  ax,[pitch]         ; AX = pitch: the PATH's
        add  ax,64              ; cos IS sin a quarter on
        call SINQ               ; AX = cos(pitch)*256
        mov  [pcosw],ax         ; pcosw = it, for the bend below too
        mov  cx,10              ; CX = 10
        imul cx                 ; AX = 10*cos(pitch)*256: 2560 at most
        mov  cl,8               ; CL = 8
        sar  ax,cl              ; AX = /256: the weight across the path,
        mov  bx,ax              ;  in tenths - BX = it
        mov  ax,[q]             ; AX = q, signed
        imul word [vel]         ; DX:AX = q*vel: past 32767 at speed
        mov  cx,512             ; CX = 512
        idiv cx                 ; AX = q*vel/512: tenths of a G more
        add  ax,bx              ; AX += the weight's share: hands off
        cmp  ax,NMAXCMD         ; THE FLIGHT COMPUTER: at a jet's speed a
        jle  .nc1               ;  full pull would ask for 17 G. It asks for
        mov  ax,NMAXCMD         ;  9 at most - and -3 - as a real one does
.nc1:   cmp  ax,NMINCMD
        jge  .nc2
        mov  ax,NMINCMD
.nc2:   mov  [ncmd],ax          ; ncmd = AX

        ; ---- what the wing has: Nmax = 10 * (vel/VS1)^2 * rho/256 ----------
        ; Three steps, each kept inside a word: vel*vel is 32 bits, but over
        ; VS1 it fits again; times rho is 32 bits, and its middle bytes are
        ; the /256; and 10/VS1 is 1/25.
        push ebx                ; IN DOUBLE WORDS NOW: vel*vel at 5400 is 29
        push ecx                ;  million, and over VS1 it is 47 thousand -
        push edx                ;  past a word. ECX's top half goes back to
        movzx eax,word [vel]    ;  nought below: LOOP counts with all of it
        imul eax,eax            ; EAX = vel*vel
        xor  edx,edx
        mov  ecx,VS1
        div  ecx                ; EAX = vel*vel / VS1
        movzx ecx,word [rho]
        imul eax,ecx            ; * rho
        shr  eax,8              ; / 256
        imul eax,eax,10         ; * 10: tenths of a G
        xor  edx,edx
        mov  ecx,VS1
        div  ecx                ; / VS1: NMAX in tenths, 10 at VS1 by the sea
        pop  edx
        pop  ecx
        pop  ebx
        cmp  ax,1               ; nought? (standing still)
        jae  .nm
        mov  ax,1               ;   one tenth: never divide by nought
.nm:    mov  [nmax],ax          ; nmax = AX

        ; ---- the angle it takes: alpha = ACRIT * Ncmd / Nmax ---------------
        mov  ax,[ncmd]          ; AX = Ncmd, signed: a push asks for less
        mov  bx,ACRIT           ; BX = ACRIT, eighths of a step
        imul bx                 ; DX:AX = ACRIT*Ncmd: at most 91*85, a word
        idiv word [nmax]        ; AX = ACRIT*Ncmd/Nmax: alpha, in eighths
        mov  [alpha],ax         ; alpha = AX
        mov  bx,[ncmd]          ; FLYING: the wing gives what was asked
        mov  [nload],bx         ; nload = Ncmd
        mov  byte [stalled],0   ; stalled = 0
        or   ax,ax              ; AX = |alpha|
        jns  .ap
        neg  ax
.ap:    cmp  ax,ACRIT           ; past the critical angle?
        jle  .bend              ;   no: flying
        ; ---- STALLED: the lift falls as the angle grows past ACRIT --------
        mov  byte [stalled],1   ; stalled = 1: the HUD says so
        cmp  ax,2*ACRIT         ; past twice ACRIT?
        jle  .s1
        mov  ax,2*ACRIT         ;   the angle stops there
.s1:    mov  bx,2*ACRIT         ; BX = 2*ACRIT
        sub  bx,ax              ; BX = 2*ACRIT - |alpha|: what lift is left,
        mov  ax,[nmax]          ;  in ACRITs - AX = Nmax
        mul  bx                 ; DX:AX = Nmax * that
        mov  bx,ACRIT           ; BX = ACRIT
        div  bx                 ; AX = N: Nmax at ACRIT, nought at twice it
        cmp  word [alpha],0     ; the angle negative (pushed into it)?
        jge  .s2
        neg  ax                 ;   then so is the lift
        cmp  word [alpha],-2*ACRIT  ; and the angle stops at -2*ACRIT too
        jge  .s3
        mov  word [alpha],-2*ACRIT
        jmp  .s3
.s2:    cmp  word [alpha],2*ACRIT
        jle  .s3
        mov  word [alpha],2*ACRIT
.s3:    mov  [nload],ax         ; nload = the lift the wing has left

        ; ---- THE LIFT BENDS THE PATH ----------------------------------------
        ; dpitch = 2*(N*cos(roll) - 10*cos(pitch))/vel, in eighths a tick.
        ; vel under 64 counts as 64: a wing that slow is no wing, and the
        ; divide must not blow up.
.bend:  mov  ax,[vel]           ; AX = vel
        cmp  ax,64              ; under 64?
        jae  .bv
        mov  ax,64              ;   64
.bv:    mov  [vdiv],ax          ; vdiv = the speed to divide by
        mov  ax,[pitch]         ; AX = pitch: the PATH's
        add  ax,64              ; cos IS sin a quarter on
        call SINQ               ; AX = cos(pitch)*256
        mov  [pcosw],ax         ; pcosw = it: the weight's share, and the
                                ;  turn's divisor below
        mov  ax,[roll]          ; AX = roll
        add  ax,64
        call SINQ               ; AX = cos(roll)*256
        imul word [nload]       ; AX = N*cos(roll): at most 91*256, a word
        mov  bx,ax              ; BX = it
        mov  ax,[pcosw]         ; AX = cos(pitch)*256
        mov  cx,10              ; CX = 10
        imul cx                 ; AX = 10*cos(pitch): the weight's part
        sub  bx,ax              ; BX = N*cos(roll) - 10*cos(pitch)
        mov  ax,bx              ; AX = it
        mov  cx,3               ; CX = 3: THE PHYSICS' SCALE, 3/5. The turn
        imul cx                 ;  rate is g*(n - cos)/v; in vel, ticks and
        idiv word [vdiv]        ;  eighths that is 1542*(n - cos)/vel, and
        cwd                     ;  what stands here is 2560*(n - cos): times
        mov  cx,5               ;  0.6. The game had 2 - three times too
        idiv cx                 ;  sharp, for a third of the speed
        call CLAMP64            ; no more than eight steps a tick, ever
        add  ax,[pfrac]         ; AX += the eighths left from last tick
        mov  bx,ax              ; BX = AX
        and  bx,7               ; BX = AX mod 8: what does not make a step...
        mov  [pfrac],bx         ;  ...waits for the next tick
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = whole steps - SAR, it can be negative
        add  [pitch],ax         ; pitch += them

        ; dheading = 2*N*sin(roll)/vel/cos(pitch): the same lift, sideways.
        ; Near the vertical the cosine runs to nought and the heading means
        ; nothing - the flip below takes over - so under a quarter, skip it.
        mov  ax,[pcosw]         ; AX = cos(pitch)*256
        or   ax,ax
        jns  .hc
        neg  ax                 ; AX = |cos(pitch)|
.hc:    cmp  ax,64              ; within fifteen degrees of the vertical?
        jl   .flip              ;   yes: no turn this tick
        mov  ax,[roll]          ; AX = roll
        call SINQ               ; AX = sin(roll)*256
        imul word [nload]       ; AX = N*sin(roll): a word
        mov  cx,3               ; CX = 3: the same 3/5 as the pitch
        imul cx                 ; DX:AX = three times it
        idiv word [vdiv]        ; AX = /vel
        cwd
        mov  cx,5
        idiv cx                 ; AX = /5
        mov  cx,256             ; CX = 256
        imul cx                 ; DX:AX = *256...
        idiv word [pcosw]       ; AX = .../cos(pitch)*256: eighths a tick
        call CLAMP64            ; no more than eight steps a tick
        add  ax,[hfrac]         ; AX += the eighths left from last tick
        mov  bx,ax              ; BX = AX
        and  bx,7               ; BX = AX mod 8
        mov  [hfrac],bx         ; hfrac = it
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = whole steps
        add  ax,[heading]       ; AX = heading + them
        and  ax,255             ; AX &= 255
        mov  [heading],ax       ; heading = AX

        ; ---- OVER THE TOP: the angles flip at the vertical ------------------
        ; Pull through a loop and the nose passes straight up: pitch 64, a
        ; quarter of a circle. One step further and pitch would be 65 - and a
        ; pitch past 90 degrees means nothing: an aeroplane pointing 95
        ; degrees up is pointing 85 degrees up, the other way, upside down.
        ; So it is written that way: pitch = 128 - pitch, the heading turned
        ; half a circle, the roll turned half a circle. The picture does not
        ; jump - all three describe the same aeroplane - and pitch stays
        ; inside a quarter circle either side, where its cosine is never
        ; negative. THREE NUMBERS FOR A DIRECTION HAVE A SEAM, and this is
        ; where it is. The game's (FLIGHT.INC, line 461), "the classic Euler
        ; trick".
.flip:  mov  ax,[pitch]         ; AX = pitch
        cmp  ax,64              ; past straight up?
        jle  .pf1               ;   no
        mov  bx,128             ; BX = 128
        sub  bx,ax              ; BX = 128 - pitch
        mov  [pitch],bx         ; pitch = BX
        jmp  .pflip             ; and the other two
.pf1:   cmp  ax,-64             ; past straight down?
        jge  .pok               ;   no: nothing to flip
        mov  bx,-128            ; BX = -128
        sub  bx,ax              ; BX = -128 - pitch
        mov  [pitch],bx         ; pitch = BX
.pflip: mov  ax,[heading]       ; AX = heading
        add  ax,128             ; AX += half a circle
        and  ax,255             ; AX &= 255
        mov  [heading],ax       ; heading = AX
        mov  ax,[roll]          ; AX = roll
        add  ax,128             ; AX += half a circle
        and  ax,255             ; AX &= 255
        mov  [roll],ax          ; roll = AX
.pok:   mov  ax,[pitch]         ; AX = pitch
        call SINQ               ; AX = sin(pitch)*256 - for the energy and
        mov  [nsin],ax          ;  the climb below
        mov  ax,[pitch]         ; AX = pitch
        add  ax,64              ; AX = pitch + a quarter
        call SINQ               ; AX = cos(pitch)*256
        mov  [ncos],ax          ; ncos = AX

        ; ---- 8. THE ENERGY --------------------------------------------------
        ; NOT HONEST, AND SAID SO: there is no wing in this model, so there
        ; is no lift. A climb is paid for the way a ball thrown up pays for
        ; it: out of its speed. Point the nose up and vel drains by
        ; ENERGYK*sin(pitch) a tick; point it down and the same sum is
        ; negative, and the dive gives the speed back. That one line is
        ; what a pilot calls ENERGY - and it is why holding a steep climb
        ; ends in a stall.
        ;
        ; The cost is small too - a nose one step up costs 72 256ths a tick -
        ; so it comes off vel AND velf together, and the borrow goes across
        ; with SBB.
        ;
        ;   +--------------------------------------------------------------+
        ;   | SBB dest,src     SUBTRACT WITH BORROW: dest = dest - src - CF |
        ;   |                                                              |
        ;   |   the example   velf = 40, the cost's fraction BL = 72      |
        ;   |                 sub [velf],bl   40-72 = -32: the byte keeps  |
        ;   |                                 224, and CF = 1, a borrow    |
        ;   |                 sbb [vel],ax    vel -= AX, and 1 more        |
        ;   |                 224/256 - 1 whole = -32/256. Nothing lost.   |
        ;   |   flags         sets CF, ZF, SF, OF exactly as SUB does -    |
        ;   |                 and READS CF first. ADC's mirror             |
        ;   |   touches       dest, and the carry flag, and nothing else   |
        ;   |   the trap      the same as ADC's: nothing between SUB and   |
        ;   |                 SBB may touch CF. And CF after a SUB means   |
        ;   |                 BORROW - the subtraction went below nought   |
        ;   +--------------------------------------------------------------+
        mov  ax,[nsin]          ; AX = nsin: -256..256
        mov  bx,GTICK           ; BX = g, in 256ths of a vel a tick
        imul bx                 ; DX:AX = g*sin*256
        mov  al,ah              ; AX = /256: g*sin(a), the cost in 256ths of
        mov  ah,dl              ;  a vel - at most 1211, one word
        mov  bl,al              ; BL = its fraction
        mov  al,ah              ; AL = its whole vels...
        cbw                     ; AX = ...signed: a dive's cost is negative
        sub  [velf],bl          ; the fraction; below nought it borrows, CF
        sbb  [vel],ax           ; vel -= whole + CF
        jns  .e1                ; still nought or more?
        mov  word [vel],0       ;   no: nought
        mov  byte [velf],0
.e1:    cmp  word [vel],VNE     ; past the airframe's limit?
        jle  .e2                ;   no
        mov  word [vel],VNE     ;   yes: VNE - and vel*4 stays inside a word
.e2:

        ; ---- 9. THE STALL SPEED, for the tape ------------------------------
        ; The stall is the wing's now, step 7: an angle, not a speed. But the
        ; pilot reads speed, so the tape gets the speed at which THIS pull
        ; would stall - where Nmax = Ncmd:
        ;
        ;     vstall = VS1 * sqrt(Ncmd/10 * 256/rho)
        ;
        ; faster in thin air, and faster the harder you pull. Lesson 1B's red
        ; line moves now.
        ;
        ; THE SQUARE ROOT IS NEWTON'S. Square both sides: vstall^2 is T =
        ; 6250*Ncmd*256/rho. Guess too big - 2048 - and replace the guess
        ; with the average of it and T/guess, six times. From above it can
        ; only come down onto the root, and T/guess never overflows a word.
        ; In C:
        ;
        ;     long T = (6250L * max(ncmd, 10) / rho) << 8;
        ;     unsigned x = 2048;
        ;     for (int i = 0; i < 6; i++) x = (x + T/x) / 2;
        ;     vstl = x;
        mov  ax,[ncmd]          ; AX = Ncmd
        cmp  ax,10              ; under one G (a push)? the 1G line stays
        jge  .n1
        mov  ax,10              ;   one G
.n1:    mov  bx,VS1*VS1/10      ; BX = 6250
        mul  bx                 ; DX:AX = 6250*Ncmd: at most 568750
        div  word [rho]         ; AX = /rho: at most 8886
        mov  bx,256             ; BX = 256
        mul  bx                 ; DX:AX = T: the stall speed, squared
        mov  [tlo],ax           ; keep T
        mov  [thi],dx
        mov  bx,8192            ; BX = x: the first guess, too big on purpose -
        mov  cx,8               ;  real stall speeds reach 3700. Eight rounds
.nwt:   mov  ax,[tlo]           ; DX:AX = T
        mov  dx,[thi]
        div  bx                 ; AX = T/x
        add  ax,bx              ; AX = x + T/x: both under 9200, no carry
        shr  ax,1               ; AX = /2: the average
        mov  bx,ax              ; x = it
        loop .nwt               ; six times
        mov  [vstl],bx          ; vstl = the stall speed for this pull
        ; ---- 10. THE ADVANCE ------------------------------------------------
        ; vel/64 units a tick, which is vel*4 in 256ths - the units lesson
        ; 17's fractions are kept in. Then the nose splits it: sine of it
        ; up, cosine of it along the ground. Both products are 32 bits and
        ; both answers are their middle bytes.
        mov  ax,[vel]           ; AX = vel
        shl  ax,1               ; AX = vel*2
        shl  ax,1               ; AX = vel*4: at most 10400, a word
        mov  [step],ax          ; step = AX: 256ths of a unit, this tick
        imul word [nsin]        ; DX:AX = step*nsin
        mov  al,ah              ; AX = step*nsin/256: THE CLIMB, in 256ths
        mov  ah,dl
        mov  [wdy],ax           ; wdy = AX
        mov  ax,[step]          ; AX = step
        imul word [ncos]        ; DX:AX = step*ncos
        mov  al,ah              ; AX = step*ncos/256: THE RUN along the
        mov  ah,dl              ;  ground, in 256ths
        mov  [fwd],ax           ; fwd = AX
        call STEPXZ             ; wdx, wdz = fwd along the heading

        ; ---- 11. THE WIND ---------------------------------------------------
        ; WINDDRF in GAMES\OWLFLY3\SRC\UI.INC. The air is moving, and the
        ; aeroplane is IN it: whatever it does, the air carries it WINDX east
        ; and WINDZ north a tick. Down near the ground the wind dies - the
        ; ground holds the air back - so it is scaled by the height above
        ; the ground, full at WINDH and nothing at the surface.
        ;
        ; It is added to the step, so lesson 17's fractions carry it: a
        ; quarter of a unit a tick is a whole unit every fourth tick, and
        ; nothing is lost.
        mov  si,(NR*TSIDE+NR)*2 ; SI = the node under the eye
        mov  ax,[camy]          ; AX = camy
        sub  ax,[TWY+si]        ; AX = height above the ground
        jns  .w1                ; nought or more?
        xor  ax,ax              ;   no: nought
.w1:    cmp  ax,WINDH           ; above the layer the ground slows?
        jle  .w2                ;   no
        mov  ax,WINDH           ;   yes: the full wind
.w2:    mov  [agl],ax           ; agl = AX: 0..512
        mov  bx,WINDX           ; BX = WINDX
        imul bx                 ; AX = WINDX*agl: 512ths of a unit
        sar  ax,1               ; AX = /2: 256ths, the step's own units
        add  [wdx],ax           ; wdx += the wind east
        mov  ax,[agl]           ; AX = agl
        mov  bx,WINDZ           ; BX = WINDZ
        imul bx                 ; AX = WINDZ*agl
        sar  ax,1               ; AX = /2
        add  [wdz],ax           ; wdz += the wind north

        ; ---- THE CLIMB, WITH A FRACTION ------------------------------------
        ; Lesson 17 gave camx and camz a byte of 256ths each. The height
        ; needs one now too: a gentle climb is a few 256ths a tick, and a
        ; word alone would keep none of it.
        mov  ax,[wdy]           ; AX = the climb, in 256ths
        mov  bl,al              ; BL = its fraction
        mov  al,ah              ; AL = its whole units...
        cbw                     ; AX = ...signed: a descent is negative
        add  [camyf],bl         ; the fraction accumulates; past 255 it sets CF
        adc  [camy],ax          ; camy += whole units + CF

        ; ---- and the floor is the GROUND, as in lesson 15 ------------------
        mov  si,(NR*TSIDE+NR)*2 ; SI = the slot of the node under the eye
        mov  bx,[TWY+si]        ; BX = the world height of the ground there
        add  bx,CAMYCL          ; BX += the clearance: the lowest you may be
        mov  ax,[camy]          ; AX = camy
        cmp  ax,bx              ; camy >= ground + clearance ?
        jge  .y1                ;   yes: you are clear of it
        call CRASH              ;   NO - AND THAT IS THE END OF THE FLIGHT.
        ret                     ;    BX is still the ground plus the clearance
.y1:    cmp  ax,[camymax]       ; camy <= the ceiling ?
        jle  .y2                ;   yes
        mov  ax,[camymax]       ;   no: pinned
.y2:    mov  [camy],ax          ; camy = AX

        ; ---- THE POSITION HAS A FRACTION, AND IT IS ONE BYTE --------------
        ; Lesson 17's ADC, and its box is in lesson 17. What is new is only
        ; what goes INTO wdx and wdz: the run, and the wind on top of it.
        mov  ax,[wdx]           ; AX = the step east, in 1/256ths
        mov  bl,al              ; BL = its low byte: the fraction
        mov  al,ah              ; AL = its high byte: the whole units...
        cbw                     ; AX = ...with the sign carried up: wdx >> 8
        add  [camxf],bl         ; the fraction accumulates; past 255 it sets CF
        adc  [camx],ax          ; camx += whole units + CF
        mov  ax,[wdz]           ; the same, north
        mov  bl,al              ; BL = the fraction
        mov  al,ah              ; AL = the whole units
        cbw                     ; AX = wdz >> 8, signed
        add  [camzf],bl         ; fraction += BL
        adc  [camz],ax          ; camz += whole units + CF
        ret                     ; return

; ============================================================================
;  TOPOFMAP - how high is the highest thing on this island?
;
;  Four thousand and ninety six bytes, one pass, once, at the boot. HMAP is
;  64 by 64 and it is laid out as one flat run, so the scan needs no rows
;  and no multiply: walk it with LODSB and keep the biggest.
;
;  Then put that byte through WORLDH and the VEXAG shift - the SAME two
;  steps TERRPREP uses on every node - because the answer has to be in the
;  units the flight model works in, not in map bytes. Ask the question in
;  one set of units and answer it in another and you get a number that
;  looks reasonable and is wrong by a factor of ten.
;
;  Everything that depends on the shape of the island is worked out here:
;  where the aeroplane appears, and where the ceiling is.
; ============================================================================
;  In C:
;
;      void topofmap(void)
;      {
;          int top = 0;
;          for (int i = 0; i < 4096; i++)
;              if (HMAP[i] > top) top = HMAP[i];
;          gtop    = worldh(top) << VEXAG;   /* in world units now */
;          camy0   = gtop + SPAWNUP;
;          camymax = gtop + CEILUP;
;      }
TOPOFMAP:
        mov  si,HMAP            ; SI = &HMAP[0]. LODSB reads DS:SI and DS is
                                ;  ours already - a .COM is one segment
        mov  cx,4096            ; CX = 64*64, the whole island
        xor  ah,ah              ; AH = 0: the tallest byte seen so far
.l:     lodsb                   ; AL = *si++
        cmp  al,ah              ; AL > AH ?
        jbe  .n                 ;   no: leave the record standing
        mov  ah,al              ;   yes: a new tallest
.n:     loop .l                 ; while (--cx)

        mov  al,ah              ; AL = the tallest map byte
        xor  ah,ah              ; AX = it, 0..255
        call WORLDH             ; AX = what that is in world units
        mov  cl,VEXAG           ; CL = the exaggeration...
        shl  ax,cl              ; AX <<= CL   ...the same one the ground got
        mov  [gtop],ax          ; gtop = the highest ground on the island

        add  ax,SPAWNUP         ; AX += SPAWNUP
        mov  [camy0],ax         ; camy0 = above the worst of it
        mov  ax,[gtop]          ; AX = gtop again
        add  ax,CEILUP          ; AX += CEILUP
        mov  [camymax],ax       ; camymax = and the ceiling over that
        ret                     ; return

; ============================================================================
;  CRASH - one byte, and the flight is over.
;
;  THE GAME'S IS CRASHHANDLE, in GAMES\OWLFLY3\SRC\FLIGHT.INC. Read it
;  next to this one, because the SHAPE is identical and everything the game
;  does extra is cinema rather than logic:
;
;      ours                    the game's, on top of it
;      dying = 1               a wreck model that breaks up and falls
;      dytick = 0              the camera dollies back and watches it
;                              the explosion, and its own recording
;                              the flashback buffer starts replaying
;                              the score counts him as a loss
;
;  And the first two lines are word for word: a wreck cannot crash twice.
;  Without that test the aeroplane hits the hill sixty times a second, and
;  every one of them resets the tick the message is blinking on.
;
;  WHY IT IS ONE BYTE AND NOT A JUMP. `dying` is read in exactly one place,
;  at the top of the flight loop, and everything else carries on as it was:
;  the frame is still drawn, the counter still counts, the keys still
;  arrive. A crash is not the program stopping. It is the program in a
;  different state, and that is why lesson 14's four rules can simply be
;  skipped rather than unpicked.
; ============================================================================
;  In C:
;
;      void crash(void)
;      {
;          if (dying) return;           /* a wreck cannot crash twice */
;          dying  = 1;
;          dytick = 0;
;      }
CRASH:  cmp  byte [dying],0     ; already a wreck?
        jne  .x                 ;   yes: nothing to do, and nothing to reset
        mov  byte [dying],1     ; dying = 1
        mov  byte [spup],0      ; spup = 0: SPACE must be let go first
        mov  word [dytick],0    ; dytick = 0: the message starts blinking now
        mov  [camy],bx          ; camy = the ground here plus the clearance,
                                ;  which PHYS had in BX one instruction ago.
                                ;  Without this the eye stays where the dive
                                ;  put it - UNDER the surface - and the last
                                ;  picture of the flight is one flat colour

        ; ---- and step back, so you can see what you hit -------------------
        ; The game dollies the camera a hundred units back along the
        ; heading and watches the wreck fall. We have no wreck to watch, so
        ; this is the half of it that carries the meaning: stand behind the
        ; point of impact and look at the hillside. BACKOFF is the game's
        ; hundred, in our units - its world is built on a 256-unit cell and
        ; this one on a 1024-unit node, so the same distance is four times
        ; the number.
        mov  ax,[hsin]          ; AX = hsin  \  one step BACKWARDS along the
        mov  bx,BACKOFF         ; BX = BACKOFF  way we were pointing: the
        imul bx                 ; DX:AX = ...   same sum STEPXZ does, and
        mov  bx,256             ; BX = 256      then SUBtracted instead of
        idiv bx                 ; AX = hsin*BACKOFF/256   added
        sub  [camx],ax          ; camx -= AX
        mov  ax,[hcos]          ; AX = hcos
        mov  bx,BACKOFF         ; BX = BACKOFF
        imul bx                 ; DX:AX = hcos * BACKOFF
        mov  bx,256             ; BX = 256
        idiv bx                 ; AX = hcos * BACKOFF / 256
        sub  [camz],ax          ; camz -= AX
.x:     ret                     ; return

; ============================================================================
;  TOWNSPOT - where the aeroplane appears: looking at the biggest town.
;
;  Lesson 16 put you above the tallest point of the island, because the
;  island was all there was to see. Now there are towns, and a town is
;  where the lesson is - so the program FINDS one before you take off.
;
;  THREE QUESTIONS, THE SAME ONES HOUSES4 ASKS. A square gets houses when
;  its tallest corner is sand or grass, its corners are within FLATH steps
;  of each other, and its hash is not a park. BUILT asks them of one
;  square, straight off the map, and the first pass writes the answer for
;  all 4096 squares into TOWNB: a map of the town plan, one byte a square.
;
;  THE SECOND PASS counts, for every square, how many of the nine squares
;  round it are built - and keeps the square with the most. That is the
;  middle of the biggest town. Four thousand and ninety six times nine, and
;  it runs once: at the boot, and never again.
;
;  THE SPOT. TOWNBACK squares south of it, facing north - heading nought -
;  so the town is straight ahead and rises out of the ground as you come.
;  And high enough: TOWNUP above the tallest ground anywhere on the way,
;  from three squares behind the start to two past the town. Nothing on
;  that line can reach you unless you dive.
;
;  An island with no town at all - they happen - falls back on lesson 16's
;  rule: node 32, 26, above the tallest point.
; ============================================================================
;  In C:
;
;      void townspot(void)
;      {
;          for (gi = 0; gi < 64; gi++) for (gj = 0; gj < 64; gj++)
;              TOWNB[gi*64 + gj] = built(gi, gj);
;          tbest = 0;
;          for every square (gi, gj):
;              n = the sum of TOWNB over the nine round it, wrapping;
;              if (n > tbest) { tbest = n; tgi = gi; tgj = gj; }
;          if (tbest == 0) { townx = 32*1024; townz = 26*1024;
;                            towny = camy0; return; }
;          tmax = the tallest map byte on the way in;
;          towny = (worldh(tmax) << VEXAG) + TOWNUP;
;          townx = tgi * 1024 - BIAS + 512;                /* the middle  */
;          townz = (tgj - TOWNBACK) * 1024 - BIAS + 512;   /*  of a square */
;      }
TOWNSPOT:
        xor  di,di              ; DI = gi*64 + gj: the square's index
        mov  word [gi],0        ; gi = 0
.bi:    mov  word [gj],0        ; gj = 0
.bj:    call BUILT              ; CF = 0: houses stand here
        mov  al,0               ; AL = 0 (MOV leaves CF alone)
        jc   .st                ;   not built: 0
        mov  al,1               ;   built: 1
.st:    mov  [TOWNB+di],al      ; TOWNB[index] = it
        inc  di                 ; the next square: gj + 1 is index + 1
        inc  word [gj]
        cmp  word [gj],64
        jb   .bj
        inc  word [gi]
        cmp  word [gi],64
        jb   .bi

        mov  word [tbest],0     ; ---- the second pass: the biggest town ---
        mov  word [gi],0
.ci:    mov  word [gj],0
.cj:    mov  word [tcnt],0      ; tcnt = built squares round this one
        mov  bx,-1              ; BX = -1, 0, +1: east-west
.na:    mov  dx,-1              ; DX = -1, 0, +1: north-south
.nb:    mov  ax,[gi]
        add  ax,bx              ; AX = gi + BX...
        and  ax,63              ; ...wrapped: the island is a torus
        mov  cl,6
        shl  ax,cl              ; AX = its row of TOWNB, 64 bytes a row
        mov  si,[gj]
        add  si,dx              ; SI = gj + DX...
        and  si,63              ; ...wrapped
        add  si,ax              ; SI = the neighbour's index
        mov  al,[TOWNB+si]      ; AL = built or not
        xor  ah,ah
        add  [tcnt],ax          ; tcnt += it
        inc  dx
        cmp  dx,1
        jle  .nb
        inc  bx
        cmp  bx,1
        jle  .na
        mov  ax,[tcnt]          ; AX = the count
        cmp  ax,[tbest]         ; more than the best so far?
        jle  .nx                ;   no
        mov  [tbest],ax         ;   yes: the new biggest town
        mov  ax,[gi]
        mov  [tgi],ax
        mov  ax,[gj]
        mov  [tgj],ax
.nx:    inc  word [gj]
        cmp  word [gj],64
        jb   .cj
        inc  word [gi]
        cmp  word [gi],64
        jb   .ci

        cmp  word [tbest],0     ; a town at all?
        jne  .town
        mov  word [townx],32*1024   ; no: lesson 16's spot
        mov  word [townz],26*1024
        mov  ax,[camy0]
        mov  [towny],ax
        ret

.town:  mov  byte [tmax],0      ; ---- the tallest ground on the way in ----
        mov  bx,-1              ; three squares wide...
.ha:    mov  dx,-TOWNBACK-3     ; ...from behind the start to past the town
.hb:    push bx
        push dx
        add  bx,[tgi]           ; BX = the square east-west
        add  dx,[tgj]           ; DX = north-south; HGET wraps them both
        call HGET               ; AL = its map byte
        pop  dx
        pop  bx
        cmp  al,[tmax]          ; taller?
        jbe  .hn
        mov  [tmax],al          ;   yes: keep it
.hn:    inc  dx
        cmp  dx,2
        jle  .hb
        inc  bx
        cmp  bx,1
        jle  .ha
        mov  al,[tmax]          ; AL = the tallest byte on the way
        xor  ah,ah
        call WORLDH             ; AX = in world units...
        mov  cl,VEXAG
        shl  ax,cl              ; ...the way the ground is drawn
        add  ax,TOWNUP          ; AX += the room above it
        mov  [towny],ax         ; towny = where you fly in

        mov  ax,[tgi]           ; AX = the town's square, east-west
        mov  cl,10
        shl  ax,cl              ; AX = its node, in world units
        sub  ax,BIAS-512        ; AX -= BIAS, and half a square on: the middle
        mov  [townx],ax         ; townx = straight south of the town
        mov  ax,[tgj]           ; AX = its square, north-south
        sub  ax,TOWNBACK        ; AX = TOWNBACK squares south of it
        mov  cl,10
        shl  ax,cl              ; in world units - and a word wraps with the
        sub  ax,BIAS-512        ;  island, so south of row 0 is row 63
        mov  [townz],ax         ; townz = the start
        ret

; ---- BUILT: CF = 0 if square (gi, gj) gets houses. HOUSES4's three
;      questions, asked of the map instead of the cache. Keeps DI.
BUILT:  mov  bx,[gi]            ; BX = gi   \  HGET wants x in BX, y in DX,
        mov  dx,[gj]            ; DX = gj   /  and wraps them itself
        call HGET               ; AL = corner 0's map byte
        mov  ah,al              ; AH = the highest so far
        mov  ch,al              ; CH = the lowest (HGET only touches CL)
        inc  bx                 ; corner 1: east
        call HGET
        call .mm
        inc  dx                 ; corner 2: east and north
        call HGET
        call .mm
        dec  bx                 ; corner 3: north
        call HGET
        call .mm
        cmp  ah,1               ; the tallest corner in the sea? (sea is 0)
        jb   .no
        cmp  ah,24              ; ...or above the plain? (24 steps, 154 m)
        jae  .no
        sub  ah,ch              ; AH = how much it slopes
        cmp  ah,FLATH           ; too steep?
        ja   .no
        mov  ax,[gi]            ; ---- and the hash: a park? ----
        and  ax,63
        mov  cl,6
        shl  ax,cl              ; AX = gi*64
        mov  bx,[gj]
        and  bx,63
        add  ax,bx              ; AX = the square's map index
        mov  bx,25173           ; the generator, as in HOUSES4
        mul  bx
        add  ax,13849
        test ah,0C0h            ; top two bits nought: a park
        jz   .no
        clc                     ; CF = 0: built
        ret
.no:    stc                     ; CF = 1: not
        ret
.mm:    cmp  al,ch              ; AL below the lowest?
        jae  .m1
        mov  ch,al
.m1:    cmp  al,ah              ; above the highest?
        jbe  .m2
        mov  ah,al
.m2:    ret

; ============================================================================
;  AIRBORNE - put an aeroplane in the air. Called at the boot, and again by
;  every press of SPACE on the crash screen.
;
;  It exists because a reset that forgets ONE number is worse than no reset
;  at all: put the camera back and leave the bank at forty degrees and the
;  new aeroplane starts in a knife-edge turn. Everything the flight model
;  touches is listed here, in one place, and that is the only way to keep
;  the list honest as the model grows.
; ============================================================================
AIRBORNE:
        mov  ax,[townx]             ; camx = south of the town  \  the same
        mov  [camx],ax              ;                            > spot every
        mov  ax,[townz]             ; camz = TOWNBACK squares    > time, so a
        mov  [camz],ax              ;  short of it              /  crash is
        mov  ax,[towny]             ; camy = above everything  /  about the
        mov  [camy],ax              ;  on the way in          /   ground
        mov  word [heading],0       ; heading = 0: north, at the town
        mov  word [roll],0          ; roll = 0: wings level
        mov  word [alpha],0         ; and the wing at rest:
        mov  word [ncmd],10         ;  one G asked,
        mov  word [nload],10        ;  one G carried,
        mov  byte [stalled],0       ;  flying
        mov  word [vstl],VS1
        mov  word [turn],0          ; turn = 0: the stick is centred
        mov  byte [dying],0         ; dying = 0: flying again
        mov  byte [camxf],0         ; and the fractions: a reset that
        mov  byte [camzf],0         ;  forgets one number is no reset
        mov  byte [camyf],0         ;  - and the height has one now too
        mov  word [vel],CRUISE      ; THE FORCES: handed over flying at
        mov  byte [velf],0          ;  (and nought 256ths of a vel)
        mov  word [throt],64        ;  CRUISE, the lever at the stop,
        mov  word [fuel],FUELMAX    ;  a full tank,
        mov  word [pitch],0         ;  the nose level,
        mov  word [qramp],0         ;  the stick centred,
        mov  word [pfrac],0         ;  and no eighths
        mov  word [hfrac],0         ;  left over,
        mov  byte [abon],0          ;  and the burner out
        mov  word [dytick],0        ; dytick = 0
        call PLANESINIT             ; and five more aeroplanes round you
        ret                         ; return

; ============================================================================
;  KBINT - our own INT 9. Copied out of CITY.ASM line 259.
;
;  The keyboard raises this interrupt itself, on every press AND on every
;  release. The scan code is waiting on port 60h: the key's number, with
;  bit 7 set if it is coming up rather than going down. We write 1 or 0
;  into our own table and tell the interrupt controller we are finished.
;
;  It does NOT chain to the handler it replaced, so the BIOS never learns
;  that a key happened and INT 16h stays empty for as long as this program
;  runs. That is the price of the table, it is what the game pays, and it
;  is why the map screen above waits on KEYS and not on the BIOS.
;
;  A HANDLER OWNS NOTHING. It can fire between any two instructions of the
;  program it interrupts, so every register it touches is pushed first -
;  including DS, because the program it interrupted may have had its own.
; ============================================================================
;  In C:
;
;      void interrupt kbint(void)
;      {
;          unsigned char code = inp(0x60);
;          KEYS[code & 0x7F] = (code & 0x80) ? 0 : 1;
;          outp(0x20, 0x20);                    /* end of interrupt */
;      }
KBINT:  push ax                 ; save every register this touches...
        push bx                 ; keep BX
        push di                 ; keep DI
        push ds                 ; ...DS included: whoever we interrupted
        mov  ax,SEL_DATA        ; AX = our data's selector. MOV AX,CS would
        mov  ds,ax              ;  give the CODE line: it reads, but writing
                                ;  KEYS through it is exception 13
        in   al,60h             ; AL = the scan code, straight off the port
        mov  ah,al              ; AH = a copy, with bit 7 still on it
        and  al,7Fh             ; AL = the key itself, bit 7 cleared
        mov  bl,al              ; BL = the key
        xor  bh,bh              ; BH = 0: BX = the key, as an index
        mov  di,KEYS            ; DI = &KEYS[0]
        add  di,bx              ; DI = &KEYS[key]
        test ah,80h             ; bit 7 set = the key came UP
        jnz  .brk               ;   yes: it was released
        cmp  byte [di],0        ; up until now? The keyboard repeats a held
        jne  .held              ;  key's code ten times a second: not a press
        mov  byte [KHIT+bx],1   ; KHIT[key] = 1: a press, kept till it is read
.held:  mov  byte [di],1        ; KEYS[key] = 1: held down
        cmp  bl,SC_ESC          ; Esc?
        jne  .eoi
        mov  byte [eschit],1    ; FLAT3's latch: a tap shorter than a frame
        jmp  .eoi               ;  goes down AND up before FLY looks
.brk:   mov  byte [di],0        ; KEYS[key] = 0: let go
.eoi:   mov  al,20h             ; AL = 20h, "end of interrupt"
        out  20h,al             ; tell the controller, or nothing fires again
        pop  ds                 ; everything back, exactly as it was found
        pop  di                 ; DI back
        pop  bx                 ; BX back
        pop  ax                 ; AX back
        iretd                   ; return from interrupt: EIP, CS and the
                                ;  flags, four bytes each

;  REMOTE, CLOCK's window for keys fed into the BIOS buffer from outside, is
;  gone: in protected mode no BIOS runs, and nothing would fill it. The
;  course page sends its keys as the keyboard does, and they come to KBINT.

; ---- STEPXZ: one tick's run, along the way the camera is facing -----------
;  The heading's own sine and cosine are already in hsin/hcos, put there by
;  SETTRIG once a frame. Lesson 17 multiplied them by a constant, SPEEDV;
;  now the run is fwd, worked out by PHYS from the speed and the nose, and
;  it is in 256ths already - so the product is 256ths times 256, and its
;  middle two bytes are the answer in 256ths.
;  In C:
;
;      void step_xz(void)
;      {
;          wdx = fwd * hsin / 256;       /* hsin, hcos are sin/cos * 256 */
;          wdz = fwd * hcos / 256;       /* fwd and both answers: 256ths */
;      }
STEPXZ: mov  ax,[hsin]          ; AX = hsin: the sine, times 256
        imul word [fwd]         ; DX:AX = hsin * fwd: up to 256*10400, which
                                ;  is two and a half million - 32 bits
        mov  al,ah              ; AX = DX:AX / 256 - the middle bytes
        mov  ah,dl
        mov  [wdx],ax           ; wdx = AX: the run east, in 256ths
        mov  ax,[hcos]          ; AX = hcos
        imul word [fwd]         ; DX:AX = hcos * fwd
        mov  al,ah              ; AX = / 256
        mov  ah,dl
        mov  [wdz],ax           ; wdz = AX: the run north, in 256ths
        ret                     ; return

; ============================================================================
;  FRAME - the world, the glass, the two put together, and into the card.
; ============================================================================
;  In C:
;
;      void frame(void)
;      {
;          bufseg = WORLD;  memset(world, SKY, 640*480);    /* the world   */
;          ground();  planes();  glow();  wrecks();  rounds();  missiles();
;          bufseg = GLASS;  memset(glass, 0, 320*200);      /* see-through */
;          tally();  hud();
;          compose();                    /* the glass onto the world, x2   */
;          wait_retrace();
;          blit();                       /* the world into the card        */
;      }
;
;  ONE VARIABLE SWITCHES THE LAYER. Every routine that draws loads ES from
;  [bufseg], as REAL's did; so with bufseg = SEL_WB they all draw into the
;  world, and with bufseg = SEL_BUF into the glass - and not one of the
;  glass's routines had to change. The world's own fillers - SCANPOLY, GTRI,
;  WLINE, HITBANDS - know a row is 640 long.
;
;  The sky: nothing else is painted. Lesson 13's word on it stands - the
;  ground covers the bottom, and what is left showing at the top is the sky.
FRAME:  mov  word [bufseg],SEL_WB   ; ---- THE WORLD ----
        mov  es,[bufseg]        ; ES = the world, 307200 bytes
        xor  edi,edi            ; EDI = 0: all 32 bits - the world is past 64K
        mov  eax,SKY*01010101h  ; EAX = SKY in all four bytes
        mov  ecx,SCRW*SCRH/4    ; ECX = 76800 double words
        rep  stosd              ; while (ecx--) *es:edi++ = eax
        xor  edi,edi            ; EDI's top half nought again: it ends at
                                ;  307200, and THE TRAP in the header - LODSB,
                                ;  STOSB, REP and LOOP count with all 32 bits
                                ;  here, while REAL's code sets only DI and SI
        mov  word [faults],0    ; faults = 0
        call HANGBEGIN          ; the hangar: this frame's number for the depths
        call CKVIEW             ; the cockpit: the eye's middle, the world's last row
        call GROUND             ; ground()   - the land, filled
        call PLANESDRAW         ; planesdraw() - the traffic, over it
        call GLOW               ; glow()     - the nozzles, by the DAC
        call WRKDRAW            ; wrkdraw()  - the wrecks, falling
        call TRCDRAW            ; trcdraw()  - the rounds in the air
        call MSLDRAW            ; msldraw()  - the missiles
        mov  word [bufseg],SEL_BUF  ; ---- THE GLASS ----
        mov  es,[bufseg]        ; ES = the glass, 320 x 200 as it always was
        xor  edi,edi            ; EDI = 0
        xor  eax,eax            ; EAX = 0: colour nought, the see-through one
        mov  ecx,16000          ; ECX = 16000 double words: 64000 bytes
        rep  stosd
        call TALLY              ; tally()    - the red pixels
        call HUD                ; hud()      - the tapes, the ladder, the words
        call CKDRAW             ; ckdraw()   - the cockpit's skin, over them
        call CKINST             ; ckinst()   - and its instruments, on the skin
        call COMPOSE            ; the glass onto the world
        call CKBANDS            ; ckbands()  - the rows above and under the glass
        call WAITVR             ; wait_retrace()
        call BLIT               ; the world into the card
        ret

        include 'PLANEG.INC'
        include 'COCKPIT.INC'

; ---- COMPOSE: the glass onto the world, twice the size -----------------------
;  Every pixel of the glass that is not nought becomes four of the world's:
;  two across, two down, HUDTOP rows from the top. The glass's (160, 100) -
;  the gunsight, the middle of the ladder - lands on the world's (320, 240),
;  where the world's lens puts straight ahead. Nought is see-through: the
;  glass was cleared to it, and the HUD never draws in it.
;  In C:
;      for (y = 0; y < 200; y++)
;          for (x = 0; x < 320; x++)
;              if ((c = glass[y*320 + x]) != 0) {
;                  at = (HUDTOP + 2*y) * 640 + 2*x;
;                  world[at] = world[at+1] = world[at+640] = world[at+641] = c;
;              }
COMPOSE:
        pushad                  ; every register back as it was - their top
        push es                 ;  halves above all (FRAME's note)
        push fs
        mov  ax,SEL_BUF
        mov  fs,ax              ; FS = the glass
        mov  ax,SEL_WB
        mov  es,ax              ; ES = the world
        xor  esi,esi            ; ESI = the glass's pixel
        mov  edi,HUDTOP*SCRW    ; EDI = the world's pixel under it: row 40
        mov  edx,200            ; EDX = the glass's rows
.row:   mov  ecx,320            ; ECX = its pixels across
.px:    mov  al,[fs:esi]        ; AL = the glass here
        inc  esi
        test al,al              ; see-through?
        jz   .nx
        mov  ah,al              ; AX = it, twice
        mov  [es:edi],ax        ; two pixels across...
        mov  [es:edi+SCRW],ax   ; ...and the two under them
.nx:    add  edi,2              ; two of the world's a glass pixel
        loop .px
        add  edi,SCRW           ; past the row under: it is done already
        dec  edx
        jnz  .row
        pop  fs
        pop  es
        popad
        ret

; ---- BLIT: the world into the card - step 2's copy, a line at a time --------
;  The card's frame buffer is at [VLfb], in the fourth gigabyte; SEL_FLAT
;  starts at nought and is 4 GB long, so ES:EDI = SEL_FLAT:[VLfb] is it.
;  640 bytes a line, and the card's next line is [VPitch] further on - the
;  card's number, not the screen's.
;  In C:
;      for (y = 0; y < 480; y++)
;          memcpy(lfb + y*pitch, world + y*640, 640);
BLIT:   pushad                  ; ESI ends at 307200: put back, top half and all
        push es
        push fs
        mov  ax,SEL_WB
        mov  fs,ax              ; FS = the world
        mov  ax,SEL_FLAT
        mov  es,ax              ; ES = all memory: the card's at [VLfb]
        xor  esi,esi            ; ESI = the world's first line
        mov  edi,[VLfb]         ; EDI = the card's
        mov  edx,SCRH           ; EDX = 480 lines
.ln:    push edi
        mov  ecx,SCRW/4         ; ECX = 160 double words: a line
        rep  movs dword [es:edi],[fs:esi]
        pop  edi
        add  edi,[VPitch]       ; the card's next line: a PITCH on
        dec  edx
        jnz  .ln
        pop  fs
        pop  es
        popad
        ret

; ---- TALLY: one red pixel along the top row for every caught divide -------
;  Nothing to read on a good frame, because there is nothing to count. On
;  stage 2 it is a red bar as wide as the trouble.
;  In C:
;
;      void tally(void)
;      {
;          int n = faults;  if (n > 320) n = 320;
;          for (int i = 0; i < n; i++) buf[i] = 12;      /* row 0, red */
;      }
TALLY:  mov  cx,[faults]        ; CX = n = faults
        test cx,cx              ; if (n == 0) return
        jz   .none              ; JCXZ: 127 bytes at most, and the code grew
        cmp  cx,320             ; n > 320 ?
        jbe  .fit               ;   no: n fits
        mov  cx,320             ;   n = 320   (one row is all we have)
.fit:   mov  ax,[bufseg]        ; AX = bufseg
        mov  es,ax              ; ES = bufseg
        xor  di,di              ; DI = 0      - row 0, column 0
        mov  al,12              ; AL = 12, red out of the default palette:
        rep  stosb              ; while (cx--) *es:di++ = al   instrumentation,
.none:  ret                     ;                              not scenery

; ---- HUD: the frame rate and which engine drew it, top left ---------------
;  Two digits: one DIV, once a frame, on a number under a hundred. The
;  lesson has nothing against dividing; it has something against dividing
;  a hundred and sixty thousand times a second.
;  In C:
;
;      void hud(void)
;      {
;          int n = fpsv;  if (n > 99) n = 99;
;          char *s = HUDF;                         /* "00 FPS" */
;          s[0] = '0' + n / 10;
;          s[1] = '0' + n % 10;
;          txt(4, 8, s);                            /* row 4, column 8 */
;      }
HUD:    mov  ax,[fpsv]          ; AX = n = fpsv
        cmp  ax,99              ; n > 99 ?
        jbe  .two               ;   no: n fits
        mov  ax,99              ;   n = 99   (the corner holds two digits)
.two:   mov  bl,10              ; BL = 10
        div  bl                 ; AL = n / 10, AH = n % 10  (byte DIV: both)
        add  ax,'00'            ; AL += '0', AH += '0'  - one ADD, both digits,
                                ;  because '00' is 3030h and neither can carry
        mov  si,HUDF            ; SI = HUDF
.put:   mov  [si],al            ; s[0] = tens
        mov  [si+1],ah          ; s[1] = units
        mov  ax,4               ; AX = row 4: under the tally bar
        mov  bx,8               ; BX = column 8
        call TXT                ; txt(4, 8, s)
        cmp  byte [cammode],0   ; F4 on? Then no instruments: the eye is
        je   .cock              ;  not in the cockpit to read them
        jmp  CAMWORDS           ; camwords(), and its RET is ours
.cock:  call GUNWORDS           ; the belt and the hull

        ; ---- THE TAPES: speed, height, heading, climb and G -------------
        ; Lesson 1A's numbers become SCALES - see TAPES below. With the ring
        ; on (T, the third kind of letters) they are drawn twice: every
        ; ring first, then every stroke of ink over them. Lesson 16's
        ; painter's order again: a ring painted after its neighbour's ink
        ; would bite a hole in it.
        cld                     ; BAR's STOSB walks up, not down
        cmp  byte [tmode],2     ; the ringed letters?
        jne  .ink               ;   no: no rings, one pass
        mov  byte [hpass],0     ; hpass = 0: THE RINGS
        call HTAPES             ; tapes()
        call MIDHUD             ; midhud(): the gunsight, the horizon, the ladder
.ink:   mov  byte [hpass],1     ; hpass = 1: THE INK
        call HTAPES             ; tapes()
        call MIDHUD             ; midhud(): the gunsight, the horizon, the ladder
        cmp  byte [ckshow],0    ; IN THE COCKPIT the numbers below are its
        jne  .stall             ;  instruments' to show, on its panel

        ; ---- THE THROTTLE, under the speed tape - still a number --------
        ; THROTTLE IN PER CENT. The lever is 0..64, and 100/64 is 25/16:
        ; one MUL by 25, one shift by 4. No divide, and exact at both ends.
        mov  ax,[throt]         ; AX = throt, 0..64
        mov  bx,25              ; BX = 25
        mul  bx                 ; AX = throt*25: at most 1600
        mov  cl,4               ; CL = 4
        shr  ax,cl              ; AX = throt*25/16 = throt*100/64: per cent
        mov  di,HTHR+6          ; DI = the place of its last digit
        mov  cx,3               ; CX = three places
        mov  byte [nfill],' '   ; blanks in front, like a person writes it
        call NUMOUT             ; numout(): the digits into HTHR
        mov  ax,'  '            ; AX = two blanks...
        cmp  byte [abon],0      ; ...unless the burner is lit
        je   .nab               ;   it is not
        mov  ax,'AB'            ; AX = 'AB'. FASM puts the FIRST letter in
                                ;  AL, so a word store lays them in order
.nab:   mov  word [HTHR+9],ax   ; the two letters after the per cent sign
        mov  ax,128             ; AX = row 128, under the speed tape
        mov  bx,8               ; BX = column 8
        mov  si,HTHR            ; SI = "THR 100%"
        call TXT                ; txt(128, 8, s)

        ; ---- PITCH AND BANK, under the height tape - numbers too, for now.
        ; In degrees, WITH A SIGN, as lesson 19 made them. The pitch is a
        ; quarter circle either side (the flip keeps it there) and the roll
        ; is a whole one: CBW reads its low byte as -128..127, so a bank to
        ; the left comes out negative. Both through 45/32, both through
        ; SNUMOUT
        mov  ax,[pitch]         ; AX = pitch, -64..64
        mov  bx,45              ; BX = 45
        imul bx                 ; AX = pitch*45 - signed, so IMUL
        mov  cl,5               ; CL = 5
        sar  ax,cl              ; AX = /32: degrees, -90..90. SAR keeps the sign
        mov  di,HPIT+7          ; DI = the last digit's place
        mov  cx,3               ; CX = three places
        call SNUMOUT            ; the sign and the digits into HPIT
        mov  ax,128             ; AX = row 128
        mov  bx,248             ; BX = column 248
        mov  si,HPIT            ; SI = "PIT +12"
        call TXT                ; txt(128, 248, s)
        mov  ax,[roll]          ; AX = roll, 0..255
        cbw                     ; AX = it as a signed byte: -128..127
        mov  bx,45              ; BX = 45
        imul bx                 ; AX = roll*45
        mov  cl,5               ; CL = 5
        sar  ax,cl              ; AX = degrees, -180..178
        mov  di,HBNK+7          ; DI = the last digit's place
        mov  cx,3               ; CX = three places
        call SNUMOUT            ; into HBNK
        mov  ax,136             ; AX = row 136
        mov  bx,248             ; BX = column 248
        mov  si,HBNK            ; SI = "BNK -45"
        call TXT                ; txt(136, 248, s)

        ; THE STALL, in red, while it is true - a word the pilot cannot miss,
        ; in the middle, under the nose
.stall: cmp  byte [stalled],0   ; is the wing stalled? (step 7, an ANGLE)
        je   .nstl              ;   no: nothing to say
        mov  byte [tcol],7      ; tcol = 7: red
        mov  si,MSGSTALL        ; SI = "STALL"
        mov  ax,[gcy]           ; AX = row 120: twenty under the nose
        add  ax,20
        mov  bx,150             ; BX = column 150
        call TXT                ; txt(120, 150, s)
        mov  byte [tcol],HINK   ; tcol = the ink again
.nstl:

        ; WHICH LETTERS THESE ARE, at the bottom - so the T key says what it did
        mov  bl,[tmode]         ; BL = tmode, 0..2
        xor  bh,bh              ; BX = it
        shl  bx,1               ; BX = tmode*2: a word a name
        mov  si,[HTMODE+bx]     ; SI = its name
        mov  ax,188             ; AX = row 188
        mov  bx,8               ; BX = column 8
        call TXT                ; txt(188, 8, name)

        ; ---- and the crash screen, which is two lines of text -------------
        ; The game has a falling wreck, an explosion and a flashback here.
        ; What it also has is these two lines, and they are the part that
        ; tells you what happened.
        cmp  byte [dying],0     ; a wreck?
        je   .out               ;   no: nothing more to say
        test byte [dytick],8    ; bit 3 of the tick: on for eight frames,
        jnz  .press             ;  off for eight. That is the blink, and it
                                ;  costs one TEST - no timer, no counter
        mov  byte [tcol],7      ; tcol = 7: red, and only for this line
        mov  si,MSGCRASH        ; SI = *** CRASH ***
        mov  ax,88              ; AX = row 88
        mov  bx,120             ; BX = column 120
        call TXT                ; txt(88, 120, s)
        mov  byte [tcol],HINK   ; tcol = the ink again, for everyone else
.press: mov  si,MSGSPACE        ; SI = PRESS SPACE
        mov  ax,104             ; AX = row 104
        mov  bx,116             ; BX = column 116
        call TXT                ; txt(104, 116, s)
.out:   ret                     ; return

; (HUDF lives with the data, at the top of the game segment: under 64K)
; (MSGCRASH lives with the data, at the top of the game segment: under 64K)
; (MSGSPACE lives with the data, at the top of the game segment: under 64K)
; (HTHR lives with the data, at the top of the game segment: under 64K)
; (HPIT lives with the data, at the top of the game segment: under 64K)
; (HBNK lives with the data, at the top of the game segment: under 64K)
; (MSGSTALL lives with the data, at the top of the game segment: under 64K)
; (HTMODE lives with the data, at the top of the game segment: under 64K)
; (HTM0 lives with the data, at the top of the game segment: under 64K)
; (HTM1 lives with the data, at the top of the game segment: under 64K)
; (HTM2 lives with the data, at the top of the game segment: under 64K)

; ============================================================================
;  TAPES - THE HUD's SCALES. OWL FLY III's HUDBARS (GAMES\OWLFLY3\SRC\
;  HUD.INC, line 864) in its F2 layout - the full screen, no cockpit, so
;  nothing leans to follow a canopy bow. Five instruments:
;
;      the compass    top middle: the heading as a strip that slides past a
;                     caret, forty steps either side of the nose
;      the speed      left: vel on a vertical scale, the live value beside
;                     the pointer, and the STALL as a red line on the scale
;      the height     right: camy the same way, with two red lines - the
;                     floor under you, and the ceiling over you
;      the climb      the IVV, a cyan tick riding the height tape's spine:
;                     up for a climb, down for a sink
;      the G          under the speed: how hard the stick is pulling
;
;  EVERY TAPE IS THE SAME SUM. A scale is a number line seen through a
;  window, and the window's middle is the value now:
;
;      y = 83 - (mark - value) / scale
;
;  Row 83 is the pointer. A mark above the value sits above it, a mark
;  below sits below, and when the value grows the whole scale slides
;  DOWN past the pointer - the way a real tape drum turns. Nothing is
;  stored; the scale is drawn again from the value every frame.
;
;  WHERE TO START. The first mark is the first multiple of the step at or
;  above the bottom of the window. DIV gives it in two instructions: divide
;  and multiply back, and the remainder is thrown away. Add step-1 first,
;  and it rounds UP instead of down:
;
;      first = (bottom + step - 1) / step * step
;
;  THE TWO PASSES. TAPES runs twice when the ring is on: [hpass] = 0 paints
;  every bar a pixel bigger in the ring's grey (OCOL), [hpass] = 1 paints the
;  bars themselves and the numbers. Lesson 1A's ring, for lines.
;  In C, the speed tape:
;
;      void speedtape(void)
;      {
;          bar(68, 48, 1, 71);                              /* the spine  */
;          int m = (max(vel - 140, 0) + 24) / 25 * 25;      /* first mark */
;          for (; m - vel <= 140; m += 25) {
;              int y = 83 - (m - vel) / 4;
;              if (y < 48 || y > 118) continue;             /* the window */
;              if (m % 100) bar(64, y, 4, 1);               /* minor      */
;              else { bar(62, y, 6, 1);                     /* major...   */
;                     if (abs(m - vel) > 25) lab(38, y-2, numk(m)); }
;          }
;          redbar(59, 83 - (VSTALL - vel) / 4, 9, 1);       /* the stall  */
;          bar(65, 83, 10, 1);                              /* pointer    */
;          lab(76, 80, num(vel));                           /* live value */
;      }
; ============================================================================
SPX     = 68                  ; THE SPEED TAPE's spine, x
SPLAB   = 38                  ; ...and where its numbers start
ALX     = 252                 ; THE HEIGHT TAPE's spine, x
ALLAB   = 263                 ; ...and its numbers, outboard of the ticks
TAPEY0  = 48                  ; both tapes run from row 48...
TAPEY1  = 118                 ; ...to row 118...
TAPEMID = 83                  ; ...and row 83 is the pointer: the value now
HCYAN   = 50                  ; the IVV's colour, set in DAYNIGHT

TAPES:  call HUDUNITS           ; THE TAPES READ REAL UNITS: km/h and metres
        mov  byte [bcol],HINK   ; bcol = the ink

        ; ================= THE COMPASS: top middle =======================
        ; heading is 0..255 for a circle. The tape shows forty steps either
        ; side of the nose, a tick every four steps (5.6 degrees), a long
        ; one with a number every 32 (45 degrees). On the screen a step is
        ; a pixel and a half: x = 160 + off*3/2.
        mov  ax,[heading]       ; AX = heading
        add  ax,219             ; AX = heading - 40, +3 to round up to a
                                ;  four, +256 so it is never below nought
        and  ax,0FFFCh          ; AX &= 1111 1111 1111 1100b: a multiple of
        mov  [tmark],ax           ;  four - the first tick. tmark = AX
.cp:    mov  ax,[tmark]           ; AX = ctx
        sub  ax,256             ; AX -= the 256 put on above
        sub  ax,[heading]       ; AX = off: steps from the nose, signed
        cmp  ax,40              ; past the right end?
        jg   .cpd               ;   yes: the tape is done
        mov  bx,ax              ; BX = off
        add  ax,ax              ; AX = off*2
        add  ax,bx              ; AX = off*3
        sar  ax,1               ; AX = off*3/2 - SAR, off can be negative
        add  ax,160             ; AX = 160 + off*3/2: x
        mov  [tx],ax            ; tx = x
        cmp  ax,102             ; left of the window?
        jl   .cpn               ;   yes: not drawn
        cmp  ax,218             ; right of it?
        jg   .cpn               ;   yes: not drawn
        mov  ax,[tmark]           ; AX = ctx
        and  ax,31              ; AX = ctx mod 32
        jnz  .cmin              ; not a multiple of 32: a short tick
        mov  bx,[tx]            ; THE LONG TICK: BX = x
        mov  ax,16              ; AX = row 16
        mov  cx,1               ; CX = one wide
        mov  dx,8               ; DX = eight tall
        call BAR                ; bar(x, 16, 1, 8)
        mov  ax,[tmark]           ; ...AND ITS NUMBER: AX = ctx
        and  ax,255             ; AX = the heading of this tick, 0..255
        mov  bx,45              ; BX = 45
        mul  bx                 ; AX = heading*45
        mov  cl,5               ; CL = 5
        shr  ax,cl              ; AX = heading*45/32: degrees
        mov  di,HCMP+2          ; DI = the last digit's place
        mov  cx,3               ; CX = three places
        mov  byte [nfill],'0'   ; a compass says 045, not 45
        call NUMOUT             ; numout(): into HCMP
        mov  si,HCMP            ; SI = "045"
        mov  bx,[tx]            ; BX = x
        sub  bx,6               ; BX = x - 6: three letters, centred on it
        mov  ax,27              ; AX = row 27, under the tick
        call TLAB               ; lab(27, x-6, "045")
        jmp  .cpn
.cmin:  mov  bx,[tx]            ; THE SHORT TICK: BX = x
        mov  ax,20              ; AX = row 20, its foot level with the long
        mov  cx,1               ;  one's - CX = one wide
        mov  dx,4               ; DX = four tall
        call BAR                ; bar(x, 20, 1, 4)
.cpn:   add  word [tmark],4       ; ctx += 4: the next tick
        jmp  .cp
.cpd:   mov  bx,160             ; THE CARET under the middle, pointing up
        mov  ax,35              ;  at the heading: BX = 160, AX = row 35
        mov  cx,1               ; CX = one
        mov  dx,1               ; DX = one
        call BAR                ; its point
        mov  bx,159             ; BX = 159
        mov  ax,36              ; AX = row 36
        mov  cx,3               ; CX = three wide
        mov  dx,1               ; DX = one - set AGAIN: BAR counts DX down
                                ;  to nought, and nought is 65536 rows
        call BAR                ; its foot

        ; ================= THE SPEED: left ==============================
        ; vel on a scale of 4 to a pixel, a tick every 25, a number every
        ; 100. The window is 140 either side of the pointer.
        mov  bx,SPX             ; THE SPINE: BX = x
        mov  ax,TAPEY0          ; AX = row 48
        mov  cx,1               ; CX = one wide
        mov  dx,TAPEY1-TAPEY0+1 ; DX = seventy one tall
        call BAR                ; bar(68, 48, 1, 71)
        mov  ax,[hkmh]           ; THE FIRST MARK: AX = vel
        sub  ax,140             ; AX = vel - 140: the bottom of the window
        jns  .s0                ; nought or more?
        xor  ax,ax              ;   no: the scale starts at nought
.s0:    add  ax,24              ; AX += step - 1: so the divide rounds UP
        xor  dx,dx              ; DX:AX = it (DIV divides thirty two bits)
        mov  bx,25              ; BX = 25, the step
        div  bx                 ; AX = how many whole steps
        mul  bx                 ; AX = that many times 25: the first mark
        mov  [tmark],ax           ; tmark = it
.sp:    mov  ax,[tmark]           ; AX = the mark
        sub  ax,[hkmh]           ; AX = mark - vel: how far from the pointer
        cmp  ax,140             ; past the top of the window?
        jg   .spd               ;   yes: the scale is done
        mov  [tdist],ax          ; tdist = mark - vel, for the label test
        sar  ax,1               ; AX = /2
        sar  ax,1               ; AX = /4 - SAR, both ways round nought
        mov  bx,TAPEMID         ; BX = 83
        sub  bx,ax              ; BX = 83 - (mark - vel)/4: THE ROW
        mov  [trow],bx           ; trow = it
        cmp  bx,TAPEY0          ; above the window?
        jl   .spn               ;   yes: not drawn
        cmp  bx,TAPEY1          ; below it?
        jg   .spn               ;   yes: not drawn
        mov  ax,[tmark]           ; AX = the mark
        xor  dx,dx              ; DX:AX = it
        mov  bx,100             ; BX = 100
        div  bx                 ; DX = mark mod 100
        or   dx,dx              ; a hundred exactly?
        jnz  .smin              ;   no: a short tick
        mov  bx,SPX-6           ; THE LONG TICK: BX = 62, flush with the
        mov  ax,[trow]           ;  spine - AX = the row
        mov  cx,6               ; CX = six long
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(62, y, 6, 1)
        mov  ax,[tdist]          ; ...and its number, unless it is so near the
        cmp  ax,25              ;  pointer that it would sit on the live
        jg   .slb               ;  value: more than 25 away?
        cmp  ax,-25
        jge  .spn               ;   no: no number
.slb:   mov  ax,[tmark]           ; AX = the mark
        call NUMK               ; SI = "800", or "1.2K"
        mov  bx,SPLAB           ; BX = column 38
        mov  ax,[trow]           ; AX = the row
        sub  ax,2               ; AX -= 2: the letters centred on the tick
        call TLAB               ; lab(y-2, 38, s)
        jmp  .spn
.smin:  mov  bx,SPX-4           ; THE SHORT TICK: BX = 64
        mov  ax,[trow]           ; AX = the row
        mov  cx,4               ; CX = four long
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(64, y, 4, 1)
.spn:   add  word [tmark],25      ; the next mark
        jmp  .sp
.spd:   mov  ax,[hstlk]          ; THE STALL, a red line on the scale - since
        sub  ax,[hkmh]           ;  lesson 1D it MOVES: AX = vstl - vel
        cmp  ax,140             ; in the window?
        jg   .snc               ;   above it: not drawn
        cmp  ax,-140
        jl   .snc               ;   below it: not drawn
        sar  ax,1               ; AX = /2
        sar  ax,1               ; AX = /4
        mov  bx,TAPEMID         ; BX = 83
        sub  bx,ax              ; BX = its row
        cmp  bx,TAPEY0          ; inside the tape?
        jl   .snc
        cmp  bx,TAPEY1
        jg   .snc
        mov  ax,bx              ; AX = the row
        mov  bx,SPX-9           ; BX = 59: across the ticks
        mov  cx,9               ; CX = nine long
        mov  dx,1               ; DX = one tall
        mov  byte [bcol],7      ; bcol = red
        call BAR                ; bar(59, y, 9, 1)
        mov  byte [bcol],HINK   ; bcol = the ink again
.snc:   mov  bx,SPX-3           ; THE POINTER: from the scale, across the
        mov  ax,TAPEMID         ;  spine - BX = 65, AX = row 83
        mov  cx,10              ; CX = ten long
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(65, 83, 10, 1)
        mov  ax,[hkmh]           ; ...AND THE VALUE: AX = vel
        call NUMSTR             ; SI = its digits
        mov  bx,SPX+8           ; BX = 76, just past the pointer's end
        mov  ax,TAPEMID-3       ; AX = row 80: centred on it
        call TLAB               ; lab(80, 76, s)

        ; ================= THE HEIGHT: right ============================
        ; camy on a scale of 8 to a pixel, a tick every 50, a number every
        ; 100. The window is 280 either side.
        mov  bx,ALX             ; THE SPINE: BX = 252
        mov  ax,TAPEY0          ; AX = row 48
        mov  cx,1               ; CX = one wide
        mov  dx,TAPEY1-TAPEY0+1 ; DX = seventy one tall
        call BAR                ; bar(252, 48, 1, 71)
        mov  ax,[halt]          ; THE FIRST MARK: AX = camy
        sub  ax,280             ; AX = the bottom of the window
        jns  .a0                ; nought or more?
        xor  ax,ax              ;   no: from the sea
.a0:    add  ax,49              ; AX += step - 1: round UP
        xor  dx,dx              ; DX:AX = it
        mov  bx,50              ; BX = 50
        div  bx                 ; AX = whole steps
        mul  bx                 ; AX = the first mark
        mov  [tmark],ax           ; tmark = it
.ap:    mov  ax,[tmark]           ; AX = the mark
        sub  ax,[halt]          ; AX = mark - camy
        cmp  ax,280             ; past the top?
        jg   .apd               ;   yes: done
        mov  [tdist],ax          ; tdist = it
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = /8
        mov  bx,TAPEMID         ; BX = 83
        sub  bx,ax              ; BX = the row
        mov  [trow],bx           ; trow = it
        cmp  bx,TAPEY0          ; in the window?
        jl   .apn
        cmp  bx,TAPEY1
        jg   .apn
        mov  ax,[tmark]           ; AX = the mark
        xor  dx,dx              ; DX:AX = it
        mov  bx,100             ; BX = 100
        div  bx                 ; DX = mark mod 100
        or   dx,dx              ; a hundred exactly?
        jnz  .amin              ;   no: a short tick
        mov  bx,ALX+1           ; THE LONG TICK, out from the spine: BX =
        mov  ax,[trow]           ;  253, AX = the row
        mov  cx,6               ; CX = six long
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(253, y, 6, 1)
        mov  ax,[tdist]          ; ...and its number, unless it is within
        cmp  ax,70              ;  70 of the pointer
        jg   .alb
        cmp  ax,-70
        jge  .apn
.alb:   mov  ax,[tmark]           ; AX = the mark
        call NUMK               ; SI = "900", or "1.5K"
        mov  bx,ALLAB           ; BX = column 263
        mov  ax,[trow]           ; AX = the row
        sub  ax,2               ; centred on the tick
        call TLAB               ; lab(y-2, 263, s)
        jmp  .apn
.amin:  mov  bx,ALX+1           ; THE SHORT TICK: BX = 253
        mov  ax,[trow]           ; AX = the row
        mov  cx,4               ; CX = four long
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(253, y, 4, 1)
.apn:   add  word [tmark],50      ; the next mark
        jmp  .ap

        ; THE FLOOR, red: the ground under you, plus the clearance - the
        ; height at which PHYS calls CRASH. Not where the grass is: where
        ; the flight ENDS
.apd:   mov  si,(NR*TSIDE+NR)*2 ; SI = the node under the eye
        mov  ax,[TWY+si]        ; AX = the ground's height there
        add  ax,CAMYCL          ; AX += the clearance: the floor
        call TOMETRE            ; ...in metres, as the tape now is
        call REDALT             ; a red line there, if it is on the tape
        mov  ax,[camymax]       ; THE CEILING, red: AX = camymax
        call TOMETRE            ; ...in metres, as the tape now is
        call REDALT             ; the same

        mov  bx,ALX-12          ; THE POINTER: BX = 240, AX = row 83
        mov  ax,TAPEMID
        mov  cx,16              ; CX = sixteen long: across the spine
        mov  dx,1               ; DX = one tall
        call BAR                ; bar(240, 83, 16, 1)
        mov  ax,[halt]          ; ...AND THE VALUE, RIGHT-ALIGNED to the
        call NUMSTR             ;  pointer's start: SI = its digits
        mov  bx,NBUF+5          ; BX = the end of the digits
        sub  bx,si              ; BX = how many there are
        shl  bx,1               ; BX = *2
        shl  bx,1               ; BX = *4: four pixels a letter
        neg  bx                 ; BX = -(width)
        add  bx,ALX-14          ; BX = 238 - width: it ends at 237
        mov  ax,TAPEMID-3       ; AX = row 80
        call TLAB               ; lab(80, 238 - width, s)

        ; ================= THE CLIMB: the IVV ===========================
        ; A cyan tick on the height tape's spine, as far up or down from
        ; the pointer as the aeroplane is climbing or sinking. wdy is the
        ; last tick's climb in 256ths of a unit; SAR 7 makes it 2 pixels a
        ; unit a tick, and 33 pixels either way is the end of the tape.
        mov  ax,[wdy]           ; AX = the climb, 256ths a tick
        mov  cl,7               ; CL = 7
        sar  ax,cl              ; AX = /128: two pixels a unit
        cmp  ax,33              ; past the top of the tape?
        jle  .iv1
        mov  ax,33              ;   pinned
.iv1:   cmp  ax,-33             ; past the bottom?
        jge  .iv2
        mov  ax,-33             ;   pinned
.iv2:   neg  ax                 ; AX = -climb: a climb goes UP the screen
        add  ax,TAPEMID         ; AX = 83 - climb: the row
        mov  bx,ALX+1           ; BX = 253, on the spine's outside
        mov  cx,3               ; CX = three long
        mov  dx,1               ; DX = one tall
        mov  byte [bcol],HCYAN  ; bcol = cyan
        call BAR                ; bar(253, y, 3, 1)
        mov  byte [bcol],HINK   ; bcol = the ink again

        ; ================= THE G ========================================
        ; THIS MODEL HAS NO ACCELEROMETER - and no wing. So the G meter
        ; reads what the pilot is DOING, the game's own formula:
        ;
        ;     G = 1 + q*vel/512
        ;
        ; q is the stick in eighths, -16..16, vel the speed. Hands off,
        ; 1.0: one G, the weight of the pilot on the seat. A full pull at
        ; cruise, 736: 16*736/512 = 23 tenths more, 3.3. A push goes below
        ; one, and a hard one below nought - the pilot hangs in the straps.
        ; In tenths, so it is an integer: G*10 = 10 + q*vel/512.
        mov  ax,[nload]         ; AX = THE LOAD THE WING CARRIES, in tenths:
                                ;  since lesson 1D the meter reads PHYS's
                                ;  step 7, not the stick - honest upside
                                ;  down, and short of the ask in a stall
        mov  byte [GBUF],' '    ; a blank for the sign...
        or   ax,ax              ; negative?
        jns  .gpos              ;   no
        neg  ax                 ;   yes: AX = its size...
        mov  byte [GBUF],'-'    ;   ...and the sign is a minus
.gpos:  cmp  ax,99              ; more than 9.9?
        jle  .gclp
        mov  ax,99              ;   the meter stops at 9.9
.gclp:  mov  bl,10              ; BL = 10
        div  bl                 ; AL = whole G, AH = the tenth
        add  ax,'00'            ; both to digits in one ADD
        mov  [GBUF+1],al        ; " 3"
        mov  [GBUF+3],ah        ; " 3.3"  - and 'G' is already there
        mov  si,GBUF            ; SI = " 3.3G"
        mov  bx,SPX+4           ; BX = column 72, beside the spine's foot -
        mov  ax,TAPEY1+4        ;  AX = row 122: under the tape, out of the
        call TLAB               ;  ladder's way (lesson 1B had it at row 101)
        ret

; ---- REDALT: AX = a height -> a red line on the height tape, if it is in
;      the window. The floor and the ceiling both come through here.
REDALT: sub  ax,[halt]          ; AX = height - camy
        cmp  ax,280             ; above the window?
        jg   .no
        cmp  ax,-280            ; below it?
        jl   .no
        mov  cl,3               ; CL = 3
        sar  ax,cl              ; AX = /8
        mov  bx,TAPEMID         ; BX = 83
        sub  bx,ax              ; BX = the row
        cmp  bx,TAPEY0          ; inside the tape?
        jl   .no
        cmp  bx,TAPEY1
        jg   .no
        mov  ax,bx              ; AX = the row
        mov  bx,ALX+1           ; BX = 253
        mov  cx,9               ; CX = nine long, longer than any tick
        mov  dx,1               ; DX = one tall
        mov  byte [bcol],7      ; bcol = red
        call BAR                ; bar(253, y, 9, 1)
        mov  byte [bcol],HINK   ; bcol = the ink again
.no:    ret

; ============================================================================
;  MIDHUD - THE MIDDLE OF THE DISPLAY: the gunsight, the horizon line and
;  the pitch ladder. OWL FLY III's CROSS (GAMES\OWLFLY3\SRC\RASTER.INC, line
;  15) and LADR (HUD.INC, line 60), on the full screen, with one sum put
;  right - see THE LADDER below.
;
;      the gunsight   at the middle of the screen, (160,100): where the NOSE
;                     points. A bar that stays level with the horizon, and a
;                     tick that points at the sky - upside down too
;      the horizon    a long line where the horizon IS, with a gap for the
;                     gunsight. The edge of the island is not the horizon:
;                     it is twenty four squares away and below the eye
;      the ladder     a rung every ten degrees, solid above the horizon,
;                     dashed below, with its number. ONLY when the horizon
;                     has left the middle of the screen - the game's rule,
;                     learned in NEWTON: while the real horizon is there to
;                     see, the rungs stay out of the way
;
;  EVERYTHING HERE IS DRAWN IN THE HORIZON'S OWN FRAME and turned onto the
;  screen by the bank, the same turn APPLYROLL gives every corner of the
;  world: a point t along the horizon's direction and f across it lands on
;
;      x = 160 + (t*rcos - f*rsin) / 256
;      y = 100 + (t*rsin + f*rcos) / 256
;
;  f grows DOWN the screen, so the sky is negative f.
;
;  THE LADDER IS CONFORMAL: drawn with the world's own lens, FOCAL, so a
;  rung marked 30 lies over the sky thirty degrees up. A rung at angle a,
;  seen from a nose at pitch p, is p - a below the nose, and the lens puts
;  that at
;
;      f = FOCAL * tan(p - a)
;
;  THE GAME DOES IT DIFFERENTLY, and the difference is worth a minute. LADR
;  measures every rung from the HORIZON: f = FOCAL*tan(p) - FOCAL*tan(a).
;  Level, the two agree. But the rungs only show when the nose is up or
;  down a long way, and there they do not: nose up 60, the 50 rung is ten
;  degrees under it - FOCAL*tan(10) = 39 pixels. The game's sum says
;  220*(1.73 - 1.19) = 119. A tangent of a difference is not a difference
;  of tangents. Here the sum is the honest one.
;
;  A RUNG IS WALKED, NOT MULTIPLIED. Its centre is two products; after that
;  each pixel is one step along (rcos, rsin), and the step is in 256ths -
;  lesson 17's byte of fraction again, kept as an 8.8 number: add, and SAR
;  by 8 to plot. Two ADDs a pixel instead of four IMULs.
; ============================================================================
LADK    = 7                   ; a rung every 7 steps of 256: 9.84 degrees,
                              ;  near enough the 10 its number says
LADHALF = 60                  ; a rung is 120 pixels long...
LADGAP  = 16                  ; ...with 32 of gap in the middle
HORHALF = 56                  ; the horizon line is 112 long, same gap -
                              ;  longer, and it ran into the tapes and the G
LADSHOW = 92                  ; the rungs light when the horizon is this far
                              ;  from the middle - the game's number
GLX0    = 84                  ; THE GLASS: the ladder and the horizon line are
GLX1    = 236                 ;  drawn only between the tapes and under the
GLY0    = 40                  ;  compass. Banked, a rung reaches right across
GLY1    = 172                 ;  the screen, and it ran over every instrument

MIDHUD: mov  byte [bcol],HINK   ; bcol = the ink

        ; ================= THE GUNSIGHT =================================
        ; The bar: from 4 to 14 pixels out each side, along the horizon's
        ; direction - so it stays level with the horizon while the world
        ; banks round it. The tick: 6 to 10 pixels towards the sky.
        mov  word [rlen],14     ; RUNG with f = 0: the bar through the nose,
        mov  word [rgap],4      ;  14 long each side, the middle 4 empty
        mov  byte [rdash],0
        xor  bx,bx              ; BX = f = 0: through the middle
        call RUNG               ; rung(0)
        mov  cx,6               ; THE SKY TICK: from 6...
.tk:    push cx
        xor  ax,ax              ; AX = t = 0
        mov  bx,cx              ; BX = f = 6..10...
        neg  bx                 ; ...negative: towards the sky
        call HPT                ; AX, DX = where (0, -s) lands
        call PLOT               ; plot it
        pop  cx
        inc  cx                 ; ...to 10
        cmp  cx,10
        jbe  .tk
        call FPM                ; THE FLIGHT PATH MARKER: alpha below it

        ; ================= THE HORIZON ==================================
        ; Where is it? The nose is pitch above it, so it is pitch BELOW
        ; the nose: f0 = FOCAL*tan(pitch). Nose near the vertical and the
        ; tangent runs away - then the horizon is off the screen anyway.
        mov  ax,[pitch]         ; AX = pitch
        call FTANF              ; AX = FOCAL*tan(pitch), or CF = 1: far off
        jc   .hoff              ;   off: no line, and the ladder is on
        mov  [f0],ax            ; f0 = it
        mov  bx,ax              ; BX = f0
        mov  word [rlen],HORHALF ; long
        mov  word [rgap],LADGAP  ; with the gunsight's gap
        mov  byte [rdash],0     ; solid
        call RUNG               ; the horizon line
        mov  ax,[f0]            ; IS THE HORIZON NEAR THE MIDDLE?
        or   ax,ax
        jns  .hp
        neg  ax                 ; AX = |f0|
.hp:    cmp  ax,LADSHOW         ; within 92 pixels?
        jle  .done              ;   yes: you can see it - no ladder
.hoff:

        ; ================= THE LADDER ===================================
        ; The rung nearest the nose is k0 = pitch/7, rounded; draw two
        ; either side of it, and never the horizon's own (k = 0) or past
        ; the vertical (|k| > 9).
        mov  ax,[pitch]         ; AX = pitch
        add  ax,64+3            ; +3 to round, +64 so IDIV meets no sign
        mov  bl,LADK            ; BL = 7
        div  bl                 ; AL = (pitch + 67) / 7
        xor  ah,ah              ; AX = it
        sub  ax,9+2             ; AX = k0 - 2   (64/7 = 9 put back, and 2)
        mov  [lk],ax            ; lk = the first rung
        add  ax,4
        mov  [lke],ax           ; lke = the last
.rg:    mov  ax,[lk]            ; AX = k
        or   ax,ax              ; the horizon's own?
        jz   .rn                ;   yes: the line above drew it
        cmp  ax,-9              ; past the vertical?
        jl   .rn
        cmp  ax,9
        jg   .rn
        mov  bx,LADK            ; BX = 7
        imul bx                 ; AX = a = 7k: the rung's angle
        mov  bx,[pitch]         ; BX = pitch
        sub  bx,ax              ; BX = pitch - a: how far the rung is below
        mov  ax,bx              ;  the nose - AX = it
        call FTANF              ; AX = FOCAL*tan(pitch - a)
        jc   .rn                ;   (never, two rungs from the nose)
        mov  bx,ax              ; BX = f
        mov  word [rlen],LADHALF ; 60 each side
        mov  word [rgap],LADGAP  ; the gunsight's gap
        mov  byte [rdash],0     ; above the horizon: solid...
        cmp  word [lk],0
        jg   .sol
        mov  byte [rdash],1     ; ...below it: dashed
.sol:   push bx                 ; keep f
        call RUNG               ; the rung
        pop  bx                 ; BX = f
        ; ITS NUMBER, upright, at the rung's left end ON THE SCREEN: k*10,
        ; with a minus below the horizon. The letters do not turn - neither
        ; did the era's HUDs, and a 4x6 font cannot.
        mov  ax,-LADHALF-16     ; AX = t: sixteen past the left end...
        cmp  word [rcos],0      ; ...unless the aeroplane is upside down: then
        jge  .lt                ;  that end is on the RIGHT of the screen, off
        neg  ax                 ;  the glass, and the number goes at the other
.lt:
        call HPT                ; AX, DX = where that is
        sub  dx,2               ; centred on the rung
        mov  [tlx],ax           ; keep x
        mov  [tly],dx           ;  and y
        mov  ax,[lk]            ; AX = k
        mov  byte [LBUF],' '    ; a blank for the sign...
        or   ax,ax
        jns  .lp
        neg  ax                 ; ...AX = |k|
        mov  byte [LBUF],'-'    ; ...and a minus below the horizon
.lp:    add  al,'0'             ; AL = the digit: 1..9
        mov  [LBUF+1],al        ; "-3", and LBUF+2 is already '0': "-30"
        mov  ax,[tlx]           ; on the glass?
        cmp  ax,GLX0
        jl   .rn
        cmp  ax,GLX1-12
        jg   .rn
        mov  ax,[tly]
        cmp  ax,[gly0]
        jl   .rn
        add  ax,6               ; its bottom row
        cmp  ax,[gly1]
        jg   .rn
        mov  si,LBUF            ; SI = "-30"
        mov  ax,[tly]           ; AX = y
        mov  bx,[tlx]           ; BX = x
        call TLAB               ; lab(y, x, s) - the ink pass only
.rn:    inc  word [lk]          ; the next rung
        mov  ax,[lk]
        cmp  ax,[lke]
        jle  .rg
.done:  ret

; ---- FTAN: AX = an angle (256 a circle) -> AX = FOCAL*tan(it), CF = 0 ------
;  ...or CF = 1 when the angle is so near the vertical that the tangent
;  would run off any screen: the cosine under 48, about 79 degrees.
FTAN:   push ax                 ; keep the angle
        add  ax,64              ; the cosine is the sine a quarter on
        call SINQ               ; AX = cos*256
        mov  cx,ax              ; CX = it
        pop  ax                 ; AX = the angle
        cmp  cx,48              ; near the vertical?
        jl   .far               ;   yes
        push cx
        call SINQ               ; AX = sin*256
        pop  cx
        mov  bx,HFOCAL          ; BX = 220: the glass's lens
        imul bx                 ; DX:AX = 220*sin*256
        idiv cx                 ; AX = 220*sin/cos: FOCAL*tan
        clc                     ; CF = 0: here it is
        ret
.far:   stc                     ; CF = 1: off the screen
        ret

; ---- FTANF: FTAN, with the eighths of the frame's pitch ---------------------
;  The horizon line must sit on the ground's horizon, and the ground is drawn
;  in eighths of a step. So: this step's tangent, and the next one's, and the
;  part of the way between them that the eighths say.
;  In C:   t0 = ftan(a);  t1 = ftan(a + 1);  return t0 + (t1 - t0) * (f8p & 7) / 8;
FTANF:  push ax                 ; keep the angle
        call FTAN               ; AX = t0, or CF = 1
        pop  bx                 ; BX = the angle (POP leaves the flags alone)
        jc   .x                 ;   off the screen: so be it
        push ax                 ; keep t0
        mov  ax,bx              ; AX = the angle
        inc  ax                 ; AX = a step on
        call FTAN               ; AX = t1, or CF = 1
        pop  bx                 ; BX = t0
        jc   .t0                ;   the next one is off: t0 will do
        sub  ax,bx              ; AX = t1 - t0
        mov  cx,[f8p]           ; CX = the pitch, in eighths
        and  cx,7               ; CX = the eighths past the step
        imul ax,cx              ; AX = (t1 - t0) * eighths
        sar  ax,3               ; AX /= 8, the sign kept
        add  ax,bx              ; AX += t0
.t1:    clc                     ; CF = 0: here it is
.x:     ret
.t0:    mov  ax,bx              ; AX = t0
        jmp  .t1

; ---- HPT: AX = t, BX = f, in the horizon's frame -> AX = x, DX = y ---------
;      x = 160 + (t*rcos - f*rsin)/256,  y = 100 + (t*rsin + f*rcos)/256
;  Each product is thirty two bits - f runs past a thousand when the horizon
;  is far below - and each /256 is its middle two bytes, ROTXZ's trick.
HPT:    push si
        push di
        mov  si,ax              ; SI = t
        imul word [rcos]        ; DX:AX = t*rcos
        mov  al,ah              ; AX = t*rcos/256: the middle bytes
        mov  ah,dl
        mov  di,ax              ; DI = it
        mov  ax,bx              ; AX = f
        imul word [rsin]        ; DX:AX = f*rsin
        mov  al,ah              ; AX = f*rsin/256
        mov  ah,dl
        sub  di,ax              ; DI = (t*rcos - f*rsin)/256
        add  di,160             ; DI = x
        mov  ax,si              ; AX = t
        imul word [rsin]        ; DX:AX = t*rsin
        mov  al,ah              ; AX = t*rsin/256
        mov  ah,dl
        mov  si,ax              ; SI = it
        mov  ax,bx              ; AX = f
        imul word [rcos]        ; DX:AX = f*rcos
        mov  al,ah              ; AX = f*rcos/256
        mov  ah,dl
        add  ax,si              ; AX = (t*rsin + f*rcos)/256
        add  ax,[gcy]           ; AX = 100 + it: the glass's middle row (69
                                ;  in the cockpit, the window's middle)
        mov  dx,ax              ; DX = y
        mov  ax,di              ; AX = x
        pop  di
        pop  si
        ret

; ---- RUNG: BX = f -> a line across the screen, f below the nose ------------
;  [rlen] pixels each side, the middle [rgap] left empty, dashed if [rdash].
;  The centre is HPT(0, f); from there the line is WALKED: an 8.8 offset
;  starting at -rlen*(rcos, rsin) and growing by (rcos, rsin) a pixel.
;  In C:
;
;      void rung(int f)
;      {
;          int cx, cy;  hpt(0, f, &cx, &cy);
;          int x8 = -rlen * rcos, y8 = -rlen * rsin;     /* 8.8 offsets */
;          for (int t = -rlen; t < rlen; t++, x8 += rcos, y8 += rsin) {
;              if (abs(t) < rgap) continue;              /* the gap     */
;              if (rdash && (t & 1)) continue;           /* dashed      */
;              plot(cx + (x8 >> 8), cy + (y8 >> 8));
;          }
;      }
RUNG:   xor  ax,ax              ; AX = t = 0
        call HPT                ; AX, DX = the centre
        mov  [lnx],ax           ; lnx = its x
        mov  [lny],dx           ; lny = its y
        cmp  dx,-60             ; the whole line far above the screen?
        jl   .x
        cmp  dx,260             ; ...or below it?
        jg   .x
        cmp  ax,-120            ; ...or far off to the left?
        jl   .x
        cmp  ax,440             ; ...or to the right?
        jg   .x
        mov  ax,[rlen]          ; AX = rlen
        neg  ax                 ; AX = -rlen: t, at the start
        mov  [lnt],ax            ; lnt = it
        imul word [rcos]        ; AX = -rlen*rcos: the 8.8 offset, x
        mov  [rx8],ax           ;  (|rlen| <= 100: at most 25600, a word)
        mov  ax,[lnt]
        imul word [rsin]        ; AX = -rlen*rsin: y
        mov  [ry8],ax
.p:     mov  ax,[lnt]            ; AX = t
        or   ax,ax
        jns  .a
        neg  ax                 ; AX = |t|
.a:     cmp  ax,[rgap]          ; in the gap?
        jl   .s                 ;   yes: nothing
        cmp  byte [rdash],0     ; dashed?
        je   .d                 ;   no
        test byte [lnt],1        ; an odd t?
        jnz  .s                 ;   yes: a hole in the dash
.d:     mov  ax,[rx8]           ; AX = the x offset, 8.8
        mov  cl,8               ; CL = 8
        sar  ax,cl              ; AX = its whole pixels
        add  ax,[lnx]           ; AX = x
        mov  dx,[ry8]           ; DX = the y offset
        sar  dx,cl              ; whole pixels
        add  dx,[lny]           ; DX = y
        cmp  ax,GLX0            ; on the glass?
        jl   .s                 ;   no: left of it
        cmp  ax,GLX1
        jg   .s                 ;   right of it
        cmp  dx,[gly0]
        jl   .s                 ;   over the compass
        cmp  dx,[gly1]
        jg   .s                 ;   under the glass
        call PLOT               ; plot(x, y)
.s:     mov  ax,[rcos]          ; one pixel on: x8 += rcos...
        add  [rx8],ax
        mov  ax,[rsin]          ; ...y8 += rsin
        add  [ry8],ax
        inc  word [lnt]          ; t++
        mov  ax,[lnt]
        cmp  ax,[rlen]          ; t < rlen?
        jl   .p
.x:     ret

; ---- PLOT: AX = x, DX = y -> one pixel of [bcol], or on the ring pass its
;      ring: the nine pixels round it in grey. Off the screen: nothing.
;      Keeps every register.
PLOT:   cmp  ax,1               ; inside, with a pixel to spare for the ring?
        jl   .no
        cmp  ax,318
        jg   .no
        cmp  dx,1
        jl   .no
        cmp  dx,198
        jg   .no
        push ax
        push cx
        push dx
        push di
        push es
        mov  di,ax              ; DI = x
        mov  ax,dx              ; AX = y
        mov  cx,320             ; CX = 320
        mul  cx                 ; AX = y*320
        add  di,ax              ; DI = y*320 + x
        mov  ax,[bufseg]
        mov  es,ax              ; ES = the back buffer
        cmp  byte [hpass],0     ; the ring pass?
        jne  .ink
        mov  al,OCOL            ;   yes: AL = grey, all round
        mov  [es:di-321],al
        mov  [es:di-320],al
        mov  [es:di-319],al
        mov  [es:di-1],al
        mov  [es:di],al
        mov  [es:di+1],al
        mov  [es:di+319],al
        mov  [es:di+320],al
        mov  [es:di+321],al
        jmp  .out
.ink:   mov  al,[bcol]          ;   no: AL = the ink
        mov  [es:di],al         ; one pixel
.out:   pop  es
        pop  di
        pop  dx
        pop  cx
        pop  ax
.no:    ret


; ============================================================================
;  NOSEIN / NOSEOUT - the picture is seen from the NOSE, the physics flies
;  the PATH. Since lesson 1D pitch and heading are where the aeroplane is
;  going; the eye looks alpha further along the aeroplane's own vertical:
;
;      nose pitch   = pitch   + alpha * cos(roll)
;      nose heading = heading + alpha * sin(roll)
;
;  (alpha in eighths, so /8 for steps.) For one frame - SETTRIG, the ground,
;  the houses, the HUD - pitch, heading and roll are swapped for the nose's,
;  and swapped back before the next tick of PHYS. Every routine that draws
;  stays as it was, and every one of them now looks along the nose. Past
;  the vertical the nose's angles flip as the path's do (step 7).
;  In C:
;
;      void nosein(void)
;      {
;          ppath = pitch;  hpath = heading;  rpath = roll;
;          pitch   += alpha * cos(roll) / 256 / 8;
;          heading += alpha * sin(roll) / 256 / 8;
;          if (pitch > 64)  { pitch = 128 - pitch;  heading += 128;  roll += 128; }
;          if (pitch < -64) { pitch = -128 - pitch; heading += 128;  roll += 128; }
;      }
; ============================================================================
NOSEIN: mov  ax,[pitch]         ; keep the path
        mov  [ppath],ax
        mov  ax,[heading]
        mov  [hpath],ax
        mov  ax,[roll]
        mov  [rpath],ax
        mov  ax,[roll]          ; AX = roll
        add  ax,64              ; a quarter on: the cosine
        call SINQ               ; AX = cos(roll)*256
        imul word [alpha]       ; DX:AX = alpha*cos*256
        mov  al,ah              ; AX = alpha*cos(roll): the middle bytes,
        mov  ah,dl              ;  in eighths of a step
        mov  si,noffp           ; SI = the pitch offset's step, kept
        call NSTEP              ; AX = whole steps, steadied
        add  [pitch],ax         ; pitch += them: the nose is above the path
        mov  ax,[roll]          ; AX = roll
        call SINQ               ; AX = sin(roll)*256
        imul word [alpha]       ; DX:AX = alpha*sin*256
        mov  al,ah              ; AX = alpha*sin(roll), eighths
        mov  ah,dl
        mov  si,noffh           ; SI = the heading offset's step, kept
        call NSTEP              ; AX = whole steps, steadied
        add  ax,[heading]       ; AX = heading + them
        and  ax,255
        mov  [heading],ax       ; heading = the nose's
        mov  ax,[pitch]         ; past the vertical?
        cmp  ax,64
        jle  .n1
        mov  bx,128             ;   pitch = 128 - pitch
        sub  bx,ax
        mov  [pitch],bx
        jmp  .nf
.n1:    cmp  ax,-64
        jge  .nx
        mov  bx,-128            ;   pitch = -128 - pitch
        sub  bx,ax
        mov  [pitch],bx
.nf:    add  word [heading],128 ; and the other two half a circle
        and  word [heading],255
        add  word [roll],128
        and  word [roll],255
.nx:    ret

; ---- NSTEP: AX = an offset in eighths of a step, SI -> the whole steps it
;      was last drawn at -> AX = the whole steps to draw it at now.
;  THE CAMERA TURNS IN WHOLE STEPS - 256 to the circle, 1.4 degrees, five
;  pixels on the screen - and the nose's offset is a fraction of one. The
;  first build cut it with SAR 3, and two things shook the picture: SAR
;  rounds DOWN, so a third of a step to the left was a whole step and a
;  third to the right was none; and alpha moves a little every tick, so the
;  offset sat on a threshold and flicked across it - with a touch of bank,
;  the island jumped left and right five pixels at a time (the pilot saw
;  it, 2026-10-16). Now it ROUNDS, and it only moves when the true offset
;  has gone three quarters of a step from where it is drawn: a little
;  stickiness, and the flicker is gone. A thermostat does the same - it is
;  called hysteresis.
;  In C:
;
;      int nstep(int e, int *kept)              /* e in eighths */
;      {
;          if (abs(e - *kept * 8) > 6) *kept = (e + 4) >> 3;
;          return *kept;
;      }
NSTEP:  mov  bx,[si]            ; BX = the steps it is drawn at
        mov  cl,3               ; CL = 3
        shl  bx,cl              ; BX = them in eighths
        mov  dx,ax              ; DX = e
        sub  dx,bx              ; DX = e - drawn: how far it has gone
        jns  .p
        neg  dx                 ; DX = |it|
.p:     cmp  dx,6               ; more than three quarters of a step?
        jle  .k                 ;   no: stay where it is
        add  ax,4               ;   yes: round - a half step on...
        sar  ax,cl              ;   ...and /8: the nearest whole step
        mov  [si],ax            ;   kept for next time
.k:     mov  ax,[si]            ; AX = the steps to draw it at
        ret

NOSEOUT:
        mov  ax,[ppath]         ; the path back, for PHYS
        mov  [pitch],ax
        mov  ax,[hpath]
        mov  [heading],ax
        mov  ax,[rpath]
        mov  [roll],ax
        ret

; ---- CLAMP64: AX = AX, no further than 64 either side of nought -----------
CLAMP64:
        cmp  ax,64
        jle  .c1
        mov  ax,64
.c1:    cmp  ax,-64
        jge  .c2
        mov  ax,-64
.c2:    ret

; ---- FPM: THE FLIGHT PATH MARKER - where the aeroplane is GOING ----------
;  The gunsight is the nose; the path is alpha below it, along the
;  aeroplane's own vertical - and the screen IS the aeroplane's frame, so
;  that is straight down the screen, whatever the bank. For the small
;  angles a wing flies at the tangent is the angle itself:
;
;      y = 100 + FOCAL * alpha        alpha in radians
;        = 100 + alpha * 173 / 256    alpha in eighths of a step
;
;  (220 * 2pi / 2048 = 0.675 = 173/256.) Thirty degrees is 10% short of the
;  tangent - and the gap from the gunsight, read on lesson 1C's ladder, IS
;  the angle of attack. A circle, two wings and a fin.
FPM:    mov  ax,[lal]           ; AX = alpha as drawn, eighths of a step
        mov  bx,173             ; BX = 173
        imul bx                 ; DX:AX = alpha*173
        mov  al,ah              ; AX = /256: pixels below the gunsight
        mov  ah,dl
        add  ax,[gcy]           ; AX = 100 + it: the marker's row
        cmp  ax,[gly0]          ; on the glass?
        jl   .x
        mov  bx,ax              ; BX = it, 8 rows on: the marker's bottom
        add  bx,8
        cmp  bx,[gly1]
        jg   .x
        mov  [fpy],ax           ; fpy = its row
        mov  si,FPMPTS          ; SI = the marker's points, dx,dy pairs
.p:     mov  al,[si]            ; AL = dx
        cmp  al,80h             ; the end?
        je   .x
        cbw
        add  ax,160             ; AX = 160 + dx
        mov  dl,[si+1]          ; DL = dy
        push ax
        mov  al,dl
        cbw
        mov  dx,ax              ; DX = dy
        pop  ax
        add  dx,[fpy]           ; DX = fpy + dy
        call PLOT               ; plot(x, y)
        add  si,2               ; the next point
        jmp  .p
.x:     ret

; (FPMPTS lives with the data, at the top of the game segment: under 64K)

; ---- BAR: BX = x, AX = y, CX = width, DX = height, [bcol] = the colour ----
;  A filled rectangle - every tick, spine and pointer on the HUD is one.
;  On the ring pass ([hpass] = 0) it grows a pixel all round and is painted
;  in the ring's grey instead: lesson 1A's ring, without the masks, because
;  a rectangle grown by one is already its own ring.
;  IT USES UP CX AND DX: DX comes back nought. Set both before every call -
;  a second BAR that trusted DX drew 65536 rows, and they wrapped round the
;  buffer as stripes down the whole screen.
;  In C:
;
;      void bar(int x, int y, int w, int h)
;      {
;          if (hpass == 0) { x--; y--; w += 2; h += 2; }
;          unsigned char c = hpass ? bcol : OCOL;
;          for (int r = 0; r < h; r++)
;              memset(buf + (y + r)*320 + x, c, w);
;      }
BAR:    cmp  byte [hpass],0     ; the ring pass?
        jne  .go                ;   no: the bar as it is
        dec  bx                 ;   yes: x - 1...
        dec  ax                 ;   ...y - 1...
        add  cx,2               ;   ...two wider...
        add  dx,2               ;   ...two taller
.go:    push es
        push dx                 ; keep h: MUL writes DX
        mov  di,320             ; DI = 320
        mul  di                 ; AX = y*320 (DX = 0: y is under 200)
        add  ax,bx              ; AX = y*320 + x
        mov  di,ax              ; DI = the top-left corner
        pop  dx                 ; DX = h
        mov  ax,[bufseg]        ; AX = bufseg
        mov  es,ax              ; ES = the back buffer
        mov  al,[bcol]          ; AL = the ink...
        cmp  byte [hpass],0     ; ...unless this is the ring pass
        jne  .row
        mov  al,OCOL            ; AL = the ring's grey
.row:   push cx                 ; keep w
        push di                 ; keep the row's start
        rep  stosb              ; w pixels of AL
        pop  di                 ; DI = the row's start
        pop  cx                 ; CX = w
        add  di,320             ; DI = the next row's start
        dec  dx                 ; one row fewer
        jnz  .row
        pop  es
        ret

; ---- TLAB: AX = y, BX = x, SI = a string: TXT, on the ink pass only ------
;  The letters carry their own ring (TXT46O), so the ring pass leaves them.
TLAB:   cmp  byte [hpass],0     ; the ring pass?
        je   .no                ;   yes: nothing
        call TXT                ;   no: txt(y, x, s)
.no:    ret

; ---- NUMSTR: AX = n -> SI = its digits, no blanks in front, in NBUF ------
;  NUMOUT's loop without the places: DIV by ten until nothing is left, the
;  digits written right to left, and SI ends up on the first of them.
NUMSTR: mov  di,NBUF+5          ; DI = just past the last digit (the 0 ends it)
        mov  bx,10              ; BX = 10
.d:     xor  dx,dx              ; DX:AX = n
        div  bx                 ; AX = n/10, DX = the last digit
        add  dl,'0'             ; DL = its character
        dec  di                 ; one place left
        mov  [di],dl            ; the digit there
        or   ax,ax              ; anything left?
        jnz  .d                 ;   yes: the next digit
        mov  si,di              ; SI = the first digit
        ret

; ---- NUMK: AX = n -> SI = "n", or past 999 "1.4K" / "2K" -----------------
;  The scale numbers wear it, the game's FNUMK: four digits will not fit
;  beside a tick. The live values keep all their digits.
NUMK:   cmp  ax,1000            ; four digits?
        jb   NUMSTR             ;   no: as it is
        xor  dx,dx              ; DX:AX = n
        mov  bx,100             ; BX = 100
        div  bx                 ; AX = n/100: hundreds, 10..99
        mov  bl,10              ; BL = 10
        div  bl                 ; AL = thousands, AH = the odd hundred
        mov  si,NBUF            ; SI = the buffer
        add  al,'0'             ; AL = the thousands' digit
        mov  [si],al            ; "1"
        mov  di,NBUF+1          ; DI = the next place
        or   ah,ah              ; an odd hundred?
        jz   .k                 ;   no: "2K"
        mov  byte [di],'.'      ;   yes: "1."
        add  ah,'0'             ; AH = its digit
        mov  [di+1],ah          ; "1.4"
        add  di,2               ; two places on
.k:     mov  word [di],'K'      ; "K", and the 0 after it (a word store)
        ret


; ---- NUMOUT: AX = a number, DI = where its LAST digit goes, CX = places ----
;  DIV by ten hands the digits over last first - the remainder is the units,
;  the quotient is what is left - so they are written right to left, and
;  the places in front of the number get [nfill]: a blank, or a nought. A
;  number with more digits than places keeps only the last ones; every
;  number this HUD shows fits.
;
;  DIV IS 16 BITS INTO 32. `div bx` divides DX:AX, not AX - so DX must be
;  nought first, or the leftover of the last digit is read as the top half
;  of the number and the quotient overflows: a divide fault, which lesson
;  16's TRAP0 would catch and count as a red pixel on the top row.
;  In C:
;
;      void numout(unsigned n, char *last, int places)
;      {
;          do { *last-- = '0' + n % 10;  n /= 10; } while (--places && n);
;          while (places--) *last-- = nfill;
;      }
NUMOUT: mov  bx,10              ; BX = 10
.d:     xor  dx,dx              ; DX:AX = n - DX nought, see above
        div  bx                 ; AX = n/10, DX = n%10: the last digit
        add  dl,'0'             ; DL = its character
        mov  [di],dl            ; *di = DL
        dec  di                 ; di--: one place to the left
        dec  cx                 ; places--
        jz   .x                 ; none left: done
        or   ax,ax              ; is anything left of the number?
        jnz  .d                 ;   yes: the next digit
        mov  al,[nfill]         ; AL = the filler
.f:     mov  [di],al            ; *di = AL
        dec  di                 ; di--
        loop .f                 ; for every place still empty
.x:     ret                     ; return

; ---- SNUMOUT: the same, with a sign in front --------------------------
;  AX = a SIGNED number, DI and CX as for NUMOUT. The sign goes in the place
;  just left of the digits, and the digits are the number's size: NEG makes
;  a negative positive, and NUMOUT never knows there was a sign.
;  In C:
;
;      void snumout(int n, char *last, int places)
;      {
;          last[-places] = n < 0 ? '-' : '+';
;          numout(n < 0 ? -n : n, last, places);     /* blanks in front */
;      }
SNUMOUT:
        mov  bl,'+'             ; BL = the sign, + until it is not
        or   ax,ax              ; negative?
        jns  .pos               ;   no
        neg  ax                 ;   yes: AX = -AX, its size
        mov  bl,'-'             ;   and the sign is -
.pos:   push di                 ; keep DI: NUMOUT wants the last place
        sub  di,cx              ; DI = the place just left of the digits
        mov  [di],bl            ; the sign there
        pop  di                 ; DI = the last place again
        mov  byte [nfill],' '   ; blanks between the sign and the digits
        jmp  NUMOUT             ; numout() - its RET is ours

; ============================================================================
;  TXT - AX = y, BX = x, SI = the string, [tcol] = the colour. THREE WAYS,
;  and T switches between them in flight (tmode):
;
;      0  TXTROM   the PC's own 8x8 letters, out of the BIOS ROM - lessons
;                  17 to 19
;      1  TXT46    the game's own 4x6 letters, out of FONT46 below - half
;                  the width, three quarters of the height
;      2  TXT46O   the same letters with a dark ring round them, made of
;                  bit masks, so they read on any background
; ============================================================================
TXT:    cmp  byte [tmode],1     ; which letters?
        jb   TXTROM             ;   0: the ROM's
        je   TXT46              ;   1: ours, plain
        jmp  TXT46O             ;   2: ours, ringed

; ---- GLYPH: AL = a character -> SI = its six rows in FONT46, CF = 0 --------
;  ...or CF = 1 for a character the font has no picture for (a space, or
;  anything it does not know): the caller just moves on four pixels.
;
;  THE ORDER IS THE GAME'S: 0-9 are glyphs 0 to 9, A-Z are 10 to 35, then
;  + - : % . and this lesson's own three, ( ) and *. Six bytes a glyph, so
;  glyph i is at FONT46 + i*6 - and i*6 is i*4 + i*2: two shifts and an
;  ADD, no MUL.
;
;  LOWER CASE COSTS ONE AND. ASCII puts every small letter exactly 32 above
;  its capital: 'a' is 61h, 'A' is 41h, and 32 is bit 5. AND AL,0DFh -
;  1101 1111b, every bit but bit 5 - turns 'a' into 'A' and leaves 'A'
;  alone. The people who laid out ASCII did that on purpose.
GLYPH:  cmp  al,'a'             ; a small letter?
        jb   .up                ;   no
        cmp  al,'z'
        ja   .up                ;   no
        and  al,0DFh            ;   yes: AL &= 1101 1111b - bit 5 off, a capital
.up:    cmp  al,'0'             ; a digit?
        jb   .pun               ;   below '0': punctuation, or nothing
        cmp  al,'9'
        ja   .alp               ;   above '9': a letter, or nothing
        sub  al,'0'             ; AL = 0..9
        jmp  .got
.alp:   cmp  al,'A'             ; a capital?
        jb   .pun
        cmp  al,'Z'
        ja   .none              ;   past 'Z': no picture
        sub  al,'A'-10          ; AL = 10..35
        jmp  .got
.pun:   mov  si,PUNCT           ; SI = the punctuation this font has
        mov  ah,36              ; AH = the glyph the first of them is
.pl:    cmp  byte [si],0        ; the end of the list?
        je   .none              ;   yes: no picture
        cmp  al,[si]            ; this one?
        je   .pf                ;   yes
        inc  si                 ; the next one
        inc  ah                 ;  and the next glyph
        jmp  .pl
.pf:    mov  al,ah              ; AL = its glyph
.got:   xor  ah,ah              ; AX = i
        mov  si,ax              ; SI = i
        shl  si,1               ; SI = i*2
        shl  ax,1               ; AX = i*2
        shl  ax,1               ; AX = i*4
        add  si,ax              ; SI = i*6
        add  si,FONT46          ; SI = &FONT46[i*6]
        clc                     ; CF = 0: here it is
        ret
.none:  stc                     ; CF = 1: nothing to draw
        ret
; (PUNCT lives with the data, at the top of the game segment: under 64K)

; ---- TXT46: the game's letters, plain ------------------------------------
;  The game's FDRAW (GAMES\OWLFLY3\SRC\HUD.INC, line 232) with lesson 17's
;  loop inside: each row is a byte whose top three bits are the pixels, so
;  SHL drops the left one into the carry flag, then the next, then the
;  next. Four pixels across a character: three of letter, one of gap.
;  In C:
;
;      void txt46(int y, int x, char *s)
;      {
;          for (int at = y*320 + x; *s; s++, at += 4) {
;              unsigned char *g = glyph(*s);
;              if (!g) continue;                     /* a space */
;              for (int r = 0; r < 6; r++)
;                  for (int c = 0, b = g[r]; c < 3; c++, b <<= 1)
;                      if (b & 0x80) buf[at + r*320 + c] = tcol;
;          }
;      }
TXT46:  push es                 ; keep ES and DX for the caller
        push dx
        call TXTAT              ; ES = the buffer, DI = y*320 + x
.ch:    lodsb                   ; AL = *s++
        or   al,al              ; the end?
        jz   .done              ;   yes
        push si                 ; keep s
        call GLYPH              ; SI = its rows, or CF = 1
        jc   .adv               ; no picture: just move on
        push di                 ; keep the cell's top-left
        mov  cx,6               ; CX = six rows
.row:   mov  ah,[si]            ; AH = this row: the pixels are bits 7, 6, 5
        inc  si                 ; the next row, next time
        mov  dx,3               ; DX = three columns
.px:    shl  ah,1               ; CF = the left pixel, and the rest move up
        jnc  .np                ;   0: leave the picture
        mov  al,[tcol]          ;   1: AL = the ink...
        mov  [es:di],al         ;   ...on the picture
.np:    inc  di                 ; the next column
        dec  dx                 ; one column fewer
        jnz  .px
        add  di,320-3           ; the next row down, back to the left
        loop .row               ; six rows
        pop  di                 ; DI = the cell's top-left again
.adv:   pop  si                 ; SI = s
        add  di,4               ; the next cell: four pixels on
        jmp  .ch
.done:  pop  dx
        pop  es
        ret

; ---- TXT46O: the game's letters, with a ring -----------------------------
;  WHITE LETTERS VANISH ON A WHITE SKY, and any colour vanishes on its own
;  colour somewhere on this island. So each letter gets a dark ring, one
;  pixel all round, and then it reads on anything. The ring is made of the
;  letter's own bits, three operations a row:
;
;      o  = up | here | down          the rows above and below, ORed in:
;                                     the letter grown one pixel taller
;      o |= (o << 1) | (o >> 1)        and one pixel either side: wider
;      o &= ~here                     and the letter itself taken back out
;
;  What is left is exactly the pixels next to the letter that are not the
;  letter: the ring. OR grows, AND NOT carves - the two operations every
;  mask in graphics is made of. The ring is painted OCOL, the letter tcol.
;
;  THE CELL GROWS BY ONE ALL ROUND: the rows are shifted right one bit
;  first, so the ring has a column to the left of the letter, and there are
;  eight rows, one above and one below the six. The letter itself lands
;  where TXT46 would have put it.
;  In C:
;
;      void txt46o(int y, int x, char *s)
;      {
;          for (int at = (y-1)*320 + x-1; *s; s++, at += 4) {
;              unsigned char *g = glyph(*s), q[10] = {0};
;              if (!g) continue;
;              for (int r = 0; r < 6; r++) q[r + 2] = g[r] >> 1;
;              for (int y = 0; y < 8; y++) {
;                  unsigned char here = q[y+1];
;                  unsigned char o = q[y] | here | q[y+2];
;                  o = (o | o << 1 | o >> 1) & ~here;
;                  for (int c = 0; c < 5; c++, o <<= 1, here <<= 1) {
;                      if (o    & 0x80) buf[at + y*320 + c] = OCOL;
;                      if (here & 0x80) buf[at + y*320 + c] = tcol;
;                  }
;              }
;          }
;      }
TXT46O: push es                 ; keep ES and DX for the caller
        push dx
        dec  ax                 ; y - 1: a row for the ring above
        dec  bx                 ; x - 1: a column for the ring to the left
        call TXTAT              ; ES = the buffer, DI = (y-1)*320 + x-1
.ch:    lodsb                   ; AL = *s++
        or   al,al              ; the end?
        jz   .done              ;   yes
        push si                 ; keep s
        call GLYPH              ; SI = its rows, or CF = 1
        jc   .adv               ; no picture: just move on
        mov  word [gq],0        ; q[0], q[1] = 0: two empty rows on top
        mov  word [gq+8],0      ; q[8], q[9] = 0: and two below
        xor  bx,bx              ; BX = r = 0
.cp:    mov  al,[si+bx]         ; AL = g[r]
        shr  al,1               ; AL >>= 1: a column for the ring on the left
        mov  [gq+2+bx],al       ; q[r+2] = AL
        inc  bx                 ; r++
        cmp  bx,6               ; six rows?
        jb   .cp
        push di                 ; keep the cell's top-left
        xor  bx,bx              ; BX = y = 0, the row above the letter
.row:   mov  al,[gq+bx]         ; AL = up
        or   al,[gq+bx+1]       ; AL |= here
        or   al,[gq+bx+2]       ; AL |= down: the letter, one row taller
        mov  ah,al              ; AH = o
        shl  ah,1               ; AH = o << 1
        or   ah,al              ; AH = o | o << 1
        shr  al,1               ; AL = o >> 1
        or   ah,al              ; AH = o | o << 1 | o >> 1: one pixel wider
        mov  al,[gq+bx+1]       ; AL = here: the letter's own row
        mov  dl,al              ; DL = here
        not  dl                 ; DL = ~here: every bit that is NOT letter
        and  ah,dl              ; AH = the ring: grown, with the letter carved out
        mov  cx,5               ; CX = five columns: ring, three, ring
.px:    shl  ah,1               ; CF = a ring pixel?
        jnc  .nr                ;   no
        mov  byte [es:di],OCOL  ;   yes: the ring's dark colour
.nr:    shl  al,1               ; CF = a letter pixel?
        jnc  .nl                ;   no
        mov  dl,[tcol]          ;   yes: DL = the ink
        mov  [es:di],dl         ;   on the picture
.nl:    inc  di                 ; the next column
        loop .px                ; five
        add  di,320-5           ; the next row down, back to the left
        inc  bx                 ; y++
        cmp  bx,8               ; eight rows: ring, six, ring
        jb   .row
        pop  di                 ; DI = the cell's top-left again
.adv:   pop  si                 ; SI = s
        add  di,4               ; the next cell: four on, and the rings of two
        jmp  .ch                ;  neighbours share the gap between them
.done:  pop  dx
        pop  es
        ret

; ---- TXTAT: AX = y, BX = x -> ES = the back buffer, DI = y*320 + x ---------
TXTAT:  mov  cx,ax              ; CX = y      (AX is needed for MUL)
        mov  ax,[bufseg]        ; AX = bufseg
        mov  es,ax              ; ES = bufseg
        mov  ax,cx              ; AX = y
        mov  cx,320             ; CX = 320
        mul  cx                 ; AX = y * 320
        add  ax,bx              ; AX = y * 320 + x
        mov  di,ax              ; DI = it
        ret

; ---- FONT46: the game's letters, and three of our own ---------------------
;  GAMES\OWLFLY3\SRC\RESDAT.ASM, resource 1, byte for byte: forty one
;  glyphs, six rows each, the top three bits of each row the pixels. READ
;  THE ONES: the binary numbers ARE the letters. The game keeps them in a
;  file, CITY.DAT, and loads it at the start; a .COM can simply carry them.
;
;  And the last three are NEW, drawn for this lesson - the game never
;  needed brackets or a star. Adding a letter to a font is writing six
;  numbers in binary.
; (FONT46 lives with the data, at the top of the game segment: under 64K)

; ---- TXTROM: AX = y, BX = x, SI = the string; the PC's own 8x8 font ------
;  Straight from EXAMPLES\JET.ASM. The glyphs live at F000:FA6E in every
;  PC's ROM - the same ones the BIOS boots with - so a program that wants
;  to write a number needs no font of its own.
;  In C:
;
;      void txt(int y, int x, char *s)
;      {
;          unsigned char *rom = (unsigned char far *)0xF000FA6E;  /* 8x8 glyphs */
;          int at = y * 320 + x;
;          for (; *s; s++, at += 8) {                  /* one character cell */
;              unsigned char *g = rom + *s * 8;        /* its eight rows     */
;              for (int r = 0; r < 8; r++) {
;                  unsigned char bits = g[r];
;                  for (int c = 0; c < 8; c++, bits <<= 1)
;                      if (bits & 0x80) buf[at + r * 320 + c] = tcol;
;              }
;          }
;      }
TXTROM: push es                 ; keep ES and DX for the caller
        push dx                 ; keep DX
        mov  cx,ax              ; CX = y      (AX is needed for MUL)
        mov  ax,[bufseg]        ; AX = bufseg
        mov  es,ax              ; ES = bufseg
        mov  ax,cx              ; AX = y
        mov  cx,320             ; CX = 320
        mul  cx                 ; AX = y * 320
        add  ax,bx              ; AX = y * 320 + x
        mov  di,ax              ; DI = at      - the top-left of the first cell
.ch:    lodsb                   ; AL = *s++
        or   al,al              ; end of string?
        jz   .done              ;   yes: return
        push si                 ; keep s
        xor  ah,ah              ; AX = the character
        mov  cl,3               ; CL = 3   (shift count: * 8)
        shl  ax,cl              ; AX = char * 8     - offset of its glyph
        mov  si,0FA6Eh          ; SI = FA6Eh        \  g = rom + char*8
        add  si,ax              ; SI = FA6Eh + char*8 /
        push ds                 ; keep DS
        mov  ax,SEL_ROM         ; AX = the ROM's selector, at 0F0000h
        mov  ds,ax              ; DS = it           - now DS:SI is the ROM
        mov  cx,8               ; CX = 8 rows
        push di                 ; keep at
.row:   lodsb                   ; AL = bits = g[r]  - MSB is the left pixel
        mov  ah,al              ; AH = bits
        push cx                 ; keep the row count
        mov  cx,8               ; CX = 8 columns
.px:    shl  ah,1               ; bits <<= 1; CF = the pixel that fell off
        jnc  .np                ; if (bit was 0) skip
        mov  al,[cs:tcol]       ; AL = tcol   ([cs:] because DS is the ROM)
        mov  [es:di],al         ; buf[at] = tcol
.np:    inc  di                 ; at++  (next column)
        loop .px                ; 8 columns
        add  di,320-8           ; at += 320 - 8   (next row, same column)
        pop  cx                 ; the row count again
        loop .row               ; 8 rows
        pop  di                 ; DI = at, the cell's top-left again
        pop  ds                 ; DS = ours again
        pop  si                 ; SI = s
        add  di,8               ; at += 8   - the next character cell
        jmp  .ch                ; next character
.done:  pop  dx
        pop  es                 ; ES back
        ret                     ; return


; ============================================================================
;  GROUND - the landscape, FILLED, and drawn FAR TO NEAR.
;
;  THIS IS THE GAME'S TERRAIN ROUTINE. It is in GAMES\OWLFLY3\SRC\TERRAIN.INC
;  and it draws sixteen hundred quads where this draws six hundred and
;  twenty five; the level-of-detail start point and the buildings are the
;  only things left out. Everything else below is copied.
;
;  THE PAINTER'S ALGORITHM, and it is not an algorithm so much as an order.
;  Draw the farthest square first and the nearest last, and every square
;  paints over whatever was behind it. Nothing is tested, nothing is
;  compared, nothing is remembered. Lesson 15's skyline needed an array of
;  320 bytes and a compare for every pixel; this needs neither, because a
;  filled polygon already covers what is behind it. You do not pay for
;  hiding - you get it with the colour.
;
;  AND IT IS THE SAME TABLE. TORD was built nearest-first for the skyline.
;  Here it is read from the END backwards, and that is the entire change:
;  one `dec` where lesson 15 had an `inc`. The table did not move.
;
;  WHAT THE PAINTER CANNOT DO, said now rather than later: it is an order,
;  so it is only right when an order exists. Two long quads that overlap
;  each other cannot be sorted, and no amount of care fixes it - the answer
;  is to cut them, which costs more than everything above. A height field
;  never has that problem, because the squares are laid out on a grid and
;  the grid IS the order.
; ============================================================================
;  In C:
;
;      void ground(void)
;      {
;          terrprep();                           /* every node, rotated once */
;          for (ordk = NSIDE*NSIDE - 1; ordk >= 0; ordk--) {
;              si = TORD[ordk];                  /* FARTHEST SQUARE FIRST    */
;              /* the four corners, straight out of the cache */
;              IX[0] = TRX[si];  IZ[0] = TRZ[si];  IY[0] = TWY[si] - camy;
;              ...and the same for si+TSIDE, si+TSIDE+1, si+1
;              if (max_z_of_the_four < NEARZ) continue;      /* behind you */
;              qband(max_H_of_the_four);                     /* the colour */
;              draw_quad();                      /* and it is a CALL: see */
;          }                                     /*  the banner on it     */
;      }
GROUND: call TERRPREP           ; terrprep(): every node rotated ONCE, and
                                ;  its height looked up once, into the cache
        call HPREP              ; hprep(): a sixteenth of a square, turned, and
                                ;  where the eye is inside its own square

        mov  ax,[orddisk]       ; AX = how many squares are in the CIRCLE
        dec  ax                 ; AX = the last of them: the farthest square
        mov  [ordk],ax          ;  inside radius NR. Lesson 15 started at
                                ;  nought and ran to the corner of the block.

        ; ---- WHY A CIRCLE, and why it had to be one -----------------------
        ; The block of squares is a SQUARE, and a square turned forty five
        ; degrees pokes its corners out 41 per cent further than its sides.
        ; At twelve nodes nobody noticed: the corner is 12 x 1024 x 1.41,
        ; seventeen thousand, and a word holds thirty two thousand. At
        ; TWENTY FOUR nodes the corner is thirty four thousand seven hundred
        ; - and ROTXZ adds its two products with a sixteen-bit ADD.
        ;
        ;     heading 0     x' = x*cos - z*sin = 24576 - 0      fits
        ;     heading 45    x' = 17378 + 17378 = 34756          does NOT
        ;
        ; 34756 in a signed word is -30780. The corner of the block is
        ; flung to the far side of the world, the squares hanging off it
        ; become slabs floating over the horizon, and the ones you saw sat
        ; in exactly the directions a diagonal heading points them. That is
        ; why TURNING found them: at 0, 90, 180 and 270 degrees one of the
        ; two products is nought and nothing overflows.
        ;
        ; The fix is not a bigger register. It is the right shape. A view
        ; distance is the same in every direction, and TORD is ALREADY
        ; sorted by distance - so the circle of radius NR is simply the
        ; first `orddisk` entries of it, and GROUND starts there instead of
        ; at the end. The farthest node any drawn square touches is then
        ; NR plus one diagonal step, about twenty six thousand. A turn
        ; cannot make a length longer, so no heading can overflow it.
        ;
        ; And it is a quarter less work: 1793 of the 2401 squares.

.rx:    call DRAWQUAD           ; draw_quad(): one square of the lattice
        dec  word [ordk]        ; ordk--      - and NEARER, which is the
        jns  .rx                ;  whole of the painter's algorithm
        ret                     ; return

; ============================================================================
;  DRAWQUAD - one square. It is a ROUTINE and not the body of the loop
;  above, and that is deliberate: TRAP0 works by putting the stack pointer
;  back to `savesp` and doing a plain RET, so whatever is on top of the
;  stack at `savesp` is where a faulting quad resumes. Inside a routine
;  that is the return address into the loop, and the trap costs one square.
;  Written inline it would be the loop's OWN return address, and a single
;  bad divide would abandon the whole landscape. Lesson 13 learned this
;  with DRAWEDGE3D; the shape is the same and so is the reason.
; ============================================================================
DRAWQUAD:
        mov  [savesp],sp        ; savesp = sp - WHERE THE DIVIDE TRAP COMES
                                ;  BACK TO. At this instant the top of the
                                ;  stack is the return into GROUND's loop
        mov  bx,[ordk]          ; BX = ordk
        add  bx,bx              ; BX = ordk*2: a word to an entry
        mov  si,[TORD+bx]       ; SI = the slot of this square's first corner
        ; ---- THE CULL, and it is four bytes and an AND ---------------------
        ; TERRPREP gave every node three bits: behind, off the right, off
        ; the left. If some plane has ALL FOUR corners outside it, the whole
        ; square is outside it - a convex square with every corner on one
        ; side of a plane lies entirely on that side - and not one pixel of
        ; it can reach the screen. AND the four codes together and any bit
        ; that survives is such a plane.
        ;
        ; This used to be seventy instructions a square, AFTER twelve words
        ; had been loaded to feed them. Now it is thirteen, and a square
        ; that fails it never loads a corner at all. Behind you and off to
        ; the sides is where most of the lattice is, so most squares end
        ; right here.
        ;
        ; And the OR comes free with it: bit 0 of the OR says the near
        ; plane cuts through this square, which the stroke below needs.
        mov  di,si              ; DI = the slot
        shr  di,1               ; DI /= 2: TOUT is bytes
        mov  al,[TOUT+di]       ; AL = corner 0's code
        mov  ah,al              ; AH = the same: the OR starts here too
        mov  bl,[TOUT+di+TSIDE] ; BL = corner 1's
        and  al,bl              ; AL &= it
        or   ah,bl              ; AH |= it
        mov  bl,[TOUT+di+TSIDE+1]   ; BL = corner 2's
        and  al,bl              ; AL &= it
        or   ah,bl              ; AH |= it
        mov  bl,[TOUT+di+1]     ; BL = corner 3's
        and  al,bl              ; AL &= it
        or   ah,bl              ; AH |= it
        or   al,al              ; a plane all four are outside?
        jnz  .skip              ;   yes: gone, and not a corner loaded
        mov  [qor],ah           ; qor = the OR, for the stroke



        ; ---- THE BAND OF THE SQUARE, for its houses: sand or grass ---------
        ; The square's own colour is gone - its two triangles have their own -
        ; but HOUSES4 still asks which band it stands in. The tallest corner.
        mov  di,si              ; DI = the slot
        shr  di,1               ; DI /= 2: TH is bytes
        mov  al,[TH+di]         ; AL = corner 0's raw height
        mov  ah,[TH+di+TSIDE]   ; AH = corner 1's
        cmp  al,ah
        jae  .c1
        mov  al,ah
.c1:    mov  ah,[TH+di+TSIDE+1] ; corner 2's
        cmp  al,ah
        jae  .c2
        mov  al,ah
.c2:    mov  ah,[TH+di+1]       ; corner 3's
        cmp  al,ah
        jae  .c3
        mov  al,ah
.c3:    call QBAND              ; COLOR = its band
        mov  al,[COLOR]
        mov  [qband],al         ; qband = it

        ; ---- TWO TRIANGLES, and no seams --------------------------------
        ; The four corners of a square of real ground are not in one plane:
        ; a hill's shoulder bends across it. Three points always are. So the
        ; square is cut along its diagonal, corner 0 to corner 2, and each
        ; half is lit by its own three corners. The lines that used to be
        ; drawn round every square are gone: the light shows the shape now.
        ;
        ;      corner 3 (ta,tb+1) ---- corner 2 (ta+1,tb+1)
        ;         |              /        |
        ;         |   second   /          |
        ;         |          /    first   |
        ;      corner 0 (ta,tb) ------ corner 1 (ta+1,tb)
        mov  [qslot],si         ; qslot = the square's first slot
        mov  ax,si              ; the first: corners 0, 1, 2
        lea  bx,[si+TSIDE*2]
        lea  cx,[si+TSIDE*2+2]
        call TRIFILL
        mov  si,[qslot]
        mov  ax,si              ; the second: corners 0, 2, 3
        lea  bx,[si+TSIDE*2+2]
        lea  cx,[si+2]
        call TRIFILL


        ; ---- AND ITS HOUSES, straight after its own ground -----------------
        ; This is the whole of how the houses join the painter. A square's
        ; houses stand ON it, so they go down after its ground and its
        ; seams, and before every square nearer the eye - which will paint
        ; over them exactly where the nearer ground is really in front.
        ; Nothing is sorted that was not sorted already.
.house: jmp  .skip              ; NO HOUSES ON REAL LAND, for now: they stood
                                ;  on any flat square, and Da Nang's plain is
                                ;  one flat square after another. Towns come
                                ;  back in a lesson of their own, where the
                                ;  map says they are
        mov  ax,[ordk]          ; AX = this square's place in the order
        cmp  ax,[ordhouse]      ; inside the town's circle, RH?
        jae  .skip              ;   no: bare ground
        call HOUSES4            ; houses4(): up to sixteen, far ones first

.skip:  ret                     ; return - to the loop, one square on

; ============================================================================
;  HPREP - the two things every house on the screen needs, once a frame.
;
;  A SIXTEENTH OF A SQUARE, TURNED. A square holds a block of four by four
;  houses, and their corners lie at sixteenths of its sides: the first
;  house from 1/16 to 3/16, the next from 5/16 to 7/16, and so on. The
;  square's own corner is in the cache already, turned by the heading. And
;  rotating is LINEAR - turn a step and add, or add and turn, the answer is
;  the same - so "k sixteenths along" is corner 0 plus k times one turned
;  sixteenth. One ROTXZ for the whole east side of a square, one for the
;  north side, and every house corner on the screen after that is two
;  table reads and two adds. Not one rotation per house.
;
;      HAX[k], HAZ[k]   k/16 of a square EAST,  turned: its x and its z
;      HBX[k], HBZ[k]   k/16 of a square NORTH, turned
;
;  WHERE THE EYE IS IN ITS SQUARE. The walls a house shows you depend on
;  which side of it you are, and that is decided in the WORLD, before any
;  turning: west of its west wall, you see the west wall. OWL FLY III's
;  VISFILL compares camx with the wall's world x. Here the world is sixty
;  four squares of 1024 - exactly the 65536 a word counts - so a world x
;  WRAPS, and the same comparison on either side of the seam comes out
;  backwards. So everything is measured from the square's own corner
;  instead: hfx is how far into its square the eye stands, 0..1023, and a
;  square da squares east of that is fx - da*1024 away. Small numbers, and
;  no seam anywhere.
; ============================================================================
;  In C:
;
;      void hprep(void)
;      {
;          hfx = (camx + BIAS) & 1023;       /* the eye, inside its square */
;          hfz = (camz + BIAS) & 1023;
;          rotxz(1024, 0);  for (k = 0; k <= 16; k++) HAX[k] = k*rc_x >> 4,
;                                                     HAZ[k] = k*rc_z >> 4;
;          rotxz(0, 1024);  for (k = 0; k <= 16; k++) HBX[k] = k*rc_x >> 4,
;                                                     HBZ[k] = k*rc_z >> 4;
;      }
HPREP:  mov  ax,[camx]          ; AX = camx
        add  ax,BIAS            ; AX = camx + BIAS: the same count TERRPREP
        and  ax,1023            ;  shifted by ten - and the ten bits it threw
        mov  [hfx],ax           ;  away are where in the square the eye is
        mov  ax,[camz]          ; AX = camz
        add  ax,BIAS            ; AX = camz + BIAS
        and  ax,1023            ; AX &= 1023
        mov  [hfz],ax           ; hfz = AX

        mov  word [wdx],1024    ; one whole square east...
        mov  word [wdz],0
        call ROTXZ              ; ...turned by the heading
        mov  ax,[rc_x]          ; AX = its x
        mov  di,HAX             ; DI = the table for it
        call HMUL               ; HAX[k] = k/16 of it
        mov  ax,[rc_z]          ; AX = its z
        mov  di,HAZ
        call HMUL               ; HAZ[k] = k/16 of it
        mov  word [wdx],0       ; one whole square north...
        mov  word [wdz],1024
        call ROTXZ              ; ...turned
        mov  ax,[rc_x]
        mov  di,HBX
        call HMUL               ; HBX[k]
        mov  ax,[rc_z]
        mov  di,HBZ
        call HMUL               ; HBZ[k]
        ret                     ; return

; ---- HMUL: DI = seventeen words, AX = a whole square's step. DI[k] = k*AX/16
;  Multiplying by counting up: add the step each time round, and divide
;  the running total by sixteen - four SARs, sign kept. Sixteen times a
;  square is 16384, still inside a word. Seventeen entries: k runs 0..16.
HMUL:   mov  bx,ax              ; BX = the step
        xor  ax,ax              ; AX = 0: the running total, k*step
        mov  cx,17              ; CX = seventeen entries
.k:     mov  dx,ax              ; DX = k*step
        sar  dx,1               ; DX /= 2
        sar  dx,1               ; DX /= 4
        sar  dx,1               ; DX /= 8
        sar  dx,1               ; DX /= 16, and SAR keeps the sign
        mov  [di],dx            ; DI[k] = k*step/16
        add  di,2               ; the next word
        add  ax,bx              ; AX += step: (k+1)*step
        loop .k                 ; seventeen times
        ret                     ; return

; ============================================================================
;  HOUSES4 - the block of houses on one square, if it has one.
;
;  THE SCALE. A whole block - four streets by four, sixteen houses - stands
;  in ONE square of the lattice: the square is 1024, a house is 128 with
;  128 of street round it. Lesson 16's hills are drawn with squares that
;  size; a town drawn with them would be one house to a hill. That is why
;  the aeroplane shrank in this lesson - the island did not grow, the town
;  is small, and the eye is down among it.
;
;  WHICH SQUARES. Nobody builds in the sea or up a mountain, and not on
;  a cliff: a square gets houses when its band is sand or grass and its
;  four corners are within FLATH map steps of each other. And then not
;  always - a quarter of the squares are left empty, parks, by a HASH.
;
;  THE HASH. The same square must look the same every frame, and the map
;  has no room for a town plan. So the square's own coordinates are
;  shuffled into a number: gi*64 + gj is its index in the map, and one
;  step of the generator lesson 0x11 grew the island with - times 25173,
;  plus 13849 - scrambles it. The top two bits say park or not; every
;  house then shuffles its own number out of this one - see HOUSE. No
;  storage, no flicker: the town is a function of where you are.
;
;  THE ORDER. Sixteen houses on a square are still a painter's problem,
;  and it is solved one axis at a time. The four columns are put in order
;  of how far their middles are from the eye east-west, farthest first;
;  the four rows the same north-south; and the houses are drawn column by
;  column, row by row. It works because the houses stand in a GRID: two
;  houses in different columns have a wall of empty street between them,
;  and the one on the far side of that street can never cover the one on
;  the near side. If the eye stands between two columns, they are on
;  opposite sides of it and cannot cover each other at all.
; ============================================================================
;  In C:
;
;      void houses4(void)
;      {
;          if (qband != 2 && qband != 3) return;          /* sand, grass */
;          slot = TORD[ordk];
;          if (max(TH[4 corners]) - min(TH[4 corners]) > FLATH) return;
;          ground_lattice();                              /* GY[8][8]    */
;          hc0x = TRX[slot];  hc0z = TRZ[slot];           /* corner 0    */
;          hrx = hfx - TDA[ordk]*1024;                    /* the eye, from */
;          hrz = hfz - TDB[ordk]*1024;                    /*  that corner  */
;          hh = ((camgi+da)&63)*64 + ((camgj+db)&63);
;          hh = hh * 25173 + 13849;
;          if ((hh >> 14) == 0) return;                   /* a park      */
;          hord(hrx, HCOL);  hord(hrz, HROW);             /* far first   */
;          for (i = 0; i < 4; i++) for (j = 0; j < 4; j++)
;              { hc = HCOL[i]; hr = HROW[j]; house(); }
;      }
HOUSES4:
        mov  al,[qband]         ; AL = the square's band
        cmp  al,2               ; sand?
        jb   .x                 ;   below it: the sea. No houses
        cmp  al,3               ; grass?
        ja   .x                 ;   above it: woods, rock, snow. No houses

        mov  bx,[ordk]          ; BX = ordk
        add  bx,bx              ; BX = ordk*2
        mov  si,[TORD+bx]       ; SI = the slot of corner 0
        mov  di,si              ; DI = the slot
        shr  di,1               ; DI /= 2: TH is bytes
        mov  al,[TH+di]         ; AL = the lowest so far
        mov  ah,al              ; AH = the highest so far
        mov  bl,[TH+di+TSIDE]   ; BL = corner 1
        call .mm                ; AL = min, AH = max
        mov  bl,[TH+di+TSIDE+1] ; BL = corner 2
        call .mm
        mov  bl,[TH+di+1]       ; BL = corner 3
        call .mm
        sub  ah,al              ; AH = how much the square slopes
        cmp  ah,FLATH           ; gentle enough to build on?
        ja   .x                 ;   no: a hillside. No houses

        ; ---- THE GROUND UNDER THE HOUSES --------------------------------
        ; A square on a slope is not flat, and one floor for every house
        ; leaves the downhill ones standing on air. So every house corner
        ; gets the height of the ground AT it: the square's four corner
        ; heights, blended by how far along each side the point is. That is
        ; BILINEAR interpolation, and on a lattice of evenly spaced points
        ; it needs no multiply at all - it is linear along each side, and a
        ; linear thing on even steps is a start and a constant step.
        ;
        ; The house corners stand at 1, 3, 5 ... 15 sixteenths each way: an
        ; eight by eight lattice, GY. Heights are taken from corner 0's, so
        ; the numbers stay small, and kept in 256ths - sixteenths of
        ; sixteenths - until the last shift:
        ;
        ;     down the west side    L(b) = d3*b          (in sixteenths)
        ;     down the east side    R(b) = d1*16 + (d2-d1)*b
        ;     across at row b       G(a,b) = (L*16 + (R-L)*a) / 256
        ;
        ; with d1, d2, d3 the other three corners minus corner 0. Every
        ; step of b is two sixteenths, and so is every step of a.
        mov  ax,[TWY+si]        ; AX = corner 0's world height
        mov  bx,[TWY+si+TSIDE*2]    ; BX = corner 1's: east
        sub  bx,ax              ; BX = d1
        mov  cx,[TWY+si+TSIDE*2+2]  ; CX = corner 2's
        sub  cx,ax              ; CX = d2
        mov  dx,[TWY+si+2]      ; DX = corner 3's: north
        sub  dx,ax              ; DX = d3
        sub  ax,[camy]          ; AX = corner 0 from the eye
        mov  [hy0],ax           ; hy0 = it: added back at the end
        mov  [gl],dx            ; L = d3*1: the west side at b = 1
        add  dx,dx              ; DX = 2*d3
        mov  [gls],dx           ; gls = its step
        sub  cx,bx              ; CX = d2 - d1
        mov  ax,bx              ; AX = d1
        shl  ax,1               ; AX = d1*2   \
        shl  ax,1               ; AX = d1*4    \  four single shifts: CL is
        shl  ax,1               ; AX = d1*8    /  busy holding d2 - d1
        shl  ax,1               ; AX = d1*16  /
        add  ax,cx              ; AX = d1*16 + (d2-d1): the east side at b = 1
        mov  [gr],ax            ; R = it
        add  cx,cx              ; CX = 2*(d2-d1)
        mov  [grs],cx           ; grs = its step
        xor  di,di              ; DI = 0: GY's first entry
.gb:    mov  bx,[gr]            ; BX = R
        sub  bx,[gl]            ; BX = R - L
        mov  ax,[gl]            ; AX = L
        mov  cl,4
        shl  ax,cl              ; AX = L*16
        add  ax,bx              ; AX = L*16 + (R-L)*1: a = 1
        add  bx,bx              ; BX = 2*(R-L): the step to a = 3
.ga:    mov  dx,ax              ; DX = the height, in 256ths
        mov  cl,8
        sar  dx,cl              ; DX /= 256, sign kept
        add  dx,[hy0]           ; DX += corner 0: from the eye now
        mov  [GY+di],dx         ; GY[b][a] = DX
        add  ax,bx              ; two sixteenths east
        add  di,2               ; the next entry
        test di,15              ; the end of a row of eight?
        jnz  .ga                ;   no
        mov  ax,[gls]           ; two sixteenths north: both sides step
        add  [gl],ax
        mov  ax,[grs]
        add  [gr],ax
        cmp  di,128             ; eight rows?
        jb   .gb                ;   no

        mov  ax,[TRX+si]        ; AX = corner 0, turned: x
        mov  [hc0x],ax          ; hc0x = it
        mov  ax,[TRZ+si]        ; AX = z
        mov  [hc0z],ax          ; hc0z = it

        ; ---- where the eye is, measured from this square's corner --------
        mov  bx,[ordk]          ; BX = ordk: TDA is bytes
        mov  al,[TDA+bx]        ; AL = da, how many squares east of the eye's
        cbw                     ; AX = da, signed
        mov  dx,ax              ; DX = da
        add  ax,[camgi]         ; AX = the square's map column...
        and  ax,63              ; ...wrapped, like the map
        mov  [hgi],ax           ; hgi = it
        mov  al,dl              ; AL = da
        shl  al,1               ; AL = da*2   \  da*1024 WITHOUT a multiply:
        shl  al,1               ; AL = da*4    > times four in the low byte,
        mov  ah,al              ; AH = da*4    > then move it up a byte, which
        xor  al,al              ; AX = da*1024/ is times 256. |da| < 32 fits
        neg  ax                 ; AX = -da*1024
        add  ax,[hfx]           ; AX = hfx - da*1024
        mov  [hrx],ax           ; hrx = the eye, east of this square's corner
        mov  al,[TDB+bx]        ; the same, north
        cbw
        mov  dx,ax              ; DX = db
        add  ax,[camgj]         ; AX = the square's map row
        and  ax,63
        mov  [hgj],ax           ; hgj = it
        mov  al,dl
        shl  al,1
        shl  al,1
        mov  ah,al
        xor  al,al              ; AX = db*1024
        neg  ax
        add  ax,[hfz]
        mov  [hrz],ax           ; hrz = the eye, north of the corner

        ; ---- the whole square past the town's edge? ----------------------
        ; The circle ORDPREP counted is measured between NODES, and the eye
        ; is not on a node - so the real edge of the town is measured here,
        ; from the eye to the square's middle, less half a diagonal.
        mov  ax,512             ; AX = the middle, east of the corner...
        sub  ax,[hrx]           ; ...less the eye: how far east of the eye
        mov  bx,512
        sub  bx,[hrz]           ; BX = how far north
        call ODIST              ; AX = the distance, near enough
        sub  ax,724             ; less half the square's diagonal
        cmp  ax,HMAX            ; every house on it past the edge?
        jge  .x                 ;   yes: bare ground

        ; ---- the hash: the town plan, worked out on the spot --------------
        mov  ax,[hgi]           ; AX = gi
        mov  cl,6               ; CL = 6
        shl  ax,cl              ; AX = gi*64
        add  ax,[hgj]           ; AX = gi*64 + gj: the square's map index
        mov  bx,25173           ; BX = the generator's multiplier
        mul  bx                 ; AX = index * 25173 (the low word is all
        add  ax,13849           ; AX += 13849  - we keep; DX is thrown away)
        mov  [hh],ax            ; hh = the square's own shuffled number
        test ah,0C0h            ; its top two bits both nought?
        jz   .x                 ;   yes: one square in four is a park

        ; ---- far houses first, one axis at a time -------------------------
        mov  ax,[hrx]           ; AX = the eye, east-west
        mov  di,HCOL            ; DI = the list of columns
        call HORD               ; HCOL = the four columns, farthest first
        mov  ax,[hrz]           ; AX = the eye, north-south
        mov  di,HROW
        call HORD               ; HROW = the four rows, farthest first

        mov  byte [hci],0       ; hci = 0: the farthest column
.cl:    mov  byte [hri],0       ; hri = 0: the farthest row
.rl:    mov  bl,[hci]           ; BL = hci
        xor  bh,bh              ; BX = hci
        mov  al,[HCOL+bx]       ; AL = which column that is
        mov  [hc],al            ; hc = it
        mov  bl,[hri]           ; BX = hri
        mov  al,[HROW+bx]       ; AL = which row
        mov  [hr],al            ; hr = it
        call HOUSE              ; house()
        inc  byte [hri]         ; hri++
        cmp  byte [hri],4       ; all four rows?
        jb   .rl                ;   no
        inc  byte [hci]         ; hci++
        cmp  byte [hci],4       ; all four columns?
        jb   .cl                ;   no
.x:     ret                     ; return

.mm:    cmp  bl,al              ; BL below the lowest?
        jae  .m1
        mov  al,bl              ;   yes: AL = BL
.m1:    cmp  bl,ah              ; BL above the highest?
        jbe  .m2
        mov  ah,bl              ;   yes: AH = BL
.m2:    ret

; ---- ODIST: AX = east, BX = north -> AX = the distance, near enough -------
;  The true distance wants a square root. The octagon does without: the
;  longer of the two plus three eighths of the shorter, never more than
;  about four per cent out - and it only has to say how tall a house far
;  away is, which nobody can measure by eye.
ODIST:  or   ax,ax              ; AX = |east|
        jns  .a
        neg  ax
.a:     or   bx,bx              ; BX = |north|
        jns  .b
        neg  bx
.b:     cmp  ax,bx              ; AX the longer?
        jae  .c
        xchg ax,bx              ;   no: swap them
.c:     shr  bx,1               ; BX = the shorter / 2
        shr  bx,1               ;          / 4
        add  ax,bx              ; AX += a quarter of it
        shr  bx,1               ;          / 8
        add  ax,bx              ; AX += an eighth: three eighths in all
        ret

; ---- HORD: AX = the eye along one axis, from the square's corner; DI = four
;      bytes out: the columns 0..3 in order of distance, FARTHEST FIRST.
;  Column c's middle is at c*256 + 128. The distances along a row of
;  columns go down and then up again - a V, with the eye at the bottom - so
;  the farthest is always one of the two ENDS still left. Take it, and
;  step that end inward. Four steps, no sort.
HORD:   mov  [oeye],ax          ; oeye = the eye
        mov  byte [olo],0       ; olo = the west (or south) end
        mov  byte [ohi],3       ; ohi = the east (or north) end
        mov  cx,4               ; CX = four to place
.o:     mov  al,[olo]           ; AL = the low end
        call .dist              ; AX = how far its middle is from the eye
        mov  bx,ax              ; BX = it
        mov  al,[ohi]           ; AL = the high end
        call .dist              ; AX = its distance
        cmp  ax,bx              ; the high end nearer?
        jb   .lo                ;   yes: the low end goes next
        mov  al,[ohi]           ;   no: the high end
        mov  [di],al            ; out = it
        dec  byte [ohi]         ; and that end steps in
        jmp  .n
.lo:    mov  al,[olo]           ; the low end
        mov  [di],al            ; out = it
        inc  byte [olo]         ; and that end steps in
.n:     inc  di                 ; the next place in the list
        loop .o                 ; four times
        ret                     ; return
.dist:  mov  ah,al              ; AX = c*256 + ...
        mov  al,128             ; ...128: the column's middle
        sub  ax,[oeye]          ; AX = middle - eye
        jns  .d1                ; negative?
        neg  ax                 ;   yes: AX = |it|
.d1:    ret

; ============================================================================
;  HOUSE - one box: four walls, a roof, the windows.
;
;  ITS OWN NUMBER. The square's hash is one word, and sixteen houses need
;  more than a word of choices. So each house mixes its place in the block,
;  hn = column*4 + row, into the square's number and shuffles THAT with
;  the same generator: hs. The top two bits are its storeys, 1 to 4; three
;  more leave one plot in eight empty, a gap in the street.
;
;  THE CORNERS. In the order OWL FLY III's ROTCUL keeps them, so its
;  FACEV and FACETOPC work unchanged:
;
;      3 (a0,b1) ---- 2 (a1,b1)          north up, east right
;        |              |
;      0 (a0,b0) ---- 1 (a1,b0)
;
;  each one corner 0 of the square plus two table reads - see HPREP.
;
;  THE WALLS YOU CAN SEE are decided in the world, not on the screen, and
;  it is four comparisons: west of the west wall, you see the west wall.
;  A box shows you at most two walls and never three, the walls it shows
;  never overlap each other on the screen, and the ones it hides are
;  never drawn at all. No depth sorting inside a box: a CONVEX thing has
;  no inside to get wrong. This is VISFILL, from WORLD.INC, with camx
;  swapped for hrx - see HPREP for why.
;
;  THE ROOF, when the eye is above it: bry1 below nought.
;
;  THE COLOURS. Walls facing east or west are 33, a shade darker than
;  32, the ones facing north and south; so a corner of a house is always
;  two tones and reads as a corner. The roof is 34. And the outline is
;  the same colour folded, +8, like the ground's seams.
; ============================================================================
;  In C:
;
;      void house(void)
;      {
;          hn = hc*4 + hr;
;          hs = (hh + hn*40503) * 25173 + 13849;       /* this house's own */
;          if ((hs & 0x3800) == 0) return;             /* an empty plot    */
;          floors = (hs >> 14) + 1;
;          a0 = hc*4+1; a1 = a0+2; b0 = hr*4+1; b1 = b0+2;   /* sixteenths */
;          FRX[0] = hc0x + HAX[a0] + HBX[b0];  FRZ[0] = ... HAZ, HBZ
;          FRY[0] = GY[b0][a0];   ...and (a1,b0), (a1,b1), (a0,b1)
;          bry0 = max(FRY);  bry1 = bry0 + floors * FLOORH;
;          if (hrx < a0*64) wall(3, 0, 33);                  /* west  */
;          if (hrx > a1*64) wall(1, 2, 33);                  /* east  */
;          if (hrz < b0*64) wall(0, 1, 32);                  /* south */
;          if (hrz > b1*64) wall(2, 3, 32);                  /* north */
;          if (bry1 < 0) { facetopc(); COLOR = 34; facefill(); stroke(); }
;      }
HOUSE:  mov  al,[hc]            ; AL = the column, 0..3
        shl  al,1
        shl  al,1               ; AL = column*4
        add  al,[hr]            ; AL = column*4 + row: 0..15
        mov  [hn],al            ; hn = the house's place in the block
        xor  ah,ah              ; AX = hn
        mov  bx,40503           ; BX = a big odd number, to spread them
        mul  bx                 ; AX = hn * 40503
        add  ax,[hh]            ; AX += the square's number
        mov  bx,25173           ; ...and one step of the generator
        mul  bx
        add  ax,13849
        mov  [hs],ax            ; hs = this house's own number
        test ah,38h             ; three bits, all nought?
        jz   .x                 ;   one plot in eight: nobody built here
        mov  al,ah              ; AL = the top byte
        mov  cl,6               ; CL = 6
        shr  al,cl              ; AL = its top two bits: 0..3
        xor  ah,ah              ; AX = them
        inc  ax                 ; AX = 1..4 storeys
        mov  [hfl],ax           ; hfl = storeys

        mov  al,[hc]            ; AL = the column
        shl  al,1
        shl  al,1               ; AL = column*4
        inc  al                 ; AL = a0, in sixteenths
        xor  ah,ah              ; AX = a0
        add  ax,ax              ; AX = a0*2: a word to a table entry
        mov  [ha0],ax           ; ha0 = it
        add  ax,4               ; two sixteenths on
        mov  [ha1],ax           ; ha1 = a1*2
        mov  al,[hr]            ; the same for the row
        shl  al,1
        shl  al,1
        inc  al
        xor  ah,ah
        add  ax,ax
        mov  [hb0],ax           ; hb0 = b0*2
        add  ax,4
        mov  [hb1],ax           ; hb1 = b1*2

        ; ---- HOW FAR, and THE TOWN'S EDGE -----------------------------------
        ; A town that stops at a radius APPEARS at that radius: fly towards
        ; it and a whole block of houses is suddenly there. So the edge is
        ; soft. Nearer than HFULL a house has all its storeys; between
        ; HFULL and HMAX it has that fraction of them, and at HMAX nothing -
        ; so a house on the horizon rises out of the ground as you come,
        ; over the whole of the last square, and never pops.
        mov  ax,[ha0]           ; AX = a0*2
        mov  cl,5
        shl  ax,cl              ; AX = a0*64: the west wall
        add  ax,64              ; AX = the house's middle, east of the corner
        sub  ax,[hrx]           ; AX = how far east of the eye
        mov  bx,[hb0]
        shl  bx,cl
        add  bx,64
        sub  bx,[hrz]           ; BX = how far north
        call ODIST              ; AX = the distance
        mov  [hd],ax            ; hd = it
        cmp  ax,HMAX            ; past the edge?
        jge  .x                 ;   yes: not built yet

        mov  si,[ha0]           ; corner 0 = (a0, b0)
        mov  bx,[hb0]
        xor  di,di
        call HCORN
        mov  si,[ha1]           ; corner 1 = (a1, b0)
        mov  bx,[hb0]
        mov  di,2
        call HCORN
        mov  si,[ha1]           ; corner 2 = (a1, b1)
        mov  bx,[hb1]
        mov  di,4
        call HCORN
        mov  si,[ha0]           ; corner 3 = (a0, b1)
        mov  bx,[hb1]
        mov  di,6
        call HCORN

        ; ---- THE HOUSE'S OWN CULL - the ground's, one size smaller --------
        ; The square passed DRAWQUAD's test, but a square that is half on
        ; the screen has half its sixteen houses off it. Same three bits
        ; as TERRPREP's - behind, off the right, off the left - for the
        ; four corners of the footprint, and the same AND. The side planes
        ; stand upright, so the footprint decides for the whole house.
        ;
        ; ...WITH THE WINGS LEVEL AND THE NOSE LEVEL. Upright planes and a
        ; footprint on the ground are the level eye's picture; pitched or
        ; banked the screen is not upright any more, and this test would
        ; throw away houses that show. So then it is skipped: the square's
        ; own code (TERRPREP) already treats every node as a column up to
        ; the tallest roof, and only the houses of squares that can show
        ; get this far.
        mov  ax,[f8p]           ; AX = pitch as drawn, in eighths
        or   ax,[f8r]           ; AX = pitch OR roll: nought only if both are
        jnz  .hcok              ; pitched or banked: no cull of its own
        mov  dl,7               ; DL = every plane, until a corner is inside
        xor  di,di              ; DI = corner 0
.oc:    xor  al,al              ; AL = this corner's code
        mov  bx,[FRZ+di]        ; BX = z
        cmp  bx,NEARZ           ; behind the near plane?
        jge  .o0
        or   al,1
.o0:    mov  cx,bx              ; CX = z
        sar  cx,1
        sar  cx,1               ; CX = z/4
        sub  bx,cx              ; BX = 3z/4
        mov  cx,[FRX+di]        ; CX = x
        cmp  cx,bx              ; off the right?
        jle  .o1
        or   al,2
.o1:    neg  bx                 ; BX = -3z/4
        cmp  cx,bx              ; off the left?
        jge  .o2
        or   al,4
.o2:    and  dl,al              ; DL &= it
        add  di,2               ; the next corner
        cmp  di,8
        jb   .oc
        or   dl,dl              ; a plane all four are outside?
        jnz  .x                 ;   yes: not one pixel of it can show
.hcok:

        ; ---- the floor is the HIGHEST of the four; the roof is on that ----
        ; The walls go down to the ground at each corner - FACEV takes their
        ; bottoms from FRY - but the storeys are counted from the top of
        ; the slope, so the house on a hillside gets a taller wall on its
        ; downhill side, and the windows stay out of the grass.
        mov  ax,[FRY]           ; AX = corner 0's ground
        cmp  ax,[FRY+2]
        jge  .f1
        mov  ax,[FRY+2]
.f1:    cmp  ax,[FRY+4]
        jge  .f2
        mov  ax,[FRY+4]
.f2:    cmp  ax,[FRY+6]
        jge  .f3
        mov  ax,[FRY+6]
.f3:    mov  [bry0],ax          ; bry0 = the floor
        mov  ax,[hfl]           ; AX = storeys
        mov  cl,5               ; CL = 5
        shl  ax,cl              ; AX = storeys * FLOORH, which is 32
        mov  bx,HMAX            ; BX = the edge
        sub  bx,[hd]            ; BX = how far inside it this house is
        cmp  bx,HMAX-HFULL      ; the whole last square or more?
        jge  .tall              ;   yes: every storey
        shr  bx,1               ; BX /= 4: 0..255, so that the product
        shr  bx,1               ;  below fits a word - 128 * 255
        mul  bx                 ; AX = the height * how far in, /4
        mov  al,ah              ; AX /= 256: altogether / 1024, which is
        xor  ah,ah              ;  HMAX - HFULL. The height, risen this far
.tall:  add  ax,[bry0]          ; AX += the floor
        mov  [bry1],ax          ; bry1 = the roof, from the eye

        ; ---- VISFILL: the walls this side of the house --------------------
        mov  ax,[ha0]           ; AX = a0*2
        mov  cl,5               ; CL = 5
        shl  ax,cl              ; AX = a0*64: the west wall, from the corner
        cmp  [hrx],ax           ; the eye west of it?
        jge  .e                 ;   no
        mov  byte [COLOR],33    ; west: the shaded pair
        mov  word [fa],3        ; corners 3 and 0
        mov  word [fb],0
        call HWALL
.e:     mov  ax,[ha1]
        mov  cl,5
        shl  ax,cl              ; AX = a1*64: the east wall
        cmp  [hrx],ax           ; the eye east of it?
        jle  .s
        mov  byte [COLOR],33    ; east
        mov  word [fa],1
        mov  word [fb],2
        call HWALL
.s:     mov  ax,[hb0]
        mov  cl,5
        shl  ax,cl              ; AX = b0*64: the south wall
        cmp  [hrz],ax
        jge  .n
        mov  byte [COLOR],32    ; south: the lit pair
        mov  word [fa],0
        mov  word [fb],1
        call HWALL
.n:     mov  ax,[hb1]
        mov  cl,5
        shl  ax,cl              ; AX = b1*64: the north wall
        cmp  [hrz],ax
        jle  .r
        mov  byte [COLOR],32    ; north
        mov  word [fa],2
        mov  word [fb],3
        call HWALL

.r:     cmp  word [bry1],0      ; the roof below the eye?
        jge  .x                 ;   no: it cannot be seen
        call FACETOPC           ; IX/IY/IZ = the roof
        mov  byte [COLOR],34    ; COLOR = the roof
        call FACEFILL           ; fill it
        cmp  word [NPOLY],3     ; anything left of it?
        jl   .x
        add  byte [COLOR],8     ; COLOR = the roof, folded
        call STROKEPOLY         ; its outline
.x:     ret                     ; return

; ---- HCORN: FRX/FRZ[DI] = corner 0 + SI sixteenths east + BX north --------
;      ...and FRY[DI] = the ground at that point. SI = a*2, BX = b*2
HCORN:  mov  ax,[HAX+si]        ; AX = so many sixteenths east, turned: x
        add  ax,[HBX+bx]        ; AX += so many north, turned: x
        add  ax,[hc0x]          ; AX += the square's corner
        mov  [FRX+di],ax        ; FRX[corner] = AX
        mov  ax,[HAZ+si]        ; the same for z
        add  ax,[HBZ+bx]
        add  ax,[hc0z]
        mov  [FRZ+di],ax        ; FRZ[corner] = AX
        shl  bx,1               ; ---- and the ground under it, from GY:
        shl  bx,1               ; BX = b*8
        sub  bx,8               ; BX = (b-1)*8: row (b-1)/2, sixteen bytes
        shr  si,1               ; SI = a
        dec  si                 ; SI = a-1: column (a-1)/2, two bytes each
        add  bx,si              ; BX = the entry
        mov  ax,[GY+bx]         ; AX = the ground there, from the eye
        mov  [FRY+di],ax        ; FRY[corner] = AX
        ret                     ; return

; ============================================================================
;  FACEV and FACETOPC - out of GAMES\OWLFLY3\SRC\WORLD2.INC, and ONE
;  change: the game's FACEV puts both bottoms at bry0, a flat floor. Here
;  each bottom is the ground at its own corner, FRY - so the wall's lower
;  edge runs down the slope and the roof stays level.
;  FACEV builds a wall from footprint corners [fa] and [fb], in the order
;  A bottom, A top, B top, B bottom.
;  FACETOPC builds the roof from all four corners at bry1.
; ============================================================================
FACEV:  mov  si,[fa]            ; SI = corner A
        add  si,si              ; SI *= 2: a word
        mov  ax,[FRX+si]        ; AX = A's x
        mov  [IX],ax            ; A bottom and A top share it
        mov  [IX+2],ax
        mov  ax,[FRZ+si]        ; AX = A's z
        mov  [IZ],ax
        mov  [IZ+2],ax
        mov  ax,[FRY+si]        ; A bottom: the ground at A
        mov  [IY],ax
        mov  si,[fb]            ; SI = corner B
        add  si,si
        mov  ax,[FRX+si]
        mov  [IX+4],ax          ; B top and B bottom
        mov  [IX+6],ax
        mov  ax,[FRZ+si]
        mov  [IZ+4],ax
        mov  [IZ+6],ax
        mov  ax,[FRY+si]        ; B bottom: the ground at B
        mov  [IY+6],ax
        mov  ax,[bry1]          ; the tops
        mov  [IY+2],ax
        mov  [IY+4],ax
        ret

FACETOPC:
        mov  ax,[FRX]
        mov  [IX],ax
        mov  ax,[FRZ]
        mov  [IZ],ax
        mov  ax,[FRX+2]
        mov  [IX+2],ax
        mov  ax,[FRZ+2]
        mov  [IZ+2],ax
        mov  ax,[FRX+4]
        mov  [IX+4],ax
        mov  ax,[FRZ+4]
        mov  [IZ+4],ax
        mov  ax,[FRX+6]
        mov  [IX+6],ax
        mov  ax,[FRZ+6]
        mov  [IZ+6],ax
        mov  ax,[bry1]
        mov  [IY],ax
        mov  [IY+2],ax
        mov  [IY+4],ax
        mov  [IY+6],ax
        ret

; ============================================================================
;  HWALL - one wall: fill, outline, and its windows.
;
;  THE WINDOWS ARE ON THE WALL, not stamped on the screen. OWL FLY III's
;  WINFACEF learned that the hard way: a square of fixed size does not
;  foreshorten, and look along a street and the glass floats off the
;  brick. Two panes to a storey, at 1/8..3/8 and 5/8..7/8 of the wall's
;  width, from a quarter of a storey up to three quarters.
;
;  AND THEY ARE ALWAYS THE RIGHT SIZE. A pane is drawn as big as it
;  really is on the screen, however far away - so a house far off has
;  panes of one pixel, and as you close in they grow into rectangles a
;  pixel at a time. Nothing switches at a distance. A pane too thin to
;  cover a single row of pixels is given that one row, so no pane ever
;  vanishes: far off it is a dot, and the dot simply grows.
;
;  TWO WAYS TO GET THE SAME PANES. A wall the near plane has cut is right
;  beside you, and its panes go through FACEFILL one by one, as quads in
;  the world. Every other wall is still WHOLE on the screen - its four
;  corners are in PX/PY - and its panes are measured there instead, in
;  WSCREEN, for a fraction of the price. Both are exact, so the change
;  from one to the other shows nothing.
;
;  LIT OR DARK. Two colours, 35 and 36, and they are THE SAME by day:
;  dark glass. By night 35 is a lit room and 36 stays dark. Which pane
;  gets which is a hash of the house, the wall, the storey and the pane,
;  so it never changes - and the night is still nothing but the DAC. The
;  frame buffer does not know what time it is.
; ============================================================================
HWALL:  call FACEV              ; IX/IY/IZ = the wall
        ; ---- KEEP THE CORNERS: PITCH4 TURNS THEM WHERE THEY LIE ----------
        ; FACEFILL's near clip starts with PITCH4, and PITCH4 writes the
        ; pitched y and z back into IY and IZ. Lessons 16 to 18 never saw it:
        ; their pitch was nought and the patch at the boot took the call out.
        ; Now it pitches, and the glass below (WSCREEN, WFLOOR) reads IY and
        ; IZ as the wall the heading turned - so it got them turned TWICE,
        ; and the panes floated off the houses (the pilot saw it, nose down
        ; over a town, 2026-10-07). The game met this first - "stash them",
        ; GAMESOWLFLY3SRCTERRAIN.INC line 229 - and so do we: copied out
        ; before the fill, copied back after it.
        mov  si,6               ; SI = the last corner, in bytes
.keep:  mov  ax,[IY+si]         ; AX = its y
        mov  [WIY+si],ax        ; kept
        mov  ax,[IZ+si]         ; AX = its z
        mov  [WIZ+si],ax        ; kept
        sub  si,2               ; the corner before
        jns  .keep              ; down to corner 0
        call FACEFILL           ; fill it - and IY, IZ are pitched now
        mov  si,6               ; SI = the last corner
.back:  mov  ax,[WIY+si]        ; AX = its y, as it was
        mov  [IY+si],ax         ; back
        mov  ax,[WIZ+si]        ; AX = its z, as it was
        mov  [IZ+si],ax         ; back
        sub  si,2               ; the corner before
        jns  .back              ; down to corner 0
        cmp  word [NPOLY],3     ; did anything of it reach the screen?
        jl   .x                 ;   no
        add  byte [COLOR],8     ; COLOR = the wall, folded
        call STROKEPOLY         ; its outline, from the same PX/PY

        ; ---- the wall's box on the screen ---------------------------------
        mov  cx,[NPOLY]         ; CX = how many corners
        mov  ax,[PX]            ; start the box at corner 0
        mov  [fbx0],ax
        mov  [fbx1],ax
        mov  ax,[PY]
        mov  [fby0],ax
        mov  [fby1],ax
        dec  cx                 ; the rest of them
        mov  si,2
.bb:    mov  ax,[PX+si]         ; AX = this corner's x
        cmp  ax,[fbx0]
        jge  .b1
        mov  [fbx0],ax          ; the leftmost so far
.b1:    cmp  ax,[fbx1]
        jle  .b2
        mov  [fbx1],ax          ; the rightmost
.b2:    mov  ax,[PY+si]
        cmp  ax,[fby0]
        jge  .b3
        mov  [fby0],ax          ; the top
.b3:    cmp  ax,[fby1]
        jle  .b4
        mov  [fby1],ax          ; the bottom
.b4:    add  si,2
        loop .bb
        cmp  word [fbx1],0      ; wholly off the glass? nothing to glaze
        jl   .x
        cmp  word [fbx0],319
        jg   .x
        cmp  word [fby1],0
        jl   .x
        cmp  word [fby0],199
        jg   .x
        mov  ax,[fbx1]          ; AX = right - left
        sub  ax,[fbx0]
        cmp  ax,WMINPX          ; a sliver?
        jl   .x                 ;   yes: nothing at all
        mov  ax,[fby1]          ; AX = bottom - top
        sub  ax,[fby0]
        cmp  ax,WMINPX
        jl   .x

        cmp  word [IZ],NEARZ    ; did the near plane cut this wall?
        jl   .near              ;   A is behind it
        cmp  word [IZ+4],NEARZ
        jl   .near              ;   B is
        jmp  WSCREEN            ; no: the wall is whole on the screen

        ; ---- the near way: every pane a quad in the world -----------------
        ; FACEFILL has not touched IX/IZ: CLIPNEAR reads them and writes
        ; OX/OZ. So A is still IX[0], IZ[0], and B is IX[4], IZ[4].
.near:  mov  ax,[IX+4]          ; AX = B - A, x
        sub  ax,[IX]
        sar  ax,1
        sar  ax,1
        sar  ax,1               ; AX = an eighth of it
        mov  [wux],ax           ; wux = it
        mov  ax,[IZ+4]          ; and z
        sub  ax,[IZ]
        sar  ax,1
        sar  ax,1
        sar  ax,1
        mov  [wuz],ax           ; wuz = an eighth, z
        mov  ax,[IX]            ; AX = A + one eighth: x
        add  ax,[wux]
        mov  [HWX],ax           ; HWX[0] = 1/8
        add  ax,[wux]
        add  ax,[wux]
        mov  [HWX+2],ax         ; HWX[1] = 3/8
        add  ax,[wux]
        add  ax,[wux]
        mov  [HWX+4],ax         ; HWX[2] = 5/8
        add  ax,[wux]
        add  ax,[wux]
        mov  [HWX+6],ax         ; HWX[3] = 7/8
        mov  ax,[IZ]            ; the same for z
        add  ax,[wuz]
        mov  [HWZ],ax
        add  ax,[wuz]
        add  ax,[wuz]
        mov  [HWZ+2],ax
        add  ax,[wuz]
        add  ax,[wuz]
        mov  [HWZ+4],ax
        add  ax,[wuz]
        add  ax,[wuz]
        mov  [HWZ+6],ax

        mov  ax,[bry0]          ; AX = the floor
        add  ax,FLOORH/4        ; AX = a quarter of a storey up
        mov  [wy],ax            ; wy = the bottom of the first row of glass
        mov  ax,[hfl]           ; AX = storeys
        mov  [wf],ax            ; wf = rows still to do
.fl:    xor  si,si              ; SI = 0: the left pane, points 0 and 1
.pn:    mov  ax,[HWX+si]        ; AX = its left edge, x
        mov  [IX],ax            ; bottom left and top left
        mov  [IX+2],ax
        mov  ax,[HWZ+si]
        mov  [IZ],ax
        mov  [IZ+2],ax
        mov  ax,[HWX+si+2]      ; its right edge
        mov  [IX+4],ax
        mov  [IX+6],ax
        mov  ax,[HWZ+si+2]
        mov  [IZ+4],ax
        mov  [IZ+6],ax
        mov  ax,[wy]            ; AX = the bottom of the glass
        mov  [IY],ax
        mov  [IY+6],ax
        add  ax,FLOORH/2        ; half a storey tall
        mov  [IY+2],ax
        mov  [IY+4],ax
        call HLIT               ; COLOR = 35 or 36: lit tonight, or not
        push si                 ; FACEFILL eats SI
        call FACEFILL           ; the pane
        pop  si
        add  si,4               ; the right pane: points 2 and 3
        cmp  si,8
        jb   .pn
        add  word [wy],FLOORH   ; up a storey
        dec  word [wf]          ; one row fewer
        jnz  .fl
.x:     ret                     ; return

; ---- HLIT: COLOR = 35 or 36 for pane SI (0 or 4) of row [wf] --------------
;  A hash of the house, the wall, the storey and the pane, so it never
;  changes - and both ways of drawing a pane ask it the same question, so
;  a window that is a lit dot from a mile away is a lit pane close to.
HLIT:   mov  ax,[hs]            ; AX = the house's number
        mov  al,ah              ; AL = its high byte
        add  al,[hn]            ; + where it stands in the block
        add  al,byte [fa]       ; + which wall
        mov  bl,byte [wf]       ; + which storey, three times
        add  al,bl
        add  al,bl
        add  al,bl
        mov  bx,si              ; + which pane, five times
        add  al,bl
        add  al,bl
        add  al,bl
        add  al,bl
        add  al,bl
        and  al,3               ; AL = 0..3
        mov  byte [COLOR],35    ; three in four: a room with the light on
        jnz  .lit
        mov  byte [COLOR],36    ; one in four: dark all night
.lit:   ret

; ============================================================================
;  WSCREEN - the panes of a whole wall, measured on the screen.
;
;  The wall's four corners are projected already: PX/PY hold A bottom,
;  A top, B top, B bottom. Every pane corner lies on the wall, so every
;  pane corner is somewhere BETWEEN those four points - and finding
;  "somewhere between" is a blend, not a projection. No divide by z per
;  point: two blends a coordinate.
;
;  ONE CATCH, AND IT IS THE WHOLE OF PERSPECTIVE. Halfway along the wall
;  is NOT halfway between A and B on the screen: the far half of a wall
;  looks shorter than the near half. Blend on the screen with the plain
;  fraction and the windows slide towards the far end as you turn, and
;  jump when the near way takes over. The fraction has to be corrected by
;  the two depths:
;
;                 u * zB                  u  - how far along the WALL
;      t  =  -----------------            t  - how far along the SCREEN
;             (1-u)*zA + u*zB             zA, zB - the depths of A and B
;
;  One divide per column of panes, four a wall. Up the wall there is no
;  such catch: a column stands at one depth, so its screen line is even.
;
;  THE FLOOR IS NOT THE BOTTOM. The bottom corners stand on the ground,
;  and on a slope that is below the floor the storeys count from (see
;  HOUSE). So first the floor line is found on the two edges, A and B:
;  the fraction of the way down from the roof at which bry0 lies - one
;  divide an edge, and none at all on flat ground.
;
;  THE LATTICE. Columns at 1, 3, 5, 7 eighths along the wall; rows at
;  1/4 and 3/4 of every storey, which over F storeys is (2i+1)/4F of the
;  way from the floor to the roof - HLEVQ has them in 256ths. The points
;  go into LX/LY, eight bytes a row, and the panes are read straight out
;  of them.
; ============================================================================
WSCREEN:
        mov  ax,[PX+2]          ; ---- the roof line: A top, B top ----
        mov  [wta],ax
        mov  ax,[PY+2]
        mov  [wta+2],ax
        mov  ax,[PX+4]
        mov  [wtb],ax
        mov  ax,[PY+4]
        mov  [wtb+2],ax
        mov  ax,[IY]            ; ---- the floor line, on edge A ----
        xor  si,si              ; SI = A bottom, in PX/PY
        mov  di,2               ; DI = A top
        mov  bx,wfa             ; out: wfa
        call WFLOOR
        mov  ax,[IY+6]          ; ...and on edge B
        mov  si,6               ; B bottom
        mov  di,4               ; B top
        mov  bx,wfb
        call WFLOOR

        ; ---- the lattice, then the panes out of it ------------------------
        mov  ax,[hfl]           ; AX = storeys
        mov  [wf],ax            ; (HLIT counts them down, bottom first)
        dec  ax                 ; AX = storeys - 1
        mov  cl,3
        shl  ax,cl              ; AX = (storeys-1)*8: this house's row of
        add  ax,HLEVQ           ;  HLEVQ, eight bytes a row
        mov  [wll],ax           ; wll = the rows' levels
        mov  ax,[hfl]
        add  ax,ax
        mov  [wnl],ax           ; two rows a storey
        mov  word [wkl],HKQ     ; four columns
        mov  word [wnk],4
        call WLAT               ; LX/LY = the lattice

        mov  word [wrow],0      ; wrow = 0: the bottom storey's glass
.fl:    xor  si,si              ; SI = 0: the left pane
.pn:    mov  bx,[wrow]          ; BX = storey*16: two rows of eight bytes
        add  bx,si              ; + pane*4: two columns of two bytes
        mov  ax,[LX+bx]         ; its four corners, round the quad:
        mov  [PX],ax            ;  bottom left
        mov  ax,[LY+bx]
        mov  [PY],ax
        mov  ax,[LX+bx+8]       ;  top left: the next row up
        mov  [PX+2],ax
        mov  ax,[LY+bx+8]
        mov  [PY+2],ax
        mov  ax,[LX+bx+10]      ;  top right
        mov  [PX+4],ax
        mov  ax,[LY+bx+10]
        mov  [PY+4],ax
        mov  ax,[LX+bx+2]       ;  bottom right
        mov  [PX+6],ax
        mov  ax,[LY+bx+2]
        mov  [PY+6],ax

        ; ---- NO PANE VANISHES -------------------------------------------
        ; SCANPOLY fills the rows from the top of a polygon down to, but
        ; not including, its bottom - so a pane whose top and bottom came
        ; out on the SAME row fills nothing at all, and a far facade would
        ; lose its windows at random, one here and one there, as you fly.
        ; So a side of the pane with no height is given one row. Far off
        ; that is a single pixel: the lit dot of a window across the town.
        ;
        ; ON THE SAME ROW: EQUAL, NOT "NOT ABOVE". Until this lesson the test
        ; was "is the top not above the bottom?" - the same thing while the
        ; aeroplane flew upright. Since lesson 19 it flies upside down, and
        ; then the top of every pane is BELOW its bottom on the screen: every
        ; pane was flattened to one row along its foot. The houses and the
        ; horizon were right, and the glass slid off them (the pilot saw it,
        ; inverted over a town, 2026-10-12). JNE, not JL.
        mov  ax,[PY]            ; left side: top on the bottom's row?
        cmp  [PY+2],ax
        jne  .h1                ;   no - above it OR below it: it has height
        dec  ax                 ;   yes: the top one row up
        mov  [PY+2],ax
.h1:    mov  ax,[PY+6]          ; right side, the same
        cmp  [PY+4],ax
        jne  .h2
        dec  ax
        mov  [PY+4],ax
.h2:    mov  word [NPOLY],4
        call HLIT               ; COLOR = lit or dark
        push si                 ; SCANPOLY eats SI
        call SCANPOLY           ; the pane, straight into the buffer
        pop  si
        add  si,4               ; the right pane
        cmp  si,8
        jb   .pn
        add  word [wrow],16     ; up a storey
        dec  word [wf]
        jnz  .fl
        ret

; ---- WFLOOR: where the floor bry0 crosses one edge of the wall ------------
;  AX = the ground at this edge, from the eye. SI = the edge's bottom in
;  PX/PY, DI = its top. BX = two words out: the point's x and y.
;  The edge is a vertical line at one depth, so its screen line is even:
;  the floor is (bry1 - bry0) / (bry1 - ground) of the way down from the top.
WFLOOR: mov  cx,[bry1]          ; CX = bry1
        sub  cx,ax              ; CX = bry1 - ground: the whole edge
        mov  ax,[bry1]
        sub  ax,[bry0]          ; AX = bry1 - bry0: the storeys
        cmp  ax,cx              ; the same? the floor IS the ground here
        jne  .r
        mov  ax,[PX+si]         ; the bottom corner itself
        mov  [bx],ax
        mov  ax,[PY+si]
        mov  [bx+2],ax
        ret
.r:     push bx
        mov  bx,256             ; AX = storeys * 256 / edge: a fraction,
        imul bx                 ;  in 256ths, of the way down
        idiv cx
        mov  [wr],ax            ; wr = it
        pop  bx
        mov  ax,[PX+si]         ; x = top + (bottom - top) * wr / 256
        sub  ax,[PX+di]
        imul word [wr]          ; DX:AX = the difference * wr
        mov  al,ah              ; the middle two bytes of the product ARE
        mov  ah,dl              ;  the product over 256 - ROTXZ's trick
        add  ax,[PX+di]
        mov  [bx],ax
        mov  ax,[PY+si]         ; y the same
        sub  ax,[PY+di]
        imul word [wr]
        mov  al,ah
        mov  ah,dl
        add  ax,[PY+di]
        mov  [bx+2],ax
        ret

; ---- WLAT: the lattice. [wkl]/[wnk] = the columns, in eighths along the
;      wall; [wll]/[wnl] = the rows, in 256ths from floor to roof.
;      LX/LY[row*8 + column*2] = each point on the screen.
WLAT:   mov  ax,[IZ]            ; AX = zA
        sar  ax,1
        sar  ax,1               ; /4: small enough that k*z fits a word
        mov  [wza],ax
        mov  ax,[IZ+4]          ; zB, the same
        sar  ax,1
        sar  ax,1
        mov  [wzb],ax
        mov  word [wci],0       ; the first column
.c:     mov  si,[wkl]           ; ---- t for this column ----
        add  si,[wci]
        mov  al,[si]            ; AL = k: eighths along the wall
        xor  ah,ah
        mov  [wk],ax
        mul  word [wzb]         ; AX = k*zB
        mov  [wnum],ax          ; the top of the fraction
        mov  ax,8
        sub  ax,[wk]            ; AX = 8 - k
        mul  word [wza]         ; AX = (8-k)*zA
        add  ax,[wnum]          ; AX = (8-k)*zA + k*zB
        mov  cx,ax              ; CX = the bottom of it
        mov  ax,[wnum]          ; AX = k*zB
        mov  bx,256
        mul  bx                 ; DX:AX = k*zB*256
        div  cx                 ; AX = t, in 256ths: 0..256
        mov  cx,ax              ; CX = t
        mov  ax,[wfa]           ; ---- the column's floor point ----
        mov  bx,[wfb]
        call LERP8
        mov  [cfx],ax
        mov  ax,[wfa+2]
        mov  bx,[wfb+2]
        call LERP8
        mov  [cfy],ax
        mov  ax,[wta]           ; ---- and its roof point ----
        mov  bx,[wtb]
        call LERP8
        mov  [ctx],ax
        mov  ax,[wta+2]
        mov  bx,[wtb+2]
        call LERP8
        mov  [cty],ax
        mov  word [wli],0       ; ---- up the column, row by row ----
.l:     mov  si,[wll]
        add  si,[wli]
        mov  cl,[si]            ; CL = the row's level, in 256ths
        xor  ch,ch              ; CX = it
        mov  ax,[cfx]           ; x = floor + (roof - floor) * level
        mov  bx,[ctx]
        call LERP8
        mov  di,[wli]           ; DI = row*8 + column*2
        shl  di,1
        shl  di,1
        shl  di,1
        add  di,[wci]
        add  di,[wci]
        mov  [LX+di],ax
        mov  ax,[cfy]           ; y the same
        mov  bx,[cty]
        call LERP8
        mov  [LY+di],ax
        inc  word [wli]
        mov  ax,[wli]
        cmp  ax,[wnl]           ; every row?
        jb   .l
        inc  word [wci]
        mov  ax,[wci]
        cmp  ax,[wnk]           ; every column?
        jb   .c
        ret

; ---- LERP8: AX = a + (b - a) * CX / 256. AX = a, BX = b, CX = the blend ----
LERP8:  sub  bx,ax              ; BX = b - a
        push ax                 ; keep a
        mov  ax,bx              ; AX = b - a
        imul cx                 ; DX:AX = (b - a) * blend
        mov  al,ah              ; /256: the middle two bytes
        mov  ah,dl
        pop  bx                 ; BX = a
        add  ax,bx              ; AX = a + that
        ret

;  The columns, in eighths along the wall: the edges of the panes.
; (HKQ lives with the data, at the top of the game segment: under 64K)
;  The rows, in 256ths from floor to roof. HLEVQ: the bottom and top of the
;  glass, (2i+1)/4F.
; (HLEVQ lives with the data, at the top of the game segment: under 64K)

; ============================================================================
;  ORDPREP - the drawing order, worked out ONCE at the boot.
;
;  A wireframe does not care what order its lines go down in. The thing
;  coming next does: hidden-line removal only works if everything NEARER
;  has already been drawn, so the squares have to be walked from the eye
;  outwards.
;
;  The order never changes, because it is a property of the block of
;  squares and not of where the aeroplane is: the eye is always in the
;  middle of it. So it is worked out once, into TORD, and after that the
;  drawing loop just reads a list.
;
;  Sorted by the SQUARE of the distance in squares, which is
;  (ta - NR)^2 + (tb - NR)^2 - no square root, because comparing distances
;  and comparing their squares put things in the same order. The largest
;  is 2*NR^2, so the outer loop runs that many times and each pass picks
;  up everything at exactly that distance. Slow, and it runs once.
;
;  THE GAME HAS THIS TABLE TOO, in TERRAIN.INC, and calls it TORD - only
;  its copy runs the other way, far to near, because a painter works back
;  to front. Same table, read backwards. That is the next lesson.
; ============================================================================
;  In C:
;
;      void ordprep(void)
;      {
;          int n = 0;
;          for (int d = 0; d <= 2*NR*NR; d++)
;              for (int ta = 0; ta < NSIDE; ta++)
;                  for (int tb = 0; tb < NSIDE; tb++)
;                      if ((ta-NR)*(ta-NR) + (tb-NR)*(tb-NR) == d)
;                          TORD[n++] = (ta * TSIDE + tb) * 2;
;      }
ORDPREP:
        mov  word [ordn],0      ; ordn = 0: nothing in the list yet
        mov  word [ordd],0      ; ordd = 0: start with the nearest
.dl:    mov  word [ta],0        ; ta = 0
.al:    mov  word [tb],0        ; tb = 0
.bl:    mov  ax,[ta]            ; AX = ta
        sub  ax,NR              ; AX = ta - NR: how far east of the middle
        imul ax                 ; DX:AX = that, squared  (small: fits AX)
        mov  bx,ax              ; BX = the square of it
        mov  ax,[tb]            ; AX = tb
        sub  ax,NR              ; AX = tb - NR
        imul ax                 ; AX = that, squared
        add  ax,bx              ; AX = the square of the distance
        cmp  ax,[ordd]          ; is it exactly the distance we are on?
        jne  .nx                ;   no: leave it for a later pass

        mov  ax,[ta]            ; AX = ta     \  the slot, the only place
        mov  bx,TSIDE           ; BX = TSIDE   > in the program that has to
        mul  bx                 ; AX = ta*TSIDE   multiply - and it runs
        add  ax,[tb]            ; AX += tb        once, at the boot
        add  ax,ax              ; AX *= 2: a word to a slot
        mov  bx,[ordn]          ; BX = ordn
        add  bx,bx              ; BX = ordn*2: a word to an entry
        mov  [TORD+bx],ax       ; TORD[ordn] = the slot

        ; ---- and which of its four edges this square OWNS ----------------
        ; Every inner edge of the lattice is shared by two squares, and
        ; stroking all four sides of every square draws each of them twice.
        ; So each edge gets ONE owner, and the owner has to be the square
        ; painted LATER - the painter goes far to near, and a line drawn by
        ; the earlier square would be half covered by the fill of the later.
        ; Later is nearer, so: a square owns the edges it shares with
        ; FARTHER neighbours. Its neighbour across the high-a side is at
        ; (da+1)^2 + db^2, farther exactly when da >= 0 - and so on round:
        ;
        ;     edge 0   corner 0 -> 1   the low-b side    owned if db <= 0
        ;     edge 1   corner 1 -> 2   the high-a side   owned if da >= 0
        ;     edge 2   corner 2 -> 3   the high-b side   owned if db >= 0
        ;     edge 3   corner 3 -> 0   the low-a side    owned if da <= 0
        ;
        ; Two edges for almost every square, three along the two axes, all
        ; four for the one in the middle. Two neighbours are never the same
        ; distance away - their squares differ by 2d+1, which is odd - so
        ; every edge has exactly one owner and nothing is left undrawn.
        mov  si,[ordn]          ; SI = ordn: TEDGE has one BYTE an entry
        xor  al,al              ; AL = 0: owns nothing yet
        mov  bx,[tb]            ; BX = tb
        sub  bx,NR              ; BX = db
        cmp  bx,0               ; db > 0 ?
        jg   .e0                ;   yes: the low-b neighbour is nearer
        or   al,1               ;   no: owns edge 0
.e0:    cmp  bx,0               ; db < 0 ?
        jl   .e2                ;   yes: the high-b neighbour is nearer
        or   al,4               ;   no: owns edge 2
.e2:    mov  bx,[ta]            ; BX = ta
        sub  bx,NR              ; BX = da
        cmp  bx,0               ; da < 0 ?
        jl   .e1                ;   yes
        or   al,2               ;   no: owns edge 1
.e1:    cmp  bx,0               ; da > 0 ?
        jg   .e3                ;   yes
        or   al,8               ;   no: owns edge 3
.e3:    mov  [TEDGE+si],al      ; TEDGE[ordn] = the four bits
        mov  al,byte [ta]       ; AL = ta
        sub  al,NR              ; AL = da: squares east of the eye's
        mov  [TDA+si],al        ; TDA[ordn] = da - HOUSES4 needs to know
        mov  al,byte [tb]       ;  WHERE a square is, and the slot alone
        sub  al,NR              ;  would take a divide to say it
        mov  [TDB+si],al        ; TDB[ordn] = db
        inc  word [ordn]        ; ordn++

.nx:    inc  word [tb]          ; tb++
        cmp  word [tb],NSIDE    ; tb < NSIDE ?
        jl   .bl                ;   yes
        inc  word [ta]          ; ta++
        cmp  word [ta],NSIDE    ; ta < NSIDE ?
        jl   .al                ;   yes
        cmp  word [ordd],RH*RH  ; did that pass finish the TOWN's circle?
        jne  .nh
        mov  ax,[ordn]          ; AX = how many squares that is
        mov  [ordhouse],ax      ; ordhouse = it. HOUSES4 builds on these
.nh:    cmp  word [ordd],NR*NR  ; did that pass finish THE CIRCLE of radius
        jne  .nd                ;  NR? Everything so far is inside it...
        mov  ax,[ordn]          ; AX = how many squares that is
        mov  [orddisk],ax       ; orddisk = it. GROUND draws only these
.nd:    inc  word [ordd]        ; ordd++: the next distance out
        cmp  word [ordd],2*NR*NR+1  ; past the far corner?
        jl   .dl                ;   no: another pass
        ret                     ; return

; ============================================================================
;  WITHOUT MUL, 1: THE DIVIDES THAT ARE NOT DIVIDES.
;
;  PITCH4 and APPLYROLL are the engine's, out of ENGINE\E_RAST.INC and
;  ENGINE\E_M3D.INC, and they are here because this file defines NOMUL:
;  the engine then leaves its own two out, and these are assembled instead.
;  Every other lesson still gets the engine's, byte for byte.
;
;  Each of them turns a point by an angle, with sines in 256ths:
;
;      y' = (y * cos - z * sin) / 256
;
;  and the engine did every "/ 256" with `mov bx,256` and `idiv bx`. An
;  IDIV by a word costs an 8086 165 to 184 clocks. But IMUL left the
;  product in DX:AX - thirty-two bits, four bytes - and dividing by 256 is
;  dropping the lowest byte. What is left, the MIDDLE two bytes, is the
;  answer:
;
;      DX:AX = | DH | DL | AH | AL |       the product
;                     \____/
;                     the product / 256:   AL takes AH, AH takes DL
;
;  Two MOVs, 2 clocks each. Lesson 10 did this to ROTXZ; these two were
;  missed, and they are the commonest instructions in the frame: four
;  IDIVs a corner in PITCH4, four a corner in APPLYROLL - lesson 23 counted
;  about twenty thousand of them a frame over the town.
;
;  ONE DIFFERENCE, the same as ROTXZ's: IDIV rounds toward zero, dropping a
;  byte rounds DOWN. -300 / 256 is -1 by IDIV and -2 by the bytes. A
;  coordinate a unit lower, sometimes - a pixel, sometimes.
; ============================================================================
;  In C:
;
;      void pitch4(void)                       /* the face's four corners */
;      {
;          for (int i = 0; i < 4; i++) {
;              long a = (long)IY[i] * pcos, b = (long)IZ[i] * psin;
;              long c = (long)IY[i] * psin, d = (long)IZ[i] * pcos;
;              IY[i] = (a >> 8) - (b >> 8);    /* >> 8: the middle bytes  */
;              IZ[i] = (c >> 8) + (d >> 8);
;          }
;      }
PITCH4: push si                 ; keep SI: the caller's
        xor  si,si              ; SI = 0: the first corner, in bytes
.l:     mov  ax,[IY+si]         ; AX = y
        imul word [pcos]        ; DX:AX = y * pcos
        mov  al,ah              ; AX = y * pcos / 256: the middle bytes
        mov  ah,dl
        mov  cx,ax              ; CX = it
        mov  ax,[IZ+si]         ; AX = z
        imul word [psin]        ; DX:AX = z * psin
        mov  al,ah              ; AX = z * psin / 256
        mov  ah,dl
        sub  cx,ax              ; CX = y' = (y*pcos - z*psin) / 256
        mov  ax,[IY+si]         ; AX = y
        imul word [psin]        ; DX:AX = y * psin
        mov  al,ah              ; AX = y * psin / 256
        mov  ah,dl
        mov  di,ax              ; DI = it
        mov  ax,[IZ+si]         ; AX = z
        imul word [pcos]        ; DX:AX = z * pcos
        mov  al,ah              ; AX = z * pcos / 256
        mov  ah,dl
        add  ax,di              ; AX = z' = (y*psin + z*pcos) / 256
        mov  [IZ+si],ax         ; IZ[i] = z'
        mov  [IY+si],cx         ; IY[i] = y'
        add  si,2               ; the next corner: a word on
        cmp  si,8               ; four corners, eight bytes
        jl   .l                 ;   more: again
        pop  si                 ; SI back
        ret

; ---- APPLYROLL: the bank, about the middle of the screen ------------------
;  in AX = x, DX = y (raw screen)  out AX, DX turned by the roll.
;  Clobbers BX, SI.
;  In C:
;
;      void applyroll(int *x, int *y)
;      {
;          int dx = *x - 160, dy = *y - horiz;
;          *x = 160   + ((dx * rcos) >> 8) - ((dy * rsin) >> 8);
;          *y = horiz + ((dx * rsin) >> 8) + ((dy * rcos) >> 8);
;      }
APPLYROLL:
        sub  ax,SCRCX           ; AX = dx = x - 320: from the middle
        mov  [rddx],ax          ; rddx = dx
        sub  dx,[horiz]         ; DX = dy = y - horiz: the roll turns the
        mov  [rddy],dx          ;  picture about the horizon's middle
        mov  ax,[rddx]          ; AX = dx
        imul word [rcos]        ; DX:AX = dx * rcos
        mov  al,ah              ; AX = dx * rcos / 256
        mov  ah,dl
        mov  si,ax              ; SI = it
        mov  ax,[rddy]          ; AX = dy
        imul word [rsin]        ; DX:AX = dy * rsin
        mov  al,ah              ; AX = dy * rsin / 256
        mov  ah,dl
        mov  bx,si              ; BX = dx*rcos/256
        sub  bx,ax              ; BX -= dy*rsin/256
        add  bx,SCRCX           ; BX = x', back from the middle
        mov  [rsxo],bx          ; rsxo = x'
        mov  ax,[rddx]          ; AX = dx
        imul word [rsin]        ; DX:AX = dx * rsin
        mov  al,ah              ; AX = dx * rsin / 256
        mov  ah,dl
        mov  si,ax              ; SI = it
        mov  ax,[rddy]          ; AX = dy
        imul word [rcos]        ; DX:AX = dy * rcos
        mov  al,ah              ; AX = dy * rcos / 256
        mov  ah,dl
        mov  bx,si              ; BX = dx*rsin/256
        add  bx,ax              ; BX += dy*rcos/256
        add  bx,[horiz]         ; BX = y', back from the horizon
        mov  ax,[rsxo]          ; AX = x'
        mov  dx,bx              ; DX = y'
        ret

; ============================================================================
;  WITHOUT MUL, 2: A TABLE PAYS WHEN ONE FACTOR IS KNOWN IN ADVANCE.
;
;  TERRPREP turns all 2500 nodes of the ground by the heading, and with the
;  nose up or down by the pitch too: eight IMULs a node, twenty thousand a
;  frame. Look at what they multiply.
;
;      rc_x = wdx * hcos / 256 - wdz * hsin / 256
;      rc_z = wdx * hsin / 256 + wdz * hcos / 256
;
;  hsin and hcos are the SAME for the whole frame. And wdx - how far east
;  of the eye a node is - depends on its COLUMN only: the ground is a
;  grid, 50 columns by 50 rows, so there are only 50 different wdx in the
;  frame and 50 different wdz. 2500 nodes, and every one of their products
;  is one of a hundred and fifty... computed 2500 times.
;
;  So compute each ONCE, into a table, at the top of the frame:
;
;      XC[a] = wdx(a) * hcos / 256      XS[a] = wdx(a) * hsin / 256
;      ZC[b] = wdz(b) * hcos / 256      ZS[b] = wdz(b) * hsin / 256
;
;  200 IMULs - and then a node is two reads and an ADD a coordinate:
;
;      rc_x = XC[a] - ZS[b]             rc_z = XS[a] + ZC[b]
;
;  The SAME numbers as before, to the unit: every term is the same product
;  and the same middle bytes, only worked out once.
;
;  THE PITCH, the same way. A node's height comes from its map byte, 0 to
;  255 - so there are only 256 different heights in the world, and HWY, a
;  table built once at the start, holds the world height of each (WORLDH's
;  IMUL, 256 times, never again). Per frame, the height above the eye times
;  pcos and times psin: 512 IMULs into YP and YS. And the depth rc_z is
;  XS[a] + ZC[b], so its products with the pitch are tables by a and by b:
;
;      z' = XSP[a] + ZCP[b] + YS[h]     (XSP = XS * pcos / 256, ...)
;      y' = YP[h] - XSS[a] - ZCS[b]
;
;  Here the sums of the parts can differ by a unit from the part of the
;  sum: (XS + ZC) * pcos / 256 is not quite XS*pcos/256 + ZC*pcos/256,
;  each drops its own fraction. These two numbers only decide whether a
;  square is outside the picture, by planes set a shade outside the screen
;  - a unit there is never a pixel on it.
;
;  Over the frame: 912 IMULs instead of about 21500.
;
;  WHERE THE TABLES LIVE. 2336 bytes, and this .COM has about 1600 left
;  before its stack. So they get a segment of their own, the 64K above the
;  back buffer: tabseg = cs + 2000h. TERRPREP points ES at it for as long
;  as it runs and reads every table through ES:.
; ============================================================================
virtual at 0                    ; the tables' segment: names for offsets in
XC      rw TSIDE                ;  it, and nothing assembled - VIRTUAL lays
XS      rw TSIDE                ;  out addresses without bytes
ZC      rw TSIDE
ZS      rw TSIDE
XSP     rw TSIDE                ; XS * pcos / 256
XSS     rw TSIDE                ; XS * psin / 256
ZCP     rw TSIDE                ; ZC * pcos / 256
ZCS     rw TSIDE                ; ZC * psin / 256
HWY     rw 256                  ; the world height of each map byte, once
YP      rw 256                  ; (HWY - camy) * pcos / 256, each frame
YS      rw 256                  ; (HWY - camy) * psin / 256
TABEND:
end virtual

; ---- WYPREP: HWY[h] = worldh(h) << VEXAG, for every map byte, at the start --
;  In C:
;
;      void wyprep(void)
;      {
;          for (int h = 0; h < 256; h++) HWY[h] = worldh(h) << VEXAG;
;      }
WYPREP: push es                 ; keep ES
        mov  es,[tabseg]        ; ES = the tables
        xor  di,di              ; DI = h * 2: HWY's index, in bytes
.h:     mov  ax,di              ; AX = h * 2
        shr  ax,1               ; AX = h
        call WORLDH             ; AX = the world height of map byte h. It
                                ;  uses BX; DI it leaves alone
        mov  cl,VEXAG           ; CL = the exaggeration
        shl  ax,cl              ; AX <<= VEXAG
        mov  [es:HWY+di],ax     ; HWY[h] = AX
        add  di,2               ; h++
        cmp  di,512             ; 256 of them
        jb   .h
        pop  es                 ; ES back
        ret

; ---- MULROW: SI = a table, BX = the factor -> SI2 = SI * BX / 256, 50 of them
;  One loop does every per-frame table built from another: XSP from XS by
;  pcos, and so on. In: SI = the source's offset, DI = the target's, BX =
;  the factor, CX = how many. ES = the tables.
;  In C:
;
;      void mulrow(int *dst, int *src, int f, int n)
;      {
;          while (n--) *dst++ = (*src++ * (long)f) >> 8;
;      }
MULROW: mov  ax,[es:si]         ; AX = *src
        imul bx                 ; DX:AX = *src * f
        mov  al,ah              ; AX = it / 256: the middle bytes
        mov  ah,dl
        mov  [es:di],ax         ; *dst = AX
        add  si,2               ; src++
        add  di,2               ; dst++
        loop MULROW             ; n times
        ret

; ---- WDROW: the 50 offsets of one axis, turned by hcos and hsin ----------
;  In: AX = the first offset (the node 25 back from the eye), DI = the
;  table for * hcos, the one for * hsin is TSIDE words after it.
;  Each next node is 1024 further: the offset steps, no multiply.
;  In C:
;
;      void wdrow(int w, int *tc, int *ts)
;      {
;          for (int k = 0; k < TSIDE; k++, w += 1024) {
;              tc[k] = (w * (long)hcos) >> 8;
;              ts[k] = (w * (long)hsin) >> 8;
;          }
;      }
WDROW:  mov  cx,TSIDE           ; CX = 50 nodes
.k:     push ax                 ; keep w
        imul word [hcos]        ; DX:AX = w * hcos
        mov  al,ah              ; AX = w * hcos / 256
        mov  ah,dl
        mov  [es:di],ax         ; tc[k] = it
        pop  ax                 ; AX = w
        push ax                 ; and kept again
        imul word [hsin]        ; DX:AX = w * hsin
        mov  al,ah              ; AX = w * hsin / 256
        mov  ah,dl
        mov  [es:di+TSIDE*2],ax ; ts[k] = it - the next table, same place
        pop  ax                 ; AX = w
        add  ax,1024            ; w += 1024: the next node
        add  di,2               ; k++
        loop .k
        ret

; ============================================================================
;  TERRPREP - every node of the ground, turned, with its height and its
;  outcode. Lesson 0x10's, out of GAMES\OWLFLY3\SRC\TERRAIN.INC, and now
;  with no multiply per node at all: the tables of the frame first.
;  In C:
;
;      void terrprep(void)
;      {
;          camgi = (camx + BIAS) >> 10;   camgj = (camz + BIAS) >> 10;
;          wdrow((camgi - NR) * 1024 - BIAS - camx, XC, XS);   /* 100 IMUL */
;          wdrow((camgj - NR) * 1024 - BIAS - camz, ZC, ZS);   /* 100 IMUL */
;          if (pitch) {
;              mulrow(XSP, XS, pcos);  mulrow(XSS, XS, psin);  /* 100 */
;              mulrow(ZCP, ZC, pcos);  mulrow(ZCS, ZC, psin);  /* 100 */
;              for (h = 0; h < 256; h++) {                     /* 512 */
;                  YP[h] = ((HWY[h] - camy) * (long)pcos) >> 8;
;                  YS[h] = ((HWY[h] - camy) * (long)psin) >> 8;
;              }
;          }
;          for (a = 0; a < TSIDE; a++)
;            for (b = 0; b < TSIDE; b++) {
;              h = hget(camgi + a - NR, camgj + b - NR);
;              TRX[a][b] = rc_x = XC[a] - ZS[b];      /* no multiply here */
;              TRZ[a][b] = rc_z = XS[a] + ZC[b];
;              TWY[a][b] = HWY[h];   TH[a][b] = h;
;              y = HWY[h] - camy;   z = rc_z;
;              if (pitch) { z = XSP[a] + ZCP[b] + YS[h];
;                           y = YP[h] - XSS[a] - ZCS[b]; }
;              TOUT[a][b] = nodecode(z, y) & nodecode(z + psin/2, y + pcos/2);
;            }
;      }
; ============================================================================
TERRPREP:
        mov  ax,[camx]          ; AX = camx
        add  ax,BIAS            ; AX = camx + BIAS
        mov  cl,2               ; CL = 2   \  >> 10 in two goes: the 8086
        shr  ax,cl              ; AX >>= 2  > shifts by 1 or by CL, and CL
        mov  cl,8               ; CL = 8   /  cannot be 10 in one go
        shr  ax,cl              ; AX >>= 8
        mov  [camgi],ax         ; camgi = the node the eye is over
        mov  ax,[camz]          ; AX = camz
        add  ax,BIAS            ; AX = camz + BIAS
        mov  cl,2               ; CL = 2
        shr  ax,cl              ; AX >>= 2
        mov  cl,8               ; CL = 8
        shr  ax,cl              ; AX >>= 8
        mov  [camgj],ax         ; camgj = ...and the other axis

        push es                 ; keep ES: the caller's
        mov  es,[tabseg]        ; ES = the tables, until the RET

        ; ---- THE TABLES OF THIS FRAME ------------------------------------
        mov  ax,[camgi]         ; AX = camgi
        sub  ax,NR              ; AX = the first column, 25 back
        mov  cl,2               ; AX * 1024, as two shifts: CL cannot be 10
        shl  ax,cl              ; AX <<= 2
        mov  cl,8               ; CL = 8
        shl  ax,cl              ; AX <<= 8: (camgi - NR) * 1024
        sub  ax,BIAS            ; AX -= BIAS
        sub  ax,[camx]          ; AX = wdx of column 0: east of the eye
        mov  di,XC              ; DI = XC (and XS after it)
        call WDROW              ; XC[], XS[]: 100 IMULs
        mov  ax,[camgj]         ; the same for the rows
        sub  ax,NR              ; AX = the first row
        mov  cl,2
        shl  ax,cl              ; AX <<= 2
        mov  cl,8
        shl  ax,cl              ; AX = (camgj - NR) * 1024
        sub  ax,BIAS            ; AX -= BIAS
        sub  ax,[camz]          ; AX = wdz of row 0: north of the eye
        mov  di,ZC              ; DI = ZC (and ZS after it)
        call WDROW              ; ZC[], ZS[]: 100 IMULs

        cmp  word [f8p],0       ; the nose level, to the eighth?
        je   .nodes             ;   yes: no pitch tables, none needed
        mov  bx,[pcos]          ; BX = pcos
        mov  si,XS              ; XSP = XS * pcos / 256
        mov  di,XSP
        mov  cx,TSIDE
        call MULROW
        mov  si,ZC              ; ZCP = ZC * pcos / 256
        mov  di,ZCP
        mov  cx,TSIDE
        call MULROW
        mov  bx,[psin]          ; BX = psin
        mov  si,XS              ; XSS = XS * psin / 256
        mov  di,XSS
        mov  cx,TSIDE
        call MULROW
        mov  si,ZC              ; ZCS = ZC * psin / 256
        mov  di,ZCS
        mov  cx,TSIDE
        call MULROW
        xor  si,si              ; SI = h * 2, over all 256 heights
.yh:    mov  ax,[es:HWY+si]     ; AX = HWY[h]
        sub  ax,[camy]          ; AX = y = HWY[h] - camy: above the eye
        push ax                 ; keep y
        imul word [pcos]        ; DX:AX = y * pcos
        mov  al,ah              ; AX = y * pcos / 256
        mov  ah,dl
        mov  [es:YP+si],ax      ; YP[h] = it
        pop  ax                 ; AX = y
        imul word [psin]        ; DX:AX = y * psin
        mov  al,ah              ; AX = y * psin / 256
        mov  ah,dl
        mov  [es:YS+si],ax      ; YS[h] = it
        add  si,2               ; h++
        cmp  si,512             ; 256 heights
        jb   .yh

        ; ---- THE NODES: reads and adds, not one multiply -----------------
.nodes: mov  word [tsi],0       ; tsi = 0: the first slot, and it walks
        mov  word [ta],0        ; ta = 0
.al:    mov  word [tb],0        ; tb = 0
.bl:    mov  bx,[camgi]         ; BX = camgi + ta - NR: the map column
        add  bx,[ta]
        sub  bx,NR
        mov  dx,[camgj]         ; DX = camgj + tb - NR: the map row
        add  dx,[tb]
        sub  dx,NR
        mov  [gi],bx            ; gi, gj: the node, kept where the code
        mov  [gj],dx            ;  after this one has always found them
        call HGET               ; AL = h, the raw map byte, wrapped
        mov  [rawh],al          ; rawh = h

        mov  di,[ta]            ; DI = ta * 2: the column's place in a table
        shl  di,1
        mov  bp,[tb]            ; BP = tb * 2: the row's. BP, with ES: as
        shl  bp,1               ;  the override - [bp] alone would be SS:
        mov  ax,[es:XC+di]      ; AX = XC[a]
        sub  ax,[es:ZS+bp]      ; AX = rc_x = XC[a] - ZS[b]
        mov  [rc_x],ax          ; rc_x = it: NODECODE reads it there
        mov  si,[tsi]           ; SI = this node's slot
        mov  [TRX+si],ax        ; TRX[slot] = rc_x
        mov  ax,[es:XS+di]      ; AX = XS[a]
        add  ax,[es:ZC+bp]      ; AX = rc_z = XS[a] + ZC[b]
        mov  [TRZ+si],ax        ; TRZ[slot] = rc_z
        mov  [tz],ax            ; tz = z: the level eye's answer, so far

        mov  bl,[rawh]          ; BX = h * 2: the height's place in a table
        xor  bh,bh
        shl  bx,1
        mov  ax,[es:HWY+bx]     ; AX = HWY[h], the world height
        mov  [TWY+si],ax        ; TWY[slot] = it
        sub  ax,[camy]          ; AX = y: above the eye (negative: below)
        mov  [ty],ax            ; ty = y
        shr  si,1               ; SI = the slot in bytes: TH is bytes
        mov  al,[rawh]          ; AL = h
        mov  [TH+si],al         ; TH[slot] = the raw map byte
        push bx                 ; (BX is h * 2, and the pitch below wants it)
        mov  bx,[gi]            ; BX = the map column, wrapped...
        and  bx,63
        shl  bx,6               ; ...* 64
        mov  ax,[gj]            ; + the row, wrapped: HGET's own index
        and  ax,63
        add  bx,ax
        mov  al,[VSHADE+bx]     ; AL = the node's light
        mov  [TSH+si],al        ; TSH[slot] = it
        pop  bx

        cmp  word [f8p],0       ; the nose level, to the eighth?
        je   .lvl               ;   yes: z and y ARE the camera's
        mov  ax,[es:XSP+di]     ; AX = XSP[a]
        add  ax,[es:ZCP+bp]     ;    + ZCP[b]
        add  ax,[es:YS+bx]      ;    + YS[h]
        mov  [tz],ax            ; tz = z' = rc_z*pcos/256 + y*psin/256
        mov  ax,[es:YP+bx]      ; AX = YP[h]
        sub  ax,[es:XSS+di]     ;    - XSS[a]
        sub  ax,[es:ZCS+bp]     ;    - ZCS[b]
        mov  [ty],ax            ; ty = y' = y*pcos/256 - rc_z*psin/256

        ; ---- and the node's OUTCODE: TERRPREP's own, unchanged -----------
.lvl:   mov  bx,[tz]            ; BX = z'
        mov  dx,[ty]            ; DX = y'
        call NODECODE           ; AL = the ground point's five bits
        mov  [tcode],al         ; tcode = them
        mov  ax,[psin]          ; AX = psin          ---- the roof of the column
        sar  ax,1               ; AX = psin / 2: what 128 up adds to z'
        add  ax,[tz]            ; AX = z' + psin/2
        mov  bx,ax              ; BX = the roof's z'
        mov  ax,[pcos]          ; AX = pcos
        sar  ax,1               ; AX = pcos / 2: what 128 up adds to y'
        add  ax,[ty]            ; AX = y' + pcos/2
        mov  dx,ax              ; DX = the roof's y'
        call NODECODE           ; AL = the roof's five bits
        and  al,[tcode]         ; AL = the planes BOTH are outside
        mov  si,[tsi]           ; SI = the slot, in words
        shr  si,1               ; SI = in bytes: TOUT is bytes
        mov  [TOUT+si],al       ; TOUT[slot] = the five bits

        add  word [tsi],2       ; tsi += a word: the slot walks
        inc  word [tb]          ; tb++
        cmp  word [tb],TSIDE    ; tb < TSIDE ?
        jl   .bl                ;   yes: the next node along
        inc  word [ta]          ; ta++
        cmp  word [ta],TSIDE    ; ta < TSIDE ?
        jl   .al                ;   yes: the next row of nodes
        pop  es                 ; ES back
        ret                     ; return

; ---- NODECODE: BX = z', DX = y', [rc_x] = x  ->  AL = the five plane bits --
;  See the OUTCODE note in TERRPREP. A node is outside a side of the view
;  when it is further out than the screen's edge, at its distance: the
;  edge's slope is the half screen over FOCAL. 640 x 480 at 440: across
;  320/440 = 0.73, down 240/440 = 0.55 - the screen is TALLER for its
;  width than mode 13h's (100/220 = 0.45). So kx stays 3/4 with the wings
;  level, ky grows from 1/2 to 9/16; banked, the corner reaches out to
;  400/440 = 0.91, and 7/8 would cut it: 15/16 for both. Each is z' less a
;  shift of it, or plus one: no multiply.
;  In C:
;
;      int nodecode(int z, int y)
;      {
;          int c = 0;
;          if (z < NEARZ) c |= 1;
;          int kx = roll ? z - z/16 : z - z/4;
;          int ky = roll ? z - z/16 : z/2 + z/16;
;          if (x >  kx) c |= 2;   if (x < -kx) c |= 4;
;          if (y >  ky) c |= 8;   if (y < -ky) c |= 16;
;          return c;
;      }
NODECODE:
        push di                 ; keep DI: the caller's
        xor  al,al              ; AL = 0: inside all five, so far
        cmp  bx,NEARZ           ; z' < NEARZ ?
        jge  .n0                ;   no
        or   al,1               ;   yes: bit 0, behind
.n0:    mov  cx,bx              ; CX = z'
        sar  cx,1               ; CX = z'/2
        sar  cx,1               ; CX = z'/4
        cmp  word [f8r],0       ; banked, to the eighth?
        je   .kx                ;   no: z'/4
        sar  cx,1               ;   yes: z'/8...
        sar  cx,1               ;   ...z'/16
.kx:    neg  cx                 ; CX = -(z'/4) or -(z'/16)
        add  cx,bx              ; CX = kx: 3z'/4 level, 15z'/16 banked
        mov  di,[rc_x]          ; DI = x
        cmp  di,cx              ; x > kx ?
        jle  .n1                ;   no
        or   al,2               ;   yes: bit 1, off the right
.n1:    neg  cx                 ; CX = -kx
        cmp  di,cx              ; x < -kx ?
        jge  .n2                ;   no
        or   al,4               ;   yes: bit 2, off the left
.n2:    mov  cx,bx              ; CX = z'
        sar  cx,1               ; CX = z'/2...
        sar  cx,1
        sar  cx,1
        sar  cx,1               ; ...z'/16
        cmp  word [f8r],0       ; banked, to the eighth?
        je   .lv
        neg  cx                 ;   yes: CX = -z'/16
        add  cx,bx              ;   CX = 15z'/16
        jmp  .ky
.lv:    mov  di,bx              ;   no: DI = z' (x is done with)
        sar  di,1               ;   DI = z'/2
        add  cx,di              ;   CX = z'/2 + z'/16 = 9z'/16
.ky:    cmp  dx,cx              ; y' > ky ?
        jle  .n3                ;   no
        or   al,8               ;   yes: bit 3, above the top
.n3:    neg  cx                 ; CX = -ky
        cmp  dx,cx              ; y' < -ky ?
        jge  .n4                ;   no
        or   al,16              ;   yes: bit 4, below the bottom
.n4:    pop  di                 ; DI back
        ret                     ; return

; ---- BAND: COLOR from the height at node (AX = gi, BX = gj) ---------------
;  The boundaries are lesson 0x11's and the engine's - the same numbers
;  GETZONE sorts the world by. The six colours are the island's, so a
;  square here is the colour that square was on the map in stage 1.
;  In C:
;
;      void band(int gi, int gj)
;      {
;          int h = hget(gi & 63, gj & 63);      /* HGET does the & 63 itself */
;          if      (h <  88) COLOR = 1;         /* sea   */
;          else if (h < 120) COLOR = 2;         /* sand  */
;          else if (h < 168) COLOR = 3;         /* grass */
;          else if (h < 200) COLOR = 4;         /* woods */
;          else if (h < 230) COLOR = 5;         /* rock  */
;          else              COLOR = 6;         /* snow  */
;      }
;
;  The assembly keeps the answer in AH and OVERWRITES it on the way down:
;  every `mov ah,n` is "the answer so far", and the first `jb .set` that
;  fires is the `else if` that won.
BAND:   mov  dx,bx              ; DX = gj   \  HGET wants x in BX, y in DX
        mov  bx,ax              ; BX = gi   /
        call HGET               ; AL = h, 0..255; HGET does the wrapping
                                ;  ...and fall straight into the ladder

; ---- QBAND: the ladder on its own. AL = a raw map height, in. ------------
;      Split out of BAND because the FILLED ground already HAS the number
;      and must not look it up again: a square is coloured by the highest
;      of its four corners, and all four are in the cache.
;  REAL HEIGHTS NOW: a step is 6.4 m, and the sea is 0. The bands are
;  metres - the beach under 6.4 m, the plain under 154 m, the forest under
;  704 m, rock above. No snow: Da Nang never has any.
QBAND:  mov  ah,1               ; AH = 1 (sea)      - if nothing below fires
        cmp  al,1               ; h < 1: the sea
        jb   .set
        mov  ah,2               ; AH = 2 (sand)
        cmp  al,2               ; h < 2 steps: under 6.4 m, the beach
        jb   .set
        mov  ah,3               ; AH = 3 (grass)
        cmp  al,24              ; h < 24 steps: under 154 m, the plain
        jb   .set
        mov  ah,4               ; AH = 4 (woods)
        cmp  al,110             ; h < 110 steps: under 704 m, the forest
        jb   .set
        mov  ah,5               ; AH = 5 (rock)     - the else
.set:   mov  [COLOR],ah         ; COLOR = AH
        ret                     ; return

; ---- WORLDH: a map byte -> world units. The engine's bent its island's
;      bytes into hills; this one is a ruler: byte * 16 units, 6.4 m a step,
;      as TOOLS\RealMap wrote it. The sea, byte 0, is height 0.
WORLDH: shl  ax,4               ; AX *= 16: MSTEP units a step
        ret

; ============================================================================
;  TRAP0 - INT 0, and lesson 0x0F is the reason this program can be filmed.
;
;  Take NEARCLIP away and a node behind your eye reaches PROJPT with z at or
;  below nought. `idiv cx` with cx = 0 is a divide fault; `idiv cx` with a
;  quotient too big for AX is ALSO a divide fault, because on the 8086 INT 0
;  is both. DOS's own handler prints a line and takes the program away, and
;  stage 2 is a black screen and nothing to teach with.
;
;  So we take the vector. The handler throws away whatever PROJPT had pushed,
;  puts the stack back to where DRAWEDGE3D started, counts the fault, and
;  RETURNS - into GRIDC, at the instruction after the call, as though that
;  edge had simply been drawn. STI because an INT clears the flag on its way
;  in and nothing else will put it back.
;
;  Every red pixel along the top of stage 2 is one of these. That is not a
;  wrong picture - it is a machine that stopped, caught.
; ============================================================================
;  There is no C for this one, and that is worth saying: C has no way to
;  say "abandon the function that is running and continue from the caller
;  of the function that called it". The nearest is setjmp/longjmp, and this
;  is exactly what longjmp does under the hood - restore the stack pointer
;  and jump.
;
;      void trap0(void)             /* entered by the CPU, not by a call */
;      {
;          sp = savesp;             /* everything PROJPT pushed: gone      */
;          faults++;
;          enable_interrupts();     /* INT turned them off on the way in   */
;          return;                  /* ...to GRIDC, after `call DRAWEDGE3D` */
;      }
TRAP0:  mov  ax,SEL_DATA        ; AX = our data's selector
        mov  ds,ax              ; DS = AX: data is ours again, whatever the
                                ;  faulting code had it set to. SS is ours
                                ;  already. The gate pushed EIP, CS and the
                                ;  flags - twelve bytes; SAVESP drops them
        mov  sp,[savesp]        ; sp = savesp: back to the top of DRAWEDGE3D
        inc  word [faults]      ; faults++
        sti                     ; interrupts back on
        ret                     ; return - into GRIDC

; ============================================================================
;  Stage 1: the island from above, and where you are about to stand.
;  Lesson 0x11's picture, redrawn from the same map the flight reads.
; ============================================================================
;  In C:
;
;      void mapview(void)
;      {
;          memset(buf, 0, 64000);
;          for (gj = 63; gj >= 0; gj--)                /* top row = highest z: */
;              for (gi = 0; gi < 64; gi++) {           /*  north up            */
;                  band(gi, gj);
;                  int at = (ORGY + (63 - gj) * 3) * 320 + ORGX + gi * 3;
;                  for (int r = 0; r < 3; r++)         /* a 3x3 block a node   */
;                      buf[at + r*320] = buf[at + r*320 + 1]
;                                      = buf[at + r*320 + 2] = COLOR;
;              }
;          int mx = ((camx + BIAS) >> 10) & 63,  mz = ((camz + BIAS) >> 10) & 63;
;          sx0 = sx1 = ORGX + mx * 3;                  /* the mark: a line   */
;          sy0 = ORGY + (63 - mz) * 3;  sy1 = sy0 - 24; /*  eight nodes long, */
;          COLOR = 15;  line();                        /*  pointing north    */
;      }
MAPVIEW:
        mov  ax,[bufseg]        ; AX = bufseg
        mov  es,ax              ; ES = bufseg           \  memset(buf,0,64000)
        xor  di,di              ; DI = 0                 >
        xor  eax,eax            ; EAX = 0               /
        mov  cx,16000           ; CX = 16000 double words
        rep  stosd              ; while (cx--) *es:di++ = eax
        mov  word [gj],63       ; gj = 63     - the TOP row is the HIGHEST z:
.row:   mov  word [gi],0        ; gi = 0        north up, like every map printed
.col:   mov  ax,[gi]            ; AX = gi   \  band(gi, gj)
        mov  bx,[gj]            ; BX = gj   /
        call BAND               ; COLOR = the band
        mov  bx,[gi]            ; ...and lit: the band's ramp, at the node's
        shl  bx,6               ;  own light - a map in relief, the sun in
        add  bx,[gj]            ;  the north-west as on every printed one
        mov  al,[VSHADE+bx]     ; AL = the light
        mov  ah,[COLOR]
        dec  ah
        shl  ah,4               ; AH = (band - 1) * 16
        add  al,ah
        add  al,RMPBASE         ; AL = 128 + (band-1)*16 + light
        mov  [COLOR],al
        mov  ax,[gj]            ; AX = gj
        mov  bx,63              ; BX = 63
        sub  bx,ax              ; BX = 63 - gj      - rows count down from top
        mov  ax,bx              ; AX = 63 - gj
        mov  bx,320*CELLW       ; BX = 960: one node-row of the picture
        mul  bx                 ; AX = (63 - gj) * 960
        add  ax,ORGY*320        ; AX += ORGY * 320  - the map's top margin
        mov  di,ax              ; DI = the row's start
        mov  ax,[gi]            ; AX = gi
        mov  bx,CELLW           ; BX = 3
        mul  bx                 ; AX = gi * 3
        add  di,ax              ; DI += gi * 3
        add  di,ORGX            ; DI += ORGX        - now DI = at
        mov  al,[COLOR]         ; AL = COLOR
        mov  cx,CELLW           ; CX = 3 rows
.r3:    mov  [es:di],al         ; buf[at]   = COLOR  \  a 3x3 block a node,
        mov  [es:di+1],al       ; buf[at+1] = COLOR   > the way lesson 0x11
        mov  [es:di+2],al       ; buf[at+2] = COLOR  /  painted it
        add  di,320             ; at += 320  (next pixel row)
        loop .r3                ; 3 rows
        inc  word [gi]          ; gi++
        cmp  word [gi],64       ; gi < 64 ?
        jb   .col               ;   yes: next node
        dec  word [gj]          ; gj--
        jns  .row               ; gj >= 0 ? next row  (JNS: -1 sets the sign)

        ; ---- THE WHITE MARK. The bottom end is where you are standing,
        ; and it runs eight nodes toward the top of the map, which is
        ; north. So it is both "you are here" and "this is the way you
        ; will be facing" - the flight starts on heading nought, and
        ; nought is north.
        ;
        ; It is drawn straight up rather than along the heading, and that
        ; is only honest because this screen is shown ONCE, at the boot,
        ; before anything has turned. Show the map again in mid-flight and
        ; the mark would be lying to you.
        mov  ax,[camx]          ; AX = camx             ---- the mark ----
        add  ax,BIAS            ; AX = camx + BIAS
        mov  cl,2               ; CL = 2   (shift count)
        shr  ax,cl              ; AX >>= 2   \  >> 10
        mov  cl,8               ;             >
        shr  ax,cl              ; AX >>= 8   /
        and  ax,63              ; AX &= 63          - mx, the node's column
        mov  bx,CELLW           ; BX = 3
        mul  bx                 ; AX = mx * 3
        add  ax,ORGX            ; AX = ORGX + mx * 3
        mov  [sx0],ax           ; sx0 = AX   \  a vertical line
        mov  [sx1],ax           ; sx1 = AX   /
        mov  ax,[camz]          ; AX = camz
        add  ax,BIAS            ; AX = camz + BIAS
        mov  cl,2               ; CL = 2
        shr  ax,cl              ; AX >>= 2
        mov  cl,8               ; CL = 8
        shr  ax,cl              ; AX >>= 8
        and  ax,63              ; AX &= 63          - mz, the node's row
        mov  bx,63              ; BX = 63
        sub  bx,ax              ; BX = 63 - mz
        mov  ax,bx              ; AX = 63 - mz
        mov  bx,CELLW           ; BX = 3
        mul  bx                 ; AX = (63 - mz) * 3
        add  ax,ORGY            ; AX = ORGY + (63 - mz) * 3
        mov  [sy0],ax           ; sy0 = AX          - where you stand
        sub  ax,8*CELLW         ; AX -= 24
        mov  [sy1],ax           ; sy1 = sy0 - 24    - eight nodes north
        mov  byte [COLOR],15    ; COLOR = 15, white
        call LINE               ; line()
        ret                     ; return

; ---- SHOW: the map, drawn on the glass, onto the screen ----------------------
;  The map is the glass's: MAPVIEW drew it, 320 x 200, black where there is
;  no map - and black is nought, see-through. So the world under it is
;  cleared to nought too, and the map shows on black, twice the size.
;  In C:  memset(world, 0, 640*480);  compose();  wait_retrace();  blit();
SHOW:   push es
        mov  ax,SEL_WB
        mov  es,ax              ; ES = the world
        xor  edi,edi            ; EDI = 0
        xor  eax,eax            ; EAX = 0: black
        mov  ecx,SCRW*SCRH/4    ; ECX = 76800 double words
        rep  stosd
        xor  edi,edi            ; the top half nought again
        pop  es
        call COMPOSE            ; the map onto it
        call WAITVR             ; wait_retrace()
        call BLIT               ; into the card
        ret                     ; return

; ---- WAITVR: wait for the beam to fly home --------------------------------
;  Port 3DAh, bit 3: the VERTICAL RETRACE. Wait OUT any retrace already
;  running, then wait for the next one to begin - a whole frame, every time.
;  In C:
;
;      void wait_retrace(void)
;      {
;          while ( inp(0x3DA) & 8) ;     /* wait OUT any retrace running */
;          while (!(inp(0x3DA) & 8)) ;   /* wait for the next to begin   */
;      }
WAITVR: push ax                 ; keep AX and DX for the caller
        push dx                 ; keep DX
        mov  dx,3DAh            ; DX = 3DAh, the VGA status port
.o:     in   al,dx              ; AL = inp(0x3DA)
        test al,8               ; bit 3 = the beam is in vertical retrace
        jnz  .o                 ; while (retrace) ;   - wait it out
.i:     in   al,dx              ; AL = inp(0x3DA)
        test al,8               ; bit 3 again
        jz   .i                 ; while (!retrace) ;  - wait for the next
        pop  dx                 ; DX back
        pop  ax                 ; AX back
        ret                     ; return

; ---- SETPAL: the island's six colours, written into the VGA DAC -----------
;  Port 3C8h takes the colour NUMBER to start at, then 3C9h takes red,
;  green and blue - 0..63 each, and the index steps on by itself after
;  every third write. Lesson 0x11's ramp, unchanged, so a square in the
;  air is the colour it was on the map.
;  In C:
;
;      void setpal(void)
;      {
;          outp(0x3C8, 1);                        /* start at colour 1   */
;          for (int i = 0; i < 6 * 3; i++)
;              outp(0x3C9, PAL[i]);               /* r, g, b, r, g, b... */
;      }
SETPAL: mov  dx,3C8h            ; DX = 3C8h, the DAC index port. SI = the
                                ;  table: runs of [first, count, r g b ...]
.rec:   lodsb                   ; AL = the first colour of this run
        mov  bl,al              ; BL = it
        lodsb                   ; AL = how many colours in the run
        or   al,al              ; nought?
        jz   .done              ;   the end of the table
        mov  cl,al              ; CL = count
        xor  ch,ch              ; CX = count
        mov  ax,cx              ; AX = count
        add  cx,cx              ; CX = count*2
        add  cx,ax              ; CX = count*3: an r, a g and a b each
        mov  al,bl              ; AL = the first colour
        out  dx,al              ; outp(0x3C8, first): where writing starts
        inc  dx                 ; DX = 3C9h, the data port
.p:     lodsb                   ; AL = *si++
        out  dx,al              ; outp(0x3C9, AL) - the index steps on by
        loop .p                 ;  itself after every third write
        dec  dx                 ; DX = 3C8h again, for the next run
        jmp  .rec               ; the next run
.done:  ret                     ; return

; ============================================================================
;  DAYNIGHT - load the palette the clock says, day or night.
;
;  THIS IS THE WHOLE NIGHT. Nothing on the screen is redrawn to make it:
;  every pixel keeps its number, and the DAC - the chip between the frame
;  buffer and the monitor - is told that the numbers mean different
;  colours now. Colour 35 is dark glass by day and a lit room by night; the
;  frame buffer never finds out. Sixty-odd bytes down two ports, and the
;  whole world changes in one retrace. The game does exactly this, on N,
;  with a bank per card.
; ============================================================================
DAYNIGHT:
        mov  si,PALDAY          ; SI = the day bank
        cmp  byte [night],0     ; night?
        je   .s                 ;   no
        mov  si,PALNIGHT        ;   yes: SI = the night bank
.s:     call SETPAL             ; setpal(si)
                                ; ...and the ramps of light, 128 to 207

; ---- RAMPS: five bands, sixteen lights each, worked out, not typed -------
;  In C:   for (b = 0; b < 5; b++) for (k = 0; k < 16; k++)
;              dac(128 + b*16 + k, base[b] * (k + 4) / 19);
RAMPS:  mov  si,RAMPDAY         ; SI = the day's lit colours
        cmp  byte [night],0
        je   .r
        mov  si,RAMPNGT         ; ...or the night's
.r:     mov  dx,3C8h
        mov  al,RMPBASE         ; from colour 128 on
        out  dx,al
        inc  dx                 ; DX = 3C9h: the colours follow, three bytes each
        mov  word [tsum],5      ; five bands
.b:     xor  bx,bx              ; BX = k, 0..15
.k:     xor  di,di              ; DI = r, g, b: 0, 1, 2
.c:     push si                 ; (16-bit addresses have no [SI+DI])
        add  si,di
        mov  al,[si]            ; AL = the lit colour's part
        pop  si
        xor  ah,ah
        lea  cx,[bx+4]          ; CL = k + 4
        mul  cl                 ; AX = part * (k+4): a byte MUL, DX untouched -
                                ;  DX is the DAC's port
        mov  cl,19
        div  cl                 ; AL = part * (k+4) / 19
        out  dx,al
        inc  di
        cmp  di,3
        jb   .c
        inc  bx
        cmp  bx,16
        jb   .k
        add  si,3               ; the next band
        dec  word [tsum]
        jnz  .b
        jmp  HANGPAL            ; and the hangar's paints

; ---- THE PALETTE IS IN TWO HALVES, EIGHT APART, AND NOW IN TWO BANKS ---
;  1 to 6 are the ground and 9 to 14 are the same six a fifth darker, so
;  a fold is colour + 8 - one ADD. A fifth and not a half: a seam is there
;  to show where one square meets the next, and it should be the square's
;  own colour, only just darker - not a black net thrown over the island. The houses follow the same rule at 32:
;  32 to 36 are the walls, the roof and two windows, 40 to 42 the folds.
;  Colour 15 is left alone on purpose: it is the BIOS white the frame
;  counter is written in, day or night.
;
;  Each bank is a list of RUNS - first colour, how many, then r g b for
;  each - ending with a run of nought. Two runs a bank.
; (PALDAY lives with the data, at the top of the game segment: under 64K)

; (PALNIGHT lives with the data, at the top of the game segment: under 64K)

; ============================================================================
;  THE TRAFFIC - lesson 1E's hangar, in the sky. GAMES\OWLFLY3\SRC\PLANES.INC
;  in four parts, each cut down to what this lesson shows:
;
;      PLANESINIT   five aeroplanes round you, one of each type
;      PLANESUPD    one tick of each: its manoeuvre, at the type's speed
;      PLANESDRAW   each one as the hangar drew it - turned, sorted, filled
;      CAMSET       F4: the eye leaves the cockpit and circles one of them
;
;  AN AEROPLANE IN THE SKY IS FIVE NUMBERS: where it is - x, y, z - which
;  way it is going, and what it is. The two tables of lesson 1E say what
;  it looks like; these five say where to draw that. Everything else is
;  the hangar again, with one change: the stand was 300 in front of a
;  still eye, and now the aeroplane is wherever it is, and the eye too.
; ============================================================================

; ---- PLANESINIT: five aeroplanes round the new one, one of each type -------
;  Where each starts is a table, measured from you: east, up, north. North
;  is the way you face at the start, so all five are in front of you.
;  In C:
;      for (i = 0; i < 5; i++) {
;          pax[i] = camx + SPAX[i];  pay[i] = camy + SPAY[i];
;          paz[i] = camz + SPAZ[i];  pah[i] = SPAH[i];
;      }
PLANESINIT:
        xor  si,si              ; SI = the slot, 2 bytes each
.i:     mov  ax,[camx]          ; AX = where you are, east
        add  ax,[SPAX+si]       ; AX += the slot's start, east of you
        mov  [pax+si],ax        ; pax[i] = it
        mov  ax,[camy]          ; AX = your height
        add  ax,[SPAY+si]       ; AX += the slot's start, above you
        mov  [pay+si],ax        ; pay[i] = it
        mov  ax,[camz]          ; AX = where you are, north
        add  ax,[SPAZ+si]       ; AX += the slot's start, ahead of you
        mov  [paz+si],ax        ; paz[i] = it
        mov  ax,[SPAH+si]       ; AX = the slot's heading
        mov  [pah+si],ax        ; pah[i] = it
        add  si,2               ; the next slot
        cmp  si,NPLANE*2        ; all five?
        jb   .i
        call GUNINIT            ; full belt, whole hull, no wrecks
        mov  byte [cammode],0   ; and the eye in the cockpit
        ret
; (SPAX lives with the data, at the top of the game segment: under 64K)
; (SPAY lives with the data, at the top of the game segment: under 64K)
; (SPAZ lives with the data, at the top of the game segment: under 64K)
; (SPAH lives with the data, at the top of the game segment: under 64K)
; (SPEEDS lives with the data, at the top of the game segment: under 64K)

; ---- PLANESUPD: one tick of the traffic -------------------------------------
;  MANEUVER says what each one is doing - straight on, a turn, a climb - and
;  a turn is one step of heading every second, fourth or eighth tick. Then
;  each goes forward at its speed, split by its heading into east and north:
;  STEPXZ's sine and cosine, again. One that strays too far comes back in
;  front of you - the game's leash.
;  In C:
;      ptick++;
;      for each i: maneuver(i);
;                  if (!pursue[i] && pdir[i] && !(ptick & pmsk[i]))
;                      pah[i] = (pah[i] + pdir[i]) & 255;
;                  bankupd(i);  pitchupd(i);
;      for each i: pax[i] += sin(pah[i]) * SPEEDS[i] / 256;
;                  paz[i] += cos(pah[i]) * SPEEDS[i] / 256;
;                  if (far(i)) respawn(i);
PLANESUPD:
        inc  word [ptick]       ; ptick++: the traffic's own clock
        xor  si,si              ; SI = the slot
.p:     mov  bx,si
        shr  bx,1               ; BX = the slot, a byte each
        cmp  byte [pst+bx],0    ; a wreck?
        je   .alive
        jmp  .nx                ;   a wreck does not fly
.alive: call MANEUVER           ; what it is doing: straight, a turn, a climb
        mov  bx,si
        shr  bx,1               ; BX = the slot again (MANEUVER used it)
        cmp  byte [pursue+bx],0 ; chasing you? AIM turns it, not MANEUVER
        jne  .mv
        mov  al,[pdir+bx]       ; AL = its turn: 1, -1 or 0
        or   al,al              ; straight?
        jz   .mv                ;   then no step
        mov  cl,byte [ptick]    ; CL = the clock's low byte
        test cl,[pmsk+bx]       ; this turn's tick? (ptick & mask) == 0
        jnz  .mv                ;   no: on as it was
        movsx ax,al             ; AX = the step, signed: 1 or -1
        add  ax,[pah+si]        ; AX = the heading + it
        and  ax,255             ; AX &= 255: a byte is the whole circle
        mov  [pah+si],ax        ; pah[i] = it
.mv:    call BANKUPD            ; how hard it turns, in its wings
        call PITCHUPD           ; how steep it climbs, and the climb itself
        mov  ax,[pah+si]        ; AX = the heading
        push si                 ; (SINQ clobbers SI)
        call SINQ               ; AX = sin(heading)*256
        pop  si
        imul word [SPEEDS+si]   ; DX:AX = sin*256*speed
        mov  al,ah              ; AX = /256: the middle two bytes of the
        mov  ah,dl              ;  product - ROTXZ's trick
        add  [pax+si],ax        ; pax[i] += it: east
        mov  ax,[pah+si]        ; AX = the heading
        add  ax,64              ; a quarter on: the cosine
        push si
        call SINQ               ; AX = cos(heading)*256
        pop  si
        imul word [SPEEDS+si]   ; DX:AX = cos*256*speed
        mov  al,ah              ; AX = /256
        mov  ah,dl
        add  [paz+si],ax        ; paz[i] += it: north
        add  word [pax+si],WINDX    ; THE AIR CARRIES THEM TOO, as it carries
        add  word [paz+si],WINDZ    ;  you above WINDH. Without it a target
                                    ;  dead ahead slides off sideways
        mov  ax,[pax+si]        ; ---- the leash: too far east or west? ----
        sub  ax,[camx]          ; AX = how far east of you
        jns  .l1
        neg  ax                 ; AX = |it|
.l1:    cmp  ax,LEASH           ; past the leash?
        ja   .far
        mov  ax,[paz+si]        ; ...or too far north or south?
        sub  ax,[camz]          ; AX = how far north of you
        jns  .l2
        neg  ax                 ; AX = |it|
.l2:    cmp  ax,LEASH
        jbe  .nx
.far:   call RESPAWN            ; back in front of you
.nx:    add  si,2               ; the next slot
        cmp  si,NPLANE*2
        jb   .p
        ret

; ---- BANKUPD: slot SI's wings follow its turn ------------------------------
;  An aeroplane does not turn by swinging its nose: it banks, and the lift,
;  leaning with the wings, pulls it round. So the bank is read off the turn.
;  The heading's change since the last tick is -1, 0 or +1 (anything bigger
;  is a respawn, not a turn: it counts as none).
;
;  ONE TICK SAYS TOO LITTLE. A standard turn is a step every FOURTH tick:
;  read tick by tick, it is a kick and three ticks of nothing, and wings
;  that follow kicks rock - the first version rocked 15 degrees, four times
;  a second. So the turn is counted over a WINDOW of the last eight ticks:
;  eight is a multiple of eight, four and two, so a gentle turn always has
;  exactly one step in it, a standard two and a hard one (and the chasing
;  fighter) four - a number that stands still. Two bytes a slot remember
;  the window, a bit a tick: prm the steps right, plm the steps left; the
;  bit shifted out at the top is the tick that leaves it, and psum keeps
;  the count.
;
;  The window's count times BANKK is where the wings should be; they go an
;  eighth of the way there every tick - in and out in about a second. Two
;  steps in eight ticks is 2 * 344 = 688 sixteenths, 43 of 256: sixty
;  degrees; one step thirty. Honestly a standard turn would want 61 to 71:
;  a circle of 56 seconds at 160 to 250 m/s, tan(bank) = v w / g; the
;  picture gives them all sixty. Four steps stop at BANKMAX, and when the
;  chasing fighter
;  wavers left, right, left on your tail the count stays near nought: its
;  wings stay level.
;  In C:
;      d = (signed char)(pah[i] - plh[i]);  plh[i] = pah[i];
;      if (d > 1 || d < -1) d = 0;
;      psum[i] -= (prm[i] >> 7) - (plm[i] >> 7);      /* a tick leaves */
;      prm[i] = prm[i] << 1 | (d == 1);
;      plm[i] = plm[i] << 1 | (d == -1);
;      psum[i] += d;                                  /* a tick comes */
;      target = clamp(psum[i] * BANKK, -BANKMAX, BANKMAX);
;      prol[i] += (target - prol[i]) >> 3;
BANKK   = 344                   ; sixteenths of a step of bank, per step
                                ;  turned in the eight ticks
BANKMAX = 53*16                 ; 75 degrees, in sixteenths
BANKUPD:
        mov  ax,[pah+si]        ; AX = the heading
        mov  dx,ax              ; DX = it, to keep
        sub  ax,[plh+si]        ; AX = heading - last tick's heading
        mov  [plh+si],dx        ; plh[i] = the heading
        cbw                     ; AX = the byte's difference, signed: the
                                ;  circle wraps at 256, so 0 - 255 is +1
        mov  bx,si
        shr  bx,1               ; BX = the slot, a byte each
        test byte [prm+bx],80h  ; ---- the tick eight ago leaves the window:
        jz   .r0                ;  a step right then?
        dec  word [psum+si]     ;   psum -= 1
.r0:    test byte [plm+bx],80h  ;  a step left then?
        jz   .l0
        inc  word [psum+si]     ;   psum += 1
.l0:    shl  byte [prm+bx],1    ; both windows one tick on: *2, the top bit
        shl  byte [plm+bx],1    ;  gone, the bottom one free for this tick
        cmp  ax,1               ; ---- this tick comes in: a step right?
        jne  .nl
        or   byte [prm+bx],1    ;   its bit...
        inc  word [psum+si]     ;   ...and psum += 1
        jmp  .tg
.nl:    cmp  ax,-1              ; a step left?
        jne  .tg
        or   byte [plm+bx],1
        dec  word [psum+si]     ;   psum -= 1
.tg:    mov  ax,[psum+si]       ; AX = the steps in eight ticks: -8..8
        mov  cx,BANKK
        imul cx                 ; AX = * 344: the bank it asks for, in
                                ;  sixteenths - 2752 at most, a word
        cmp  ax,BANKMAX         ; no steeper than BANKMAX either way
        jle  .c2
        mov  ax,BANKMAX
.c2:    cmp  ax,-BANKMAX
        jge  .c3
        mov  ax,-BANKMAX
.c3:    sub  ax,[prol+si]       ; AX = where the wings should be - where
                                ;  they are
        sar  ax,3               ; /8, the sign kept: an eighth of the way
        add  [prol+si],ax       ; prol[i] += it
        ret

; ---- MANEUVER: what slot SI is doing, and the next thing when that is done --
;  A circle for ever is a merry-go-round, not an aeroplane. So each one has
;  a programme it makes up as it goes: a manoeuvre, for so many ticks, and
;  then another. One random byte r picks it:
;
;      r & 7       the turn: 0-2 straight on, 3-4 gentle (a step every
;                  eighth tick, 30 degrees of bank), 5-6 standard (every
;                  fourth, 60), 7 hard (every second, 75)
;      r & 8       which way: right or left
;      r & 30h     10h a climb, 20h a descent, else level - 11 degrees
;
;  and a second byte how long: 3.5 to 17.5 seconds. Two rules keep it in
;  the pilot's sky: more than HIGHY above you it comes down, less than
;  LOWY it goes up; and further than HOMED east or north, flying more than
;  45 degrees away from you, it turns back hard - for two seconds, then it
;  looks again. One that is chasing you is AIM's: only its pitch is set
;  here, to come to your height (the drill's bomber just flies level).
;  RND16's HIGH byte, never the low: the low bits of an LCG go round in a
;  few draws - E_TERR.INC tells the day an island learned that.
;  In C:
;      if (pursue[i]) {
;          dy = camy - pay[i];
;          ptp[i] = i ? 0 : dy > 80 ? PITCHT : dy < -80 ? -PITCHT : 0;
;          return;
;      }
;      if (--ptim[i] > 0) return;
;      r = rnd16() >> 8;
;      pmsk[i] = MKMASK[r & 7];
;      pdir[i] = !pmsk[i] ? 0 : (r & 8) ? -1 : 1;
;      ptp[i] = (r & 0x30) == 0x10 ? PITCHT : (r & 0x30) == 0x20 ? -PITCHT : 0;
;      if (pay[i] - camy > HIGHY) ptp[i] = -PITCHT;
;      if (pay[i] - camy < LOWY)  ptp[i] = PITCHT;
;      ptim[i] = MANMIN + (rnd16() >> 8);
;      dx = camx - pax[i];  dz = camz - paz[i];
;      if (abs(dx) > HOMED || abs(dz) > HOMED) {
;          ahead = sin(h)*dx + cos(h)*dz;  side = sin(h)*dz - cos(h)*dx;
;          if (ahead <= abs(side)) {                  /* not towards you */
;              pmsk[i] = 1;  pdir[i] = side < 0 ? 1 : -1;  ptim[i] = 36;
;          }
;      }
PITCHT  = 8*16                  ; 11 degrees of climb, in sixteenths of a step
MANMIN  = 64                    ; the shortest manoeuvre: 3.5 seconds
HIGHY   = 700                   ; more than this above you: it comes down
LOWY    = 60                    ; less than this above you: it goes up
HOMED   = 4000                  ; further than this east or north: back to you
MANEUVER:
        pushad                  ; EVERY register back as it was: the sums
        call .go                ;  below fill EDI and ECX to the top, and
        popad                   ;  code elsewhere takes the top halves for
        ret                     ;  nought - the first try hung the game
.go:    mov  bx,si
        shr  bx,1               ; BX = the slot, a byte each
        cmp  byte [pursue+bx],0 ; chasing you, or the drill's target?
        je   .own               ;   no: its own programme
        xor  cx,cx              ; CX = the pitch it wants: level...
        or   si,si              ; ...unless it is the fighter
        jnz  .pt
        mov  ax,[camy]          ; AX = your height
        sub  ax,[pay+si]        ; AX -= its: how far above it you are
        cmp  ax,80              ; well above it?
        jle  .pd
        mov  cx,PITCHT          ;   it climbs to you
.pd:    cmp  ax,-80             ; well below it?
        jge  .pt
        mov  cx,-PITCHT         ;   it dives to you
.pt:    mov  [ptp+si],cx        ; ptp[i] = it
        ret
.own:   dec  word [ptim+si]     ; ptim[i]--: still at it?
        jg   .r                 ;   yes: nothing to decide
        call RND16              ; AX = a random word...
        mov  al,ah              ; ...its HIGH byte
        mov  ah,0               ; AX = r, 0..255
        mov  di,ax              ; DI = r, kept
        and  ax,7               ; AX = r & 7: the kind of turn
        mov  bx,ax              ; BX = it
        mov  cl,[MKMASK+bx]     ; CL = its mask: 0 is straight on
        mov  bx,si
        shr  bx,1               ; BX = the slot
        mov  [pmsk+bx],cl       ; pmsk[i] = it
        mov  al,0               ; AL = the turn: none...
        or   cl,cl              ; straight on?
        jz   .dr
        mov  al,1               ; ...or right...
        test di,8               ; r & 8?
        jz   .dr
        mov  al,-1              ; ...or left
.dr:    mov  [pdir+bx],al       ; pdir[i] = it
        mov  ax,di              ; AX = r
        and  ax,30h             ; AX = r & 30h: up, down or level
        xor  cx,cx              ; CX = level...
        cmp  ax,10h
        jne  .dn
        mov  cx,PITCHT          ; ...a climb...
.dn:    cmp  ax,20h
        jne  .pc
        mov  cx,-PITCHT         ; ...or a descent
.pc:    mov  ax,[pay+si]        ; ---- but in the pilot's sky ----
        sub  ax,[camy]          ; AX = how far above you it is
        cmp  ax,HIGHY           ; too high?
        jle  .lo
        mov  cx,-PITCHT         ;   down
.lo:    cmp  ax,LOWY            ; too low?
        jge  .st
        mov  cx,PITCHT          ;   up
.st:    mov  [ptp+si],cx        ; ptp[i] = it
        call RND16              ; AX = another random word: how long
        mov  al,ah              ; AL = its high byte
        mov  ah,0               ; AX = 0..255
        add  ax,MANMIN          ; AX += 64: 64..319 ticks
        mov  [ptim+si],ax       ; ptim[i] = it
        mov  ax,[camx]          ; ---- too far, and going away? ----
        sub  ax,[pax+si]        ; AX = camx - pax[i]: you, east of it
        mov  [adx],ax           ; dx = it
        mov  ax,[camz]
        sub  ax,[paz+si]        ; AX = camz - paz[i]: you, north of it
        mov  [adz],ax           ; dz = it
        call ABS                ; AX = |dz|
        cmp  ax,HOMED           ; far north or south?
        ja   .far
        mov  ax,[adx]
        call ABS                ; AX = |dx|
        cmp  ax,HOMED           ; far east or west?
        jbe  .r                 ;   neither: the programme stands
.far:   mov  ax,[pah+si]        ; AX = its heading
        push si                 ; (SINQ clobbers SI)
        call SINQ               ; AX = sin(h)*256
        pop  si
        movsx edi,ax            ; EDI = sin
        mov  ax,[pah+si]
        add  ax,64              ; a quarter on
        push si
        call SINQ               ; AX = cos(h)*256
        pop  si
        movsx ecx,ax            ; ECX = cos
        movsx eax,word [adx]    ; EAX = dx
        imul eax,edi            ; EAX = sin*dx
        movsx edx,word [adz]    ; EDX = dz
        imul edx,ecx            ; EDX = cos*dz
        add  edx,eax            ; EDX = ahead: how far you are in front of it
        movsx eax,word [adz]    ; EAX = dz
        imul eax,edi            ; EAX = sin*dz
        movsx edi,word [adx]    ; EDI = dx
        imul edi,ecx            ; EDI = cos*dx
        sub  eax,edi            ; EAX = side: below nought, you are on its right
        mov  ecx,eax            ; ECX = side, kept for its sign
        or   eax,eax
        jns  .ab
        neg  eax                ; EAX = |side|
.ab:    cmp  edx,eax            ; ahead > |side|: within 45 degrees of you?
        jg   .r                 ;   then it is coming back already
        mov  bx,si
        shr  bx,1               ; BX = the slot
        mov  byte [pmsk+bx],1   ; a hard turn...
        mov  byte [pdir+bx],1   ; ...right...
        or   ecx,ecx            ; you on its right?
        js   .hm
        mov  byte [pdir+bx],-1  ; ...or left
.hm:    mov  word [ptim+si],36  ; ptim[i] = 36: two seconds, then look again
.r:     ret

; ---- PITCHUPD: slot SI's nose follows the pitch it wants; and it climbs ----
;  The nose goes an eighth of the way to ptp a tick - the bank's own rule,
;  so it eases in and out in a second. The climb is its speed times the
;  sine of the pitch. Its speed along the ground should lose cos(pitch) of
;  itself: at 11 degrees that is two per cent, and it is left out.
;  ROUNDED, not cut: SAR cuts down, so -3 sixteenths cut is -1 step - an
;  aeroplane meant to be level would sink 18 units a second for ever.
;  In C:
;      ppit[i] += (ptp[i] - ppit[i]) >> 3;
;      p = (ppit[i] + 8) >> 4;                       /* steps, rounded */
;      if (p) pay[i] += sin(p) * SPEEDS[i] / 256;
PITCHUPD:
        mov  ax,[ptp+si]        ; AX = the pitch it wants...
        sub  ax,[ppit+si]       ; ...- the pitch it has
        sar  ax,3               ; /8, the sign kept
        add  [ppit+si],ax       ; ppit[i] += it
        mov  ax,[ppit+si]       ; AX = the pitch, sixteenths
        add  ax,8               ; + a half...
        sar  ax,4               ; ...AX = in steps, rounded
        or   ax,ax              ; level?
        jz   .r                 ;   then no climb
        push si                 ; (SINQ clobbers SI)
        call SINQ               ; AX = sin(pitch)*256
        pop  si
        imul word [SPEEDS+si]   ; DX:AX = sin*256*speed
        mov  al,ah              ; AX = /256: the middle two bytes
        mov  ah,dl
        add  [pay+si],ax        ; pay[i] += it: up, or down
.r:     ret

; ---- RESPAWN: slot SI comes back 3000 in front of you, flying at you -------
;  hsin and hcos are where you are looking, times 256: times 12 is 3072
;  ahead. RND16 scatters it a little, so five strays do not come back in one
;  place. A locked one that is put back is a different aeroplane: the lock
;  lets it go, as the game's does.
RESPAWN:
        mov  ax,si              ; AX = the slot, in words...
        shr  ax,1               ; ...AX = the slot
        cmp  al,[lockt]          ; the locked one?
        jne  .mt
        mov  byte [lockt],NOLOCK ;   let go
.mt:    xor  bx,bx              ; and a missile flying at it flies straight:
.mt1:   cmp  [mtgt+bx],al       ;  what comes back is another aeroplane
        jne  .mt2
        mov  byte [mtgt+bx],NOLOCK
.mt2:   inc  bx
        cmp  bx,NMSL
        jb   .mt1
.rnd:   call RND16              ; AX = a random word
        and  ax,2047            ; AX = 0..2047
        sub  ax,1024            ; AX = -1024..1023: the scatter
        mov  bx,ax              ; BX = it
        mov  ax,[hsin]          ; AX = sin(where you look)*256
        mov  cx,12              ; CX = 12
        imul cx                 ; AX = *12: 3072 ahead, east part
        add  ax,bx              ; AX += the scatter
        add  ax,[camx]          ; AX += where you are
        mov  [pax+si],ax        ; pax[i] = it
        mov  ax,[hcos]          ; AX = cos(where you look)*256
        imul cx                 ; AX = *12: north part (CX is still 12)
        add  ax,bx              ; AX += the scatter
        add  ax,[camz]          ; AX += where you are
        mov  [paz+si],ax        ; paz[i] = it
        and  bx,255             ; BX = 0..255
        mov  ax,[camy]          ; AX = your height
        add  ax,bx              ; AX += 0..255: a little above you
        mov  [pay+si],ax        ; pay[i] = it
        mov  ax,[heading]       ; AX = where you look
        add  ax,128             ; AX += half a circle: towards you
        and  ax,255
        mov  [pah+si],ax        ; pah[i] = it
        ret

; ---- PLANESDRAW: every aeroplane, after the ground --------------------------
;  After the ground on purpose: they are in the sky, so painting them over
;  the land is the painter's order we want. The game does the same, and the
;  same thing goes wrong with it: one behind a hill is drawn on the hill.
;
;  FOR EACH ONE, THE HANGAR WITH TWO CHANGES:
;
;      the stand   is where it is: the eye's turn (ROTXZ, the ground's own)
;                  takes (x - camx, z - camz) into the eye's space, and its
;                  height is y - camy
;      the spin    is its heading MINUS yours: an aeroplane flying the way
;                  you look shows you its tail, whatever both headings are
;
;  The pitch and the bank are not here at all. FACEFILL pitches every face
;  (PITCH4) and PROJPT banks every corner - the aeroplanes are tilted with
;  the world for nothing.
;  In C:
;      for (i = 0; i < (cammode ? 6 : 5); i++) {
;          rotxz(pax[i] - camx, paz[i] - camz);     /* -> rc_x, rc_z */
;          if (rc_z < -100 || rc_z >= 12500) continue;
;          pdx = rc_x;  pdy = pay[i] - camy;  pdz = rc_z;
;          yaw = pah[i] - heading;  modeldraw(type(i));  marker();
;      }
PLANESDRAW:
        mov  ax,NPLANE*2        ; five slots...
        cmp  byte [cammode],0   ; ...unless the eye is outside:
        je   .n
        mov  ax,(NPLANE+1)*2    ;  then our own aeroplane is the sixth
.n:     mov  [plim],ax          ; plim = how many bytes of slots
        mov  word [pidx],0      ; pidx = the slot
.pd:    mov  si,[pidx]          ; SI = it
        mov  bx,si
        shr  bx,1
        cmp  byte [pst+bx],0    ; a wreck? WRKDRAW draws that
        je   .alv
        jmp  .skip
.alv:
        mov  ax,[pax+si]        ; AX = its x
        sub  ax,[camx]          ; AX -= yours: east of the eye
        mov  [wdx],ax           ; wdx = it
        jns  .q1
        neg  ax                 ; AX = |it|
.q1:    cmp  ax,13000           ; out of sight east or west?
        jae  .skip
        mov  ax,[paz+si]        ; AX = its z
        sub  ax,[camz]          ; AX -= yours: north of the eye
        mov  [wdz],ax           ; wdz = it
        jns  .q2
        neg  ax
.q2:    cmp  ax,13000           ; out of sight north or south?
        jae  .skip
        call ROTXZ              ; rc_x, rc_z = it, in the eye's space
        mov  ax,[rc_z]          ; AX = how far in front
        cmp  ax,-100            ; behind you?
        jl   .skip
        cmp  ax,12500           ; past the end of the world you can see?
        jge  .skip
        mov  [pdz],ax           ; pdz = in front
        mov  ax,[rc_x]
        mov  [pdx],ax           ; pdx = right
        mov  si,[pidx]
        mov  ax,[pay+si]        ; AX = its height
        sub  ax,[camy]          ; AX -= yours
        mov  [pdy],ax           ; pdy = above
        mov  bx,si              ; BX = the slot, which IS the type...
        cmp  bx,NPLANE*2        ; ...except our own, the sixth:
        jb   .ty
        xor  bx,bx              ;  a fighter
.ty:    mov  ax,[MVTAB+bx]      ; the type's two tables, as SETM in 1E
        mov  [mvb],ax
        mov  ax,[MVNTAB+bx]
        mov  [mvn],ax
        mov  ax,[MFTAB+bx]
        mov  [mfb],ax
        mov  ax,[NFCTAB+bx]
        mov  [nfc],ax
        mov  ax,[pah+si]        ; AX = its heading
        sub  ax,[heading]       ; AX -= yours: how it is turned to the eye
        and  ax,255
        mov  [myaw],ax          ; myaw = it
        call SINQ               ; AX = sin(myaw)*256
        mov  [msin],ax
        mov  ax,[myaw]
        add  ax,64              ; a quarter on
        call SINQ               ; AX = cos(myaw)*256
        mov  [mcos],ax
        ; ---- THE HANGAR'S AEROPLANE, if its OBJ was read: PLANEG.INC ----
        cmp  byte [HangOn],0    ; the host found the files?
        je   .old
        movzx ebx,word [pidx]
        shr  ebx,1              ; EBX = the slot...
        cmp  ebx,NPLANE
        jb   .ht
        xor  ebx,ebx            ; ...and our own, the sixth, is a fighter
.ht:    cmp  byte [HOK+ebx],0   ; this type's OBJ read and good?
        je   .old               ;   no: lesson 1E's table
        movsx eax,word [wdx]
        mov  [HPX],eax          ; HPX = east of the eye...
        movsx eax,word [pdy]
        mov  [HPY],eax          ; ...above it...
        movsx eax,word [wdz]
        mov  [HPZ],eax          ; ...north of it
        mov  si,[pidx]
        mov  ax,[pah+si]
        mov  [HYaw],ax          ; its heading
        xor  eax,eax
        mov  [HPit],ax          ; the traffic's nose and wings as it flies...
        mov  [HRol],ax
        cmp  si,NPLANE*2        ; ...and our own as the pilot holds it
        jae  .own
        mov  ax,[prol+si]       ; AX = its bank, in sixteenths (BANKUPD)
        sar  ax,4               ; AX = in steps: 256 a circle
        mov  [HRol],ax          ; its wings lean into its turn
        mov  ax,[ppit+si]       ; AX = its pitch, in sixteenths (PITCHUPD)
        add  ax,8               ; + a half...
        sar  ax,4               ; ...AX = in steps, rounded
        mov  [HPit],ax          ; its nose up in a climb, down in a descent
        jmp  .hd
.own:
        mov  ax,[svp]
        mov  [HPit],ax
        mov  ax,[svr]
        mov  [HRol],ax
.hd:    call HDRAW              ; turned, lit, and every pixel by its depth
        jmp  .mk
.old:   call MODELDRAW          ; turned, sorted, filled
.mk:    cmp  byte [cammode],0   ; outside, the picture is clean:
        jne  .skip              ;  no markers
        call MARKER             ; a green square round it
.skip:  add  word [pidx],2      ; the next slot
        mov  ax,[pidx]
        cmp  ax,[plim]          ; all of them?
        jb   .pd
        ret

; ---- MODELDRAW: the model mvb/mfb at pdx/pdy/pdz, turned by msin/mcos ------
;  Lesson 1E's frame, in one routine - GAMES\OWLFLY3\SRC\PLANES.INC's own,
;  line 837. ONE THING IS NOT THE HANGAR'S: no times eight. The hangar
;  blew the table up to fill the screen; in the sky a cell of the squared
;  paper is one unit of the world, as in the game - the fighter is 26 wide,
;  a fifth of a house.
;  In C:
;      for each vertex v:  pvx = (x*mcos + z*msin)/256 + pdx;
;                          pvy =  y + pdy;
;                          pvz = (z*mcos - x*msin)/256 + pdz;
;      depth of each face = average pvz of its four corners;
;      bubble the faces far to near;  facefill() each in that order;
MODELDRAW:
        xor  si,si              ; SI = the vertex in the table, 6 bytes each
        xor  di,di              ; DI = the vertex in the cache, 2 bytes each
.tv:    mov  bx,[mvb]           ; BX = the vertex table
        mov  ax,[bx+si]         ; AX = x
        imul word [mcos]        ; AX = x*cos  (a word: |x| < 32)
        mov  cx,ax              ; CX = it
        mov  ax,[bx+si+4]       ; AX = z
        imul word [msin]        ; AX = z*sin
        add  ax,cx              ; AX = x cos + z sin
        cwd                     ; DX:AX = it, for IDIV
        mov  cx,256
        idiv cx                 ; AX = /256
        add  ax,[pdx]           ; AX += where it is, right of the eye
        mov  [PVX+di],ax        ; kept
        mov  ax,[bx+si+2]       ; AX = y
        add  ax,[pdy]           ; AX += how high it is over the eye
        mov  [PVY+di],ax        ; kept
        mov  ax,[bx+si]         ; AX = x
        imul word [msin]        ; AX = x*sin
        mov  cx,ax
        mov  ax,[bx+si+4]       ; AX = z
        imul word [mcos]        ; AX = z*cos
        sub  ax,cx              ; AX = z cos - x sin
        cwd
        mov  cx,256
        idiv cx                 ; AX = /256
        add  ax,[pdz]           ; AX += how far in front it is
        mov  [PVZ+di],ax        ; kept
        add  si,6               ; the next vertex
        add  di,2
        cmp  si,[mvn]           ; all of them?
        jb   .tv
        xor  si,si              ; ---- each face's depth: halves of halves ----
.fd:    mov  bx,si
        shl  bx,1
        shl  bx,1               ; BX = f*4
        add  bx,si              ; BX = f*5: five bytes a face
        add  bx,[mfb]           ; BX = &faces[f]
        push si
        mov  al,[bx]            ; corner a
        call PVZOF              ; AX = its depth
        mov  cx,ax
        mov  al,[bx+1]          ; corner b
        call PVZOF
        add  cx,ax              ; CX = a + b
        sar  cx,1               ; CX = /2
        mov  al,[bx+2]          ; corner c
        call PVZOF
        mov  dx,ax
        mov  al,[bx+3]          ; corner d
        call PVZOF
        add  dx,ax              ; DX = c + d
        sar  dx,1               ; DX = /2
        add  cx,dx              ; CX = both halves
        sar  cx,1               ; CX = /2: the average of four
        pop  si
        mov  bx,si
        add  bx,bx              ; BX = f*2
        mov  [FCD+bx],cx        ; depth[f] = it
        mov  ax,si
        mov  [FCO+si],al        ; order[f] = f
        inc  si
        cmp  si,[nfc]
        jb   .fd
        mov  cx,[nfc]           ; ---- the bubble, far to near ----
        dec  cx                 ; CX = n-1 passes
.bs:    push cx
        xor  si,si              ; SI = i
.bi:    mov  bx,si
        add  bx,bx              ; BX = i*2
        mov  ax,[FCD+bx]        ; AX = depth[i]
        cmp  ax,[FCD+bx+2]      ; nearer than depth[i+1]?
        jge  .nsw               ;   no
        xchg ax,[FCD+bx+2]      ;   yes: swap the depths...
        mov  [FCD+bx],ax
        mov  al,[FCO+si]        ;   ...and the faces
        xchg al,[FCO+si+1]
        mov  [FCO+si],al
.nsw:   inc  si
        mov  bx,[nfc]
        dec  bx                 ; BX = n-1
        cmp  si,bx
        jb   .bi
        pop  cx
        loop .bs
        mov  word [pfc],0       ; ---- the faces, far to near ----
.df:    mov  si,[pfc]
        mov  al,[FCO+si]        ; AL = the face in this place
        xor  ah,ah
        mov  bx,ax
        shl  bx,1
        shl  bx,1               ; BX = f*4
        add  bx,ax              ; BX = f*5
        add  bx,[mfb]           ; BX = &faces[f]
        mov  al,[bx+4]          ; its colour
        mov  [COLOR],al
        xor  di,di              ; DI = the corner in IX/IY/IZ
.dc:    mov  al,[bx]            ; AL = the corner's vertex
        xor  ah,ah
        add  ax,ax              ; AX = *2: a word a vertex in the cache
        mov  si,ax
        mov  ax,[PVX+si]        ; into FACEFILL's input
        mov  [IX+di],ax
        mov  ax,[PVY+si]
        mov  [IY+di],ax
        mov  ax,[PVZ+si]
        mov  [IZ+di],ax
        inc  bx                 ; the next corner
        add  di,2
        cmp  di,8
        jb   .dc
        call FACEFILL           ; pitch, clip, project, bank, fill
        inc  word [pfc]
        mov  ax,[nfc]
        cmp  [pfc],ax
        jb   .df
        ret

; ---- PVZOF: AL = a vertex number -> AX = its depth in the cache ------------
PVZOF:  xor  ah,ah
        add  ax,ax              ; AX = *2
        mov  si,ax
        mov  ax,[PVZ+si]        ; AX = pvz[v]
        ret

; ---- MARKER: a mark round an aeroplane, as the game draws -----------------
;  A fighter a mile off is a few pixels. The game boxes every aeroplane in
;  sight; the box is 2860/z + 3 pixels either side, never more than 24, and
;  a far one is not boxed at all. Its centre goes through the same pitch
;  as the faces (PPOINT) and the same lens and bank (PROJPT).
;
;  THREE MARKS NOW, the game's: a friend in a green square, a foe in a
;  yellow diamond, and the locked one - friend or foe - in a red square.
;  In C:
;      i = pidx / 2;
;      if (i == lock)      { colour = PLOCK;  square(); }
;      else if (FRIEND[i]) { colour = PMARK;  square(); }
;      else                { colour = PFOE;   diamond(); }
MARKER: mov  ax,[pdz]           ; AX = how far in front
        cmp  ax,8500            ; past the game's visual range?
        jg   .x                 ;   then no box
        mov  ax,[pdx]           ; the centre, in the eye's space
        mov  dx,[pdy]
        mov  cx,[pdz]
        call PPOINT             ; AX, DX = on the screen; CF = behind
        jc   .x
        mov  [msx],ax           ; kept
        mov  [msy],dx
        mov  ax,2860            ; AX = 2860
        cwd
        idiv word [pdz2]        ; AX = 2860/z  (pdz2 >= NEARZ: no fault)
        add  ax,3               ; AX += 3
        cmp  ax,24              ; never more than 24
        jle  .s
        mov  ax,24
.s:     mov  [mhalf],ax         ; the half size
        mov  bx,[pidx]          ; BX = the slot, in words...
        shr  bx,1               ; ...BX = the slot
        mov  byte [COLOR],PLOCK ; red...
        cmp  bl,[lockt]          ; ...if it is the locked one
        je   .box
        mov  byte [COLOR],PMARK ; green...
        cmp  byte [FRIEND+bx],0 ; ...if it is ours
        jne  .box
        mov  byte [COLOR],PFOE  ; and a foe: yellow, a diamond
        mov  word [mdy],-1      ; ---- THE DIAMOND: four strokes, each from
.dia:   mov  ax,[msx]           ;  a point above or below the centre to one
        mov  [sx0],ax           ;  left or right of it. All four ends are
        mov  ax,[mhalf]         ;  written for every stroke: CLIPLINE may
        imul word [mdy]         ;  cut them where they lie ----
        add  ax,[msy]           ; AX = msy - mhalf, then msy + mhalf
        mov  [sy0],ax
        mov  ax,[msx]
        sub  ax,[mhalf]
        mov  [sx1],ax           ; to the left...
        mov  ax,[msy]
        mov  [sy1],ax
        call MLINE
        mov  ax,[msx]
        mov  [sx0],ax
        mov  ax,[mhalf]
        imul word [mdy]
        add  ax,[msy]
        mov  [sy0],ax
        mov  ax,[msx]
        add  ax,[mhalf]
        mov  [sx1],ax           ; ...and to the right
        mov  ax,[msy]
        mov  [sy1],ax
        call MLINE
        neg  word [mdy]         ; the top done: now the bottom
        cmp  word [mdy],1       ; (-1 became 1: the bottom is next)
        je   .dia
        ret
.box:   mov  ax,[msx]           ; ---- top ----
        sub  ax,[mhalf]
        mov  [sx0],ax
        mov  ax,[msx]
        add  ax,[mhalf]
        mov  [sx1],ax
        mov  ax,[msy]
        sub  ax,[mhalf]
        mov  [sy0],ax
        mov  [sy1],ax
        call MLINE
        mov  ax,[msy]           ; ---- bottom: the same, lower ----
        add  ax,[mhalf]
        mov  [sy0],ax
        mov  [sy1],ax
        mov  ax,[msx]
        sub  ax,[mhalf]
        mov  [sx0],ax
        mov  ax,[msx]
        add  ax,[mhalf]
        mov  [sx1],ax
        call MLINE
        mov  ax,[msx]           ; ---- left ----
        sub  ax,[mhalf]
        mov  [sx0],ax
        mov  [sx1],ax
        mov  ax,[msy]
        sub  ax,[mhalf]
        mov  [sy0],ax
        mov  ax,[msy]
        add  ax,[mhalf]
        mov  [sy1],ax
        call MLINE
        mov  ax,[msx]           ; ---- right ----
        add  ax,[mhalf]
        mov  [sx0],ax
        mov  [sx1],ax
        mov  ax,[msy]
        sub  ax,[mhalf]
        mov  [sy0],ax
        mov  ax,[msy]
        add  ax,[mhalf]
        mov  [sy1],ax
        call MLINE
.x:     ret
MLINE:  call CLIPLINE           ; on the screen at all?
        jc   .n
        call WLINE              ; in the world, 640 across
.n:     ret

; ---- WLINE: a line in the WORLD - the engine's LINE, past 64K ----------------
;  sx0,sy0 to sx1,sy1, already cut to the screen by CLIPLINE (its rectangle
;  is the world's: clipx0..clipy1); COLOR; ES = the world. Bresenham, as the
;  engine's LINE: the long distance drives, a pixel a step, and the short one
;  is a debt paid off a pixel at a time. What is new is the address: EDI,
;  all 32 bits, and a row 640 bytes long. The engine's LINE stays for the
;  glass - the map's arrow - where a row is still 320.
;  In C:
;      at = y0*640 + x0;
;      n = |x1-x0|, major = sign(x1-x0);  d = |y1-y0|, minor = 640*sign(y1-y0);
;      if (n < d) swap(n, d), swap(major, minor);       /* the long way drives */
;      debt = n / 2;
;      for (i = 0; i <= n; i++) {
;          buf[at] = COLOR;  at += major;
;          debt -= d;  if (debt < 0) { debt += n;  at += minor; }
;      }
WLINE:  pushad
        movsx eax,word [sx0]    ; EAX = x0
        movsx ebx,word [sy0]    ; EBX = y0
        imul edi,ebx,SCRW       ; EDI = y0 * 640...
        add  edi,eax            ; ...+ x0: the first pixel
        movsx ecx,word [sx1]
        sub  ecx,eax            ; ECX = x1 - x0
        mov  esi,1              ; ESI = a step right
        jns  .xp
        neg  ecx                ; ECX = |x1 - x0|
        neg  esi                ; ESI = a step left
.xp:    movsx edx,word [sy1]
        sub  edx,ebx            ; EDX = y1 - y0
        mov  ebp,SCRW           ; EBP = a step down: a whole row
        jns  .yp
        neg  edx                ; EDX = |y1 - y0|
        neg  ebp                ; EBP = a step up
.yp:    cmp  ecx,edx            ; across further than down?
        jae  .run
        xchg ecx,edx            ;   no: down drives, and across is the debt
        xchg esi,ebp
.run:   mov  [wln],ecx          ; kept: the long distance pays the debt off
        mov  ebx,ecx
        shr  ebx,1              ; EBX = the debt: half the long distance
        mov  al,[COLOR]         ; AL = the colour
        inc  ecx                ; ECX = the pixels: the long distance + 1
.px:    mov  [es:edi],al        ; the pixel
        add  edi,esi            ; a step the long way
        sub  ebx,edx            ; the debt grows by the short distance
        jns  .nx
        add  ebx,[wln]          ; paid off:
        add  edi,ebp            ;  a step the short way
.nx:    loop .px                ; ECX--, again while any are left
        popad
        ret
wln     dd 0                    ; WLINE's long distance

; ---- PPOINT: one point of the eye's space through the pitch and the lens --
;  in: AX = x, DX = y, CX = z (turned by the heading, not yet pitched)
;  out: AX, DX = the screen; CF = 1 if it is behind the near plane.
;  PITCH4's two lines, for one point:
;      y' = (y*pcos - z*psin)/256       z' = (y*psin + z*pcos)/256
PPOINT: mov  [ppx],ax           ; keep x
        mov  [ppy],dx           ; keep y
        mov  [ppz],cx           ; keep z
        mov  ax,[ppy]           ; ---- y' ----
        imul word [pcos]        ; DX:AX = y*pcos
        mov  bx,256
        idiv bx                 ; AX = /256
        mov  cx,ax              ; CX = y*pcos/256
        mov  ax,[ppz]
        imul word [psin]        ; DX:AX = z*psin
        idiv bx                 ; AX = /256
        sub  cx,ax              ; CX = y'
        mov  [ppy2],cx
        mov  ax,[ppy]           ; ---- z' ----
        imul word [psin]        ; DX:AX = y*psin
        idiv bx
        mov  cx,ax              ; CX = y*psin/256
        mov  ax,[ppz]
        imul word [pcos]        ; DX:AX = z*pcos
        idiv bx
        add  ax,cx              ; AX = z'
        cmp  ax,NEARZ           ; in front of the near plane?
        jl   .behind
        mov  [pdz2],ax          ; kept: MARKER divides by it
        mov  cx,ax              ; CX = z'
        mov  ax,[ppx]           ; AX = x
        mov  dx,[ppy2]          ; DX = y'
        call PROJPT             ; AX, DX = the screen (with the bank)
        clc                     ; CF = 0: on the screen side
        ret
.behind:
        stc                     ; CF = 1: behind
        ret

; ---- GLOW: the nozzles burn - lesson 1F, one DAC entry, no pixel touched --
GLOW:   inc  word [gcnt]        ; gcnt++
        test word [gcnt],3      ; every fourth frame
        jnz  .ng
        mov  bx,[gph]           ; BX = the phase
        mov  ax,bx
        add  bx,bx
        add  bx,ax              ; BX = phase*3: three bytes a colour
        mov  dx,3C8h            ; the DAC's write index
        mov  al,PNOZ            ; colour 94, the nozzle
        out  dx,al
        inc  dx                 ; the DAC's data
        mov  al,[GLOWT+bx]      ; red
        out  dx,al
        mov  al,[GLOWT+bx+1]    ; green
        out  dx,al
        mov  al,[GLOWT+bx+2]    ; blue
        out  dx,al
        inc  word [gph]         ; the next phase
        cmp  word [gph],3
        jb   .ng
        mov  word [gph],0
.ng:    ret
; (GLOWT lives with the data, at the top of the game segment: under 64K)

; ============================================================================
;  F3 AND F4 - THE EYE LEAVES THE COCKPIT. OWL FLY III's orbit camera, GAMES\
;  OWLFLY3\SRC\FLIGHT.INC line 1320 and PLANES.INC line 3585. Lesson 20 had
;  no lock, so its F4 stepped through the sky. That walk is F3 now. F4 is
;  what the game's F4 is: the eye on the aeroplane you have locked.
;
;      F3   each of the five, then your own aeroplane, then the cockpit
;      F4   the locked one - and the eye goes where the lock goes: Enter
;           again moves it to the next. F4 again, or the lock let go, and
;           the eye is back in the cockpit
;
;  THE CAMERA STANDS ON A SPHERE round the aeroplane. Three numbers place
;  it: tgaz, the way round (a byte of circle, like a heading); tgel, how
;  high (-30 to 56 of 256, down to up); tgrad, how far. Then:
;
;      h   = sin(tgel) * tgrad          above the aeroplane
;      r   = cos(tgel) * tgrad          out, along the ground
;      cam = aeroplane - (sin tgaz, 0, cos tgaz) * r + (0, h, 0)
;
;  and it LOOKS at the aeroplane: its heading is tgaz, its pitch -tgel - up
;  on the sphere means looking down. No new arithmetic: the eye is moved
;  and turned, and the whole world - ground, houses, traffic - is drawn
;  from there by the code that already draws it.
;
;  F3 starts the eye behind the aeroplane, along ITS heading. F4 starts it
;  along YOURS: you see the target the way you are flying at it, nearer.
;
;  THE KEYS, the game's: LEFT and RIGHT walk round, UP and DOWN climb and
;  dive the eye, Z and X pull it in and push it out - held, a sixteenth at
;  a time, so it is smooth near and far. And while the eye is outside, the
;  arrows are the camera's: the stick is let go, and your aeroplane flies
;  on hands off, as the game's does.
; ============================================================================

; ---- CAMKEYS: the lock, F3 and F4 - presses, from KHIT - and the eye's keys --
;  In C:
;      if (dying) cammode = camtgt = 0;
;      lockkey();                                      /* Enter */
;      if (khit[F3]) { khit[F3] = 0;  camtgt = 0;
;                      if (++cammode > 6) cammode = 0;  else camstart(); }
;      if (khit[F4]) { khit[F4] = 0;
;                      if (camtgt) camtgt = cammode = 0;
;                      else if (lock != NOLOCK) { camtgt = 1;  cammode = lock + 1;
;                                                 camstart();  tgaz = heading; } }
;      if (camtgt) { if (lock == NOLOCK) camtgt = cammode = 0;
;                    else if (cammode != lock + 1) { cammode = lock + 1;
;                                                    camstart();  tgaz = heading; } }
CAMKEYS:
        cmp  byte [dying],0     ; a wreck has no camera to play with:
        je   .alive
        mov  byte [cammode],0   ;  back in the cockpit
        mov  byte [camtgt],0
.alive: call CKKEY              ; F2: the cockpit up, or the HUD alone
        call LOCKKEY            ; Enter: the lock steps on - and lets go
        call F5KEY              ; F5: the missile's eye
        cmp  byte [KHIT+SC_F3],0    ; ---- F3 pressed? ----
        je   .nf3
        mov  byte [KHIT+SC_F3],0    ; seen: the press is used up
        mov  byte [camtgt],0        ; F3 walks on its own, not with the lock
        inc  byte [cammode]         ; the next aeroplane
        cmp  byte [cammode],NPLANE+1    ; past our own?
        jbe  .f3on
        mov  byte [cammode],0       ;   back in the cockpit
        jmp  .nf3
.f3on:  call CAMSTART               ; the eye behind it
.nf3:   cmp  byte [KHIT+SC_F4],0    ; ---- F4 pressed? ----
        je   .nf4
        mov  byte [KHIT+SC_F4],0    ; seen
        cmp  byte [camtgt],0        ; on the lock already?
        je   .f4on
        mov  byte [camtgt],0        ;   yes: F4 again is home
        mov  byte [cammode],0
        jmp  .nf4
.f4on:  cmp  byte [lockt],NOLOCK     ; anything locked?
        je   .nf4                   ;   no: nothing to look at
        mov  byte [camtgt],1        ; the eye is the lock's now
        mov  byte [cammode],0       ; (and .fol below puts it there)
.nf4:   cmp  byte [camtgt],0        ; ---- F4 on: the eye follows the lock ----
        je   .keys
        cmp  byte [lockt],NOLOCK     ; the lock let go?
        jne  .fol
        mov  byte [camtgt],0        ;   yes: home
        mov  byte [cammode],0
        jmp  .keys
.fol:   mov  al,[lockt]              ; AL = the slot locked
        inc  al                     ; AL = its cammode: slot + 1
        cmp  al,[cammode]           ; the eye there already?
        je   .keys                  ;   yes
        mov  [cammode],al           ; no: it goes to the lock
        call CAMSTART
        mov  ax,[heading]           ; and looks along your heading: the
        mov  [tgaz],ax              ;  target as you fly at it
        jmp  .keys

.keys:  cmp  byte [cammode],0   ; outside?
        je   .r                 ;   no: the arrows are the stick's
        cmp  byte [KEYS+SC_LF],0    ; LEFT: walk round one way
        je   .c1
        sub  word [tgaz],2      ; tgaz -= 2
        and  word [tgaz],255
.c1:    cmp  byte [KEYS+SC_RT],0    ; RIGHT: the other way
        je   .c2
        add  word [tgaz],2      ; tgaz += 2
        and  word [tgaz],255
.c2:    cmp  byte [KEYS+SC_UP],0    ; UP: climb the eye
        je   .c3
        cmp  word [tgel],56     ; not past 56 - almost overhead
        jge  .c3
        inc  word [tgel]
.c3:    cmp  byte [KEYS+SC_DN],0    ; DOWN: drop it
        je   .c4
        cmp  word [tgel],-30    ; not past -30 - from below
        jle  .c4
        dec  word [tgel]
.c4:    mov  ax,[tgrad]         ; AX = the distance
        mov  bx,ax
        mov  cl,4
        shr  bx,cl              ; BX = a sixteenth of it...
        inc  bx                 ; ...and one more, so it never stops
        cmp  byte [KEYS+SC_Z],0     ; Z: in
        je   .c5
        sub  ax,bx              ; AX -= the step
        cmp  ax,TGRMIN          ; not into the aeroplane
        jge  .c5
        mov  ax,TGRMIN
.c5:    cmp  byte [KEYS+SC_X],0     ; X: out
        je   .c6
        add  ax,bx              ; AX += the step
        cmp  ax,TGRMAX          ; not out of sight
        jle  .c6
        mov  ax,TGRMAX
.c6:    mov  [tgrad],ax         ; tgrad = it
.r:     ret

; ---- CAMSTART: the eye onto aeroplane cammode-1, behind it, a little above --
;  Our own aeroplane goes into the sixth slot first, where it is now, so
;  that F3 can find it.
CAMSTART:
        mov  ax,[camx]          ; our own aeroplane into the sixth slot,
        mov  [pax+NPLANE*2],ax  ;  where it is now
        mov  ax,[camy]
        mov  [pay+NPLANE*2],ax
        mov  ax,[camz]
        mov  [paz+NPLANE*2],ax
        mov  ax,[heading]
        mov  [pah+NPLANE*2],ax
        mov  bl,[cammode]       ; BX = the slot: cammode - 1...
        xor  bh,bh
        dec  bx
        add  bx,bx              ; ...times 2
        mov  ax,[pah+bx]        ; start right behind it:
        mov  [tgaz],ax          ;  the way round = its heading
        mov  word [tgel],12     ; a little above
        mov  ax,[TGRADS+bx]     ; and as far as its size wants
        mov  [tgrad],ax
        ret

; ============================================================================
;  THE LOCK - one byte, the slot you mean. Enter steps it on; LOCKCHK lets it
;  go when the aeroplane dies or flies out of sight, and measures its range.
;
;  WHICH IS NEXT. From the slot after the lock, round the five, the first
;  that is flying and within LOCKR on all three axes. Friends too: the box
;  turns red on whatever you point it at. Nothing that qualifies, and the
;  lock is let go.
;  In C:
;      void lockkey(void) {
;          if (khit[ENTER]) {
;              khit[ENTER] = 0;
;              i = (lock == NOLOCK) ? 0 : lock + 1;
;              for (n = 0; n < 5; n++, i++) {
;                  if (i == 5) i = 0;
;                  if (!pst[i] && near(i)) { lock = i;  goto chk; }
;              }
;              lock = NOLOCK;
;          }
;      chk: lockchk();
;      }
; ============================================================================
LOCKKEY:
        cmp  byte [KHIT+SC_ENT],0   ; Enter pressed?
        je   LOCKCHK                ;   no: only the check
        mov  byte [KHIT+SC_ENT],0   ; seen
        mov  al,[lockt]          ; AL = the lock
        inc  al                 ; AL = the slot after it - NOLOCK + 1 is
                                ;  nought, the first slot: FFh + 1 wraps
        mov  cx,NPLANE          ; CX = five to try
.try:   cmp  al,NPLANE          ; past the last?
        jb   .in
        xor  al,al              ;   round to the first
.in:    movzx bx,al             ; BX = the slot
        cmp  byte [pst+bx],0    ; a wreck?
        jne  .nx                ;   cannot be locked
        push ax
        call LNEAR              ; within LOCKR? (ZF = 1: yes)
        pop  ax
        je   .got
.nx:    inc  al                 ; the next slot
        dec  cx                 ; DEC and JNZ, not LOOP: LOOP would count
        jnz  .try               ;  with ECX, whatever its top half holds
        mov  al,NOLOCK          ; nobody: the lock lets go
.got:   mov  [lockt],al          ; lock = it
                                ; and on into LOCKCHK, which measures it

; ---- LOCKCHK: still there? And how far, by Newton's root --------------------
;  In C:
;      if (lock == NOLOCK) return;
;      if (pst[lockt] || !near(lock)) { lock = NOLOCK;  return; }
;      lrange = isqrt(dx*dx + dy*dy + dz*dz);          /* double words */
LOCKCHK:
        cmp  byte [lockt],NOLOCK ; anything locked?
        je   .x                 ;   no
        movzx bx,byte [lockt]    ; BX = the slot
        cmp  byte [pst+bx],0    ; shot down?
        jne  .off               ;   the lock dies with it
        call LNEAR              ; still in sight?
        jne  .off               ;   no: let go
        pushad                  ; ---- the range: 32-bit sums of squares.
                                ;  PUSHAD keeps all eight registers WHOLE -
                                ;  the 16-bit code around us counts on the
                                ;  top halves of ECX, ESI and EDI staying
                                ;  nought (LOOP, REP: lesson 27's trap)
        movzx ebx,byte [lockt]   ; EBX = the slot...
        add  ebx,ebx            ; ...*2, for the word arrays
        movsx eax,word [pax+ebx]    ; EAX = its x, a signed double word
        movsx edx,word [camx]       ; EDX = yours
        sub  eax,edx            ; EAX = dx
        imul eax,eax            ; EAX = dx*dx - up to 8500^2, 72 million
        mov  esi,eax            ; ESI = the sum so far
        movsx eax,word [pay+ebx]
        movsx edx,word [camy]
        sub  eax,edx            ; EAX = dy
        imul eax,eax            ; dy*dy
        add  esi,eax            ; ESI += it
        movsx eax,word [paz+ebx]
        movsx edx,word [camz]
        sub  eax,edx            ; EAX = dz
        imul eax,eax            ; dz*dz
        add  eax,esi            ; EAX = the sum: at most 217 million
        call ROOT32             ; EAX = its root: the range
        mov  [lrange],ax        ; lrange = it
        popad                   ; every register back, all 32 bits
.x:     ret
.off:   mov  byte [lockt],NOLOCK ; let go
        ret

; ---- LNEAR: is slot BX (a byte index) within LOCKR of you on all three
;      axes? ZF = 1 if it is. Keeps BX.
LNEAR:  push bx
        add  bx,bx              ; BX = the word index
        mov  ax,[pax+bx]        ; east...
        sub  ax,[camx]
        call ABS                ; AX = |dx|
        cmp  ax,LOCKR
        ja   .no
        mov  ax,[pay+bx]        ; ...up...
        sub  ax,[camy]
        call ABS
        cmp  ax,LOCKR
        ja   .no
        mov  ax,[paz+bx]        ; ...north
        sub  ax,[camz]
        call ABS
        cmp  ax,LOCKR
        ja   .no
        pop  bx
        xor  ax,ax              ; ZF = 1: near
        ret
.no:    pop  bx
        or   sp,sp              ; ZF = 0: far (SP is never nought)
        ret

; ---- ROOT32: EAX = a double word -> EAX = its square root, rounded down -----
;  Lesson 21's Newton, in 32-bit registers. Its ISQRT32 divided DX:AX by a
;  word, and the answer had to fit a word - a sum past 2^30 faulted. DIV EBX
;  divides EDX:EAX by a double word, and EDX is nought: no square of ours
;  comes near the edge.
;  In C:
;      if (x == 0) return 0;
;      g = x;
;      for (;;) { n = (g + x / g) / 2;  if (n >= g) return g;  g = n; }
;  Starting from x itself, every guess is above the root until the last:
;  the first one that does not come down is the answer.
ROOT32: test eax,eax            ; nought?
        jz   .x                 ;   its root is nought
        push ebx
        push ecx
        push edx
        mov  ecx,eax            ; ECX = x
        mov  ebx,eax            ; EBX = g = x: the first guess
.r:     mov  eax,ecx            ; EDX:EAX = x
        xor  edx,edx
        div  ebx                ; EAX = x / g
        add  eax,ebx            ; + g  (x below 2^31: no carry out)
        shr  eax,1              ; / 2: the better guess
        cmp  eax,ebx            ; did it come down?
        jae  .done              ;   no: g is the root
        mov  ebx,eax            ; g = it
        jmp  .r
.done:  mov  eax,ebx            ; EAX = g
        pop  edx
        pop  ecx
        pop  ebx
.x:     ret
; (TGRADS lives with the data, at the top of the game segment: under 64K)

; ---- CAMSET: the eye onto the sphere, for this frame's picture only --------
;  The pilot's eye is put aside first and given back by CAMRST, before the
;  physics runs: the aeroplane must not fly from where the camera is.
;  In C:
;      sv = eye;  c = plane[cammode-1];
;      h = sin(tgel)*tgrad/256;  r = cos(tgel)*tgrad/256;
;      camx = c.x - sin(tgaz)*r/256;  camz = c.z - cos(tgaz)*r/256;
;      camy = c.y + h;  heading = tgaz;  pitch = -tgel;  roll = 0;
CAMSET: cmp  byte [cammode],0   ; in the cockpit?
        je   .r                 ;   nothing to do
        mov  ax,[camx]          ; ---- the pilot's eye, put aside ----
        mov  [svx],ax
        mov  ax,[camy]
        mov  [svy],ax
        mov  ax,[camz]
        mov  [svz],ax
        mov  ax,[heading]
        mov  [svh],ax
        mov  ax,[pitch]
        mov  [svp],ax
        mov  ax,[roll]
        mov  [svr],ax
        mov  ax,[camx]          ; ---- our own aeroplane, for the picture ----
        mov  [pax+NPLANE*2],ax
        mov  ax,[camy]
        mov  [pay+NPLANE*2],ax
        mov  ax,[camz]
        mov  [paz+NPLANE*2],ax
        mov  ax,[heading]
        mov  [pah+NPLANE*2],ax
        cmp  byte [cammode],MCAM    ; riding a missile?
        jne  .orb
        jmp  MCAMSET            ; its own eye - and its RET is ours
.orb:
        mov  bl,[cammode]       ; BX = the slot being watched
        xor  bh,bh
        dec  bx
        add  bx,bx
        mov  [tslot],bx
        mov  ax,[tgel]          ; ---- h = sin(tgel)*tgrad/256 ----
        and  ax,255             ; (a negative angle as a byte of circle)
        call SINQ               ; AX = sin(tgel)*256
        imul word [tgrad]       ; DX:AX = *tgrad
        mov  bx,256
        idiv bx                 ; AX = /256
        mov  [cth],ax           ; cth = h
        mov  ax,[tgel]          ; ---- r = cos(tgel)*tgrad/256 ----
        add  ax,64              ; a quarter on: the cosine
        and  ax,255
        call SINQ
        imul word [tgrad]
        mov  bx,256
        idiv bx
        mov  [ctr],ax           ; ctr = r
        mov  ax,[tgaz]          ; ---- camx = x - sin(tgaz)*r/256 ----
        call SINQ
        imul word [ctr]
        mov  bx,256
        idiv bx                 ; AX = sin(tgaz)*r/256
        mov  si,[tslot]
        mov  bx,[pax+si]        ; BX = the aeroplane's x
        sub  bx,ax              ; BX -= it: behind, along tgaz
        mov  [camx],bx
        mov  ax,[tgaz]          ; ---- camz = z - cos(tgaz)*r/256 ----
        add  ax,64
        call SINQ
        imul word [ctr]
        mov  bx,256
        idiv bx
        mov  si,[tslot]
        mov  bx,[paz+si]
        sub  bx,ax
        mov  [camz],bx
        mov  ax,[pay+si]        ; ---- camy = y + h ----
        add  ax,[cth]
        mov  [camy],ax
        mov  ax,[tgaz]          ; ---- and look at it ----
        mov  [heading],ax       ; heading = tgaz
        mov  ax,[tgel]
        neg  ax                 ; pitch = -tgel: above it, looking down
        mov  [pitch],ax
        mov  word [roll],0      ; wings of the camera level
.r:     ret

; ---- CAMRST: the pilot's eye back, before the physics flies it -------------
CAMRST: cmp  byte [cammode],0
        je   .r
        mov  ax,[svx]
        mov  [camx],ax
        mov  ax,[svy]
        mov  [camy],ax
        mov  ax,[svz]
        mov  [camz],ax
        mov  ax,[svh]
        mov  [heading],ax
        mov  ax,[svp]
        mov  [pitch],ax
        mov  ax,[svr]
        mov  [roll],ax
        call SETTRIG            ; and its sines: the physics steps with them
.r:     ret

; ---- CAMWORDS: what the HUD says outside, instead of the instruments ------
CAMWORDS:
        cmp  byte [cammode],MCAM    ; F5?
        jne  .notm
        mov  si,MSGF5           ; "F5: THE MISSILE"...
        movzx bx,byte [mride]
        cmp  byte [mact+bx],0
        jne  .m1
        mov  si,MSGF5G          ; ...or where it ended
.m1:    mov  ax,14
        mov  bx,8
        call TXT
        mov  si,MSGCAM5
        mov  ax,188
        mov  bx,8
        call TXT
        ret
.notm:
        cmp  byte [camtgt],0    ; F4, on the lock?
        je   .f3
        mov  si,MSGF4           ; "F4: THE LOCK"
        mov  ax,14              ; row 14
        mov  bx,8               ; column 8
        call TXT
        cmp  byte [lockt],NOLOCK ; let go since CAMKEYS looked? (a tick of
        je   .k                 ;  the physics can respawn it)
        movzx bx,byte [lockt]    ; and what it is: "FOE  BOMBER"
        add  bx,bx
        mov  si,[LKNAMES+bx]
        mov  ax,22              ; row 22
        mov  bx,8
        call TXT
        jmp  .k
.f3:    mov  bl,[cammode]       ; BX = the slot's name
        xor  bh,bh
        dec  bx
        add  bx,bx
        mov  si,[CAMNAMES+bx]
        mov  ax,14              ; row 14
        mov  bx,8               ; column 8
        call TXT
.k:     mov  si,MSGCAMK         ; and the keys: F3 walks on...
        cmp  byte [camtgt],0
        je   .kk
        mov  si,MSGCAM4         ; ...and F4 goes where Enter puts the lock
.kk:    mov  ax,188             ; row 188
        mov  bx,8
        call TXT
        ret
; (CAMNAMES lives with the data, at the top of the game segment: under 64K)
; (CN0 lives with the data, at the top of the game segment: under 64K)
; (CN1 lives with the data, at the top of the game segment: under 64K)
; (CN2 lives with the data, at the top of the game segment: under 64K)
; (CN3 lives with the data, at the top of the game segment: under 64K)
; (CN4 lives with the data, at the top of the game segment: under 64K)
; (CN5 lives with the data, at the top of the game segment: under 64K)
; (MSGCAMK lives with the data, at the top of the game segment: under 64K)

; ---- THE AIR FORCE: lesson 1E's tables, coloured for this palette ---------
;  The hangar's numbers, every one. The colours are this program's own:
;  56 to 59 are the aeroplanes' four greys, set in DAYNIGHT, and 94 is the
;  nozzle GLOW turns.
; (MVTAB lives with the data, at the top of the game segment: under 64K)
; (MVNTAB lives with the data, at the top of the game segment: under 64K)
; (MFTAB lives with the data, at the top of the game segment: under 64K)
; (NFCTAB lives with the data, at the top of the game segment: under 64K)
; (MVERT lives with the data, at the top of the game segment: under 64K)
; (MFACE lives with the data, at the top of the game segment: under 64K)
; (MVERT1 lives with the data, at the top of the game segment: under 64K)
; (MFACE1 lives with the data, at the top of the game segment: under 64K)
; (MVERT2 lives with the data, at the top of the game segment: under 64K)
; (MFACE2 lives with the data, at the top of the game segment: under 64K)
; (MVERT3 lives with the data, at the top of the game segment: under 64K)
; (MFACE3 lives with the data, at the top of the game segment: under 64K)
; (MVERT4 lives with the data, at the top of the game segment: under 64K)
; (MFACE4 lives with the data, at the top of the game segment: under 64K)

; ============================================================================
;  THE GUNS - yours and theirs, and lesson 21's breakup in the sky.
;
;  A ROUND IS A PIECE TOO. Lesson 21's laws, with nothing left out: it
;  leaves the muzzle at 75 units a tick along the nose PLUS the speed of
;  the aeroplane that fired it - a gun is carried by its aeroplane - and
;  gravity pulls it down a little every tick. It hits only if it really
;  gets to an aeroplane: no aiming circle, no dice. So where it strikes
;  and which way it was going are real, and the breakup uses both.
;
;      GUNINIT    the belt, the hull, five live aeroplanes, no wrecks
;      DRILL      B: the bomber 500 ahead, a target to practise on
;      GUNS       one tick: your trigger, their guns, every round, every
;                 wreck - called from the flight loop's tick, beside PHYS
;      AIM        where you are from an aeroplane's seat; the fighter chases
;      FIRE1      one round from SI's aeroplane, or from yours
;      TRCMOVE    a round in four short steps, each tested for a hit -
;                 75 a tick would step clean over a 28-wide fighter
;      SHATTER    lesson 21's FIRE, on an aeroplane in the sky
;      WRKUPD     lesson 21's STEP, with the island's ground for a floor
;      WRKDRAW    the pieces, through the eye: ROTXZ, then FACEFILL
;      TRCDRAW    each round a short streak, yellow yours, red theirs
;
;  THE ARRAYS, in C. A slot of the traffic is i = 0..4; the byte arrays
;  are indexed by i, the word arrays by i*2 (SI), as lesson 20's are:
;      char pst[6];   0 flying, 1 a wreck - the sixth is yours, for F4
;      char php[5];   hits left in it
;      char pursue[5];  1: it does not circle (the fighter chasing, B's
;                       target flying straight)
;      int  pcool[5];   ticks till its gun may fire again
;      int  pdead[5];   ticks till a wreck is replaced
;  and a round is t = 0..15, in a ring - the 17th takes the oldest's place:
;      char tact[16];   0 none, 1 yours, 2 theirs
;      char tlife[16];  ticks it has left
;      int  gtx[16], gty[16], gtz[16];   where, units...
;      char tfx[16], tfy[16], tfz[16];   ...and 256ths of a unit
;      int  tvx[16], tvy[16], tvz[16];   velocity, 256ths of a unit a tick
; ============================================================================

; ---- GUNINIT: a fresh sky -------------------------------------------------
;  In C:
;      for (i = 0; i < 5; i++) {
;          pst[i] = 0;  php[i] = HULLT[i];  pursue[i] = 0;  pcool[i] = 0;
;      }
;      pst[5] = 0;
;      for (t = 0; t < 16; t++) tact[t] = 0;
;      wact[0] = wact[1] = 0;
;      ammo = AMMO;  hull = HULL;
;      if (pflash) { pflash = 0;  daynight(); }       /* the sky blue again */
GUNINIT:
        mov  byte [lockt],NOLOCK ; a fresh sky: nothing locked
        mov  byte [camtgt],0
        mov  byte [msls],NMSL   ; four on the rails
        mov  dword [mact],0     ; none flying: four bytes, one write
        xor  bx,bx              ; BX = i = 0: the byte index
.p:     mov  byte [pst+bx],0    ; pst[i] = 0: alive
        mov  al,[HULLT+bx]        ; its hull: the fighter 3, the big ones 5
        mov  [php+bx],al        ; php[i] = it
        mov  byte [pursue+bx],0 ; pursue[i] = 0: circling
        mov  si,bx              ; SI = i...
        add  si,si              ; SI = BX*2: the word arrays
        mov  word [pcool+si],0  ; pcool[i] = 0: its gun ready
        inc  bx                 ; i++
        cmp  bx,NPLANE          ; all five?
        jb   .p                 ;   no: the next
        mov  byte [pst+NPLANE],0    ; your own, for F4
        xor  bx,bx              ; BX = t = 0
.t:     mov  byte [tact+bx],0   ; no rounds in the air
        inc  bx                 ; t++
        cmp  bx,NTRC            ; all sixteen?
        jb   .t                 ;   no: the next
        mov  byte [wact],0      ; no wrecks
        mov  byte [wact+1],0    ;  in either slot
        mov  word [ammo],AMMO   ; a full belt
        mov  byte [hull],HULL   ; and a whole aeroplane
        cmp  byte [pflash],0    ; AND A BLUE SKY. A red one may be left over
        je   .blue              ;  from the hit that ended the last flight:
        mov  byte [pflash],0    ;  zeroing the count alone would leave the
        push ax                 ;  DAC red for good - the sky stayed red in
        push bx                 ;  the pilot's first flight. Put it back
        push cx
        push dx
        push si
        call DAYNIGHT           ; daynight(): the sky's own colour
        pop  si
        pop  dx
        pop  cx
        pop  bx
        pop  ax
.blue:  ret
; (HULLT lives with the data, at the top of the game segment: under 64K)

; ---- DRILL: B puts the bomber 500 in front of you, flying your way --------
;  A target to practise on, as a towed sleeve is: the bomber, whole again,
;  500 ahead along your heading, 20 above you, flying straight. It flies 10
;  a tick and you 11.5, so you close on it slowly - hold SPACE. In C:
;      if (KEYS[SC_B] && !bwas && !dying) {
;          pax[1] = camx + hsin*500/256;  paz[1] = camz + hcos*500/256;
;          pay[1] = camy + 20;  pah[1] = heading;
;          pst[1] = 0;  pursue[1] = 1;  php[1] = HULLT[1];  pcool[1] = 0;
;          ppit[1] = 0;
;      }
;      bwas = KEYS[SC_B];
DRILL:  cmp  byte [KEYS+SC_B],0 ; is B held?
        jne  .h                 ;   yes
        mov  byte [bwas],0      ;   no: remember that
        ret
.h:     cmp  byte [bwas],0      ; held last tick too?
        jne  .x                 ;   yes: one press, one target
        mov  byte [bwas],1      ; bwas = 1: this press is taken
        cmp  byte [dying],0     ; a wreck has no gun to practise with
        jne  .x
        mov  cx,500             ; CX = how far ahead
        mov  bx,256             ; BX = hsin and hcos are *256
        mov  ax,[hsin]          ; AX = sin(heading)*256
        imul cx                 ; DX:AX = sin*256*500
        idiv bx                 ; AX = sin*500: east of you
        add  ax,[camx]          ; AX += where you are
        mov  [pax+2],ax         ; pax[1] = it
        mov  ax,[hcos]          ; AX = cos(heading)*256
        imul cx                 ; DX:AX = cos*256*500
        idiv bx                 ; AX = cos*500: north of you
        add  ax,[camz]          ; AX += where you are
        mov  [paz+2],ax         ; paz[1] = it
        mov  ax,[camy]          ; AX = your height
        add  ax,20              ; AX += 20: a little above the path
        mov  [pay+2],ax         ; pay[1] = it
        mov  ax,[heading]       ; AX = your heading: it flies your way
        mov  [pah+2],ax         ; pah[1] = it
        mov  byte [pst+1],0     ; whole again: flying...
        mov  byte [pursue+1],1  ; ...straight - PLANESUPD skips its turns
        mov  al,[HULLT+1]       ;  for a "pursuer", and only AIM turns one,
        mov  [php+1],al         ;  and AIM turns only the fighter. Five hits
        mov  word [pcool+2],0   ; pcool[1] = 0
        mov  word [ppit+2],0    ; ppit[1] = 0: and level - MANEUVER keeps a
                                ;  pursuer's nose level, all but the fighter's
.x:     ret

; ============================================================================
;  GUNS - one tick of the shooting. In C:
;      drill();
;      if (!dying && cammode == 0 && KEYS[SC_SP] && ammo && !(ptick & 1)) {
;          ammo--;  fire1(YOU);                 /* nine rounds a second */
;      }
;      for (i = 0; i < 5; i++) {
;          if (pst[i]) {                        /* a wreck */
;              if (--pdead[i] == 0) {           /* time for a new one */
;                  respawn(i);  pst[i] = 0;  pursue[i] = 0;  php[i] = HULLT[i];
;              }
;          } else aim(i);                       /* chase, maybe fire */
;      }
;      for (t = 0; t < 16; t++) if (tact[t]) trcmove(t);
;      wrkupd(0);  wrkupd(1);
; ============================================================================
GUNS:   call DRILL              ; B: a target to practise on
        cmp  byte [dying],0     ; ---- YOUR TRIGGER: SPACE, held ----
        jne  .ai                ;   a wreck does not shoot
        cmp  byte [cammode],0   ; the eye outside: the hands are off
        jne  .ai
        cmp  byte [KEYS+SC_SP],0    ; SPACE held?
        je   .ai                ;   no
        cmp  word [ammo],0      ; the belt empty?
        je   .ai
        dec  word [ammo]        ; ammo--: THE GUN, REAL - TWO ROUNDS A TICK,
        mov  si,NPLANE*2        ;  36 a second, a 30 mm gun's 1800 a minute.
        call FIRE1              ;  fire1(you)...
        cmp  word [ammo],0      ; ...and a second, if the belt has one
        je   .ai
        dec  word [ammo]
        mov  si,NPLANE*2
        call FIRE1
        call HALFON             ;  half a tick further on: an even stream
.ai:    xor  si,si              ; ---- THEIR GUNS ----  SI = i*2 = 0
.a:     mov  bx,si              ; BX = i*2...
        shr  bx,1               ; ...BX = i, for the byte arrays
        cmp  byte [pst+bx],0    ; dead?
        je   .live              ;   no
        dec  word [pdead+si]    ; a wreck's countdown to a new aeroplane
        jnz  .an                ;   not yet
        call RESPAWN            ; back, in front of you
        mov  bx,si              ; BX = i*2...
        shr  bx,1               ; ...BX = i
        mov  byte [pst+bx],0    ; pst[i] = 0: flying again
        mov  byte [pursue+bx],0 ; circling again, if it was B's target
        mov  al,[HULLT+bx]      ; AL = its type's hits
        mov  [php+bx],al        ; php[i] = them
        jmp  .an
.live:  call AIM                ; chase, and maybe fire
.an:    add  si,2               ; the next slot
        cmp  si,NPLANE*2        ; all five?
        jb   .a                 ;   no
        xor  bx,bx              ; ---- EVERY ROUND ----  BX = t = 0
.r:     cmp  byte [tact+bx],0   ; in the air?
        je   .rn                ;   no: the next
        push bx                 ; (TRCMOVE uses BX)
        call TRCMOVE            ; trcmove(t)
        pop  bx
.rn:    inc  bx                 ; t++
        cmp  bx,NTRC            ; all sixteen?
        jb   .r                 ;   no
        mov  bx,0               ; ---- EVERY WRECK ----
        call WRKUPD             ; wrkupd(0)
        mov  bx,1
        call WRKUPD             ; wrkupd(1)
        call MSLUPD             ; mslupd(): Backspace, and every missile
        ret

; ---- AIM: aeroplane SI chases (the fighter) and shoots when you are in its
;  sights. Two products say where you are from its point of view:
;      ahead = sin h * dx + cos h * dz      (how far in front)
;      side  = sin h * dz - cos h * dx      (negative: you are to its right)
;  In its sights is ahead > 0, |side| < ahead/4 (about 14 degrees), and
;  nearer than 1800. Products of a sine and a distance: double words.
;  In C (sin and cos are *256, so ahead and side are *256 too):
;      dx = camx - pax[i];  dz = camz - paz[i];
;      if (abs(dx) > 5000 || abs(dz) > 5000) {      /* out of reach */
;          if (i == 0) pursue[0] = 0;  return;
;      }
;      long ahead = (long)sin(h)*dx + (long)cos(h)*dz;
;      long side  = (long)sin(h)*dz - (long)cos(h)*dx;
;      if (i == 0) {                                /* the fighter */
;          pursue[0] = 1;
;          if (!(ptick & 1)) pah[0] = (pah[0] + (side < 0 ? 1 : -1)) & 255;
;      }
;      if (pcool[i]) { pcool[i]--; return; }
;      if (ahead < 0) return;
;      ahd = ahead / 256;   if (ahd > 1800 || ahd < 60) return;
;      if (abs(side / 256) > ahd / 4) return;      /* not in its sights */
;      dy = camy - pay[i];  if (abs(dy) >= ahd) return;
;      fire1(i);  pcool[i] = 3;                     /* every fourth tick */
AIM:    mov  bx,si              ; BX = the slot, in words...
        shr  bx,1               ; ...BX = the slot
        cmp  byte [FRIEND+bx],0 ; one of ours?
        je   .foe               ;   no: a foe aims
        ret                     ; a friend never turns its gun on you
.foe:   mov  ax,[camx]          ; dx, dz: you, from it
        sub  ax,[pax+si]        ; AX = camx - pax[i]
        mov  [adx],ax           ; dx = it
        mov  ax,[camz]          ; AX = camz...
        sub  ax,[paz+si]        ; ...- paz[i]
        mov  [adz],ax           ; dz = it
        mov  ax,[adx]           ; far away? (|dx| or |dz| past 5000)
        call ABS                ; AX = |dx|
        cmp  ax,5000            ; past 5000?
        ja   .calm              ;   yes: out of reach
        mov  ax,[adz]           ; AX = dz
        call ABS                ; AX = |dz|
        cmp  ax,5000
        ja   .calm
        mov  ax,[pah+si]        ; its heading's sine and cosine
        push si                 ; (SINQ clobbers SI)
        call SINQ               ; AX = sin(h)*256
        pop  si
        mov  [ash],ax           ; ash = it
        mov  ax,[pah+si]        ; AX = h...
        add  ax,64              ; ...+ a quarter circle: the cosine
        push si
        call SINQ               ; AX = cos(h)*256
        pop  si
        mov  [ach],ax           ; ach = it
        mov  ax,[ash]           ; ---- ahead, a double word ----
        imul word [adx]         ; DX:AX = sin*dx
        mov  [ahead32],ax            ; ahead = it: the low word...
        mov  [ahead32+2],dx          ; ...and the high
        mov  ax,[ach]           ; AX = cos
        imul word [adz]         ; DX:AX = cos*dz
        add  [ahead32],ax            ; + : the low words...
        adc  [ahead32+2],dx          ; ...and the high, with the carry
        mov  ax,[ash]           ; ---- side ----
        imul word [adz]         ; DX:AX = sin*dz
        mov  [side32],ax            ; side = it: low...
        mov  [side32+2],dx          ; ...and high
        mov  ax,[ach]           ; AX = cos
        imul word [adx]         ; DX:AX = cos*dx
        sub  [side32],ax            ; - : the low words...
        sbb  [side32+2],dx          ; ...and the high, with the borrow
        cmp  si,0               ; ---- THE FIGHTER CHASES ----
        jne  .sights            ;   the others only shoot
        mov  byte [pursue],1    ; pursue[0] = 1: PLANESUPD stops its circle
        test word [ptick],1     ; a step every second tick
        jnz  .sights
        mov  ax,[pah]           ; AX = pah[0]
        cmp  word [side32+2],0      ; side < 0: you are to its right
        jl   .rt                ;   (the high word's sign is the sign)
        dec  ax                 ;   to its left: turn left
        jmp  .tn
.rt:    inc  ax                 ;   turn right
.tn:    and  ax,255             ; a byte is the whole circle
        mov  [pah],ax           ; pah[0] = it
.sights:
        mov  bx,si              ; BX = i*2: pcool is words
        cmp  word [pcool+bx],0  ; ---- the gun's own pace ----
        je   .cool              ;   ready
        dec  word [pcool+bx]    ; pcool[i]--
        ret
.cool:  cmp  word [ahead32+2],0      ; behind it?
        jl   .x                 ;   ahead < 0: yes
        mov  ax,[ahead32]            ; ahead/256: units in front
        mov  dx,[ahead32+2]          ; DX:AX = ahead
        mov  al,ah              ; AL = its second byte...
        mov  ah,dl              ; AX = ahead in units (the middle bytes)
        cmp  ax,1800            ; too far for a gun
        ja   .x
        cmp  ax,60              ; too close to bother
        jb   .x
        mov  [ahd],ax           ; ahd = ahead, units
        mov  ax,[side32]            ; |side|/256
        mov  dx,[side32+2]          ; DX:AX = side
        mov  al,ah              ; the middle two bytes...
        mov  ah,dl              ; ...AX = side/256
        call ABS                ; AX = |side|
        mov  bx,[ahd]           ; BX = ahead
        shr  bx,1               ; /2
        shr  bx,1               ; BX = ahead/4
        cmp  ax,bx              ; in its sights?
        ja   .x                 ;   |side| > ahead/4: no
        mov  ax,[camy]          ; and not too steep: |dy| < ahead
        sub  ax,[pay+si]        ; AX = camy - pay[i]
        mov  [ady],ax           ; dy = it - FIRE1 aims up or down by it
        call ABS                ; AX = |dy|
        cmp  ax,[ahd]           ; |dy| < ahead?
        jae  .x                 ;   no: too steep
        call FIRE1              ; fire
        mov  bx,si              ; BX = i*2
        mov  word [pcool+bx],0  ; a round every tick while you are in its sights
.x:     ret
.calm:  cmp  si,0               ; the fighter?
        jne  .x                 ;   no: nothing to undo
        mov  byte [pursue],0    ; out of reach: the fighter circles again
        ret

; ---- NOSEKEEP: where the nose points this frame, for the gun -------------
;  Called right after NOSEIN, which has just turned pitch and heading to the
;  nose; the physics gets the path back from NOSEOUT before it runs.
;  In C:   npit = pitch;  nhdg = heading;
NOSEKEEP:
        mov  ax,[pitch]         ; AX = the nose's pitch, this frame
        mov  [npit],ax          ; npit = it
        mov  ax,[heading]       ; AX = the nose's heading
        mov  [nhdg],ax          ; nhdg = it
        ret

; ---- ABS: AX = |AX| ---------------------------------------------------------
;  In C:   if (ax < 0) ax = -ax;
ABS:    or   ax,ax              ; sets the sign flag, changes nothing
        jns  .p                 ;   not negative: as it is
        neg  ax                 ; AX = -AX
.p:     ret

; ============================================================================
;  FIRE1 - one round from slot SI: NPLANE*2 is you, 0..8 the traffic.
;
;  The velocity is the gun's and the aeroplane's, added:
;      yours:   75 along the nose (pitch and heading)    + wdx, wdy, wdz
;      theirs:  75 along the heading, aimed up or down at you by
;               dy/ahead, + their own speed along the heading + the wind
;  in 256ths of a unit a tick, so 75 is 19200 and a word still holds it.
;  In C (sin and cos are *256):
;      t = trnext;  trnext = (trnext + 1) & 15;      /* the ring */
;      tlife[t] = TRLIFE;  tfx[t] = tfy[t] = tfz[t] = 0;
;      if (you) {
;          tact[t] = 1;  gtx[t] = camx;  gty[t] = camy - 3;  gtz[t] = camz;
;          flat = cos(npit) * 75;                     /* 256ths */
;          tvx[t] = sin(nhdg) * flat / 256 + wdx;
;          tvz[t] = cos(nhdg) * flat / 256 + wdz;
;          tvy[t] = sin(npit) * 75 + wdy;
;      } else {
;          tact[t] = 2;  gtx[t] = pax[i];  gty[t] = pay[i];  gtz[t] = paz[i];
;          m = 75 + SPEEDS[i];
;          tvx[t] = sin(h) * m + WINDX*256;
;          tvz[t] = cos(h) * m + WINDZ*256;
;          tvy[t] = 19200 * dy / ahd;                 /* at you */
;      }
; ============================================================================
FIRE1:  mov  bx,[trnext]        ; the next slot of the ring - the oldest
        inc  word [trnext]      ;  round in the air gives way
        and  word [trnext],NTRC-1   ; 16 wraps to 0: the ring
        mov  di,bx              ; DI = t...
        add  di,di              ; DI = its word index
        mov  byte [tlife+bx],TRLIFE ; tlife[t] = 60 ticks
        mov  byte [tfx+bx],0    ; no fractions yet
        mov  byte [tfy+bx],0
        mov  byte [tfz+bx],0
        cmp  si,NPLANE*2        ; you?
        jne  .them              ;   no: theirs
        mov  byte [tact+bx],1   ; ---- yours ----
        mov  ax,[camx]          ; AX = where you are, east
        mov  [gtx+di],ax        ; gtx[t] = it
        mov  ax,[camy]          ; AX = your height
        sub  ax,3               ; under the eye, where a gun would be
        mov  [gty+di],ax        ; gty[t] = it
        mov  ax,[camz]          ; AX = where you are, north
        mov  [gtz+di],ax        ; gtz[t] = it
        mov  ax,[npit]          ; THE NOSE, not the path: the gun is bolted
        push di                 ;  to the airframe, and the nose is the path
        push si                 ;  plus alpha (lesson 1D). NOSEKEEP kept it
        call SINQ               ; AX = sin(nose pitch)*256
        mov  [fps],ax           ; fps = sin(nose pitch)*256
        mov  ax,[npit]          ; AX = the pitch...
        add  ax,64              ; ...+ a quarter circle
        call SINQ               ; AX = cos(nose pitch)*256
        mov  [fpc],ax           ; fpc = cos(nose pitch)*256
        mov  ax,[nhdg]          ; ...and the nose's heading
        call SINQ               ; AX = sin(nose heading)*256
        mov  [fhs],ax           ; fhs = it
        mov  ax,[nhdg]          ; AX = the heading...
        add  ax,64              ; ...+ a quarter
        call SINQ               ; AX = cos(nose heading)*256
        mov  [fhc],ax           ; fhc = it
        pop  si
        pop  di
        mov  ax,[fpc]           ; the flat part of the muzzle's speed:
        mov  cx,MUZZLE          ;  cos(pitch) * 137, IN 128THS - in 256ths it
        imul cx                 ;  would be 35072, past a word. DX:AX = cos*256
        shrd ax,dx,1            ;  * 137, and SHRD halves all 32 bits of it
        mov  [fhm],ax           ; fhm = it, in 128ths
        mov  ax,[fhs]           ; vx = sin(h) * that / 256 + yours
        imul word [fhm]         ; DX:AX = sin*256 * fhm
        mov  al,ah              ; /256: the middle two bytes -
        mov  ah,dl              ;  AX = sin*fhm, in 128ths
        mov  dx,[wdx]           ; + your own step east, which is in 256ths:
        sar  dx,1               ;  halved into 128ths. The gun is carried
        add  ax,dx
        mov  [tvx+di],ax        ; tvx[t] = it
        mov  ax,[fhc]           ; vz = cos(h) * that / 256 + yours
        imul word [fhm]         ; DX:AX = cos*256 * fhm
        mov  al,ah              ; /256
        mov  ah,dl
        mov  dx,[wdz]           ; + your own step north, halved
        sar  dx,1
        add  ax,dx
        mov  [tvz+di],ax        ; tvz[t] = it
        mov  ax,[fps]           ; vy = sin(pitch)*137 + yours
        mov  cx,MUZZLE
        imul cx                 ; DX:AX = sin*256*137
        shrd ax,dx,1            ; AX = /2: 128ths
        mov  dx,[wdy]           ; + your own climb, halved
        sar  dx,1
        add  ax,dx
        mov  [tvy+di],ax        ; tvy[t] = it
        ret
.them:  mov  byte [tact+bx],2   ; ---- theirs ----
        mov  ax,[pax+si]        ; AX = where it is, east
        mov  [gtx+di],ax        ; gtx[t] = it
        mov  ax,[pay+si]        ; ...up
        mov  [gty+di],ax        ; gty[t] = it
        mov  ax,[paz+si]        ; ...north
        mov  [gtz+di],ax        ; gtz[t] = it
        mov  ax,[SPEEDS+si]     ; 137 + its own speed, along its heading
        add  ax,MUZZLE          ; AX = m = 137 + speed
        mov  [fhm],ax           ; fhm = m
        mov  ax,[ash]           ; vx = sin(h) * (137 + speed)
        imul word [fhm]         ; DX:AX = sin*256*m: 256ths, past a word
        shrd ax,dx,1            ; AX = /2: 128ths
        add  ax,WINDX*128       ;  + the wind that carries it (PLANESUPD)
        mov  [tvx+di],ax        ; tvx[t] = it
        mov  ax,[ach]           ; vz = cos(h) * (137 + speed)
        imul word [fhm]         ; DX:AX = cos*256*m
        shrd ax,dx,1            ; AX = /2
        add  ax,WINDZ*128       ;  + the wind
        mov  [tvz+di],ax        ; tvz[t] = it
        mov  ax,[ady]           ; vy = 137*128 * dy / ahead: up or down at you
        mov  cx,MUZZLE*128      ; CX = 17536: the muzzle in 128ths
        imul cx                 ; DX:AX = 17536*dy
        idiv word [ahd]         ; AX = / ahead  (|dy| < ahead: it fits)
        mov  [tvy+di],ax        ; tvy[t] = it
        ret

; ============================================================================
;  TRCMOVE - round BX, one tick: gravity, then four quarter steps, each
;  one tested against what it may hit. Yours hit the traffic; theirs hit
;  you. A quarter of 75 is 19 - less than any aeroplane is wide.
;  In C:
;      if (--tlife[t] == 0) { tact[t] = 0; return; }   /* burned out */
;      tvy[t] -= TGRAV;                                /* gravity */
;      for (q = 0; q < 4; q++) {
;          adv(&gtx[t], &tfx[t], tvx[t] / 4);           /* a quarter step */
;          adv(&gty[t], &tfy[t], tvy[t] / 4);
;          adv(&gtz[t], &tfz[t], tvz[t] / 4);
;          if (tact[t] == 1) {                         /* yours */
;              for (i = 0; i < 5; i++) if (!pst[i]) {
;                  r = RADT[i];
;                  if (abs(gtx[t]-pax[i]) < r && abs(gty[t]-pay[i]) < r
;                   && abs(gtz[t]-paz[i]) < r) {
;                      hitplane(i, t);  tact[t] = 0;  return;
;                  }
;              }
;          } else if (abs(gtx[t]-camx) < YOUR && abs(gty[t]-camy) < YOUR
;                  && abs(gtz[t]-camz) < YOUR) {      /* theirs, on you */
;              tact[t] = 0;
;              if (dying) return;
;              pflash = 5;  dac(SKY, 44, 4, 4);        /* the sky red */
;              if (--hull == 0) {                      /* the last one */
;                  slot 5 = you;  shatter(5, t);  crash(camy);
;              }
;              return;
;          }
;      }
; ============================================================================
TRCMOVE:
        dec  byte [tlife+bx]    ; burned out?
        jnz  .go                ;   not yet
        mov  byte [tact+bx],0   ; tact[t] = 0: gone
        ret
.go:    mov  di,bx              ; DI = t...
        add  di,di              ; ...*2, for the word arrays
        sub  word [tvy+di],9    ; GRAVITY, on a round too: 9.5 128ths of a
        test byte [ptick],1     ;  unit a tick a tick, as 9 and 10 by turns
        jz   .g9
        dec  word [tvy+di]
.g9:    mov  byte [tstep],8     ; EIGHT STEPS a tick now: 171 units in four
                                ;  would be 43 a step, and a fighter is 28
                                ;  across - a round could step clean over it
.q:     mov  ax,[tvx+di]        ; an eighth of a tick: v/8 in 256ths is v/4
                                ;  in 128ths - the same SAR 2 as ever
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; /4
        lea  si,[gtx+di]        ; SI = &gtx[t]: the units
        lea  dx,[tfx+bx]        ; DX = &tfx[t]: the fraction
        call ADV                ; gtx.tfx += vx/4
        mov  ax,[tvy+di]        ; the same, up
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; AX = vy/4
        lea  si,[gty+di]
        lea  dx,[tfy+bx]
        call ADV                ; gty.tfy += vy/4
        mov  ax,[tvz+di]        ; ...and north
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; AX = vz/4
        lea  si,[gtz+di]
        lea  dx,[tfz+bx]
        call ADV                ; gtz.tfz += vz/4
        cmp  byte [tact+bx],1   ; whose?
        jne  .you               ;   theirs: it looks for you
        xor  si,si              ; ---- yours: against each live aeroplane
.p:     push si                 ; SI = i*2; keep it...
        shr  si,1               ; ...SI = i, for the byte array
        cmp  byte [pst+si],0    ; a wreck?
        pop  si
        jne  .pn                ;   yes: rounds pass through what is left
        mov  cx,[RADT+si]       ; CX = how near is a hit, for its type
        mov  ax,[gtx+di]        ; AX = the round, east...
        sub  ax,[pax+si]        ; ...- the aeroplane
        call ABS                ; AX = |dx|
        cmp  ax,cx              ; inside the box, east and west?
        jae  .pn                ;   no: a miss
        mov  ax,[gty+di]        ; up and down
        sub  ax,[pay+si]        ; AX = dy
        call ABS                ; AX = |dy|
        cmp  ax,cx
        jae  .pn
        mov  ax,[gtz+di]        ; north and south
        sub  ax,[paz+si]        ; AX = dz
        call ABS                ; AX = |dz|
        cmp  ax,cx
        jae  .pn
        call HITPLANE           ; a hit
        mov  byte [tact+bx],0   ; the round is spent
        ret
.pn:    add  si,2               ; the next aeroplane
        cmp  si,NPLANE*2        ; all five?
        jb   .p                 ;   no
        jmp  .nq                ; the next quarter step
.you:   mov  ax,[gtx+di]         ; ---- theirs: against you ----
        sub  ax,[camx]          ; AX = the round - you, east
        call ABS                ; AX = |dx|
        cmp  ax,YOUR            ; nearer than YOUR?
        jae  .nq                ;   no: a miss
        mov  ax,[gty+di]        ; up
        sub  ax,[camy]          ; AX = the round - you, up
        call ABS                ; AX = |dy|
        cmp  ax,YOUR
        jae  .nq
        mov  ax,[gtz+di]        ; north
        sub  ax,[camz]          ; AX = the round - you, north
        call ABS                ; AX = |dz|
        cmp  ax,YOUR
        jae  .nq
        mov  byte [tact+bx],0   ; it is spent on you
        cmp  byte [dying],0     ; already a wreck?
        je   .hurt              ;   no: it hurts
        ret
.hurt:
        mov  byte [pflash],5    ; THE HIT: the sky red for five frames -
        mov  dx,3C8h            ;  lesson 1F, one DAC entry
        mov  al,SKY             ; AL = the sky's colour number
        out  dx,al              ; the DAC: write that entry next
        inc  dx                 ; DX = 3C9h: its red, green, blue
        mov  al,44              ; red 44 of 63
        out  dx,al
        mov  al,4               ; green 4...
        out  dx,al
        out  dx,al              ; ...and blue 4
        dec  byte [hull]        ; hull--
        jnz  .x                 ;   something left: fly on
        mov  ax,[camx]          ; THE LAST ONE: your own aeroplane comes
        mov  [pax+NPLANE*2],ax  ;  apart by the same laws - put where you
        mov  ax,[camy]          ;  are into the sixth slot, and break it
        mov  [pay+NPLANE*2],ax  ;  pay[5] = camy
        mov  ax,[camz]          ; AX = camz
        mov  [paz+NPLANE*2],ax  ; paz[5] = it
        mov  ax,[heading]       ; AX = your heading
        mov  [pah+NPLANE*2],ax  ; pah[5] = it
        push bx                 ; keep t...
        push di                 ; ...and t*2: SHATTER reads the round
        mov  si,NPLANE*2        ; SI = slot 5: you
        call SHATTER            ; shatter(5, t)
        pop  di
        pop  bx
        push bx
        mov  bx,[camy]          ; then the crash screen, the eye stepping
        call CRASH              ;  back to watch the pieces fall
        pop  bx
.x:     ret
.nq:    dec  byte [tstep]       ; one quarter step done
        jnz  .q                 ;   more to go
        ret
; (RADT lives with the data, at the top of the game segment: under 64K)

; ---- ADV: a 16.8 position at SI (units) and DX (its fraction byte) moves
;  by AX, 256ths of a unit. Lesson 21's three lines. Keeps BX, DI.
;  In C:   (units:fraction) += ax;   - a 24-bit add, carried by hand
ADV:    push di
        mov  di,dx              ; DI = the fraction's address
        add  [di],al            ; the fraction takes the low byte...
        mov  al,ah              ; AL = the whole units...
        cbw                     ; ...the high byte, signed,
        adc  [si],ax            ; ...goes to the units with the carry
        pop  di
        ret

; ---- HITPLANE: your round DI/BX has hit aeroplane SI --------------------
;  In C:
;      hp2 = the round's place;  spark = 6;           /* a flash, 6 frames */
;      if (--php[i] == 0) {                           /* the last hit */
;          shatter(i, t);  pst[i] = 1;  pdead[i] = RESPAWNT;
;          if (i == 0) pursue[0] = 0;
;      }
HITPLANE:
        mov  ax,[gtx+di]         ; the spark, where it struck
        mov  [hpx2],ax          ; hpx2 = the round, east
        mov  ax,[gty+di]
        mov  [hpy2],ax          ; ...up
        mov  ax,[gtz+di]
        mov  [hpz2],ax          ; ...north
        mov  byte [spark],6     ; six frames of spark
        push bx                 ; keep t
        mov  bx,si              ; BX = i*2...
        shr  bx,1               ; ...BX = i
        dec  byte [php+bx]      ; one hit off its hull
        pop  bx                 ; (POP keeps the flags)
        jnz  .x                 ;   hits left: it flies on
        push bx                 ; the last one: it comes apart
        push di
        push si
        call SHATTER            ; shatter(i, t)
        pop  si
        pop  di
        pop  bx
        push bx
        mov  bx,si              ; BX = i*2...
        shr  bx,1               ; ...BX = i
        mov  byte [pst+bx],1    ; dead...
        pop  bx
        mov  word [pdead+si],RESPAWNT   ; ...until a new one comes
        cmp  si,0               ; the fighter?
        jne  .x
        mov  byte [pursue],0    ; it chases no more
.x:     ret

; ============================================================================
;  SHATTER - aeroplane SI, struck by round DI, comes apart. Lesson 21's FIRE,
;  with three differences:
;
;      the model  is turned by the aeroplane's heading and stands where it
;                 is - one unit a cell, as in the sky
;      the hit    is where the round really is, and its push is the
;                 round's own momentum, mass ROUNDM, at its speed against
;                 the aeroplane's
;      the clock  is the BIOS tick, not the frame: a tick is nearly four
;                 frames, so the blast's strength is KBLAST2, lesson 21's
;                 times four and over eight
;
;  The wreck goes into one of two slots, the older if both are busy.
;  In C:
;      w = wnext;  wnext ^= 1;  wact[w] = 1;  wtime[w] = 0;
;      base = w * MAXP;  n = the type's number of faces;
;      bc = (pax[i], pay[i], paz[i]);                    /* where it is */
;      bv = (sin h * SPEEDS[i], 0, cos h * SPEEDS[i]);   /* how fast */
;      P  = round - bc;                                  /* where it struck */
;      R  = round velocity - bv;                         /* how hard */
;      M = 0;
;      for (f = 0; f < n; f++) {                         /* NEWPLANE */
;          corners turned by h;  cen = their mean;
;          WO[p][k] = corner k - cen;                    /* the shape */
;          WM[p] = max(area(f), 8);  M += WM[p];  WSZ[p] = isqrt(WM[p]);
;          W[p] = bc + cen;  WR[p] = cen;  WV[p] = bv;   /* flying whole */
;          angles, fractions, landed = 0;  WCOL[p] = the face's colour;
;      }
;      for each piece: d = WR - P;                       /* PASS 1 */
;          s = KBLAST2 / (d*d + 64);  DJ = s * d;  SJ += DJ;
;      cj = SJ / M;  sh = ROUNDM * R / M;               /* no net push */
;      for each piece:                                   /* PASS 2 */
;          WV += DJ / WM - cj + sh;
;          WWA = spinof(DJz, WM*WSZ);  WWB = spinof(DJx, WM*WSZ);
; ============================================================================
SHATTER:  mov  al,[wnext]         ; the slot
        xor  byte [wnext],1     ; wnext ^= 1: the other one next time
        xor  ah,ah              ; AX = w
        mov  [wslot],ax         ; wslot = w
        mov  bx,ax              ; BX = w
        mov  byte [wact+bx],1   ; wact[w] = 1: in use
        push si
        mov  si,bx              ; SI = w...
        add  si,si              ; ...*2: wtime is words
        mov  word [wtime+si],0  ; its clock
        pop  si
        mov  ax,MAXP*2          ; the slot's first piece, in words
        mul  bx                 ; AX = w * MAXP*2
        mov  [wbase],ax         ; wbase = slot*MAXP*2
        mov  bx,si              ; the type's tables - your own is a fighter
        cmp  bx,NPLANE*2        ; slot 5, you?
        jb   .gty               ;   no: its own type
        xor  bx,bx              ;   yes: type 0, the fighter
.gty:    mov  ax,[MVTAB+bx]     ; AX = the type's corners table
        mov  [mvb],ax           ; mvb = it
        mov  ax,[MFTAB+bx]      ; AX = the type's faces table
        mov  [mfb],ax           ; mfb = it
        mov  ax,[NFCTAB+bx]     ; AX = how many faces
        mov  bx,[wslot]         ; BX = w
        mov  [wn+bx],al         ; how many pieces
        mov  [wcnt],ax          ; wcnt = n
        mov  ax,[pah+si]        ; its heading, to turn the model
        push si
        call SINQ               ; AX = sin(h)*256
        mov  [msin],ax          ; msin = it
        pop  si
        mov  ax,[pah+si]        ; AX = h...
        add  ax,64              ; ...+ a quarter
        push si
        call SINQ               ; AX = cos(h)*256
        mov  [mcos],ax          ; mcos = it
        pop  si
        mov  ax,[pax+si]        ; where it is
        mov  [bcx],ax           ; bc = (pax, pay, paz)
        mov  ax,[pay+si]
        mov  [bcy],ax
        mov  ax,[paz+si]
        mov  [bcz],ax
        mov  ax,[msin]          ; its velocity: SPEEDS along the heading,
        imul word [SPEEDS+si]   ;  in 256ths of a unit a tick...
        sar  ax,1               ;  ...halved: the round's is in 128ths now
        mov  [bvx],ax           ; bvx = sin*128*speed
        mov  ax,[mcos]          ; AX = cos*256
        imul word [SPEEDS+si]   ; AX = cos*256*speed
        sar  ax,1               ; in 128ths
        mov  [bvz],ax           ; bvz = it
        mov  ax,[gtx+di]         ; the round, from the aeroplane's centre:
        sub  ax,[bcx]           ;  P
        mov  [bpx],ax           ; bpx = round - centre, east
        mov  ax,[gty+di]
        sub  ax,[bcy]           ; ...up
        mov  [bpy],ax
        mov  ax,[gtz+di]
        sub  ax,[bcz]           ; ...north
        mov  [bpz],ax
        mov  ax,[tvx+di]        ; its velocity against the aeroplane's
        sub  ax,[bvx]           ; R.x = vx - bvx
        mov  [brx],ax
        mov  ax,[tvy+di]        ; R.y = vy: the aeroplane flies level
        mov  [bry],ax
        mov  ax,[tvz+di]
        sub  ax,[bvz]           ; R.z = vz - bvz
        mov  [brz],ax
        mov  word [msum],0      ; ---- the pieces: lesson 21's NEWPLANE ----
        xor  bp,bp              ; BP = the face
.pc:    mov  bx,bp              ; BX = f
        shl  bx,1               ; *2
        shl  bx,1               ; *4
        add  bx,bp              ; *5: a face is five bytes
        add  bx,[mfb]           ; BX = &faces[f]
        mov  [fptr],bx          ; fptr = it
        mov  word [sumx],0      ; sum = 0
        mov  word [sumy],0
        mov  word [sumz],0
        xor  cx,cx              ; CX = k = 0: the corner
.c1:    mov  bx,[fptr]          ; BX = &faces[f]...
        add  bx,cx              ; ...+ k: its k-th corner number
        call VERTW              ; AX, DX, DI = the corner, turned
        add  [sumx],ax          ; sum += it
        add  [sumy],dx          ; ...up
        add  [sumz],di          ; ...north
        inc  cx                 ; k++
        cmp  cx,4               ; four corners?
        jb   .c1
        mov  ax,[sumx]          ; the centre: /4
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; /4
        mov  [cenx],ax          ; cen.x = it
        mov  ax,[sumy]
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; /4
        mov  [ceny],ax          ; cen.y
        mov  ax,[sumz]
        sar  ax,1               ; /2, keeping the sign
        sar  ax,1               ; /4
        mov  [cenz],ax          ; cen.z
        mov  si,[wbase]         ; this piece's word index, in the pool
        add  si,bp              ; + f...
        add  si,bp              ; ...*2: words
        mov  [wpi],si           ; kept: VERTW and AREA both use SI
        xor  cx,cx              ; the corners from the centre
.c2:    mov  bx,[fptr]          ; BX = &faces[f]...
        add  bx,cx              ; ...+ k
        call VERTW              ; AX, DX, DI = corner k, turned
        mov  si,[wpi]           ; SI = p*2...
        shl  si,1               ; *4
        shl  si,1               ; SI = piece*8: four words of corners
        add  si,cx              ; + k...
        add  si,cx              ; ...*2: corner k's word
        sub  ax,[cenx]          ; AX = corner - centre, east
        mov  [WOX+si],ax        ; WOX[p][k] = it
        sub  dx,[ceny]          ; up
        mov  [WOY+si],dx
        sub  di,[cenz]          ; north
        mov  [WOZ+si],di
        inc  cx                 ; k++
        cmp  cx,4
        jb   .c2
        call AREA               ; the mass: the area
        cmp  ax,8               ; at least 8 -
        jge  .m1                ;  a sliver still weighs something
        mov  ax,8
.m1:    mov  si,[wpi]           ; SI = p*2
        mov  [WM+si],ax         ; WM[p] = the mass
        add  [msum],ax          ; M += it
        call ISQRT              ; AX = its root: the size
        mov  [WSZ+si],ax        ; WSZ[p] = it
        mov  ax,[cenx]          ; the piece, where it is in the sky
        add  ax,[bcx]           ; W = bc + cen
        mov  [WX+si],ax
        mov  ax,[ceny]
        add  ax,[bcy]           ; + bc.y
        mov  [WY+si],ax
        mov  ax,[cenz]
        add  ax,[bcz]           ; + bc.z
        mov  [WZ+si],ax
        mov  ax,[cenx]          ; and its centre from the aeroplane's, kept
        mov  [WRX+si],ax        ;  for the blast
        mov  ax,[ceny]
        mov  [WRY+si],ax        ; WR = cen
        mov  ax,[cenz]
        mov  [WRZ+si],ax
        mov  ax,[bvx]           ; the aeroplane's velocity
        mov  [WVX+si],ax        ; WV = bv: before the blast, it flies whole
        mov  word [WVY+si],0
        mov  ax,[bvz]
        mov  [WVZ+si],ax
        xor  ax,ax              ; AX = 0
        mov  [WA+si],ax         ; no tumble yet
        mov  [WB+si],ax
        mov  bx,si
        shr  bx,1               ; BX = the piece's byte index
        mov  [WFX+bx],al        ; no fractions
        mov  [WFY+bx],al
        mov  [WFZ+bx],al
        mov  [WLAND+bx],al      ; in the air
        mov  di,[fptr]          ; DI = &faces[f]
        mov  al,[di+4]          ; its colour
        mov  [WCOL+bx],al       ; WCOL[p] = it
        inc  bp                 ; f++
        cmp  bp,[wcnt]          ; all faces?
        jb   .pc
        mov  word [sjx],0       ; ---- PASS 1: the pushes, summed ----
        mov  word [sjx+2],0     ; SJ = 0, three double words
        mov  word [sjy],0
        mov  word [sjy+2],0
        mov  word [sjz],0
        mov  word [sjz+2],0
        xor  bp,bp              ; BP = p = 0
.p1:    mov  si,[wbase]         ; SI = the piece's word index
        add  si,bp              ; + p...
        add  si,bp              ; ...*2: words
        mov  ax,[WRX+si]        ; d = centre - P
        sub  ax,[bpx]           ; d.x
        mov  [DJX+si],ax
        mov  ax,[WRY+si]
        sub  ax,[bpy]           ; d.y
        mov  [DJY+si],ax
        mov  ax,[WRZ+si]
        sub  ax,[bpz]           ; d.z
        mov  [DJZ+si],ax
        mov  ax,[DJX+si]        ; d^2: a word, |d| < 60 in the sky's units
        imul ax                 ; AX = d.x * d.x
        mov  bx,ax              ; BX = it
        mov  ax,[DJY+si]
        imul ax                 ; AX = d.y * d.y
        add  bx,ax              ; BX += it
        mov  ax,[DJZ+si]
        imul ax                 ; AX = d.z * d.z
        add  bx,ax              ; BX = d^2
        add  bx,64              ; + the softening
        mov  ax,KBLAST2 and 0FFFFh  ; DX:AX = KBLAST2 - past a word, so in two
        mov  dx,KBLAST2 shr 16      ;  halves
        div  bx                 ; s = KBLAST2 / it (< 2500: d^2+64 >= 64)
        mov  cx,ax              ; CX = s
        mov  ax,[DJX+si]        ; J = s * d, into the sums
        imul cx                 ; DX:AX = s * d.x
        mov  [DJX+si],ax        ; DJ.x = it (a word holds it)
        add  [sjx],ax           ; SJ.x += it: low word...
        adc  [sjx+2],dx         ; ...high word, with the carry
        mov  ax,[DJY+si]
        imul cx                 ; DX:AX = s * d.y
        mov  [DJY+si],ax
        add  [sjy],ax           ; SJ.y += it: low word...
        adc  [sjy+2],dx         ; ...high, with the carry
        mov  ax,[DJZ+si]
        imul cx                 ; DX:AX = s * d.z
        mov  [DJZ+si],ax
        add  [sjz],ax           ; SJ.z += it
        adc  [sjz+2],dx         ; ...with the carry
        inc  bp                 ; p++
        cmp  bp,[wcnt]
        jb   .p1
        mov  bx,[msum]          ; ---- SUM(J)/M, and the round's share ----
        mov  ax,[sjx]           ; DX:AX = SJ.x
        mov  dx,[sjx+2]
        idiv bx                 ; AX = SJ.x / M
        mov  [cjx],ax           ; cj.x = it
        mov  ax,[sjy]
        mov  dx,[sjy+2]
        idiv bx                 ; SJ.y / M
        mov  [cjy],ax
        mov  ax,[sjz]
        mov  dx,[sjz+2]
        idiv bx                 ; SJ.z / M
        mov  [cjz],ax
        mov  ax,[brx]           ; the round: ROUNDM * its velocity / M
        mov  cx,ROUNDM          ; CX = the round's mass
        imul cx                 ; DX:AX = ROUNDM * R.x
        idiv bx                 ; AX = / M
        mov  [shx],ax           ; sh.x = it
        mov  ax,[bry]
        imul cx                 ; ROUNDM * R.y
        idiv bx                 ; / M
        mov  [shy],ax
        mov  ax,[brz]
        imul cx                 ; ROUNDM * R.z
        idiv bx                 ; / M
        mov  [shz],ax
        xor  bp,bp              ; ---- PASS 2: the new velocities, the spins
.p2:    mov  si,[wbase]         ; SI = the piece's word index
        add  si,bp              ; + p...
        add  si,bp              ; ...*2: words
        mov  bx,[WM+si]         ; BX = m
        mov  ax,[DJX+si]        ; AX = J.x
        cwd                     ; DX:AX = it, signed
        idiv bx                 ; AX = J.x / m
        sub  ax,[cjx]           ; - SUM(J)/M: no net push
        add  ax,[shx]           ; + the round's share
        add  [WVX+si],ax        ; WV.x += it
        mov  ax,[DJY+si]        ; the same, up
        cwd
        idiv bx                 ; J.y / m
        sub  ax,[cjy]           ; - SUM(J)/M
        add  ax,[shy]           ; + the round's share
        add  [WVY+si],ax        ; WV.y += it
        mov  ax,[DJZ+si]        ; ...and north
        cwd
        idiv bx                 ; J.z / m
        sub  ax,[cjz]           ; - SUM(J)/M
        add  ax,[shz]           ; + the round's share
        add  [WVZ+si],ax        ; WV.z += it
        mov  ax,bx              ; AX = m
        mul  word [WSZ+si]      ; AX = m * size
        mov  bx,ax              ; BX = m*size
        mov  ax,[DJZ+si]        ; a push north turns it one way...
        call SPINOF             ; AX = the spin
        mov  [WWA+si],ax        ; WWA[p] = it
        mov  ax,[DJX+si]        ; ...a push east, the other
        call SPINOF
        mov  [WWB+si],ax        ; WWB[p] = it
        inc  bp                 ; p++
        cmp  bp,[wcnt]
        jb   .p2
        ret

; ---- SPINOF: AX = a push part, BX = m*size -> the spin, clamped -----------
;  Eight times lesson 21's: its push was in eight-times units, per frame.
;  In C:   s = j * 8 / msz;   return clamp(s, -SPINMAX, SPINMAX);
SPINOF: mov  cx,8               ; CX = 8
        imul cx                 ; DX:AX = J*8
        idiv bx                 ; AX = J*8 / (m*size)
        cmp  ax,SPINMAX         ; too fast one way?
        jle  .a
        mov  ax,SPINMAX         ;   the most it may
.a:     cmp  ax,-SPINMAX        ; ...or the other?
        jge  .b
        mov  ax,-SPINMAX
.b:     ret

; ---- VERTW: BX = &face[f][k] -> AX, DX, DI = that vertex, turned by the
;  heading (msin, mcos) - MODELDRAW's turn, one unit a cell. Clobbers SI.
;  In C:   v = verts[face[f][k]];
;          x = (v.x*cos + v.z*sin) / 256;   y = v.y;
;          z = (v.z*cos - v.x*sin) / 256;
VERTW:  mov  al,[bx]            ; AL = the corner's vertex number
        xor  ah,ah              ; AX = v
        mov  si,ax              ; SI = v
        shl  si,1               ; *2
        add  si,ax              ; *3
        add  si,si              ; SI = v*6
        add  si,[mvb]           ; SI = &verts[v]: three words
        push cx
        mov  ax,[si]            ; x' = (x cos + z sin)/256
        imul word [mcos]        ; AX = x*cos (the low word is enough)
        mov  cx,ax              ; CX = it
        mov  ax,[si+4]          ; AX = z
        imul word [msin]        ; AX = z*sin
        add  ax,cx              ; AX = x cos + z sin
        mov  al,ah              ; /256 (the middle bytes; |x| < 32)
        cbw                     ; AX = it, signed
        mov  [vwx],ax           ; kept: AX is needed below
        mov  ax,[si+4]          ; z' = (z cos - x sin)/256
        imul word [mcos]        ; AX = z*cos
        mov  cx,ax              ; CX = it
        mov  ax,[si]            ; AX = x
        imul word [msin]        ; AX = x*sin
        sub  cx,ax              ; CX = z cos - x sin
        mov  al,ch              ; /256
        cbw                     ; AX = it, signed
        mov  di,ax              ; DI = z'
        mov  dx,[si+2]          ; y
        mov  ax,[vwx]           ; AX = x'
        pop  cx
        ret

; ---- VERTC: BX = &face[f][k] -> AX, DX, DI = that vertex, in cells -------
;  In C:   v = verts[face[f][k]];   return (v.x, v.y, v.z);
VERTC:  mov  al,[bx]            ; AL = the vertex number
        xor  ah,ah              ; AX = v
        mov  si,ax              ; SI = v
        shl  si,1               ; *2
        add  si,ax              ; *3
        add  si,si              ; SI = v*6
        add  si,[mvb]           ; SI = &verts[v]
        mov  ax,[si]            ; AX = x
        mov  dx,[si+2]          ; DX = y
        mov  di,[si+4]          ; DI = z
        ret

; ---- AREA, ISQRT32, ISQRT: lesson 21's, word for word --------------------
;  AREA, in C:
;      d1 = c2 - c0;  d2 = c3 - c1;             /* the diagonals */
;      n  = d1 x d2;                             /* the cross product */
;      return isqrt32(n.x*n.x + n.y*n.y + n.z*n.z) / 2;
AREA:   mov  bx,[fptr]          ; BX = &face[f]...
        add  bx,2               ; ...corner 2
        call VERTC              ; AX, DX, DI = it
        mov  [d1x],ax           ; d1 = c2...
        mov  [d1y],dx
        mov  [d1z],di
        mov  bx,[fptr]          ; corner 0
        call VERTC
        sub  [d1x],ax           ; ...- c0
        sub  [d1y],dx           ; ...up
        sub  [d1z],di           ; ...north
        mov  bx,[fptr]
        add  bx,3               ; corner 3
        call VERTC
        mov  [d2x],ax           ; d2 = c3...
        mov  [d2y],dx
        mov  [d2z],di
        mov  bx,[fptr]
        inc  bx                 ; corner 1
        call VERTC
        sub  [d2x],ax           ; ...- c1
        sub  [d2y],dx           ; ...up
        sub  [d2z],di           ; ...north
        mov  ax,[d1y]           ; n = d1 x d2
        imul word [d2z]         ; AX = d1y*d2z
        mov  cx,ax              ; CX = it
        mov  ax,[d1z]
        imul word [d2y]         ; AX = d1z*d2y
        sub  cx,ax              ; CX = d1y*d2z - d1z*d2y
        mov  [nxx],cx           ; n.x = it
        mov  ax,[d1z]
        imul word [d2x]         ; AX = d1z*d2x
        mov  cx,ax
        mov  ax,[d1x]
        imul word [d2z]         ; AX = d1x*d2z
        sub  cx,ax              ; CX = d1z*d2x - d1x*d2z
        mov  [nyy],cx           ; n.y = it
        mov  ax,[d1x]
        imul word [d2y]         ; AX = d1x*d2y
        mov  cx,ax
        mov  ax,[d1y]
        imul word [d2x]         ; AX = d1y*d2x
        sub  cx,ax              ; CX = d1x*d2y - d1y*d2x
        mov  [nzz],cx           ; n.z = it
        mov  ax,[nxx]           ; |n|^2, a double word
        imul ax                 ; DX:AX = n.x^2
        mov  [t32],ax           ; t32 = it
        mov  [t32+2],dx
        mov  ax,[nyy]
        imul ax                 ; DX:AX = n.y^2
        add  [t32],ax           ; t32 += it, with the carry
        adc  [t32+2],dx         ; ...high, with the carry
        mov  ax,[nzz]
        imul ax                 ; DX:AX = n.z^2
        add  [t32],ax           ; t32 += it: low...
        adc  [t32+2],dx         ; ...high, with the carry
        call ISQRT32            ; AX = |n|
        shr  ax,1               ; half: the area
        ret
;  ISQRT32, in C - Newton, ten rounds from 16384:
;      if (t32 == 0) return 0;
;      g = 16384;
;      for (i = 0; i < 10; i++) { n = (t32 / g + g) / 2; if (!n) return 0; g = n; }
;      return g;
ISQRT32:
        mov  ax,[t32]           ; nought?
        or   ax,[t32+2]         ;  both words
        jz   .x                 ;   yes: AX = 0
        mov  bx,16384           ; BX = g, the first guess
        mov  cx,10              ; ten rounds
.r:     mov  ax,[t32]           ; DX:AX = t32
        mov  dx,[t32+2]
        div  bx                 ; AX = t32 / g
        add  ax,bx              ; + g
        shr  ax,1               ; /2: the better guess
        jz   .x                 ;   nought: done
        mov  bx,ax              ; g = it
        loop .r
        mov  ax,bx              ; AX = g
.x:     ret
;  ISQRT, in C - a small root by counting:  for (r = 1; r*r < ax; r++);
ISQRT:  push bx
        push dx
        mov  bx,ax              ; BX = the number
        xor  ax,ax              ; AX = r = 0
.l:     inc  ax                 ; r++
        push ax
        mul  ax                 ; AX = r*r
        cmp  ax,bx              ; still below?
        pop  ax
        jb   .l                 ;   yes: the next r
        pop  dx
        pop  bx
        ret

; ============================================================================
;  WRKUPD - wreck slot BX, one tick of lesson 21's laws, per TICK now:
;      v.y -= TGRAV;  v -= v/32;  pos += v;  a += spin;
;      on the island's ground: stopped dead.
;  A slot is let go 30 seconds after the hit.
;  In C:
;      if (!wact[w]) return;
;      if (++wtime[w] >= WKEEP) { wact[w] = 0; return; }
;      for (p = w*MAXP; p < w*MAXP + wn[w]; p++) {
;          if (WLAND[p]) continue;
;          WVY[p] -= TGRAV;  air(&WVX[p]);  air(&WVY[p]);  air(&WVZ[p]);
;          WA[p] = (WA[p] + WWA[p]) & 4095;  WB[p] = (WB[p] + WWB[p]) & 4095;
;          adv(&WX[p], &WFX[p], WVX[p]);  ... y, z the same
;          g = groundat(WX[p], WZ[p]);
;          if (WY[p] <= g) { WY[p] = g;  WLAND[p] = 1; }
;      }
; ============================================================================
WRKUPD: cmp  byte [wact+bx],0   ; in use?
        je   .x                 ;   no
        mov  si,bx              ; SI = w...
        add  si,si              ; ...*2
        inc  word [wtime+si]    ; wtime[w]++
        cmp  word [wtime+si],WKEEP  ; kept long enough?
        jb   .on                ;   not yet
        mov  byte [wact+bx],0   ; gone
.x:     ret
.on:    mov  ax,MAXP*2          ; AX = a slot's words
        mul  bx                 ; AX = w * MAXP*2
        mov  [wbase],ax         ; wbase = it
        mov  al,[wn+bx]         ; AL = its pieces
        xor  ah,ah              ; AX = it
        mov  [wcnt],ax          ; wcnt = it
        xor  bp,bp              ; BP = p = 0
.p:     mov  si,[wbase]         ; SI = the slot's start...
        add  si,bp              ; ...+ p...
        add  si,bp              ; SI = the piece's word index
        mov  bx,si
        shr  bx,1               ; BX = its byte index
        cmp  byte [WLAND+bx],0  ; on the ground?
        jne  .n                 ;   yes: it lies still
        sub  word [WVY+si],TGRAV    ; gravity
        lea  di,[WVX+si]        ; the air: v/32
        call AIR                ; WVX -= WVX/32
        lea  di,[WVY+si]
        call AIR                ; WVY -= WVY/32
        lea  di,[WVZ+si]
        call AIR                ; WVZ -= WVZ/32
        mov  ax,[WWA+si]        ; the turn
        add  [WA+si],ax         ; WA += its spin
        and  word [WA+si],4095  ; 4096 sixteenths: the whole circle
        mov  ax,[WWB+si]
        add  [WB+si],ax         ; WB += its spin
        and  word [WB+si],4095  ; the whole circle
        push si                 ; pos += v
        mov  ax,[WVX+si]        ; AX = vx
        lea  dx,[WFX+bx]        ; DX = &the fraction
        lea  si,[WX+si]         ; SI = &the units
        call ADV                ; WX.WFX += vx
        pop  si
        push si
        mov  ax,[WVY+si]
        lea  dx,[WFY+bx]
        lea  si,[WY+si]
        call ADV                ; WY.WFY += vy
        pop  si
        push si
        mov  ax,[WVZ+si]
        lea  dx,[WFZ+bx]
        lea  si,[WZ+si]
        call ADV                ; WZ.WFZ += vz
        pop  si
        push bx                 ; the ground under it
        mov  ax,[WX+si]         ; AX = x
        mov  dx,[WZ+si]         ; DX = z
        call GROUNDAT           ; AX = the ground's height there
        pop  bx
        cmp  [WY+si],ax         ; above it?
        jg   .n                 ;   yes: falling still
        mov  [WY+si],ax         ; on it, and still
        mov  byte [WLAND+bx],1  ; WLAND[p] = 1
.n:     inc  bp                 ; p++
        cmp  bp,[wcnt]          ; all of them?
        jb   .p
        ret

; ---- AIR: the word at DI loses 1/32 of itself, rounded towards nought ----
;  In C:   *di -= *di / 32;     - C's / rounds towards nought, and SAR does
;  not for a negative number, so 31 is added first: the C answer, by hand
AIR:    mov  ax,[di]            ; AX = v
        or   ax,ax              ; negative?
        jns  .p                 ;   no
        add  ax,31              ;   yes: round towards nought
.p:     mov  cl,5               ; CL = 5
        sar  ax,cl              ; AX = v/32
        sub  [di],ax            ; v -= it
        ret

; ---- GROUNDAT: AX = x, DX = z -> AX = the ground's height at that node ----
;  The node, as TERRPREP finds the one under the eye: (x + BIAS) >> 10.
;  In C:   return worldh(hget((x + BIAS) >> 10, (z + BIAS) >> 10)) << VEXAG;
GROUNDAT:
        push si
        add  ax,BIAS            ; AX = x + BIAS: never negative
        mov  cl,2
        shr  ax,cl              ; >> 2...
        mov  cl,8
        shr  ax,cl              ; AX = the column
        mov  bx,ax              ; BX = it
        add  dx,BIAS            ; the same for z
        mov  cl,2
        shr  dx,cl              ; >> 2...
        mov  cl,8
        shr  dx,cl              ; DX = the row
        call HGET               ; AL = the map byte
        xor  ah,ah              ; AX = it
        call WORLDH             ; AX = the world height
        mov  cl,VEXAG           ; CL = the hills' exaggeration
        shl  ax,cl              ; AX <<= it: the ground's height in units
        pop  si
        ret

; ============================================================================
;  WRKDRAW - the wrecks, through the eye. Each corner is lesson 21's turn
;  of its offset by the piece's two angles, plus the piece's place; then
;  the ground's own ROTXZ takes it into the eye's space, and FACEFILL
;  pitches, banks and fills it. The pieces of a wreck in painter's order.
;  In C:
;      for (w = 0; w < 2; w++) if (wact[w]) {
;          p = w*MAXP;                        /* the first piece decides */
;          if (abs(WX[p]-camx) < 12000 && abs(WZ[p]-camz) < 12000) wrk1(w);
;      }
; ============================================================================
WRKDRAW:
        mov  word [wdk],0       ; wdk = w = 0
.w:     mov  bx,[wdk]           ; BX = w
        cmp  byte [wact+bx],0   ; in use?
        je   .wn                ;   no
        mov  ax,MAXP*2          ; AX = a slot's words
        mul  bx                 ; AX = w * MAXP*2
        mov  [wbase],ax         ; wbase = it
        mov  al,[wn+bx]         ; its pieces
        xor  ah,ah              ; AX = it
        mov  [wcnt],ax          ; wcnt = them
        mov  si,[wbase]         ; far away? the first piece decides
        mov  ax,[WX+si]         ; AX = x...
        sub  ax,[camx]          ; ...from the eye
        call ABS                ; AX = |dx|
        cmp  ax,12000           ; past 12000?
        jae  .wn                ;   yes: not drawn
        mov  ax,[WZ+si]         ; the same for z
        sub  ax,[camz]          ; AX = dz
        call ABS
        cmp  ax,12000
        jae  .wn
        call WRK1               ; draw this wreck
.wn:    inc  word [wdk]         ; w++
        cmp  word [wdk],2       ; both?
        jb   .w
        ret

;  WRK1 - one wreck. In C (sin and cos *256, angles in 16ths of a step):
;      for each piece p, for each corner k:
;          a = WA[p] >> 4;  b = WB[p] >> 4;          /* the tumble */
;          y1 = (WOY*cos a - WOZ*sin a) / 256;       /* turned by a... */
;          z1 = (WOY*sin a + WOZ*cos a) / 256;
;          x2 = (WOX*cos b + z1*sin b) / 256;        /* ...then by b */
;          z2 = (z1*cos b - WOX*sin b) / 256;
;          CAY = WY + y1 - camy;                     /* from the eye */
;          (CAX, CAZ) = rotxz(WX + x2 - camx, WZ + z2 - camz);
;      depth[p] = the mean of its four CAZ, by halves of halves;
;      sort the pieces far to near (a bubble: twelve at most);
;      for each piece: COLOR = WCOL;  facefill(its four corners);
WRK1:   xor  bp,bp              ; ---- every corner, into the eye's space
.pc:    mov  si,[wbase]         ; SI = the piece's word index
        add  si,bp              ; + p...
        add  si,bp              ; ...*2: words
        mov  ax,[WA+si]         ; the piece's two angles
        mov  cl,4
        shr  ax,cl              ; AX = a: 16ths to steps
        push si
        push ax
        call SINQ               ; AX = sin a * 256
        mov  [sa],ax            ; sa = it
        pop  ax
        add  ax,64              ; + a quarter
        call SINQ               ; AX = cos a * 256
        mov  [ca],ax            ; ca = it
        pop  si
        mov  ax,[WB+si]         ; the same for b
        mov  cl,4
        shr  ax,cl              ; AX = b
        push si
        push ax
        call SINQ               ; sin b
        mov  [sb],ax
        pop  ax
        add  ax,64              ; + a quarter: the cosine
        call SINQ               ; cos b
        mov  [cb],ax
        pop  si
        mov  [wpi],si           ; wpi = the piece
        xor  cx,cx              ; CX = k = 0
.k:     mov  si,[wpi]           ; SI = p*2...
        shl  si,1               ; *4
        shl  si,1               ; *8
        add  si,cx              ; + k...
        add  si,cx              ; SI = corner's word index
        push cx
        mov  ax,[WOY+si]        ; y' = (y ca - z sa)/256
        imul word [ca]          ; DX:AX = y*ca
        mov  al,ah              ; /256: the middle bytes
        mov  ah,dl
        mov  bx,ax              ; BX = it
        mov  ax,[WOZ+si]
        imul word [sa]          ; DX:AX = z*sa
        mov  al,ah              ; /256
        mov  ah,dl
        sub  bx,ax              ; BX = y ca - z sa
        mov  [ry1],bx           ; y1 = it
        mov  ax,[WOY+si]        ; z' = (y sa + z ca)/256
        imul word [sa]          ; y*sa
        mov  al,ah
        mov  ah,dl              ; /256
        mov  bx,ax
        mov  ax,[WOZ+si]
        imul word [ca]          ; z*ca
        mov  al,ah
        mov  ah,dl              ; /256
        add  bx,ax              ; BX = y sa + z ca
        mov  [rz1],bx           ; z1 = it
        mov  ax,[WOX+si]        ; x" = (x cb + z' sb)/256
        imul word [cb]          ; x*cb
        mov  al,ah
        mov  ah,dl              ; /256
        mov  bx,ax
        mov  ax,[rz1]
        imul word [sb]          ; z1*sb
        mov  al,ah
        mov  ah,dl              ; /256
        add  bx,ax              ; BX = x cb + z1 sb
        mov  [rx2],bx           ; x2 = it
        mov  ax,[rz1]           ; z" = (z' cb - x sb)/256
        imul word [cb]          ; z1*cb
        mov  al,ah
        mov  ah,dl              ; /256
        mov  bx,ax
        mov  ax,[WOX+si]
        imul word [sb]          ; x*sb
        mov  al,ah
        mov  ah,dl              ; /256
        sub  bx,ax              ; BX = z1 cb - x sb
        mov  [rz2],bx           ; z2 = it
        push si
        mov  si,[wpi]           ; SI = the piece
        mov  ax,[WX+si]         ; the corner in the world, from the eye
        add  ax,[rx2]           ; + x2
        sub  ax,[camx]          ; - the eye
        mov  [wdx],ax           ; ROTXZ's input, east
        mov  ax,[WZ+si]
        add  ax,[rz2]           ; + z2
        sub  ax,[camz]          ; - the eye
        mov  [wdz],ax           ; ...north
        mov  ax,[WY+si]
        add  ax,[ry1]           ; + y1
        sub  ax,[camy]          ; - the eye: the height needs no turn
        pop  si
        mov  [CAY+si],ax        ; CAY = it
        call ROTXZ              ; turned by your heading
        mov  ax,[rc_x]          ; AX = across
        mov  [CAX+si],ax        ; CAX = it
        mov  ax,[rc_z]          ; AX = ahead
        mov  [CAZ+si],ax        ; CAZ = it
        pop  cx
        inc  cx                 ; k++
        cmp  cx,4
        jb   .k
        inc  bp                 ; the next piece
        cmp  bp,[wcnt]
        jb   .pc
        xor  si,si              ; ---- depths: halves of halves ----
.fd:    mov  bx,[wbase]         ; BX = the slot's start...
        add  bx,si              ; + p...
        add  bx,si              ; BX = the piece's word index
        shl  bx,1               ; *2
        shl  bx,1               ; BX = its corners
        mov  cx,[CAZ+bx]        ; (z0 + z1)/2...
        add  cx,[CAZ+bx+2]      ; + z1
        sar  cx,1               ; CX = (z0 + z1)/2
        mov  dx,[CAZ+bx+4]      ; (z2 + z3)/2...
        add  dx,[CAZ+bx+6]      ; + z3
        sar  dx,1               ; DX = (z2 + z3)/2
        add  cx,dx              ; ...and the two halves
        sar  cx,1               ; CX = the mean: no overflow on the way
        mov  bx,si
        add  bx,bx              ; BX = p*2
        mov  [FCD+bx],cx        ; depth[p] = it
        mov  ax,si
        mov  [FCO+si],al        ; order[p] = p
        inc  si                 ; p++
        cmp  si,[wcnt]
        jb   .fd
        mov  cx,[wcnt]          ; ---- the bubble ----
        dec  cx                 ; n-1 passes
.bs:    push cx
        xor  si,si              ; SI = j = 0
.bi:    mov  bx,si
        add  bx,bx              ; BX = j*2
        mov  ax,[FCD+bx]        ; AX = depth[j]
        cmp  ax,[FCD+bx+2]      ; nearer than depth[j+1]?
        jge  .nsw               ;   no: in order
        xchg ax,[FCD+bx+2]      ; swap the depths...
        mov  [FCD+bx],ax
        mov  al,[FCO+si]        ; ...and the pieces
        xchg al,[FCO+si+1]
        mov  [FCO+si],al
.nsw:   inc  si                 ; j++
        mov  bx,[wcnt]
        dec  bx                 ; BX = n-1
        cmp  si,bx
        jb   .bi
        pop  cx
        loop .bs
        mov  word [pfc],0       ; ---- paint, far to near ----
.df:    mov  si,[pfc]           ; SI = the place in the order
        mov  al,[FCO+si]        ; AL = the piece there
        xor  ah,ah              ; AX = it
        mov  bx,[wbase]
        shr  bx,1               ; BX = the slot's first piece, bytes
        add  bx,ax              ; + the piece
        mov  dl,[WCOL+bx]       ; DL = its colour
        mov  [COLOR],dl         ; COLOR = it
        shl  bx,1               ; *2
        shl  bx,1               ; *4
        shl  bx,1               ; BX = the piece's corners, bytes
        xor  di,di              ; DI = corner k*2 = 0
.dc:    mov  ax,[CAX+bx]        ; the four corners, into FACEFILL's IX/IY/IZ
        mov  [IX+di],ax
        mov  ax,[CAY+bx]
        mov  [IY+di],ax
        mov  ax,[CAZ+bx]
        mov  [IZ+di],ax
        add  bx,2               ; the next corner
        add  di,2               ; DI: the next of IX/IY/IZ
        cmp  di,8               ; four?
        jb   .dc
        call FACEFILL           ; pitched, banked, filled
        inc  word [pfc]         ; the next piece
        mov  ax,[wcnt]
        cmp  [pfc],ax
        jb   .df
        ret

; ============================================================================
;  TRCDRAW - each round a streak from where it is to half a tick back;
;  the spark where yours struck; and the red sky put back after a hit.
;  In C:
;      if (pflash && --pflash == 0) daynight();          /* blue again */
;      for (t = 0; t < 16; t++) if (tact[t]) {
;          r = rnd16();                                  /* it flickers */
;          COLOR = tact[t] == 1 ? PTRC : ATRC;           /* whose... */
;          if ((r & 0x3000) == 0) COLOR = the other one; /* ...1 in 4 */
;          head = wproj(gt[t]);  tail = wproj(gt[t] - tv[t]/512);
;          tail.x += (r >> 8 & 3) - 1;  tail.y += (r >> 10 & 3) - 1;
;          if (both in front) line(head, tail);
;      }
;      if (spark) { spark--;  a yellow star at wproj(hp2); }
;      hitbands();
; ============================================================================
TRCDRAW:
        cmp  byte [pflash],0    ; the red sky's frames
        je   .nf                ;   none
        dec  byte [pflash]      ; pflash--
        jnz  .nf                ;   still red
        call DAYNIGHT           ; the sky's own colour back
.nf:    xor  bx,bx              ; BX = t = 0
.t:     cmp  byte [tact+bx],0   ; in the air?
        je   .tn                ;   no
        push bx
        mov  di,bx
        add  di,di              ; DI = t*2
        call RND16              ; AX = a random word: A TRACER BURNS, and
        mov  [trnd],ax          ;  flickers - OWL FLY III's, yellow and red
        mov  dl,PTRC            ; yours mostly yellow...
        mov  dh,ATRC            ;  ...with red
        cmp  byte [tact+bx],1   ; yours?
        je   .c
        xchg dl,dh              ; theirs mostly red, with yellow
.c:     test ax,3000h           ; the top bits are the LCG's good ones: one
        jnz  .c2                ;  frame in four, nought here...
        mov  dl,dh              ;  ...and the other colour
.c2:    mov  [COLOR],dl         ; COLOR = it
        mov  ax,[gtx+di]         ; the head
        mov  dx,[gty+di]
        mov  cx,[gtz+di]
        call WPROJ              ; AX, DX = the screen
        jc   .tp                ;   behind the eye: not drawn
        mov  [sx0],ax           ; the line's first end
        mov  [sy0],dx
        mov  ax,[tvx+di]        ; the tail: half a tick back - v/512
        mov  cl,8               ; (128ths now: /256 is half a tick)
        sar  ax,cl              ; AX = vx/256 in 128ths
        neg  ax                 ; backwards
        add  ax,[gtx+di]        ; AX = x - vx/512
        push ax
        mov  ax,[tvy+di]
        mov  cl,8
        sar  ax,cl              ; vy/256 in 128ths: half a tick
        neg  ax                 ; backwards
        add  ax,[gty+di]        ; y - vy/512
        mov  dx,ax              ; DX = it
        mov  ax,[tvz+di]
        mov  cl,8
        sar  ax,cl              ; vz/256 in 128ths
        neg  ax                 ; backwards
        add  ax,[gtz+di]        ; z - vz/512
        mov  cx,ax              ; CX = it
        pop  ax                 ; AX = x
        call WPROJ              ; AX, DX = the tail on the screen
        jc   .tp
        mov  cx,[trnd]          ; A PINCH OF TUMBLE on the tail, the game's:
        mov  cl,ch              ;  CL = the random word's high byte
        and  cx,3               ; CX = 0..3
        dec  cx                 ; CX = -1..2 pixels
        add  ax,cx              ; the tail's x, shaken
        mov  cx,[trnd]          ; the next two bits...
        mov  cl,ch
        shr  cl,1
        shr  cl,1               ; CL = the high byte >> 2
        and  cx,3               ; CX = 0..3
        dec  cx                 ; -1..2
        add  dx,cx              ; the tail's y, shaken
        mov  [sx1],ax           ; the line's other end
        mov  [sy1],dx
        call CLIPLINE           ; cut to the screen; CF if none of it is on
        jc   .tp
        call WLINE              ; the streak, in the world
.tp:    pop  bx
.tn:    inc  bx                 ; t++
        cmp  bx,NTRC
        jb   .t
        cmp  byte [spark],0     ; ---- the spark ----
        je   .x
        dec  byte [spark]       ; spark--
        mov  ax,[hpx2]          ; where it struck
        mov  dx,[hpy2]
        mov  cx,[hpz2]
        call WPROJ              ; on the screen
        jc   .x
        mov  [msx],ax           ; kept: two lines from it
        mov  [msy],dx
        mov  byte [COLOR],PTRC  ; yellow
        mov  ax,[msx]           ; a star: across...
        sub  ax,3               ; from x-3...
        mov  [sx0],ax
        add  ax,6               ; ...to x+3
        mov  [sx1],ax
        mov  ax,[msy]
        mov  [sy0],ax           ; on its own row
        mov  [sy1],ax
        call MLINE
        mov  ax,[msx]           ; ...and down
        mov  [sx0],ax
        mov  [sx1],ax
        mov  ax,[msy]
        sub  ax,3               ; from y-3...
        mov  [sy0],ax
        add  ax,6               ; ...to y+3
        mov  [sy1],ax
        call MLINE
.x:     jmp  HITBANDS           ; the flare, last: its RET is ours

; ---- HITBANDS: you are hit - the world flares red and yellow ------------
;  OWL FLY III's HITFLSHF, SYM.INC: BANDS, not a wash. There is no alpha in
;  a 256-colour buffer, so a full flood would only replace the picture;
;  every second, third, fourth row filled lets the world show between them,
;  and it reads as a flare rather than a curtain. The stride widens frame
;  by frame - 2, 3, 4 - so it thins out on its own, and it lasts three
;  frames of the five the sky stays red. Drawn after the world and before
;  the HUD, so the gunsight and the tapes stay readable on top of it.
;  In C:
;      if (dying || pflash < 2) return;        /* TRCDRAW counted it: 4 3 2 */
;      stride = 6 - pflash;
;      for (y = 0; y < 480; y++) if ((y/2) % stride == 0)
;          memset(world + y*640, ((y/2) & 2) ? PTRC : ATRC, 640);
;  IN THE WORLD now, 640 x 480: a band is two rows, as one row was on the
;  smaller screen, so the flare looks as it did.
HITBANDS:
        cmp  byte [dying],0     ; going down has a picture of its own
        jne  .x
        mov  bl,[pflash]        ; BL = the red sky's frames left
        cmp  bl,2               ; the first three of the five?
        jb   .x                 ;   no: only the sky now
        xor  bh,bh              ; BX = pflash
        neg  bx                 ; BX = -pflash
        add  bx,6               ; BX = 6 - pflash: the stride, 2 3 4
        push es
        mov  es,[bufseg]        ; ES = the back buffer
        cld                     ; STOSB walks forwards
        xor  esi,esi            ; ESI = y = 0
.row:   mov  ax,si              ; AX = y
        shr  ax,1               ; AX = y / 2: a band is two rows
        xor  dx,dx              ; DX:AX = y / 2
        div  bx                 ; DX = (y/2) % stride
        or   dx,dx              ; one of this frame's bands?
        jnz  .nx                ;   no
        mov  al,ATRC            ; red...
        test si,4               ; ...and every other pair of bands
        jz   .c1
        mov  al,PTRC            ; ...yellow
.c1:    imul edi,esi,SCRW       ; EDI = y * 640: the row's first byte
        mov  ecx,SCRW           ; the whole row
        rep  stosb              ; memset(world + y*640, AL, 640)
.nx:    inc  esi                ; y++
        cmp  esi,SCRH           ; all 480 rows?
        jb   .row
        xor  edi,edi            ; the top halves nought again: EDI ends past
        xor  esi,esi            ;  64K, and REAL's code after us sets DI, SI
        pop  es
.x:     ret

; ---- WPROJ: a world point AX, DX, CX -> the screen AX, DX; CF if behind --
;  The eye's turn (ROTXZ), then PPOINT's pitch and lens. Keeps BX, DI.
;  In C:   (x, z) = rotxz(p.x - camx, p.z - camz);  y = p.y - camy;
;          if (z < NEARZ) return BEHIND;   return ppoint(x, y, z);
WPROJ:  push bx
        push di
        sub  ax,[camx]          ; from the eye, east
        mov  [wdx],ax
        sub  cx,[camz]          ; ...north
        mov  [wdz],cx
        sub  dx,[camy]          ; ...up
        push dx
        call ROTXZ              ; turned by your heading
        pop  dx
        mov  ax,[rc_x]          ; AX = across
        mov  cx,[rc_z]          ; CX = ahead
        cmp  cx,NEARZ           ; behind the eye?
        jl   .b
        call PPOINT             ; AX, DX = the screen; CF if behind
        pop  di
        pop  bx
        ret
.b:     pop  di
        pop  bx
        stc                     ; CF = 1: behind
        ret

; ---- GUNWORDS: the belt and the hull, under the instruments ------------
;  In C:   sprintf(HGUN, "GUN %3d  HULL %d", ammo, hull);  txt(8, 144, HGUN);
GUNWORDS:
        mov  ax,[ammo]          ; "GUN nnn"
        mov  di,HGUN+6          ; DI = the last digit's place
        mov  cx,3               ; three digits
        mov  byte [nfill],' '   ; leading noughts as spaces
        call NUMOUT
        mov  al,[hull]          ; "HULL n"
        add  al,'0'             ; the digit's letter
        mov  [HGUN+14],al
        mov  al,[msls]          ; "MSL n": the rails
        add  al,'0'
        mov  [HGUN+21],al
        mov  ax,144             ; row 144, under the throttle
        mov  bx,8               ; column 8
        mov  si,HGUN
        call TXT
                                ; and on into LOCKWORDS
; (HGUN lives with the data, at the top of the game segment: under 64K)

; ---- LOCKWORDS: the lock - which side, what, and how far - under the belt ---
;  In C:
;      if (lock == NOLOCK) return;
;      txt(8, 152, LKNAMES[lockt]);
;      sprintf(HRNG, "RANGE %5d", lrange);  txt(8, 160, HRNG);
LOCKWORDS:
        cmp  byte [lockt],NOLOCK ; anything locked?
        je   .x                 ;   no: nothing to say
        movzx bx,byte [lockt]    ; BX = the slot...
        add  bx,bx              ; ...*2: a word a name
        mov  si,[LKNAMES+bx]    ; SI = "FOE  FIGHTER", or "OURS TANKER"
        mov  ax,152             ; row 152
        mov  bx,8               ; column 8
        call TXT
        mov  ax,[lrange]        ; "RANGE nnnnn"
        mov  di,HRNG+10         ; DI = the last digit's place
        mov  cx,5               ; five digits
        mov  byte [nfill],' '   ; leading noughts as spaces
        call NUMOUT
        mov  ax,160             ; row 160
        mov  bx,8
        mov  si,HRNG
        call TXT
.x:     ret

; ============================================================================
;  THE MISSILES - four on the rails, BACKSPACE fires, F5 rides.
;
;      MSLFIRE    Backspace: the next missile off the rail
;      MSLUPD     one tick of every missile - called from GUNS, beside the
;                 rounds: the motor, the head, the fin, gravity, four
;                 quarter steps and the fuse
;      MSLDRAW    each one a white streak, its flame yellow while it burns
;      F5KEY      the eye onto the newest missile, and home again
;      MCAMSET    the eye AT the missile, looking along its velocity
;      ATANPREP   the sine table read backwards, once
;      ATAN2      the angle of a vector, by that table
;
;  The arithmetic is double words, all of it: PUSHAD at the door, POPAD on
;  the way out. EAX, EBX and EDX carry the numbers; ECX, ESI and EDI are
;  left alone or put back - the 16-bit routines called from inside (ADV,
;  GROUNDAT, HITPLANE) and the rest of the program count on their top
;  halves being nought.
; ============================================================================

; ---- MSLFIRE: Backspace, one press, one missile ----------------------------
;  In C:
;      if (!khit[BS]) return;  khit[BS] = 0;
;      if (dying || msls == 0) return;
;      k = the first missile not flying;   if none, return;
;      msls--;  mact[k] = 1;  mtgt[k] = lockt;  mlife[k] = MLIFE;  mburn[k] = MBURN;
;      m[k] = you, a little below;                    /* under the wing */
;      mv[k] = your step + nose * MKICK;              /* carried, and kicked */
;      mspd[k] = |mv[k]|;   mlast = k;
MSLFIRE:
        cmp  byte [KHIT+SC_BS],0    ; Backspace pressed?
        je   .x                     ;   no
        mov  byte [KHIT+SC_BS],0    ; seen
        cmp  byte [dying],0     ; a wreck fires nothing
        jne  .x
        cmp  byte [msls],0      ; the rails empty?
        je   .x
        xor  bx,bx              ; BX = k: the first one not flying
.f:     cmp  byte [mact+bx],0
        je   .got
        inc  bx
        cmp  bx,NMSL
        jb   .f
.x:     ret                     ; all four in the air: none left to fire
.got:   pushad
        movzx ebx,bx            ; EBX = k, the top half nought
        mov  [mk],ebx           ; mk = k
        mov  [mlast],bl         ; F5 rides the newest
        dec  byte [msls]        ; one off the rails
        mov  byte [mact+ebx],1  ; flying
        mov  al,[lockt]         ; at whatever is locked now - or at nothing
        mov  [mtgt+ebx],al
        mov  byte [mlife+ebx],MLIFE
        mov  byte [mburn+ebx],MBURN
        mov  byte [mfx+ebx],0   ; no fractions yet
        mov  byte [mfy+ebx],0
        mov  byte [mfz+ebx],0
        mov  ax,[camx]          ; ---- where: under you ----
        mov  [mx+ebx*2],ax
        mov  ax,[camy]
        sub  ax,4               ; four units down: off the rail, not the eye
        mov  [my+ebx*2],ax
        mov  ax,[camz]
        mov  [mz+ebx*2],ax
        mov  ax,[npit]          ; ---- the nose: FIRE1's four sines ----
        call SINQ               ; AX = sin(nose pitch)*256
        mov  [fps],ax
        mov  ax,[npit]
        add  ax,64              ; a quarter on
        call SINQ               ; AX = cos(nose pitch)*256
        mov  [fpc],ax
        mov  ax,[nhdg]
        call SINQ               ; AX = sin(nose heading)*256
        mov  [fhs],ax
        mov  ax,[nhdg]
        add  ax,64
        call SINQ               ; AX = cos(nose heading)*256
        mov  [fhc],ax
        mov  ebx,[mk]           ; EBX = k again (SINQ is 16-bit: the top
                                ;  half of EBX was never touched, but be sure)
        movsx eax,word [fpc]    ; ---- the kick along the nose ----
        movsx edx,word [fhs]    ; vx = sin(h)*cos(p)*MKICK + your step east
        imul eax,edx            ; EAX = cos(p)*sin(h)*65536
        sar  eax,8              ; /256: 256ths of one
        imul eax,eax,MKICK/256  ; * 4 units: 256ths of a unit a tick
        movsx edx,word [wdx]    ; + your own step east, 256ths
        add  eax,edx
        mov  [mvx+ebx*4],eax
        movsx eax,word [fpc]    ; vz = cos(h)*cos(p)*MKICK + your step north
        movsx edx,word [fhc]
        imul eax,edx
        sar  eax,8
        imul eax,eax,MKICK/256
        movsx edx,word [wdz]
        add  eax,edx
        mov  [mvz+ebx*4],eax
        movsx eax,word [fps]    ; vy = sin(p)*MKICK + your climb
        imul eax,eax,MKICK/256
        movsx edx,word [wdy]
        add  eax,edx
        mov  [mvy+ebx*4],eax
        call MLEN               ; EAX = |mv[k]|
        mov  [mspd+ebx*4],eax   ; the speed it starts at
        popad
        ret

; ---- MLEN: EAX = the length of missile EBX's velocity, 256ths ---------------
;  Each part over 16 first: 20000 squared three times would not fit a signed
;  double word, 1250 squared three times does. The root comes back in 16ths
;  of a unit, and times 16 is 256ths again - a 16th of a unit a tick is the
;  most it can be out.
MLEN:   push edx
        push esi
        mov  eax,[mvx+ebx*4]
        sar  eax,4              ; /16
        imul eax,eax            ; squared
        mov  esi,eax
        mov  eax,[mvy+ebx*4]
        sar  eax,4
        imul eax,eax
        add  esi,eax
        mov  eax,[mvz+ebx*4]
        sar  eax,4
        imul eax,eax
        add  eax,esi            ; EAX = the sum of the squares
        call ROOT32             ; EAX = the length, 16ths
        shl  eax,4              ; *16: 256ths
        pop  esi
        pop  edx
        ret

; ---- MSLUPD: every missile, one tick -----------------------------------------
MSLUPD: call MSLFIRE            ; a press of Backspace first
        xor  bx,bx              ; BX = k
.m:     cmp  byte [mact+bx],0   ; flying?
        je   .n
        push bx
        call MSL1               ; one tick of it
        pop  bx
.n:     inc  bx
        cmp  bx,NMSL
        jb   .m
        ret

; ---- MSL1: missile BX, one tick ----------------------------------------------
;  In C:
;      if (--mlife[k] == 0) { mend(k);  return; }        /* out of time */
;      if (mburn[k]) { mburn[k]--;  mspd[k] = min(mspd[k] + MACC, MSPD); }
;      else            mspd[k] -= mspd[k] / 64;          /* the air */
;      t = mtgt[k];
;      if (t != NOLOCK && pst[t]) t = mtgt[k] = NOLOCK;  /* it died: straight on */
;      if (t != NOLOCK) {
;          r = plane[t] - m[k];                           /* units */
;          go = min(|r| / (MSPD / 256), MLEAD);           /* ticks to get there */
;          r += vplane[t] * go / 256;                     /* THE LEAD */
;          want = r * mspd[k] / |r|;                      /* that way, at speed */
;          d = want - mv[k];
;          if (|d| > MTURN) d = d * MTURN / |d|;          /* THE FIN */
;          mv[k] += d;
;      }
;      mv[k].y -= TGRAV;                                  /* the weight */
;      mv[k] = mv[k] * mspd[k] / |mv[k]|;                 /* the motor's speed */
;      four times: m[k] += mv[k] / 4;  fuse();  ground();
MSL1:   pushad
        movzx ebx,bx            ; EBX = k
        mov  [mk],ebx
        dec  byte [mlife+ebx]   ; out of time?
        jnz  .live
        call MEND               ;   it destroys itself
        popad
        ret
.live:  mov  eax,[mspd+ebx*4]   ; ---- THE MOTOR, THEN THE AIR ----
        cmp  byte [mburn+ebx],0
        je   .air
        dec  byte [mburn+ebx]
        add  eax,MACC           ; faster...
        cmp  eax,MSPD
        jbe  .sp
        mov  eax,MSPD           ; ...up to its top speed
        jmp  .sp
.air:   mov  edx,eax
        shr  edx,6              ; a 64th of the speed...
        sub  eax,edx            ; ...taken by the air
.sp:    mov  [mspd+ebx*4],eax
        movzx esi,byte [mtgt+ebx]   ; ---- THE HEAD ----  ESI = the target
        cmp  esi,NOLOCK
        je   .grav              ; nothing locked: no steering
        cmp  byte [pst+esi],0   ; shot down while we flew?
        je   .aim
        mov  byte [mtgt+ebx],NOLOCK ;   straight on from here
        jmp  .grav
.aim:   add  esi,esi            ; ESI = the target's word index
        movsx eax,word [pax+esi]    ; r = the target - the missile, units
        movsx edx,word [mx+ebx*2]
        sub  eax,edx
        mov  [mrx],eax
        movsx eax,word [pay+esi]
        movsx edx,word [my+ebx*2]
        sub  eax,edx
        mov  [mry],eax
        movsx eax,word [paz+esi]
        movsx edx,word [mz+ebx*2]
        sub  eax,edx
        mov  [mrz],eax
        call RLEN               ; EAX = |r|, units
        xor  edx,edx            ; over the speed it will fly at - the top
        mov  ebp,MSPD/256       ;  one, units a tick. Its speed NOW, just off
        div  ebp                ;  the rail, would put the lead a mile ahead
        cmp  eax,MLEAD          ; ticks to go: never more than MLEAD of them
        jbe  .go
        mov  eax,MLEAD
.go:    mov  edi,eax            ; EDI = go
        mov  [mti],esi          ; kept: SINQ clobbers BX, CX and SI
        mov  ax,[pah+esi]       ; THE LEAD: the target's velocity, as
        call SINQ               ;  PLANESUPD moves it - sin(h)*speed, in
        mov  esi,[mti]          ;  256ths, plus the wind
        movsx eax,ax
        movsx edx,word [SPEEDS+esi]
        imul eax,edx            ; EAX = sin(h)*256*speed: 256ths a tick
        add  eax,WINDX*256      ; + the wind that carries it
        imul eax,edi            ; * go
        sar  eax,8              ; / 256: units
        add  [mrx],eax          ; r.x += it
        mov  ax,[pah+esi]
        add  ax,64              ; a quarter on: the cosine
        call SINQ
        mov  esi,[mti]
        movsx eax,ax
        movsx edx,word [SPEEDS+esi]
        imul eax,edx
        add  eax,WINDZ*256
        imul eax,edi
        sar  eax,8
        add  [mrz],eax          ; r.z += it. Level flyers: no lead up or down
        xor  edi,edi            ; EDI's top half nought again
        mov  ebx,[mk]           ; EBX = k again: SINQ took BX
        call RLEN               ; EAX = |r|: the lead point's distance
        test eax,eax
        jz   .grav              ; on top of it: nothing to steer by
        mov  esi,eax            ; ESI = |r|
        mov  eax,[mrx]          ; want = r * speed / |r| - 256ths
        imul dword [mspd+ebx*4] ; EDX:EAX = r.x * speed
        idiv esi                ; EAX = want.x
        sub  eax,[mvx+ebx*4]    ; d = want - v
        mov  [mdx],eax
        mov  eax,[mry]
        imul dword [mspd+ebx*4]
        idiv esi
        sub  eax,[mvy+ebx*4]
        mov  [mdy2],eax
        mov  eax,[mrz]
        imul dword [mspd+ebx*4]
        idiv esi
        sub  eax,[mvz+ebx*4]
        mov  [mdz],eax
        xor  esi,esi            ; ESI's top half nought again
        call DLEN               ; EAX = |d|, 256ths
        cmp  eax,MTURN          ; more than the fin can push?
        jbe  .turn              ;   no: all of it
        mov  esi,eax            ; ESI = |d|
        mov  eax,[mdx]          ; d = d * MTURN / |d|
        imul eax,eax,MTURN
        cdq
        idiv esi
        mov  [mdx],eax
        mov  eax,[mdy2]
        imul eax,eax,MTURN
        cdq
        idiv esi
        mov  [mdy2],eax
        mov  eax,[mdz]
        imul eax,eax,MTURN
        cdq
        idiv esi
        mov  [mdz],eax
        xor  esi,esi
.turn:  mov  eax,[mdx]          ; v += d: THE TURN
        add  [mvx+ebx*4],eax
        mov  eax,[mdy2]
        add  [mvy+ebx*4],eax
        mov  eax,[mdz]
        add  [mvz+ebx*4],eax
.grav:  sub  dword [mvy+ebx*4],TGRAV    ; ---- THE WEIGHT ----
        call MLEN               ; ---- BACK TO THE MOTOR'S SPEED ----
        test eax,eax
        jz   .move
        mov  esi,eax            ; ESI = |v|
        mov  eax,[mvx+ebx*4]    ; v = v * speed / |v|
        imul dword [mspd+ebx*4]
        idiv esi
        mov  [mvx+ebx*4],eax
        mov  eax,[mvy+ebx*4]
        imul dword [mspd+ebx*4]
        idiv esi
        mov  [mvy+ebx*4],eax
        mov  eax,[mvz+ebx*4]
        imul dword [mspd+ebx*4]
        idiv esi
        mov  [mvz+ebx*4],eax
        xor  esi,esi
.move:  mov  byte [mqs],8       ; ---- EIGHT STEPS: 117 a tick is 15 a step ----
.q:     mov  ebx,[mk]           ; EBX = k
        mov  eax,[mvx+ebx*4]    ; an eighth of v: at most 3744, a word
        sar  eax,3
        lea  si,[mx+ebx*2]      ; SI = &mx[k], DX = &mfx[k]: ADV's 16.8 add
        lea  dx,[mfx+ebx]
        call ADV
        mov  eax,[mvy+ebx*4]
        sar  eax,3
        lea  si,[my+ebx*2]
        lea  dx,[mfy+ebx]
        call ADV
        mov  eax,[mvz+ebx*4]
        sar  eax,3
        lea  si,[mz+ebx*2]
        lea  dx,[mfz+ebx]
        call ADV
        xor  esi,esi            ; LEA SI wrote only the low half; be sure
        call MFUSE1             ; anything near enough to go off by?
        jc   .done              ;   it went off
        mov  ebx,[mk]
        mov  ax,[mx+ebx*2]      ; into the ground?
        mov  dx,[mz+ebx*2]
        call GROUNDAT           ; AX = the ground's height there
        mov  ebx,[mk]
        cmp  [my+ebx*2],ax
        jg   .air2
        call MEND               ; it hit the island
        jmp  .done
.air2:  dec  byte [mqs]
        jnz  .q
.done:  popad
        ret

; ---- RLEN: EAX = |(mrx, mry, mrz)|, units. The parts are under 32768: the
;      squares, three of them, under 2^31.
RLEN:   push edx
        push esi
        mov  eax,[mrx]
        imul eax,eax
        mov  esi,eax
        mov  eax,[mry]
        imul eax,eax
        add  esi,eax
        mov  eax,[mrz]
        imul eax,eax
        add  eax,esi
        call ROOT32
        pop  esi
        pop  edx
        ret

; ---- DLEN: EAX = |(mdx, mdy2, mdz)|, 256ths - over 16 first, as MLEN does
DLEN:   push edx
        push esi
        mov  eax,[mdx]
        sar  eax,4
        imul eax,eax
        mov  esi,eax
        mov  eax,[mdy2]
        sar  eax,4
        imul eax,eax
        add  esi,eax
        mov  eax,[mdz]
        sar  eax,4
        imul eax,eax
        add  eax,esi
        call ROOT32
        shl  eax,4
        pop  esi
        pop  edx
        ret

; ---- MFUSE1: missile mk against every aeroplane flying. CF = 1 if it went
;      off. Within RADT + MFUSE on all three axes, as a round's box but wider.
;  In C:
;      for (i = 0; i < 5; i++) if (!pst[i] && near(i, RADT[i] + MFUSE)) {
;          a round, made of the missile, hits i - with nothing left in it;
;          mend(k);  return 1;
;      }
;      return 0;
MFUSE1: mov  ebx,[mk]
        xor  si,si              ; SI = i*2
.p:     push si
        shr  si,1
        cmp  byte [pst+si],0    ; a wreck?
        pop  si
        jne  .pn
        mov  cx,[RADT+si]       ; CX = how near, for its type...
        add  cx,MFUSE           ; ...and the fuse's reach
        mov  ax,[mx+ebx*2]
        sub  ax,[pax+si]
        call ABS
        cmp  ax,cx
        jae  .pn
        mov  ax,[my+ebx*2]
        sub  ax,[pay+si]
        call ABS
        cmp  ax,cx
        jae  .pn
        mov  ax,[mz+ebx*2]
        sub  ax,[paz+si]
        call ABS
        cmp  ax,cx
        jae  .pn
        call MHIT               ; it goes off beside aeroplane SI
        stc
        ret
.pn:    add  si,2
        cmp  si,NPLANE*2
        jb   .p
        clc
        ret

; ---- MHIT: missile mk goes off beside aeroplane SI --------------------------
;  HITPLANE breaks an aeroplane hit by a round - from where the round is,
;  pushed by its velocity. So the missile becomes a round for one moment:
;  the oldest slot of the ring, filled with its place and its velocity, and
;  the aeroplane's hull set to one hit. The rest is lesson 22's.
MHIT:   push si
        mov  bx,[trnext]        ; the ring's oldest slot
        inc  word [trnext]
        and  word [trnext],NTRC-1
        mov  di,bx
        add  di,di              ; DI = its word index
        mov  byte [tact+bx],0   ; not flying: it exists only to be read
        mov  edx,[mk]           ; EDX = k
        mov  ax,[mx+edx*2]
        mov  [gtx+di],ax
        mov  ax,[my+edx*2]
        mov  [gty+di],ax
        mov  ax,[mz+edx*2]
        mov  [gtz+di],ax
        mov  eax,[mvx+edx*4]    ; its velocity, halved into a round's 128ths
        sar  eax,1
        mov  [tvx+di],ax
        mov  eax,[mvy+edx*4]
        sar  eax,1
        mov  [tvy+di],ax
        mov  eax,[mvz+edx*4]
        sar  eax,1
        mov  [tvz+di],ax
        xor  edx,edx
        mov  ax,si              ; the aeroplane: one hit left in it
        shr  ax,1
        push bx
        movzx bx,al
        mov  byte [php+bx],1
        pop  bx
        call HITPLANE           ; lesson 22: spark, shatter, a wreck
        pop  si
        call MEND               ; and the missile is spent
        ret

; ---- MEND: missile mk is gone - out of time, into the ground, or off -------
;  The spark where it ended; and if the eye rode it, F5KEY counts MGONE
;  frames on that spot before the cockpit.
MEND:   mov  ebx,[mk]
        mov  byte [mact+ebx],0
        mov  ax,[mx+ebx*2]      ; the spark, lesson 22's, where it was
        mov  [hpx2],ax
        mov  ax,[my+ebx*2]
        mov  [hpy2],ax
        mov  ax,[mz+ebx*2]
        mov  [hpz2],ax
        mov  byte [spark],6
        ret

; ---- MSLDRAW: every missile, after the rounds ---------------------------------
;  A streak a whole tick long, from the head back along its velocity: white,
;  and its last third yellow while the motor burns. The one the eye rides is
;  not drawn - the eye is inside it.
;  In C:
;      for (k = 0; k < 4; k++) if (mact[k] && !(cammode == MCAM && k == mride)) {
;          head = proj(m[k]);  tail = proj(m[k] - mv[k] / 256);
;          line(head, tail, PMSL);
;          if (mburn[k]) line(head, a third of the way, PTRC);
;      }
MSLDRAW:
        pushad
        xor  ebx,ebx            ; EBX = k
.k:     mov  [mk],ebx
        cmp  byte [mact+ebx],0
        je   .n
        cmp  byte [cammode],MCAM    ; riding this one?
        jne  .d
        cmp  bl,[mride]
        je   .n
.d:     mov  ax,[mx+ebx*2]      ; the head
        mov  dx,[my+ebx*2]
        mov  cx,[mz+ebx*2]
        call WPROJ              ; AX, DX = the screen; CF if behind
        jc   .n                 ;   behind the eye: not drawn
        mov  [msx],ax           ; kept: the line's first end, and the flame
        mov  [msy],dx
        mov  ebx,[mk]           ; ---- the tail: a tick back, m - v/256 ----
        mov  eax,[mvz+ebx*4]
        sar  eax,8              ; vz/256: units a tick
        neg  eax                ; backwards
        add  ax,[mz+ebx*2]
        mov  cx,ax              ; CX = the tail's z
        mov  eax,[mvy+ebx*4]
        sar  eax,8
        neg  eax
        add  ax,[my+ebx*2]
        mov  dx,ax              ; DX = its y
        mov  eax,[mvx+ebx*4]
        sar  eax,8
        neg  eax
        add  ax,[mx+ebx*2]      ; AX = its x
        call WPROJ
        jc   .n
        mov  [sx1],ax
        mov  [sy1],dx
        mov  ax,[msx]
        mov  [sx0],ax
        mov  ax,[msy]
        mov  [sy0],ax
        mov  byte [COLOR],PMSL  ; white
        call MLINE
        mov  ebx,[mk]
        cmp  byte [mburn+ebx],0 ; the motor alight?
        je   .n
        mov  ax,[msx]           ; ---- the flame: a yellow cross at the head,
        mov  [sx0],ax           ;  two strokes of three pixels ----
        mov  [sx1],ax
        mov  ax,[msy]
        dec  ax
        mov  [sy0],ax
        add  ax,2
        mov  [sy1],ax
        mov  byte [COLOR],PTRC
        call MLINE
        mov  ax,[msx]
        dec  ax
        mov  [sx0],ax
        add  ax,2
        mov  [sx1],ax
        mov  ax,[msy]
        mov  [sy0],ax
        mov  [sy1],ax
        call MLINE
.n:     mov  ebx,[mk]           ; the next: WPROJ and MLINE do not keep EBX
        inc  ebx
        cmp  ebx,NMSL
        jb   .k
        popad
        ret

; ---- F5KEY: the missile's eye. One press onto the newest missile flying,
;      another back to the cockpit; when the missile ends, MGONE frames on
;      the spot where it did, then home.
;  In C:
;      if (khit[F5]) { khit[F5] = 0;
;          if (cammode == MCAM) cammode = 0;
;          else if (mact[mlast]) { cammode = MCAM;  camtgt = 0;  mride = mlast;  mgone = 0; } }
;      if (cammode == MCAM && !mact[mride] && ++mgone > MGONE) cammode = 0;
F5KEY:  cmp  byte [KHIT+SC_F5],0
        je   .ride
        mov  byte [KHIT+SC_F5],0
        cmp  byte [cammode],MCAM    ; riding already?
        jne  .on
        mov  byte [cammode],0       ;   yes: home
        ret
.on:    movzx bx,byte [mlast]   ; BX = the newest missile
        cmp  byte [mact+bx],0   ; flying?
        je   .ride              ;   no: nothing to ride
        mov  byte [cammode],MCAM
        mov  byte [camtgt],0
        mov  [mride],bl
        mov  word [mgone],0
.ride:  cmp  byte [cammode],MCAM
        jne  .x
        movzx bx,byte [mride]
        cmp  byte [mact+bx],0   ; still flying?
        jne  .x
        inc  word [mgone]       ; ended: count the frames on its grave
        cmp  word [mgone],MGONE
        jb   .x
        mov  byte [cammode],0   ; and home
.x:     ret

; ---- MCAMSET: the eye at the missile, along its velocity -------------------
;  Three numbers are its place. The heading is the angle of (vx, vz), the
;  pitch the angle of (vy, the flat length) - two arctangents.
;  In C:
;      camx = mx[k];  camy = my[k];  camz = mz[k];
;      heading = atan2(vx, vz);
;      pitch   = (signed char) atan2(vy, sqrt(vx*vx + vz*vz));  roll = 0;
MCAMSET:
        pushad
        movzx ebx,byte [mride]
        mov  ax,[mx+ebx*2]
        mov  [camx],ax
        mov  ax,[my+ebx*2]
        mov  [camy],ax
        mov  ax,[mz+ebx*2]
        mov  [camz],ax
        cmp  byte [mact+ebx],0  ; ended? Then the eye steps back along its
        jne  .hd                ;  path, v/128 - about 150 units - so the
        mov  eax,[mvx+ebx*4]    ;  blast and the pieces are in front of it,
        sar  eax,7              ;  not round it
        sub  [camx],ax
        mov  eax,[mvy+ebx*4]
        sar  eax,7
        sub  [camy],ax
        mov  eax,[mvz+ebx*4]
        sar  eax,7
        sub  [camz],ax
.hd:    mov  eax,[mvx+ebx*4]    ; heading: the angle of (vx, vz)
        mov  edx,[mvz+ebx*4]
        call ATAN2              ; AL = it
        movzx ax,al
        mov  [heading],ax
        mov  eax,[mvx+ebx*4]    ; the flat length: sqrt(vx^2 + vz^2)
        sar  eax,4
        imul eax,eax
        mov  esi,eax
        mov  eax,[mvz+ebx*4]
        sar  eax,4
        imul eax,eax
        add  eax,esi
        call ROOT32             ; 16ths: the same scale as vy/16
        mov  edx,eax            ; EDX = it, the "north" of the second angle
        mov  eax,[mvy+ebx*4]
        sar  eax,4              ; EAX = vy/16, its "east"
        call ATAN2              ; AL = 0..64 up, 192..255 down
        movsx ax,al             ; a byte read as -128..127: down is negative
        mov  [pitch],ax
        mov  word [roll],0
        popad
        ret

; ---- ATANPREP: the sine table, read backwards - once, at the start ---------
;  For each slope t/64, t = 0..64, the step a whose tangent is nearest. The
;  tangent of a is sin(a)/cos(a); compare at the half step between a and
;  a+1 - sin(a)+sin(a+1) against cos(a)+cos(a+1), each pair summed - and
;  walk a up while the slope is still past it. A quarter circle is 64
;  steps, and a slope of 0 to 1 is 0 to 45 degrees: a = 0..32.
;  In C:
;      for (t = 0; t <= 64; t++) {
;          a = 0;
;          while (a < 32 && 64 * (sin(a) + sin(a+1)) < t * (cos(a) + cos(a+1))) a++;
;          ATANT[t] = a;
;      }
ATANPREP:
        pushad
        xor  edi,edi            ; EDI = t     (SINQ keeps DX, DI and BP:
.t:     xor  ebp,ebp            ; EBP = a      it takes BX, CX and SI)
.a:     cmp  ebp,32
        jae  .put
        mov  ax,bp
        call SINQ
        movsx edx,ax            ; EDX = sin(a)
        mov  ax,bp
        inc  ax
        call SINQ
        movsx eax,ax
        add  edx,eax            ; EDX = sin(a) + sin(a+1)
        shl  edx,6              ; * 64
        mov  ax,bp
        add  ax,64              ; a quarter on: the cosine
        call SINQ
        movsx eax,ax
        push eax                ; cos(a), kept on the stack
        mov  ax,bp
        add  ax,65
        call SINQ
        movsx eax,ax
        pop  ecx
        add  eax,ecx            ; EAX = cos(a) + cos(a+1)
        imul eax,edi            ; * t
        cmp  edx,eax            ; the half step's tangent still below t/64?
        jge  .put               ;   no: a is the nearest
        inc  ebp                ;   yes: on
        jmp  .a
.put:   mov  eax,ebp
        mov  [ATANT+edi],al     ; ATANT[t] = a
        inc  edi
        cmp  edi,64
        jbe  .t
        popad
        ret

; ---- ATAN2: EAX = east, EDX = north -> AL = the heading of that vector -------
;  The game's circle: 0 north, 64 east, 128 south, 192 west. Fold the
;  vector into the first eighth - the smaller part over the larger is a
;  slope from 0 to 1 - read the table, and unfold by the signs.
;  In C:
;      ax = abs(x);  az = abs(z);  if (!ax && !az) return 0;
;      a = (ax <= az) ? ATANT[ax*64/az] : 64 - ATANT[az*64/ax];
;      if (z < 0) a = 128 - a;         /* the south half */
;      if (x < 0) a = 256 - a;         /* the west half: a mirror */
;      return a & 255;
ATAN2:  push ebx
        push ecx
        push edx
        push esi
        push edi
        mov  esi,eax            ; ESI = x
        mov  edi,edx            ; EDI = z
        mov  ebx,eax            ; EBX = |x|
        test ebx,ebx
        jns  .p1
        neg  ebx
.p1:    mov  ecx,edx            ; ECX = |z|
        test ecx,ecx
        jns  .p2
        neg  ecx
.p2:    mov  eax,ebx
        or   eax,ecx            ; both nought?
        jz   .r                 ;   then nought: AL = 0
        cmp  ebx,ecx            ; |x| <= |z|?
        ja   .xbig
        mov  eax,ebx            ; t = |x| * 64 / |z|
        shl  eax,6
        xor  edx,edx
        div  ecx
        movzx eax,byte [ATANT+eax]  ; a = ATANT[t]
        jmp  .q
.xbig:  mov  eax,ecx            ; t = |z| * 64 / |x|
        shl  eax,6
        xor  edx,edx
        div  ebx
        movzx edx,byte [ATANT+eax]
        mov  eax,64
        sub  eax,edx            ; a = 64 - ATANT[t]
.q:     test edi,edi            ; south?
        jns  .q2
        neg  eax
        add  eax,128            ; a = 128 - a
.q2:    test esi,esi            ; west?
        jns  .r
        neg  eax                ; a = 256 - a, and the AND below does the 256
.r:     and  eax,255
        pop  edi
        pop  esi
        pop  edx
        pop  ecx
        pop  ebx
        ret

; ---- SCANPOLY: A POLYGON, ONE DIVIDE AN EDGE ----------------------------------
;  The engine's SCANPOLY stops at every row and asks every edge where it crosses
;  that row: x = x0 + dx * (y - y0) / dy, an IMUL and an IDIV each time. This
;  file says OWNSCAN, so the engine leaves it out and this one is assembled.
;
;  An edge is a straight line. From one row to the next its x moves by the same
;  amount, all the way down: dx / dy. So divide ONCE, and after that add.
;
;  THE STEP IS A FRACTION, and this is what the double word is for. An edge that
;  crosses 3 pixels in 10 rows moves 0.3 of a pixel a row: as a whole number,
;  nothing. So x lives in a register as 16.16 - the top half is pixels, the
;  bottom half is 65536ths of a pixel:
;
;      EAX = | pixels (16 bits) | 65536ths of a pixel (16 bits) |
;
;  One ADD EAX,EBX moves both halves, and the carry between them is free. The
;  picture only ever reads the top half. A 16-bit machine holds this in two
;  registers and adds it in two instructions.
;
;  THE LIST. A polygon is drawn in two passes: the edges walk down and write
;  each row's left and right into SPANS, then the rows are filled. A row of the
;  list is one double word, left in its low word, right in its high word, so
;  one REP STOSD says "nothing yet" for all the rows. SPANS is the end of the
;  world's buffer: the picture stops at 307200, and the list - 480 rows, 1920
;  bytes - comes after it. PAST 64K: every address into the list and the
;  picture here is a 32-bit register, EDI and ESI, where REAL had DI and SI.
;
;  NO DIVIDE CAN OVERFLOW HERE. dx is under 65536, so dx * 65536 / dy fits a
;  signed double word for any dy of 2 or more; an edge one row high has only
;  its top, and needs no step at all, so it does not divide.
;
;  In C:
;      top = min(PY), bottom = max(PY), clamped to the rows 0..479;
;      for (y = top; y <= bottom; y++) { left[y] = 32767; right[y] = -32768; }
;      for (each edge, its top end first) {
;          step = ((long)(xb - xt) << 16) / (yb - yt);
;          x = ((long)xt << 16) + 0x8000;
;          for (y = yt; y < yb; y++, x += step) {
;              if (x >> 16 < left[y])  left[y]  = x >> 16;
;              if (x >> 16 > right[y]) right[y] = x >> 16;
;          }
;      }
;      for (y = top; y <= bottom; y++) SPANFILL(y, left[y], right[y]);
SCANPOLY:
        mov  ax,[PY]            ; AX = the first corner's y
        mov  [pminy],ax         ; pminy = AX
        mov  [pmaxy],ax         ; pmaxy = AX
        mov  cx,[NPOLY]         ; CX = the corners
        dec  cx                 ; CX--: the first one is done
        mov  si,2               ; SI = the second corner: a word each
.mm:    mov  ax,[PY+si]         ; AX = its y
        cmp  ax,[pminy]         ; above the top so far?
        jge  .mm1
        mov  [pminy],ax         ;   the new top
.mm1:   cmp  ax,[pmaxy]         ; under the bottom so far?
        jle  .mm2
        mov  [pmaxy],ax         ;   the new bottom
.mm2:   add  si,2               ; SI += 2: the next corner
        loop .mm
        mov  ax,[pminy]         ; AX = the top
        cmp  ax,0               ; above the screen?
        jge  .y0
        xor  ax,ax              ;   start at row 0
.y0:    mov  [scy],ax           ; scy = the first row
        mov  ax,[pmaxy]         ; AX = the bottom
        cmp  ax,word [wymax]    ; under the screen - or under the cockpit's
        jle  .y1                ;  window, where nothing of the world shows?
        mov  ax,word [wymax]    ;   stop at row 479, or the window's last
.y1:    mov  [scymax],ax        ; scymax = the last row
        cmp  ax,[scy]           ; none of it on the screen?
        jl   .done              ;   nothing to draw
        ; ---- every row of the list: nothing yet ----
        movzx ecx,ax            ; ECX = the last row
        movzx edi,word [scy]    ; EDI = the first row
        sub  ecx,edi            ; ECX -= the first row
        inc  ecx                ; ECX++: how many rows
        lea  edi,[SPANS+edi*4]  ; EDI = the list + the row * 4: past 64K, so
                                ;  all 32 bits of it - REAL's DI cannot hold it
        mov  eax,80007FFFh      ; right = -32768, left = 32767
        rep  stosd              ; every row, one write each
        ; ---- every edge, once ----
        mov  cx,[NPOLY]         ; CX = the edges: as many as corners
        xor  si,si              ; SI = the first corner
.edge:  push cx                 ; keep the count
        mov  di,si              ; DI = this corner
        add  di,2               ; DI += 2: the next one
        mov  ax,[NPOLY]         ; AX = the corners
        add  ax,ax              ; AX *= 2: a word each
        cmp  di,ax              ; past the last?
        jl   .nw
        xor  di,di              ;   the last edge comes back to the first
.nw:    mov  ax,[PY+si]         ; AX = one end's y
        mov  bx,[PY+di]         ; BX = the other's
        mov  dx,[PX+si]         ; DX = one end's x
        mov  cx,[PX+di]         ; CX = the other's
        cmp  ax,bx              ; level?
        je   .next              ;   it crosses no row
        jl   .down              ; AX is the top end already?
        xchg ax,bx              ;   no: swap the ends, so that both polygons
        xchg dx,cx              ;   beside this edge walk it the same way
.down:  cmp  bx,[scy]           ; does it end above the first row?
        jle  .next
        cmp  ax,[scymax]        ; does it start under the last row?
        jg   .next
        mov  [edgt],ax          ; edgt = its top row
        mov  [edgb],bx          ; edgb = the row it stops before
        mov  [edgx],dx          ; edgx = x at its top
        ; ---- ONE DIVIDE ----
        movsx edx,dx            ; EDX = the top's x, its sign carried up
        movsx ecx,cx            ; ECX = the bottom's x
        sub  ecx,edx            ; ECX = dx: how far across
        movsx eax,ax            ; EAX = the top row
        movsx ebx,bx            ; EBX = the bottom row
        sub  ebx,eax            ; EBX = dy: how far down
        xor  eax,eax            ; EAX = 0: the step of an edge one row high
        cmp  ebx,1              ; one row high?
        je   .step
        mov  eax,ecx            ; EAX = dx
        mov  edx,ecx            ; EDX = dx
        sar  edx,16             ; EDX = dx's top half, the sign kept
        shl  eax,16             ; EDX:EAX = dx * 65536
        idiv ebx                ; EAX = dx * 65536 / dy: THE STEP, in 16.16
.step:  mov  ebx,eax            ; EBX = the step
        movsx eax,word [edgx]   ; EAX = x at the top
        shl  eax,16             ; EAX *= 65536: pixels into the top half
        add  eax,8000h          ; EAX += half a pixel: rounds, does not drop
        mov  cx,[edgt]          ; CX = the edge's first row
        cmp  cx,[scy]           ; above the screen?
        jge  .lim
        mov  cx,[scy]           ; CX = the first row we draw
        sub  cx,[edgt]          ; CX -= the top: the rows above the screen
        movzx ecx,cx            ; ECX = them, a double word
        imul ecx,ebx            ; ECX *= step: how far x went up there
        add  eax,ecx            ; EAX += it: x at the first row we draw
        mov  cx,[scy]           ; CX = that row
.lim:   movzx ecx,cx            ; ECX = CX, the top half NOUGHT. The IMUL
                                ;  above leaves it full, and every LOOP and
                                ;  REP in this program counts with all of ECX
        lea  edi,[SPANS+ecx*4]  ; EDI = the row's place in the list
        mov  dx,[edgb]          ; DX = the row it stops before
        dec  dx                 ; DX--: its last row
        cmp  dx,[scymax]        ; under the last row we draw?
        jle  .last
        mov  dx,[scymax]        ;   stop at it
.last:  sub  dx,cx              ; DX -= the first row
        inc  dx                 ; DX++: how many rows
        mov  cx,dx              ; CX = them
        ; ---- AND THEN ONLY ADDS ----
.row:   mov  edx,eax            ; EDX = x
        sar  edx,16             ; DX = its top half: the pixel
        cmp  dx,[es:edi]        ; left of this row's left?
        jge  .r1
        mov  [es:edi],dx        ;   the new left
.r1:    cmp  dx,[es:edi+2]      ; right of this row's right?
        jle  .r2
        mov  [es:edi+2],dx      ;   the new right
.r2:    add  eax,ebx            ; x += step: pixels and fraction in one ADD
        add  edi,4              ; EDI += 4: the next row of the list
        loop .row
.next:  pop  cx                 ; CX = the edges left
        add  si,2               ; SI += 2: the next corner
        dec  cx                 ; CX--
        jnz  .edge
        ; ---- the rows ----
        mov  al,[COLOR]         ; AL = the colour
        mov  ah,al              ; AX = it, twice
        mov  dx,ax              ; DX = the same
        shl  eax,16             ; the top half of EAX = it, twice
        mov  ax,dx              ; EAX = the colour, four times
        mov  [col4],eax         ; col4 = EAX
        movzx esi,word [scy]    ; ESI = the first row
        imul ebx,esi,SCRW       ; EBX = y * 640: the row's first byte - REAL
                                ;  made y * 320 of two shifts and an add; 640
                                ;  is 512 + 128, but one IMUL says it plainly
        lea  esi,[SPANS+esi*4]  ; ESI = the row's place in the list
        mov  dx,[scymax]        ; DX = the last row
        sub  dx,[scy]           ; DX -= the first row
        inc  dx                 ; DX++: how many rows
.fy:    mov  ax,[es:esi]        ; AX = the row's left
        mov  cx,[es:esi+2]      ; CX = the row's right
        cmp  ax,0               ; off the left of the screen?
        jge  .fl
        xor  ax,ax              ;   start at 0
.fl:    cmp  cx,SCRW-1          ; off the right?
        jle  .fr
        mov  cx,SCRW-1          ;   stop at 639
.fr:    sub  cx,ax              ; CX = right - left
        jl   .fn                ; under nought: no edge came here, or it is off
        inc  cx                 ; CX++: how many pixels
        movzx ecx,cx            ; ECX = them, the top half nought for REP
        movzx edi,ax            ; EDI = left...
        add  edi,ebx            ; ...+ the row: the first pixel
        call SPANFILL           ; the span
.fn:    add  esi,4              ; ESI += 4: the next row of the list
        add  ebx,SCRW           ; EBX += 640: the next row of the picture
        dec  dx                 ; DX--
        jnz  .fy
.done:  movzx esi,si            ; THE TRAP: REAL's callers set SI, DI and BX
        movzx edi,di            ;  and count on the top halves being nought;
        movzx ebx,bx            ;  the list and the rows here are past 64K
        ret

; ---- SPANFILL: a span, ES:DI, CX pixels (1 or more), four at a write ----------
;  In C:
;      while (di & 3) { *di++ = COLOR; if (--cx == 0) return; }
;      for (n = cx / 4; n; n--) { *(long *)di = col4; di += 4; }
;      for (n = cx & 3; n; n--) *di++ = COLOR;
SPANFILL:
        mov  eax,[col4]         ; EAX = the colour, four times
.head:  test di,3               ; on a double word?
        jz   .body
        stosb                   ; one pixel
        loop .head              ; CX--, and the span may end right here
        ret
.body:  push cx                 ; keep the count
        shr  cx,2               ; CX /= 4: whole double words
        rep  stosd              ; four pixels a write
        pop  cx                 ; CX = the count
        and  cx,3               ; CX = the last 0..3
        rep  stosb              ; a pixel a write
        ret

; ---- KEEPOLD: where the aeroplane is, before the physics moves it ------------
KEEPOLD:
        mov  ax,[camx]          ; the six numbers of the picture
        mov  [ocx],ax
        mov  ax,[camy]
        mov  [ocy],ax
        mov  ax,[camz]
        mov  [ocz],ax
        mov  ax,[heading]
        mov  [ohd],ax
        mov  ax,[pitch]
        mov  [opt],ax
        mov  ax,[roll]
        mov  [orl],ax
        call TRUE8              ; true8(): the same angles, in eighths
        mov  ax,[l8h]
        mov  [o8h],ax
        mov  ax,[l8p]
        mov  [o8p],ax
        mov  ax,[l8r]
        mov  [o8r],ax
        mov  ax,[lal]
        mov  [oal],ax
        ret

; ---- TRUE8: the aeroplane's angles in EIGHTHS of a step -----------------------
;  The physics always knew them: what did not make a whole step waits in hfrac
;  and pfrac. Heading 40 and hfrac 3 is 40 and three eighths.
;  In C:   l8h = heading*8 + hfrac;  l8p = pitch*8 + pfrac;  l8r = roll*8;  lal = alpha;
TRUE8:  mov  ax,[heading]       ; AX = heading
        shl  ax,3               ; AX *= 8
        add  ax,[hfrac]         ; AX += the eighths waiting
        mov  [l8h],ax           ; l8h = it
        mov  ax,[pitch]         ; AX = pitch
        shl  ax,3               ; AX *= 8
        add  ax,[pfrac]         ; AX += the eighths waiting
        mov  [l8p],ax           ; l8p = it
        mov  ax,[roll]          ; AX = roll
        shl  ax,3               ; AX *= 8
        mov  [l8r],ax           ; l8r = it
        mov  ax,[alpha]         ; AX = alpha, in eighths already
        mov  [lal],ax           ; lal = it
        ret

; ---- SIN8: AX = an angle in eighths of a step -> AX = its sine * 256 ----------
;  The table has a sine for every whole step. Between two of them a sine is as
;  good as straight: this step's, and the eighths of the way to the next one.
;  In C:   s0 = sinq(a >> 3);  s1 = sinq((a >> 3) + 1);
;          return s0 + ((s1 - s0) * (a & 7) + 4) / 8;
SIN8:   push ax                 ; keep the eighths
        sar  ax,3               ; AX /= 8: the whole step
        push ax                 ; keep it
        call SINQ               ; AX = s0
        mov  [s8],ax            ; s8 = s0
        pop  ax                 ; AX = the whole step
        inc  ax                 ; AX = the next one
        call SINQ               ; AX = s1
        sub  ax,[s8]            ; AX = s1 - s0
        pop  bx                 ; BX = the eighths
        and  bx,7               ; BX = the eighths past the step
        imul ax,bx              ; AX = (s1 - s0) * eighths
        add  ax,4               ; AX += half of 8: it rounds
        sar  ax,3               ; AX /= 8, the sign kept
        add  ax,[s8]            ; AX += s0
        ret

; ---- FINEANG: THE PICTURE'S ANGLES, IN EIGHTHS OF A STEP -----------------------
;  A step is 1/256 of the circle, and on the screen it is more than five pixels.
;  Turning at half a step a tick, the heading goes 0, 1, 0, 1 - and the whole
;  world jumps five pixels, stands, and jumps again. Nothing between two steps
;  can smooth that: between 40 and 41 there is no whole number. So the frame
;  does not draw whole steps. An eighth of a step is two thirds of a pixel.
;  The physics keeps its own numbers: this is the frame's, and NOSEOUT and
;  LERPRST put the truth back after it, as they always did.
;  The nose stands alpha off the path, and here it needs no stickiness (NSTEP):
;  a thermostat is for a number that can only jump.
;  In C:
;      f8p = l8p + lal * cos(l8r) / 256;
;      f8h = l8h + lal * sin(l8r) / 256;   f8r = l8r;
;      if (f8p > 512)  { f8p = 1024 - f8p;  f8h += 1024;  f8r += 1024; }
;      if (f8p < -512) { f8p = -1024 - f8p; f8h += 1024;  f8r += 1024; }
;      f8h &= 2047;  f8r &= 2047;
;      heading = f8h >> 3;  pitch = f8p >> 3;  roll = f8r >> 3;
FINEANG:
        mov  ax,[l8r]           ; AX = roll
        add  ax,512             ; a quarter of the circle on: the cosine
        call SIN8               ; AX = cos(roll)*256
        imul word [lal]         ; DX:AX = alpha*cos*256
        mov  al,ah              ; AX = alpha*cos(roll): the middle bytes,
        mov  ah,dl              ;  in eighths
        add  ax,[l8p]           ; AX += the path's pitch
        mov  [f8p],ax           ; f8p = the nose's
        mov  ax,[l8r]           ; AX = roll
        call SIN8               ; AX = sin(roll)*256
        imul word [lal]         ; DX:AX = alpha*sin*256
        mov  al,ah              ; AX = alpha*sin(roll), eighths
        mov  ah,dl
        add  ax,[l8h]           ; AX += the path's heading
        mov  [f8h],ax           ; f8h = the nose's
        mov  ax,[l8r]           ; AX = roll
        mov  [f8r],ax           ; f8r = it
        mov  ax,[f8p]           ; past the vertical?
        cmp  ax,512             ; 64 steps, in eighths
        jle  .n1
        mov  bx,1024            ;   f8p = 1024 - f8p
        jmp  .fl
.n1:    cmp  ax,-512
        jge  .w
        mov  bx,-1024           ;   f8p = -1024 - f8p
.fl:    sub  bx,ax              ; BX = it
        mov  [f8p],bx           ; f8p = it
        add  word [f8h],1024    ; and the other two half a circle
        add  word [f8r],1024
.w:     and  word [f8h],2047    ; f8h &= 2047: an eighth of a step is
        and  word [f8r],2047    ;  1/2048 of the circle
        mov  ax,[f8h]           ; AX = heading, eighths
        shr  ax,3               ; AX /= 8
        mov  [heading],ax       ; heading = the whole steps
        mov  ax,[f8r]           ; AX = roll, eighths
        shr  ax,3               ; AX /= 8
        mov  [roll],ax          ; roll = the whole steps
        mov  ax,[f8p]           ; AX = pitch, eighths
        sar  ax,3               ; AX /= 8, the sign kept
        mov  [pitch],ax         ; pitch = the whole steps
        ret

; ---- FINETRIG: the frame's sines, from the eighths -----------------------------
;  After SETTRIG, which has done the whole steps. From the cockpit the six sines
;  are worked again from f8h, f8p and f8r; with F4 the eye outside looks in whole
;  steps, and f8 only has to agree with it.
FINETRIG:
        cmp  byte [cammode],0   ; in the cockpit?
        je   .in                ;   yes
        mov  ax,[heading]       ; no: the eighths of the eye outside
        shl  ax,3               ; AX *= 8
        mov  [f8h],ax
        mov  ax,[pitch]
        shl  ax,3               ; AX *= 8
        mov  [f8p],ax
        mov  ax,[roll]
        shl  ax,3               ; AX *= 8
        mov  [f8r],ax
        ret
.in:    mov  ax,[f8h]           ; AX = heading
        call SIN8
        mov  [hsin],ax          ; hsin = sin(heading)*256
        mov  ax,[f8h]
        add  ax,512             ; a quarter on
        call SIN8
        mov  [hcos],ax          ; hcos = cos(heading)*256
        mov  ax,[f8r]           ; AX = roll
        call SIN8
        neg  ax                 ; SETTRIG's sign: bank into the turn
        mov  [rsin],ax          ; rsin = -sin(roll)*256
        mov  ax,[f8r]
        add  ax,512             ; a quarter on
        call SIN8
        mov  [rcos],ax          ; rcos = cos(roll)*256
        mov  ax,[f8p]           ; AX = pitch
        call SIN8
        mov  [psin],ax          ; psin = sin(pitch)*256
        mov  ax,[f8p]
        add  ax,512             ; a quarter on
        call SIN8
        mov  [pcos],ax          ; pcos = cos(pitch)*256
        mov  ax,[pcos]          ; ---- and SETTRIG's horizon shift, again ----
        cmp  ax,48              ; looking almost straight up or down?
        jl   .big
        mov  ax,[psin]          ; AX = psin
        mov  bx,FOCAL           ; BX = 440
        imul bx                 ; DX:AX = psin*FOCAL
        idiv word [pcos]        ; AX = FOCAL*tan(pitch)
        jmp  .set
.big:   mov  ax,2600            ; the horizon, far off the screen
        cmp  word [psin],0
        jge  .set
        neg  ax
.set:   add  ax,[swayy]         ; the sky rides the view's float
        mov  [pofs],ax          ; pofs = it
        ret

; ---- LERPSET: the picture BETWEEN two steps of the physics -------------------
;  The physics stays on the BIOS's beat, 18.2 a second, and its numbers stay
;  true. Only the frame is told a story: OLD + (NEW - OLD) * f / 4, where f
;  is how many of our ticks went by since the last step, 0 to 3. It shows the
;  world one step late, and in return it moves on every frame. OWL FLY III's
;  LERPSET counts frames for f; with a clock of our own there is no guessing.
;  A long way in one step is not a flight - a new aeroplane, a loop going over
;  the vertical - and then the frame shows the truth.
;  In C:
;      if (dying) return;
;      f = clk - lasttk * 4;  if (f >= 4) return;
;      if (far(camx - ocx) || far(camy - ocy) || far(camz - ocz)) return;
;      dh = (signed char)(heading - ohd);  if (abs(dh) >= 64) return;
;      lv = { camx, camy, camz, heading, pitch, roll };  lerped = 1;
;      camx = ocx + (camx - ocx) * f / 4;  ...and camy, camz, pitch
;      heading = (ohd + dh * f / 4) & 255;  ...and roll
LERPSET:
        call TRUE8              ; true8(): the eighths, for FINEANG, whatever
                                ;  happens below
        mov  byte [lerped],0    ; lerped = 0
        cmp  byte [dying],0     ; a wreck?
        jne  .x                 ;   the truth
        mov  ax,[clk]           ; AX = our clock
        mov  bx,[lasttk]        ; BX = the step it was at
        shl  bx,2               ; BX *= 4: in our ticks
        sub  ax,bx              ; AX = our ticks since that step
        cmp  ax,4               ; a whole step or more?
        jae  .x                 ;   the truth: the next one is owed
        mov  [lfr],ax           ; lfr = f
        mov  ax,[camx]          ; ---- is it a flight at all? ----
        sub  ax,[ocx]           ; AX = how far in x
        call FAR1
        jae  .x
        mov  ax,[camy]
        sub  ax,[ocy]           ; AX = how far in y
        call FAR1
        jae  .x
        mov  ax,[camz]
        sub  ax,[ocz]           ; AX = how far in z
        call FAR1
        jae  .x
        mov  al,byte [heading]  ; AL = the heading: a byte is the circle
        sub  al,byte [ohd]      ; AL = the short way round
        cbw                     ; AX = it, with its sign
        mov  [ldh],ax           ; ldh = it
        cwd                     ; DX = its sign
        xor  ax,dx              ; flip if negative...
        sub  ax,dx              ; ...and add one: AX = |dh|
        cmp  ax,64              ; a quarter of the circle in one step?
        jae  .x                 ;   a loop going over: the truth
        mov  ax,[camx]          ; ---- park the truth ----
        mov  [lvx],ax
        mov  ax,[camy]
        mov  [lvy],ax
        mov  ax,[camz]
        mov  [lvz],ax
        mov  ax,[heading]
        mov  [lvh],ax
        mov  ax,[pitch]
        mov  [lvp],ax
        mov  ax,[roll]
        mov  [lvr],ax
        mov  byte [lerped],1    ; lerped = 1
        mov  ax,[camx]          ; ---- and tell the frame the story ----
        sub  ax,[ocx]           ; AX = camx - ocx
        call PART               ; AX = that * f / 4
        add  ax,[ocx]           ; AX += ocx
        mov  [camx],ax
        mov  ax,[camy]
        sub  ax,[ocy]
        call PART
        add  ax,[ocy]
        mov  [camy],ax
        mov  ax,[camz]
        sub  ax,[ocz]
        call PART
        add  ax,[ocz]
        mov  [camz],ax
        mov  ax,[pitch]
        sub  ax,[opt]
        call PART
        add  ax,[opt]
        mov  [pitch],ax
        mov  ax,[ldh]           ; the heading: the short way round
        call PART
        add  ax,[ohd]
        and  ax,255             ; AX &= 255: a byte is the circle
        mov  [heading],ax
        mov  al,byte [roll]     ; the roll, the same
        sub  al,byte [orl]
        cbw                     ; AX = the short way round
        call PART
        add  ax,[orl]
        and  ax,255             ; AX &= 255
        mov  [roll],ax
        mov  ax,[l8p]           ; ---- and the same story in eighths ----
        sub  ax,[o8p]           ; AX = new - old
        call PART               ; AX = that * f / 4
        add  ax,[o8p]           ; AX += old
        mov  [l8p],ax           ; l8p = the pitch between the steps
        mov  ax,[l8h]           ; the heading: the short way round
        sub  ax,[o8h]           ; AX = new - old, on a circle of 2048...
        shl  ax,5               ; ...so its top five bits are thrown out...
        sar  ax,5               ; ...and bit 10 is the sign
        call PART
        add  ax,[o8h]
        and  ax,2047            ; AX &= 2047: the circle
        mov  [l8h],ax
        mov  ax,[l8r]           ; the roll, the same
        sub  ax,[o8r]
        shl  ax,5
        sar  ax,5
        call PART
        add  ax,[o8r]
        and  ax,2047
        mov  [l8r],ax
        mov  ax,[lal]           ; alpha: the nose moves between the steps too
        sub  ax,[oal]
        call PART
        add  ax,[oal]
        mov  [lal],ax
.x:     ret

; ---- FAR1: AX -> CF = 0 if |AX| is further than a step can take us -----------
FAR1:   cwd                     ; DX = its sign
        xor  ax,dx              ; flip if negative...
        sub  ax,dx              ; ...and add one: AX = |AX|
        cmp  ax,LERPFAR         ; CF = 1 if under it
        ret

; ---- PART: AX -> AX * f / 4, with its sign -----------------------------------
PART:   imul ax,[lfr]           ; AX *= f: IMUL into any register, lesson 25
        sar  ax,2               ; AX /= 4, the sign kept
        ret

; ---- LERPRST: the truth back, and the trig that goes with it -----------------
;  The physics reads the trig the frame left behind: it gets it as if the
;  frame had shown the truth - the nose, then the path again.
LERPRST:
        cmp  byte [lerped],0    ; was a story told?
        je   .x
        mov  ax,[lvx]           ; the six numbers, back
        mov  [camx],ax
        mov  ax,[lvy]
        mov  [camy],ax
        mov  ax,[lvz]
        mov  [camz],ax
        mov  ax,[lvh]
        mov  [heading],ax
        mov  ax,[lvp]
        mov  [pitch],ax
        mov  ax,[lvr]
        mov  [roll],ax
        call NOSEIN             ; the picture's way of looking...
        call NOSEKEEP           ; ...where the gun points...
        call SETTRIG            ; ...the trig...
        call NOSEOUT            ; ...and the path again
.x:     ret


; ============================================================================
;  TRIFILL - one triangle of ground. AX, BX, CX are three slots of the node
;  cache (word offsets), round the triangle in order.
;
;  FACEFILL takes four corners - the near-plane clip is written for a
;  square - so the third corner is given twice: a quad with one side of
;  length nought is a triangle, and every routine after it already copes.
;
;  THE COLOUR is two numbers. The BAND - sea, sand, grass, woods, rock - is
;  the tallest corner's, as the square's was. The LIGHT is the three
;  corners' lights, averaged: (a + b + c) / 3, and the divide is a
;  multiply - times 85, over 256, the eighty-fifth part of 256 being a
;  third of it to within a third of a per cent.
;  In C:
;      corner k = (TRX[slot], TWY[slot] - camy, TRZ[slot]), k = 0, 1, 2, 2;
;      band  = qband(max(TH[a], TH[b], TH[c]));
;      light = (TSH[a] + TSH[b] + TSH[c]) * 85 >> 8;
;      COLOR = 128 + (band - 1) * 16 + light;   facefill();
; ============================================================================
TRIFILL:
        mov  si,ax              ; ---- corner 0 ----
        mov  dx,[TRX+si]
        mov  [IX],dx
        mov  dx,[TRZ+si]
        mov  [IZ],dx
        mov  dx,[TWY+si]
        sub  dx,[camy]
        mov  [IY],dx
        mov  si,bx              ; ---- corner 1 ----
        mov  dx,[TRX+si]
        mov  [IX+2],dx
        mov  dx,[TRZ+si]
        mov  [IZ+2],dx
        mov  dx,[TWY+si]
        sub  dx,[camy]
        mov  [IY+2],dx
        mov  si,cx              ; ---- corner 2, and again as corner 3 ----
        mov  dx,[TRX+si]
        mov  [IX+4],dx
        mov  [IX+6],dx
        mov  dx,[TRZ+si]
        mov  [IZ+4],dx
        mov  [IZ+6],dx
        mov  dx,[TWY+si]
        sub  dx,[camy]
        mov  [IY+4],dx
        mov  [IY+6],dx
        shr  ax,1               ; the slots in bytes: TH and TSH are bytes
        shr  bx,1
        shr  cx,1
        mov  si,ax
        mov  dl,[TH+si]         ; DL = the tallest of the three
        mov  dh,[TSH+si]        ; and each light, kept for GTRI in GL0..GL2
        mov  [GL0],dh
        movzx di,dh             ; DI = the lights, added
        mov  si,bx
        cmp  dl,[TH+si]
        jae  .t1
        mov  dl,[TH+si]
.t1:    mov  al,[TSH+si]
        mov  [GL0+1],al
        xor  ah,ah
        add  di,ax
        mov  si,cx
        cmp  dl,[TH+si]
        jae  .t2
        mov  dl,[TH+si]
.t2:    mov  al,[TSH+si]
        mov  [GL0+2],al
        xor  ah,ah
        add  di,ax              ; DI = the three lights, 0..45
        mov  al,dl
        call QBAND              ; COLOR = the band, 1..5
        mov  al,[COLOR]
        dec  al                 ; AL = band - 1
        shl  al,4               ; * 16: sixteen lights a band
        add  al,RMPBASE         ; + 128: where the ramps start
        mov  [gbase],al         ; GBASE = the ramp's first colour
        mov  ax,di
        mov  bl,85
        mul  bl                 ; AX = lights * 85
        mov  al,ah              ; AL = lights * 85 / 256: a third of them
        add  al,[gbase]
        mov  [COLOR],al         ; COLOR = the flat colour, should it be needed
        mov  ax,[bufseg]
        mov  es,ax              ; ES = the buffer
        test byte [qor],1       ; does the near plane cut this square?
        jz   .gour              ;   no: Gouraud
        call FACEFILL           ;   yes: clip, project, fill - one colour
        ret
.gour:  call CLIPNEAR           ; FACEFILL's first two steps: the pitch, and a
        cmp  word [NPOLY],3     ;  clip that should have nothing to cut
        jl   .x
        call PROJPOLY           ; PX, PY: the corners on the screen
        cmp  word [NPOLY],4     ; ---- did the clip leave them as they were?
        jne  .flat              ;  TOUT's bit is the ground's AND its roof's,
        xor  si,si              ;  so now and then a corner is cut anyway:
.same:  mov  ax,[OX+si]         ;  then the corners are new ones, with no
        cmp  ax,[IX+si]         ;  light of their own - fill those flat ----
        jne  .flat
        mov  ax,[OZ+si]
        cmp  ax,[IZ+si]
        jne  .flat
        add  si,2
        cmp  si,6
        jb   .same
        xor  si,si              ; ---- all three within reach? A corner far
.chk:   mov  ax,[PX+si]         ;  off the screen would make the steps of
        call ABS                ;  GTRI's divides too large for a register:
        cmp  ax,4000            ;  those few are filled flat ----
        ja   .flat
        mov  ax,[PY+si]
        call ABS
        cmp  ax,4000
        ja   .flat
        add  si,2
        cmp  si,6
        jb   .chk
        call GTRI               ; the light, drawn across the triangle
.x:     ret
.flat:  call SCANPOLY           ; one colour after all
        ret

; ============================================================================
;  SHADEPREP - the light on every node of the map, once.
;
;  THE SLOPE. Two neighbours east and west, two north and south: the
;  ground rises (east - west) over two squares one way, and (north - south)
;  the other. A step of the map is 16 units, a square 1024, so over two
;  squares, in units:
;
;      gx = (H[i+1][j] - H[i-1][j]) * 16        over 2048 east
;      gz = (H[i][j+1] - H[i][j-1]) * 16        over 2048 north
;
;  THE NORMAL - the arrow straight out of the ground - is then
;  (-gx, 2048, -gz): tip the ground up to the east, and its arrow leans
;  west. THE SUN stands north-west, half way up the sky: the arrow to it is
;  (-0.5, 0.71, 0.5), times 1024 to stay in whole numbers. How much light
;  the ground catches is how much the two arrows agree - their dot product,
;  over the normal's length:
;
;      b = (512*gx + 724*2048 - 512*gz) / sqrt(gx^2 + 2048^2 + gz^2)
;
;  1024 is the sun straight down the arrow, nought is the sun along the
;  ground, below nought is the ground's back to it. The light is 3 + b*12
;  over 1024, and never less than 3: the sky lights what the sun does not.
;  Flat ground gets 11, a slope facing the sun 15, one turned away 3.
;  The squares are double words: 2048 squared is four million already.
; ============================================================================
SHADEPREP:
        pushad
        xor  esi,esi            ; ESI = i, the column
.i:     xor  edi,edi            ; EDI = j, the row
.j:     lea  eax,[esi+1]        ; ---- gx = (east - west) * 16 ----
        and  eax,63
        shl  eax,6
        add  eax,edi
        movzx ebx,byte [HMAP+eax]   ; EBX = H[i+1][j]
        lea  eax,[esi-1]
        and  eax,63
        shl  eax,6
        add  eax,edi
        movzx eax,byte [HMAP+eax]   ; EAX = H[i-1][j]
        sub  ebx,eax
        shl  ebx,4              ; EBX = gx, units
        mov  eax,esi            ; ---- gz = (north - south) * 16 ----
        shl  eax,6
        lea  edx,[edi+1]
        and  edx,63
        add  edx,eax
        movzx ecx,byte [HMAP+edx]   ; ECX = H[i][j+1]
        lea  edx,[edi-1]
        and  edx,63
        add  edx,eax
        movzx edx,byte [HMAP+edx]   ; EDX = H[i][j-1]
        sub  ecx,edx
        shl  ecx,4              ; ECX = gz, units
        mov  eax,ebx            ; ---- the normal's length ----
        imul eax,eax            ; gx^2
        mov  edx,ecx
        imul edx,edx            ; gz^2
        add  eax,edx
        add  eax,2048*2048      ; + 2048^2
        call ROOT32             ; EAX = |N|
        mov  ebp,eax            ; EBP = it
        mov  eax,ebx            ; ---- the dot product, times 1024 ----
        sub  eax,ecx            ; gx - gz
        shl  eax,9              ; * 512
        add  eax,724*2048       ; + the sun's height times the normal's
        cdq
        idiv ebp                ; EAX = b, -1024..1024
        sub  eax,724            ; how much more, or less, than flat ground
        imul eax,eax,24         ; * 24 / 1024: a slope 15 degrees to the sun
        sar  eax,10             ;  is 4 lights brighter, away from it 5 darker
        add  eax,9              ; flat ground: 9, in the middle of the ramp
        jns  .lit
        xor  eax,eax            ; darker than the ramp goes: its darkest
.lit:   cmp  eax,15
        jbe  .put
        mov  eax,15             ; brighter: its brightest
.put:   mov  edx,esi
        shl  edx,6
        add  edx,edi
        mov  [VSHADE+edx],al    ; VSHADE[i*64 + j] = the light
        inc  edi
        cmp  edi,64
        jb   .j
        inc  esi
        cmp  esi,64
        jb   .i
        popad
        ret

; ============================================================================
;  GTRI - A GOURAUD TRIANGLE. PX/PY[0..2] on the screen, GL0..GL2 their
;  lights (0..15), GBASE the first colour of the band's ramp. ES = the
;  buffer.
;
;  The light is worked out at the CORNERS only - three numbers - and in
;  between it is drawn as a straight line, twice: down the edges, row by
;  row, and then along each row, pixel by pixel. Both in 16.16, as lesson
;  26's filler walks x: one divide an edge, one divide a row, then adds.
;  This is Henri Gouraud's shading: no corner of the ground shows any
;  more, because the light at a shared corner is the same number for every
;  triangle that touches it.
;
;      sort the corners by y:              y0 <= y1 <= y2
;      the LONG edge, 0 to 2:              x and light, a step a row
;      the SHORT edges, 0 to 1, then 1 to 2
;      every row: from one edge to the other, light += its step a pixel,
;                 colour = GBASE + the light's whole part
; ============================================================================
GTRI:   pushad
        xor  eax,eax            ; ---- the corners sorted by y: EAX, EBX, ECX
        mov  ebx,1              ;  are their numbers, top to bottom ----
        mov  ecx,2
        mov  si,[PY+eax*2]
        cmp  si,[PY+ebx*2]      ; first above second?
        jle  .o1
        xchg eax,ebx
.o1:    mov  si,[PY+ebx*2]
        cmp  si,[PY+ecx*2]      ; second above third?
        jle  .o2
        xchg ebx,ecx
        mov  si,[PY+eax*2]
        cmp  si,[PY+ebx*2]      ; and the new second against the first
        jle  .o2
        xchg eax,ebx
.o2:    movsx edx,word [PX+eax*2]   ; corner A, the top
        mov  [gx0],edx
        movsx edx,word [PY+eax*2]
        mov  [gy0],edx
        movzx edx,byte [GL0+eax]
        mov  [gl0],edx
        movsx edx,word [PX+ebx*2]   ; corner B, the middle
        mov  [gx1],edx
        movsx edx,word [PY+ebx*2]
        mov  [gy1],edx
        movzx edx,byte [GL0+ebx]
        mov  [gl1],edx
        movsx edx,word [PX+ecx*2]   ; corner C, the bottom
        mov  [gx2],edx
        movsx edx,word [PY+ecx*2]
        mov  [gy2],edx
        movzx edx,byte [GL0+ecx]
        mov  [gl2],edx
        mov  ecx,[gy2]
        sub  ecx,[gy0]          ; ECX = the height of the whole triangle
        jle  .out               ; a line, or nothing: no rows to fill

        mov  eax,[gx0]          ; ---- THE LONG EDGE, A to C ----
        shl  eax,16
        add  eax,8000h          ; x, 16.16, half a pixel on: it rounds
        mov  [gax],eax
        mov  eax,[gl0]
        shl  eax,16
        add  eax,8000h          ; the light, 16.16
        mov  [gal],eax
        mov  eax,[gx2]
        sub  eax,[gx0]
        call .step              ; EAX = (x2 - x0) * 65536 / height
        mov  [gadx],eax
        mov  eax,[gl2]
        sub  eax,[gl0]
        call .step
        mov  [gadl],eax

        mov  esi,[gy0]          ; ESI = y, the row
        mov  ecx,[gy1]          ; ---- the upper half: A to B ----
        sub  ecx,[gy0]
        mov  eax,[gx0]
        mov  edx,[gl0]
        mov  edi,[gx1]
        mov  ebp,[gl1]
        call .short
        mov  eax,[gy1]          ; rows y0 .. y1-1
        mov  [gyend],eax
        call .rows
        mov  ecx,[gy2]          ; ---- the lower half: B to C ----
        sub  ecx,[gy1]
        mov  eax,[gx1]
        mov  edx,[gl1]
        mov  edi,[gx2]
        mov  ebp,[gl2]
        call .short
        mov  eax,[gy2]          ; rows y1 .. y2, the last one included
        inc  eax
        mov  [gyend],eax
        call .rows
.out:   popad
        ret

; ---- .step: EAX = a difference, ECX = rows -> EAX = it * 65536 / rows ----
.step:  cdq                     ; EDX:EAX = the difference...
        shld edx,eax,16         ; ...times 65536: all 48 bits of it
        shl  eax,16
        idiv ecx                ; EAX = the step a row
        ret

; ---- .short: from x EAX, light EDX to x EDI, light EBP, over ECX rows ----
.short: push edx                ; [ESP] = the light it starts from
        mov  ebx,eax            ; EBX = the x it starts from
        shl  eax,16
        add  eax,8000h
        mov  [gbx],eax
        mov  eax,edx
        shl  eax,16
        add  eax,8000h
        mov  [gbl],eax
        xor  eax,eax
        mov  [gbdx],eax         ; no rows: no steps
        mov  [gbdl],eax
        test ecx,ecx
        jle  .sx
        mov  eax,edi
        sub  eax,ebx            ; EAX = x_to - x_from
        call .step
        mov  [gbdx],eax
        mov  eax,ebp
        sub  eax,[esp]          ; EAX = light_to - light_from
        call .step
        mov  [gbdl],eax
.sx:    pop  edx
        ret

; ---- .rows: rows ESI up to gyend (not included) ----------------------------
.rows:  cmp  esi,[gyend]
        jge  .rx
        cmp  esi,0              ; above the screen: walk the edges, draw nothing
        jl   .nx
        cmp  esi,[wymax]        ; below it - or the cockpit's window: nothing
                                ;  more to draw at all
        jg   .rx
        call .span
.nx:    mov  eax,[gadx]         ; both edges one row down
        add  [gax],eax
        mov  eax,[gadl]
        add  [gal],eax
        mov  eax,[gbdx]
        add  [gbx],eax
        mov  eax,[gbdl]
        add  [gbl],eax
        inc  esi
        jmp  .rows
.rx:    ret

; ---- .span: row ESI, from one edge to the other ----------------------------
.span:  mov  eax,[gax]          ; the long edge's x and light...
        sar  eax,16
        mov  ebx,[gal]
        mov  ecx,[gbx]          ; ...and the short edge's
        sar  ecx,16
        mov  edx,[gbl]
        cmp  eax,ecx            ; left to right
        jle  .lr
        xchg eax,ecx
        xchg ebx,edx
.lr:    mov  [sxl],eax          ; the left end and its light
        mov  [sll],ebx
        mov  [sxr],ecx          ; the right end
        sub  ecx,eax            ; ECX = the width, in pixels
        mov  eax,edx
        sub  eax,ebx            ; EAX = the light's change across it
        jecxz .one              ; one pixel wide: no divide - JECXZ tests ECX
        cdq
        idiv ecx                ; EAX = the light's step a pixel
.one:   mov  [sdl],eax
        mov  eax,[sxl]          ; ---- clip: the left edge of the screen ----
        test eax,eax
        jns  .cl
        neg  eax                ; EAX = the pixels cut off
        imul eax,[sdl]
        add  [sll],eax          ; the light where the screen begins
        mov  dword [sxl],0
.cl:    cmp  dword [sxr],SCRW-1 ; ...and the right
        jle  .cr
        mov  dword [sxr],SCRW-1
.cr:    mov  ecx,[sxr]
        sub  ecx,[sxl]
        jl   .sp                ; nothing left on the screen
        inc  ecx                ; ECX = the pixels to fill
        imul edi,esi,SCRW       ; EDI = the row's first byte...
        add  edi,[sxl]          ; ...+ the left end
        mov  ebx,[sll]          ; EBX = the light, 16.16
        mov  edx,[sdl]          ; EDX = its step
.px:    mov  eax,ebx
        shr  eax,16             ; AL = the light's whole part, 0..15
        add  al,[gbase]         ; + the ramp: the colour
        stosb                   ; ES:EDI, and EDI moves on
        add  ebx,edx            ; the next pixel's light
        dec  ecx
        jnz  .px
.sp:    ret

; ---- GTRI's numbers: double words, read only by 32-bit addresses ----------
GL0     db 0, 0, 0              ; the three corners' lights, as TRIFILL put them
gbase   db 0                    ; the ramp's first colour
        align 4
gx0     dd 0
gy0     dd 0
gl0     dd 0
gx1     dd 0
gy1     dd 0
gl1     dd 0
gx2     dd 0
gy2     dd 0
gl2     dd 0
gax     dd 0                    ; the long edge: x, light and their steps
gal     dd 0
gadx    dd 0
gadl    dd 0
gbx     dd 0                    ; the short edge
gbl     dd 0
gbdx    dd 0
gbdl    dd 0
gyend   dd 0                    ; the row the half ends before
sxl     dd 0                    ; a span: its ends, its light and its step
sxr     dd 0
sll     dd 0
sdl     dd 0

; ============================================================================
;  HUDUNITS - what the tapes show, in the pilot's units, not the machine's.
;
;      km/h   = vel * 0.4095 = vel * 105 / 256    (a vel is 0.114 m/s)
;      metres = camy * 0.4   = camy * 2 / 5       (a unit is 0.4 m)
;
;  The physics keeps its own numbers; only the glass is in km/h and metres.
;  The /256 is the middle bytes of a MUL, as everywhere in this file.
; ============================================================================
HUDUNITS:
        mov  ax,[vel]           ; AX = vel
        mov  bx,105
        mul  bx                 ; DX:AX = vel * 105
        mov  al,ah              ; AX = /256: km/h
        mov  ah,dl
        mov  [hkmh],ax
        mov  ax,[vstl]          ; the stall speed, the same way
        mul  bx
        mov  al,ah
        mov  ah,dl
        mov  [hstlk],ax
        mov  ax,[camy]          ; the height
        call TOMETRE
        mov  [halt],ax
        ret

; ---- TOMETRE: AX = a height in units -> AX = in metres: * 2 / 5 -----------
TOMETRE:
        push bx
        push dx
        mov  bx,2
        imul bx                 ; DX:AX = height * 2
        mov  bx,5
        idiv bx                 ; AX = / 5
        pop  dx
        pop  bx
        ret

; ============================================================================
;  MSCALE - the big aeroplanes at their real size, once, at the start.
;
;  Lesson 1E drew them on squared paper, a cell a unit, and the fighter
;  came out right: 26 units is 10.4 m of span. The big ones came out a
;  fighter and a half - and a transport is forty metres across:
;
;      type 2, the radar picket   14 m  -> 28 m    times 2
;      type 3, the transport      16 m  -> 40 m    times 5/2
;      type 4, the tanker         18 m  -> 40 m    times 9/4
;
;  Every corner of their tables, x, y and z, times its number: the shape
;  is the same, only bigger. The fighter and the bomber are left as drawn.
;  In C:
;      for (t = 2; t <= 4; t++)
;          for (k = 0; k < MVNTAB[t] / 2; k++)
;              MVTAB[t][k] = MVTAB[t][k] * MSNUM[t-2] / MSDEN[t-2];
; ============================================================================
MSCALE: mov  bx,4               ; BX = type 2, in words
.t:     mov  si,[MVTAB+bx]      ; SI = its corners
        mov  cx,[MVNTAB+bx]     ; CX = their bytes...
        shr  cx,1               ; ...in words: x, y and z of each
        mov  di,bx
        sub  di,4               ; DI = (type - 2) * 2: MSNUM's index
.k:     mov  ax,[si]            ; AX = a coordinate
        imul word [MSNUM+edi]   ; DX:AX = * the multiplier (EDI: MSNUM is past 64K)
        idiv word [MSDEN+edi]   ; AX = / the divisor
        mov  [si],ax
        add  si,2
        dec  cx                 ; DEC and JNZ: LOOP would count with all
        jnz  .k                 ;  of ECX
        add  bx,2               ; the next type
        cmp  bx,10              ; past type 4?
        jb   .t
        ret
MSNUM   dw 2, 5, 9              ; the radar picket, the transport, the tanker
MSDEN   dw 1, 2, 4

; ---- HALFON: the round just fired, half a tick further on --------------------
;  Two rounds leave the gun in one tick. Fired from the same place they would
;  fly as a pair; the second is put half a tick ahead, and the stream is
;  even. Half a tick of a velocity in 128ths is the same number in 256ths of
;  a unit - ADV's own - so the velocity itself is the step.
HALFON: mov  bx,[trnext]        ; BX = the slot after it...
        dec  bx                 ; ...BX = its own
        and  bx,NTRC-1
        mov  di,bx
        add  di,di              ; DI = its word index
        mov  ax,[tvx+di]        ; east
        lea  si,[gtx+di]
        lea  dx,[tfx+bx]
        call ADV
        mov  ax,[tvy+di]        ; up
        lea  si,[gty+di]
        lea  dx,[tfy+bx]
        call ADV
        mov  ax,[tvz+di]        ; north
        lea  si,[gtz+di]
        lea  dx,[tfz+bx]
        call ADV
        ret
