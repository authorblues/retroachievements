// Hanii on the Road
// #ID = 22766
// #MinimumVersion = 1.3

// --- HELPERS -------------------------------------------------------------------

function is_set(acc) => acc > prev(acc)
function rich_presence_number(x) => rich_presence_value("_N", x, "VALUE")
function plural(x) => rich_presence_lookup("_Pl", x, {1: ""}, fallback="s")
function if_else(p, t, f) { if (p) { return t } else return f }

// --- MEMORY -------------------------------------------------------------------

// $0060: Game State [8 bit]
//        0x00 = map screen
//        0x01 = map screen
//        0x40 = in level
//        0x23 = level completed
//        
//        address feels a bit arbitrary, but has been observed to be consistent. might be sound related, as 0x40 and 0x23 are notable values in the sound monitor
function game_state() => byte(0x0060)

// $00A8: Title Screen Input Tracker [8 bit]
//        tracks inputs toward unlocking Sound Monitor
//        [>] [<] [>] [<] [2] [2]
//        
//        5->6 means Sound Monitor unlocked
//        6 implies the player is still in the Sound Monitor. doesn't reset until another input is pressed on the title screen
function title_screen_input_tracker() => byte(0x00A8)

// $0AA3: Player 1 Lane [8 bit] (1-4)
function p_lane(i=0) => byte(0x0AA3 + i)

// $0E92: Boss X Health [15 bytes] (stage=0x17)
//        0x08 for each bunny still alive, turned to zero from start to end as parts are defeated
function boss_x_health() => sum_of(range(0,14), i => bit3(0x0E92+i))

// $0E95: Boss Y Health [8 bit] (stage=0x11)
//        0->5 defeated, ぶんぼうこうてい (Bunbō Kōtei) Stationery Emperor
function boss_y_health() => byte(0x0E95)

// $11E0: Boss Health [8 bit]
//        Stage G (stage=0x05): 0->5 Jagashin
//        Stage O (stage=0x0b): 0->5 Shishio
function boss_go_health() => byte(0x11E0)

// $1363: Hanii State [8 bit]
//        bit0 | ???
//        bit1 | Car
//        bit2 | carrying 10t weight
//        bit3 | dashing left?
//        bit4 | Fire Kick
//        bit5 | Rocket
//        bit6 | Warrior
//        bit7 | Pogo
//        
//        cleared when dying or on entering new stage
//        remains at end of stage, if checking
function pstate_car(i=0) => bit1(0x1363 + i)
function pstate_warrior(i=0) => bit6(0x1363 + i)

// $1E00: Player 1 Score [16 bit] (x10)
function p_score(i=0) => word(0x1E00 + i*2) * 10

// $1E00: Player 1 Target Score for Extra Life [16 bit] (x10)
//        consistently 0 on title screen and startup
function p_extralife_score(i=0) => word(0x1E04 + i*2) * 10

// $1E08: Player 1 Lives [8 bit]
function p_lives(i=0) => byte(0x1E08 + i)

// $1E0C: Current Stage [8 bit]
//        0x00 = A
//        0x01 = B
//        0x02 = D
//        0x03 = C
//        0x04 = E
//        0x05 = G
//        0x06 = H
//        0x07 = I
//        0x08 = F
//        0x09 = K
//        0x0a = J
//        0x0b = O
//        0x0c = W
//        0x0d = M
//        0x0e = S
//        0x0f = R
//        0x10 = Q
//        0x11 = Y
//        0x12 = T
//        0x13 = V
//        0x14 = N
//        0x15 = P
//        0x16 = U
//        0x17 = X
//        0x18 = L
//        0x19 = Z
//        0x1a = extra 1 (pi)
//        0x1b = extra 2 (omega)
//        0x1c = extra 3 (sigma)
//        0x1d = final stage
//        0x1e = bonus game
//        0x1f = survival hell
function current_stage() => byte(0x1E0C)

// $1E0E: Potion Bottles [8 bit]
function blue_jars() => byte(0x1E0E)

// $1E10: Seconds Remaining [8 bit]
function seconds_remaining() => byte(0x1E10)

// $1E11: Minutes Remaining [8 bit]
function minutes_remaining() => byte(0x1E11)

// $1E12: Frame Counter [8 bit]
//        59->0 rolls over $1e10
function frame_counter() => byte(0x1E12)

// $1E19: Count of Bonus Stages Visited [8 bit]
function bonus_count() => byte(0x1E19)

// $1E20: Cleared Levels [32 bytes]
//        0x00 = not cleared
//        0xFF = cleared
//        
//        can be used to track the route at the end
function clear_flag(i) => byte(0x1E20 + i)

// --- MAIN DATA -------------------------------------------------------------------

CHAR_HANII = 0
CHAR_LEMON = 1
BOTH_CHAR = [CHAR_HANII, CHAR_LEMON]

STAGE_A = 0x00
STAGE_B = 0x01
STAGE_C = 0x03
STAGE_D = 0x02
STAGE_E = 0x04
STAGE_F = 0x08
STAGE_G = 0x05
STAGE_H = 0x06
STAGE_I = 0x07
STAGE_J = 0x0a
STAGE_K = 0x09
STAGE_L = 0x18
STAGE_M = 0x0d
STAGE_N = 0x14
STAGE_O = 0x0b
STAGE_P = 0x15
STAGE_Q = 0x10
STAGE_R = 0x0f
STAGE_S = 0x0e
STAGE_T = 0x12
STAGE_U = 0x16
STAGE_V = 0x13
STAGE_W = 0x0c
STAGE_X = 0x17
STAGE_Y = 0x11
STAGE_Z = 0x19
STAGE_EX1 = 0x1a
STAGE_EX2 = 0x1b
STAGE_EX3 = 0x1c
STAGE_END = 0x1d
STAGE_BONUS = 0x1e
STAGE_HELL = 0x1f

// --- AUX FUNCTIONS  -------------------------------------------------------------------

// yes, this is a bit absurd, but this is consistently correct
function in_game() => p_extralife_score(CHAR_HANII) != 0
function start_game() => prev(!in_game()) && in_game()
function somebody_alive() => sum_of(BOTH_CHAR, i => p_lives(i)) > 0

function start_stage(s) => current_stage() == s && prev(game_state()) != 0x40 && game_state() == 0x40
function complete_current_stage() => prev(game_state()) == 0x40 && game_state() == 0x23 && somebody_alive()
function complete_stage(s) => game_state() == 0x23 && current_stage() == s && is_set(clear_flag(s))
function win_the_game() => complete_stage(STAGE_END)

function take_warp(fm, to) => game_state() == 0x23 && clear_flag(fm) == 0xFF && prev(current_stage()) == fm && current_stage() == to
function take_any_warp() => any_of([
	take_warp(STAGE_F, STAGE_H),
	take_warp(STAGE_L, STAGE_O),
	take_warp(STAGE_S, STAGE_X),
], x => x)

// --- RICH PRESENCE -------------------------------------------------------------------

STAGES = {
	STAGE_A: "Stage A",
	STAGE_B: "Stage B",
	STAGE_D: "Stage D",
	STAGE_C: "Stage C",
	STAGE_E: "Stage E",
	STAGE_G: "Stage G",
	STAGE_H: "Stage H",
	STAGE_I: "Stage I",
	STAGE_F: "Stage F",
	STAGE_K: "Stage K",
	STAGE_J: "Stage J",
	STAGE_O: "Stage O",
	STAGE_W: "Stage W",
	STAGE_M: "Stage M",
	STAGE_S: "Stage S",
	STAGE_R: "Stage R",
	STAGE_Q: "Stage Q",
	STAGE_Y: "Stage Y",
	STAGE_T: "Stage T",
	STAGE_V: "Stage V",
	STAGE_N: "Stage N",
	STAGE_P: "Stage P",
	STAGE_U: "Stage U",
	STAGE_X: "Stage X",
	STAGE_L: "Stage L",
	STAGE_Z: "Stage Z",
	STAGE_EX1: "Stage π",
	STAGE_EX2: "Stage Ω",
	STAGE_EX3: "Stage Σ",
	STAGE_END: "Final Stage",
	STAGE_BONUS: "Bonus Stage",
	STAGE_HELL: "Hell",
}

rp_stage = rich_presence_lookup("STAGE", current_stage(), STAGES, fallback="Stage A")

rich_presence_conditional_display(in_game() && p_lives(CHAR_LEMON) > 0,
	"{0} · Hanii (x{2}) and Lemon (x{3}) · 🔵 {1}",
	rp_stage,
	rich_presence_number(blue_jars()),
	rich_presence_number(p_lives(CHAR_HANII)),
	rich_presence_number(p_lives(CHAR_LEMON))
)

rich_presence_conditional_display(in_game(),
	"{0} · Hanii (x{2}) · 🔵 {1}",
	rp_stage,
	rich_presence_number(blue_jars()),
	rich_presence_number(p_lives(CHAR_HANII)),
	rich_presence_number(p_lives(CHAR_LEMON))
)

rich_presence_display(
	"Hanii on the Road"
)

// --- ACHIEVEMENTS -------------------------------------------------------------------

achievement(
	title="Ballz 3D",
	description="Defeat Jagashin and complete Stage G",
	points=10,
	trigger=complete_stage(STAGE_G)
)

achievement(
	title="The Lion King",
	description="Defeat Shishio and complete Stage O",
	points=10,
	trigger=complete_stage(STAGE_O)
)

achievement(
	title="Hopping Mad",
	description="Defeat the Bunny Prince and complete Stage X",
	points=10,
	trigger=complete_stage(STAGE_X)
)

achievement(
	title="Platonic Ideal",
	description="Defeat the Stationary Emperor and complete Stage Y",
	points=10,
	trigger=complete_stage(STAGE_Y)
)

achievement(
	title="Road to Glory",
	description="Defeat Takeminakata-no-Kami and complete the game",
	type="win_condition",
	points=25,
	trigger=win_the_game()
)

achievement(
	title="Too Much of a Good Thing",
	description="Complete all five bonus stages in one continue",
	points=25,
	trigger=(
		prev(bonus_count()) == 4 &&
		game_state() == 0x23 &&
		prev(current_stage()) == STAGE_BONUS &&
		measured(bonus_count() == 5, when=in_game())
	)
)

achievement(
	title="Bunnygirl Transit System",
	description="Discover a hidden bunnygirl warp",
	points=3,
	trigger=take_any_warp()
)

achievement(
	title="Haniwa Healthcare",
	description="Find a nurse and collect three lives",
	points=3,
	trigger=game_state() == 0x23 && any_of(BOTH_CHAR, i => p_lives(i) == 3 + prev(p_lives(i)))
)

achievement(
	title="Wrath of Daimajin",
	description="Complete any stage with the warrior powerup active",
	points=5,
	trigger=__ornext(any_of(BOTH_CHAR, i => pstate_warrior(i) == 1)) && trigger_when(complete_current_stage())
)

achievement(
	title="Aqua Vitae",
	description="Collect 25 blue jars and earn an extra life",
	points=3,
	trigger=game_state() == 0x40 && blue_jars() < prev(blue_jars()) && any_of(BOTH_CHAR, i => p_lives(i) == 1 + prev(p_lives(i)))
)

achievement(
	title="Abandon All Hope",
	description="Enter hell... and exit alive!",
	points=10,
	trigger=prev(game_state()) == 0x23 && prev(current_stage()) == STAGE_HELL && is_set(clear_flag(STAGE_HELL)) && somebody_alive()
)

// STAGE CHALLENGES
if (false) achievement(
	title="Hurdles Champion",
	description="Complete Stage J without ever changing lanes",
	points=5,
	trigger=(
		once(start_stage(STAGE_J)) &&
		never(current_stage() != STAGE_J) &&
		never(any_of(BOTH_CHAR, i => prev(p_lane(i)) != p_lane(i))) &&
		trigger_when(complete_current_stage())
	)
)

// --- LEADERBOARDS -------------------------------------------------------------------