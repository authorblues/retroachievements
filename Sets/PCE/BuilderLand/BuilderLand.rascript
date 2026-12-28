// Builderland: The Story of Melba
// #ID = 28825
// #MinimumVersion = 1.3

// --- HELPERS -------------------------------------------------------------------

function is_set(acc) => acc > prev(acc)
function rich_presence_number(x) => rich_presence_value("_N", x, "VALUE")
function plural(x) => rich_presence_lookup("_Pl", x, {1: ""}, fallback="s")
function if_else(p, t, f) { if (p) { return t } else return f }

function score_wrap(score, max, n=20, reset=always_false()) => (
	max_of(array_map(range(0,n), i => measured(max*i+score, when=if_else(i == 0, always_true(), tally(i, score < prev(score)) && never(reset)))))
)

// --- MEMORY -------------------------------------------------------------------

// $000A: Game State [8 bit]
//        0x02 = Publisher Credit
//        0x03 = Fade In on Intro Credits
//        0x04 = Intro Credits
//        0x05 = Main Menu / Title Screen
//        0x06 = Hiscores (settles at 0x00 while viewing)
//        0x07 = Intro Cutscene #1
//        0x08 = Intro Cutscene #2
//        0x09 = Intro Cutscene #3
//        0x0f = (transition state)
//        0x1c while in outdoors level, but unreliable mostly
function game_state() => byte(0x000A)

// $0062: In-Game Descriminator [8 bit]
//        0x2b = in game
function ingame_descriminator() => byte(0x0062)

// $006F: Player X Tile [16 bit] (not-manipulable)
//        at start of level, wraps from negative (0xFF..) to positive, not necessarily always 0. 
//        this is a suitable signal for start and end of the walk, and seems reliable through 
//        house doors as well
function player_x_tile() => word(0x006F)

// $0079: Player Y Position [16 bit]
function player_y_position() => word(0x0079)

// $0093: Death Flag [8 bit]
//        0 = Alive
//        1 = Dead
function death_flag() => byte(0x0093)

// $009F: (Indoors) Fire Charges [8 bit]
function fire_charges() => byte(0x009F)

// $00AE: Checkpoint X Position [16 bit]
function checkpoint_x_position() => word(0x00AE)

// $00B5: Score [16 bit]
function score() => word(0x00B5)

// $00CB: Item Held by Cursor [8 bit]
//        0x00 = (nothing)
//        0x03 = grey block
//        0x04 = grey stairs
//        0x05 = pillar
//        0x06 = bomb
//        0x07-0x0c = spring
//        0x23 = elevator up
//        0x24 = elevator down
//        0x31 = arrow firing up
//        0x33 = gold block
//        0x5c = stone block (one time, crumbles on placing)
//        0x53 = banana
//        0x5d = crumbled stone block
//        0x7e = house left roof
//        0x7f = house center roof
//        0x80 = house right roof
//        0x81 = house left wall
//        0x82 = house door
//        0x83 = house right wall]
function item_held_by_cursor() => byte(0x00CB)

// $0232: Controller [8 bit]
//        bit0 | up
//        bit1 | right
//        bit2 | down
//        bit3 | left
//        bit4 | button 2
//        bit5 | button 1
//        bit6 | select
//        bit7 | start
function controller() => byte(0x0232)

// $0917: Indoor Stage Layout [18x16 bytes, 16 per column]
//        0xe3 = Spike Ball
//        0xe4 = Destructable Block
//        0xe5 = Red Ball
//        0xf1-0xf6 = Fire Charge (animated)
function stage_layout(r, c) => byte(0x0917 + c*16 + r)

// $0D8D: Stage [8 bit] (0-5)
//        0 = Level 1 ... The Forest
//        1 = Level 2 ... The Mine
//        2 = Level 3 ... The Village
//        3 = Level 4 ... The Swamp
//        4 = Level 5 ... The Haunted Castle
//        5 = Level 6 ... The Kingdom
function stage_id() => byte(0x0D8D) + 1

// $188E: (Indoors) Room ID [8 bit]
function room_id() => byte(0x188E) + 1

// $1EDA: Reserve Powerup Count [8 bit]
//        values in $01edb after this count are ignored
//        serves as an effective length of $1edb list
function reserve_powerup_count() => byte(0x1EDA)

// $1EDB: Reserve Powerups [6 bytes]
//        see values @ $1ee2
function reserve_powerup(i) => byte(0x1EDB + i)

// $1EE1: Lives [8 bit]
function lives() => byte(0x1EE1)

// $1EE2: (Outdoors) Active Powerup Type [8 bit]
//        0x3c = Shoes - doesn't trigger floor traps
//        0x3d = Gold Sword - ???
//        0x3e = Fireball - kills all enemies on screen
//        0x41 = Pickaxe - digs through blocks, weapon
//        0x43 = Red Potion - invincibility, touch kills enemies
//        0x44 = Grey Potion - invisibility, monsters don't approach
//        0x48 = Wings - fly, maintain height
//        0x49 = Knife - throw in straight line in front
//        0x4b = Skull Helmet - defend against attacks above
//        0x4c = Red Shirt - ???
//        0x4d = Starburst - teleport to another location
//        0x4e = Leaf* - can pickup/move items
//        0x4f = Red Ball - thrown, breaks block in front
//        
//        (Indoors) Holding Item [8 bit]
//        0x00 = (nothing)
//        0xe5 = Red Ball
function active_powerup_type() => byte(0x1EE2)

// $1EE3: Active Powerup Timer [16 bit]
//        counts down to 0, when powerup runs out
function active_powerup_timer() => word(0x1EE3)

// $1EE9: Time Remaining [16 bit] (max=7200)
//        goes down by 3 every 3f the player is stopped
//        average rate is 1 per frame, ~120 seconds
function time_remaining() => word(0x1EE9)

// $1EF7: Indoors [8 bit]
//        0 = outdoors
//        1 = indoors
function indoors() => byte(0x1EF7)

// $1EFE: (Indoors) Boss Health [8 bit]
function boss_health() => byte(0x1EFE)

// $1F01: (Indoors) Heart State [8 bit]
//        0 = Hidden, boss still alive
//        1 = Revealed, boss dead
//        2 = Collected, exiting room
function heart_state() => byte(0x1F01)

// --- MAIN DATA -------------------------------------------------------------------

HALF_SCORE = 65536/2

STAGES = {
	1: "Forest",
	2: "Mine",
	3: "Village",
	4: "Swamp",
	5: "Haunted Castle",
	6: "Kingdom",
}

ITEM_SPIKE_BALL = 0xe3
ITEM_BALL_PLATFORM = 0xe5

ROOM_COUNT = {
	1: 4,
	2: 4,
	3: 3,
	4: 4,
	5: 3,
	6: 4,
}

BOSS_ALIVE = 0
BOSS_KILLED = 1
BOSS_HEART_COLLECTED = 2

// --- AUX FUNCTIONS  -------------------------------------------------------------------

// this isn't a perfect check, because it captures looking at the leaderboard too
function in_game() => ingame_descriminator() == 0x2b

function start_stage(stage) => (
	in_game() && indoors() == 0 && stage_id() == stage &&
	prev(player_x_tile()) > 0xFF00 && player_x_tile() < 0x8000
)

function complete_room(stage, room) => (
	// prev because this changes back to outdoors on the same frame
	prev(indoors()) == 1 &&
	// correct stage and room
	stage_id() == stage && room_id() == room &&
	// boss dead and heart collected
	boss_health() == 0 &&
	prev(heart_state()) == BOSS_KILLED && heart_state() == BOSS_HEART_COLLECTED
)

function complete_stage(stage) => complete_room(stage, ROOM_COUNT[stage])

function all_rooms(stage) => (
	// did we see all of the other rooms along the way?
	measured(
		tally_of(
			range(1,ROOM_COUNT[stage]), 
			ROOM_COUNT[stage], 
			room => once(complete_room(stage, room))
		)
	) &&
	never(stage_id() != stage) &&
	never(!in_game())
)

function start_game() => start_stage(1)
function win_the_game() => complete_stage(6)

function continue() => prev(lives()) == 0 && lives() == 3
function gameover() => prev(lives()) == 0 && lives() == 0xFF

// --- RICH PRESENCE -------------------------------------------------------------------

rich_presence_conditional_display(in_game() && indoors() == 0,
	"🗺️ Level {0} ... The {1} · ❤️ {2} ⏳ {3}% · Score: {4}",
	rich_presence_number(stage_id()),
	rich_presence_lookup("LEVELNAME", stage_id(), STAGES, fallback=STAGES[1]),
	rich_presence_number(lives()),
	rich_presence_number(time_remaining() / 72),
	rich_presence_value("SCORE", score(), "SCORE")
)

rich_presence_conditional_display(in_game() && indoors() == 1,
	"🏠 Level {0}, House #{1} · 🔥 {4} 👹 {5}% · ❤️ {2} ⏳ {3}% · Score: {6}",
	rich_presence_number(stage_id()),
	rich_presence_number(room_id()),
	rich_presence_number(lives()),
	rich_presence_number(time_remaining() / 72),
	rich_presence_number(fire_charges()),
	rich_presence_number(boss_health() * 100 / 24),
	rich_presence_value("SCORE", score(), "SCORE")
)

rich_presence_display(
	"Playing BuilderLand"
)

// --- ACHIEVEMENTS -------------------------------------------------------------------

achievement(
	title="Deforestation",
	description="Complete The Forest",
	type="progression",
	points=5,
	trigger=complete_stage(1)
)

achievement(
	title="Hi Ho, Hi Ho",
	description="Complete The Mine",
	type="progression",
	points=5,
	trigger=complete_stage(2)
)

achievement(
	title="Shepard's Pie",
	description="Complete The Village",
	type="progression",
	points=10,
	trigger=complete_stage(3)
)

achievement(
	title="Beware of Ogre",
	description="Complete The Swamp",
	type="progression",
	points=10,
	trigger=complete_stage(4)
)

achievement(
	title="Aghast",
	description="Complete The Haunted Castle",
	type="progression",
	points=10,
	trigger=complete_stage(5)
)

achievement(
	title="King Melba",
	description="Complete The Kingdom",
	type="win_condition",
	points=25,
	trigger=complete_stage(6)
)

achievement(
	title="Wimpy Woods",
	description="Defeat all of the giant tree monsters in The Forest",
	points=10,
	trigger=all_rooms(1)
)

achievement(
	title="Stalag-Might",
	description="Defeat all of the giant rock monsters in The Mine",
	points=10,
	trigger=all_rooms(2)
)

achievement(
	title="Temper Tantrum",
	description="Defeat all of the giant rat monsters in The Village",
	points=10,
	trigger=all_rooms(3)
)

achievement(
	title="It Came From Outer Space",
	description="Defeat all of the giant alien monsters in The Swamp",
	points=10,
	trigger=all_rooms(4)
)

achievement(
	title="Devil in the Details",
	description="Defeat all of the giant demon monsters in The Haunted Castle",
	points=10,
	trigger=all_rooms(5)
)

achievement(
	title="Gobsmacked",
	description="Defeat all of the giant goblin monsters in The Kingdom",
	points=10,
	trigger=all_rooms(6)
)

achievement(
	title="Paving a Path",
	description="Complete The Forest without using any powerups",
	type="missable",
	points=25,
	trigger=(
		once(start_stage(1)) &&
		never(active_powerup_type() != 0 && indoors() == 0) &&
		never(reserve_powerup_count() < prev(reserve_powerup_count())) &&
		trigger_when(complete_stage(1))
	)
)

achievement(
	title="The Sword of Damocles",
	description="Defeat the final goblin boss without dropping the spike ball",
	type="missable",
	points=5,
	trigger=(
		prev(indoors()) == 1 &&
		// correct stage and room
		stage_id() == 6 && room_id() == 4 &&
		// spike ball in place
		stage_layout(r=1, c=1) == 0xe3 &&
		// boss dead
		trigger_when(boss_health() == 0) &&
		trigger_when(prev(heart_state()) == BOSS_ALIVE) &&
		trigger_when(heart_state() == BOSS_KILLED)
	)
)

achievement(
	title="Journeyman Builder",
	description="Earn more than 65,535 points and rollover the score counter. I hope you weren't going for a high score! Don't worry, the RetroAchievements leaderboard is tracking your real score.",
	points=5,
	trigger=in_game() && score() < prev(score()) && __ornext(!continue())
)

// --- LEADERBOARDS -------------------------------------------------------------------

leaderboard(
	title="High Score",
	description="Highest score at the end of the game",

	start=start_game(),
	cancel=!in_game(),
	submit=win_the_game(),

	value=score_wrap(score(), 65536, n=20, reset=continue() || !in_game()),
	format="VALUE",
	lower_is_better=false
)
