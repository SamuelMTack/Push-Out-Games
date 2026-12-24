class_name StoryData
extends RefCounted
## Complete 5-Chapter Branching Narrative, Cast, Scenes, Keepsakes & Endings
## for "Still Worth the Morning" — A feel-good visual novel of self-compassion.

const CHARACTERS := {
	"narrator": {
		"name": "",
		"title": "",
		"color": Color(0.96, 0.92, 0.85),
		"portrait": "",
		"accent": Color(0.95, 0.78, 0.42),
	},
	"player": {
		"name": "{name}",
		"title": "Keeper of The Mended Wick",
		"color": Color(0.98, 0.84, 0.52),
		"portrait": "",
		"accent": Color(0.95, 0.78, 0.42),
	},
	"pip": {
		"name": "Pip",
		"title": "Sunbreak Cove Courier",
		"color": Color(0.98, 0.69, 0.40),
		"portrait": "res://assets/portraits/char_pip.png",
		"accent": Color(0.96, 0.64, 0.34),
	},
	"maren": {
		"name": "Maren",
		"title": "Kintsugi Potter & Baker",
		"color": Color(0.94, 0.59, 0.54),
		"portrait": "res://assets/portraits/char_maren.png",
		"accent": Color(0.92, 0.56, 0.52),
	},
	"soren": {
		"name": "Soren",
		"title": "Conservatory Botanist",
		"color": Color(0.62, 0.85, 0.66),
		"portrait": "res://assets/portraits/char_soren.png",
		"accent": Color(0.58, 0.82, 0.62),
	},
	"echo": {
		"name": "The Echo",
		"title": "Reflection of the Cinder Warden",
		"color": Color(0.76, 0.84, 0.99),
		"portrait": "res://assets/portraits/char_echo.png",
		"accent": Color(0.74, 0.80, 0.98),
	},
}

const BACKGROUNDS := {
	"teahouse": {
		"title": "The Mended Wick — Dawn",
		"caption": "\"Even a scarred hand can boil water and keep a wick lit for whoever climbs the cliff.\"",
		"path": "res://assets/backgrounds/bg_teahouse.png",
		"tint": Color(1.0, 0.97, 0.93, 1.0),
		"mood": 0,
	},
	"teahouse_noon": {
		"title": "The Mended Wick — Sunlit Sea Breeze",
		"caption": "\"Gold resin dries strongest where the clay broke widest.\"",
		"path": "res://assets/backgrounds/bg_teahouse.png",
		"tint": Color(1.03, 1.02, 0.98, 1.0),
		"mood": 1,
	},
	"greenhouse": {
		"title": "Cliffside Glass Conservatory",
		"caption": "\"Rain taps against the glass like forgiveness — patient, steady, asking nothing in return.\"",
		"path": "res://assets/backgrounds/bg_greenhouse.png",
		"tint": Color(1.0, 0.98, 0.95, 1.0),
		"mood": 2,
	},
	"lighthouse": {
		"title": "Sunbreak Lighthouse Lantern-Room",
		"caption": "\"You don't have to fight your reflection to survive the night. You can just sit beside it.\"",
		"path": "res://assets/backgrounds/bg_lighthouse.png",
		"tint": Color(1.0, 0.98, 1.0, 1.0),
		"mood": 3,
	},
	"festival": {
		"title": "Harbor Pier — Festival of Floating Lanterns",
		"caption": "\"A thousand imperfect lights rising into a morning that never asked you to be spotless.\"",
		"path": "res://assets/backgrounds/bg_festival.png",
		"tint": Color(1.0, 0.98, 0.96, 1.0),
		"mood": 4,
	},
}

const KEEPSAKES := {
	"brass_compass": {
		"title": "Pip's True-North Compass",
		"subtitle": "Chapter I · Mended Brass",
		"desc": "A dented courier compass whose needle spins straight again. Pip scratched a tiny crooked sun on the back for you.",
		"icon": "☀",
	},
	"kintsugi_cup": {
		"title": "The Gold-Seamed Teacup",
		"subtitle": "Chapter II · Liquid Gold",
		"desc": "Deep sea-blue stoneware mended with shimmering amber-gold lacquer. Every crack catches the morning sun.",
		"icon": "✦",
	},
	"apple_seed": {
		"title": "Oakhaven Blossom Sprig",
		"subtitle": "Chapter III · Living Roots",
		"desc": "A tender green apple shoot grown from salvaged seeds. Proof that scorched soil remembers how to bloom.",
		"icon": "❀",
	},
	"warm_cloak": {
		"title": "The Unbuckled Coat",
		"subtitle": "Chapter IV · Lighthouse Mirror",
		"desc": "No longer armor worn against a hostile world—just a heavy wool coat folded neatly, finally allowed to rest.",
		"icon": "☾",
	},
	"dawn_lantern": {
		"title": "Lantern of the Mended Wick",
		"subtitle": "Chapter V · Morning Light",
		"desc": "Painted with gold seams across dark paper. It rose over Sunbreak Cove carrying one quiet vow: I am still worth the morning.",
		"icon": "♡",
	},
}

const ENDINGS := {
	"golden_seam": {
		"id": "golden_seam",
		"badge": "ENDING I · TRUE ENDING",
		"title": "The Golden Seam",
		"subtitle": "Whole, Honest & Unafraid of the Morning",
		"accent": Color(0.96, 0.79, 0.42),
		"affirmation": "You did not erase your past, nor did you let it become your prison. Every faultline you survived is now traced in warm gold—and when you catch your own eyes in the morning window, you smile back without flinching.",
		"epilogue": "Years from now, travelers climbing the cliff path to The Mended Wick will ask why the dark porcelain lantern over your door glows brightest along its cracks. You will pour them honey-ginger tea, laugh softly, and tell them the truth: because broken things still hold the warmest light.",
	},
	"open_hearth": {
		"id": "open_hearth",
		"badge": "ENDING II · FOUND FAMILY",
		"title": "Keeper of the Open Hearth",
		"subtitle": "Loved Into Remembering Your Own Worth",
		"accent": Color(0.96, 0.60, 0.48),
		"affirmation": "For so long you thought loving yourself had to be a lonely courtroom trial. Instead, it happened over crooked lanterns, stolen cinnamon buns, and a room full of friends who pulled out a chair for you before you even knocked.",
		"epilogue": "Pip officially prints business cards calling himself 'Chief Tea-Taster & Co-Captain.' Maren fills your front shelf with cobalt kintsugi mugs, and Soren drops off baskets of sweet Oakhaven apples every October. Your past is still real—and so is the laughter rattling your kitchen windows.",
	},
	"gentle_horizons": {
		"id": "gentle_horizons",
		"badge": "ENDING III · QUIET GRACE",
		"title": "Gentle Horizons",
		"subtitle": "Peace That Asks Nothing More of You",
		"accent": Color(0.58, 0.84, 0.80),
		"affirmation": "You do not have to earn every single breath through endless penance. Letting yourself rest, letting yourself enjoy warm bread and salt air, is not forgetting who you were—it is choosing who gets to live today.",
		"epilogue": "Every Sunday at dawn, you climb the spiral stairs to polish the lighthouse brass and leave a fresh thermos of chamomile tea on the ledge for wandering sailors. The sea shines like hammered silver, the kettle hums back at the shop, and for the first time in a decade, your own company feels like home.",
	},
}

const EXPRESSION_META := {
	"warm": {"badge": "☀ Warm", "tint": Color(1.03, 0.99, 0.94)},
	"smiling": {"badge": "✦ Smiling", "tint": Color(1.04, 1.01, 0.96)},
	"laughing": {"badge": "♫ Laughing", "tint": Color(1.06, 1.02, 0.95)},
	"thoughtful": {"badge": "◌ Thoughtful", "tint": Color(0.96, 0.97, 1.02)},
	"gentle": {"badge": "♡ Gentle", "tint": Color(1.02, 0.98, 0.99)},
	"teary": {"badge": "💧 Moved", "tint": Color(0.97, 0.98, 1.04)},
	"determined": {"badge": "★ Steady", "tint": Color(1.03, 1.00, 0.95)},
	"shy": {"badge": "❀ Soft", "tint": Color(1.04, 0.96, 0.96)},
}


static func get_story_nodes() -> Dictionary:
	return {
		# =====================================================================
		# CHAPTER I — THE KETTLE STILL WHISTLES
		# =====================================================================
		"ch1_start": {
			"chapter": 1,
			"chapter_title": "Chapter I — The Kettle Still Whistles",
			"chapter_sub": "Monday Dawn · The Mended Wick",
			"chapter_card": true,
			"bg": "teahouse",
			"music": "morning",
			"chars": {},
			"speaker": "narrator",
			"text": "Salt air slips through the open arched windows of The Mended Wick, carrying the hush of low tide and the faint smell of wild rosemary.",
			"next": "ch1_02",
		},
		"ch1_02": {
			"speaker": "narrator",
			"sfx": "teacup",
			"text": "On the honey-oak counter, your copper kettle begins to sing—a thin, earnest whistle that fills the little cliffside shop with curls of white steam.",
			"next": "ch1_03",
		},
		"ch1_03": {
			"speaker": "player",
			"text": "Another morning. And somehow, the sky didn't bother asking for my credentials before turning gold.",
			"next": "ch1_04",
		},
		"ch1_04": {
			"speaker": "narrator",
			"text": "You catch your reflection in the curved belly of the kettle. Not the Cinder Warden anymore—no iron pauldrons, no ash-stained mantle, no war-table maps pinned down with daggers.",
			"next": "ch1_05",
		},
		"ch1_05": {
			"speaker": "narrator",
			"text": "Still, the ledger lives right behind your ribs. Five years ago, you were the hand that signed the Oakhaven orchard fires. You gave the order that shattered the Seven Bell-Towers across the Glass Archipelago so no warning could ring.",
			"next": "ch1_06",
		},
		"ch1_06": {
			"speaker": "narrator",
			"text": "You froze the mountain trade-pass in a single ruthless winter campaign—and worse, when the war finally ended, you turned that same cold iron inward and snapped at every soul who tried to pull you out of the rubble.",
			"next": "ch1_07",
		},
		"ch1_07": {
			"speaker": "player",
			"text": "Funny how quiet tea-leaves can feel when you've spent half your life being loud enough to ruin provinces.",
			"choices": [
				{
					"text": "\"I don't deserve this sunlit room... but the kettle is already boiling, so I might as well drink.\"",
					"effects": {"compassion": 2, "honesty": 1},
					"next": "ch1_c1_a",
				},
				{
					"text": "\"Keep the past in plain sight. Hiding the scars never undid a single thing I broke.\"",
					"effects": {"honesty": 2, "compassion": 1},
					"next": "ch1_c1_b",
				},
				{
					"text": "\"Open the shutters wider. If the town can stand looking at me, I can stand looking at the sea.\"",
					"effects": {"warmth": 2, "compassion": 1},
					"next": "ch1_c1_c",
				},
			],
		},
		"ch1_c1_a": {
			"speaker": "narrator",
			"sfx": "warmth_glow",
			"text": "You cradle the warm mug between both palms. For a second, the small ache in your chest loosens by half an inch—not forgiveness yet, just permission to feel the heat of ginger and honey.",
			"next": "ch1_08",
		},
		"ch1_c1_b": {
			"speaker": "narrator",
			"sfx": "warmth_glow",
			"text": "You trace the pale burn-scar across your left knuckles. No excuses, no flattering myths. Just the plain, heavy truth—and the steady hand holding a teaspoon instead of a torch.",
			"next": "ch1_08",
		},
		"ch1_c1_c": {
			"speaker": "narrator",
			"sfx": "warmth_glow",
			"text": "You unlatch the tall timber window all the way. Sunlight spills over the floorboards in warm amber stripes, illuminating dust motes like tiny drifting stars.",
			"next": "ch1_08",
		},
		"ch1_08": {
			"speaker": "narrator",
			"text": "Before you can sink back into your own head, the brass shop-bell above the door erupts in a frantic, cheerful jangle—followed immediately by a muffled thump and a stray puff of bakery flour.",
			"next": "ch1_09",
		},
		"ch1_09": {
			"chars": {"center": {"id": "pip", "expr": "smiling"}},
			"speaker": "pip",
			"text": "GOOD MORNING, {name}! Don't panic, the stairs only tried to trip me twice today! That's a new personal record!",
			"next": "ch1_10",
		},
		"ch1_10": {
			"speaker": "narrator",
			"text": "Pip—Sunbreak Cove's nineteen-year-old courier, perpetual whirlwind, and sworn enemy of solemn silence—bursts in wearing his burnt-orange scarf crooked and a bright white smudge of flour right across the bridge of his nose.",
			"next": "ch1_11",
		},
		"ch1_11": {
			"chars": {"center": {"id": "pip", "expr": "shy"}},
			"speaker": "pip",
			"text": "Okay, tiny disaster. I tripped chasing a seagull that tried to steal Maren's brioche delivery, and my granddad's brass compass landed face-down on the cobblestones. Now it says north is straight into my own elbow.",
			"next": "ch1_12",
		},
		"ch1_12": {
			"speaker": "player",
			"text": "Let me see it, Pip. And sit down on the stool before you knock over three shelves of glass lanterns.",
			"next": "ch1_13",
		},
		"ch1_13": {
			"chars": {"center": {"id": "pip", "expr": "laughing"}},
			"speaker": "pip",
			"text": "Hey, I only knocked over ONE lantern last month, and you said it gave the shop 'rustic character'!",
			"next": "ch1_14",
		},
		"ch1_14": {
			"speaker": "narrator",
			"text": "You set the little brass compass under your magnifying glass, pick up your slender jewelers' pliers, and gently coax the bent jewel-pin back onto its pivot. The needle trembles—then swings calmly, cleanly toward the sunlit north cliff.",
			"next": "ch1_15",
		},
		"ch1_15": {
			"chars": {"center": {"id": "pip", "expr": "warm"}},
			"speaker": "pip",
			"text": "Whoa... you didn't even blink! How are your hands so steady? Whenever I try fixing anything smaller than a doorknob, springs shoot into the next county.",
			"next": "ch1_16",
		},
		"ch1_16": {
			"speaker": "narrator",
			"text": "For a heartbeat, an old memory flashes behind your eyes: steady hands signing evacuation denials, steady hands setting brass fuses at the Bell-Towers. Your fingers tighten around the tiny screwdriver.",
			"next": "ch1_17",
		},
		"ch1_17": {
			"chars": {"center": {"id": "pip", "expr": "thoughtful"}},
			"speaker": "pip",
			"text": "Uh-oh. You just made The Face again, {name}. That stormy cliffside face you make whenever somebody pays you a compliment.",
			"choices": [
				{
					"text": "\"My hands used to break a lot worse things than compasses, Pip. It feels strange being thanked for them.\"",
					"effects": {"honesty": 2, "compassion": 1, "pip": 2},
					"next": "ch1_c2_a",
				},
				{
					"text": "\"You're way too observant for someone with flour on his nose. Here—have some honey-ginger tea.\"",
					"effects": {"warmth": 2, "pip": 2},
					"next": "ch1_c2_b",
				},
				{
					"text": "\"Maybe I'm just practicing how to let a compliment land without dodging it.\"",
					"effects": {"compassion": 2, "warmth": 1, "pip": 2},
					"next": "ch1_c2_c",
				},
			],
		},
		"ch1_c2_a": {
			"chars": {"center": {"id": "pip", "expr": "gentle"}},
			"speaker": "pip",
			"text": "Hey. I don't know every page of your old story, {name}, and I'm not gonna pretend yesterday was rosy. I just know that right now, my granddad's compass works again because you cared enough to be careful with it.",
			"next": "ch1_18",
		},
		"ch1_c2_b": {
			"chars": {"center": {"id": "pip", "expr": "laughing"}},
			"speaker": "pip",
			"text": "Wait, I have flour on my—?! Ugh, Maren did that on purpose! Still not letting you change the subject though: you're ridiculously good at fixing things, AND your tea is top-tier.",
			"next": "ch1_18",
		},
		"ch1_c2_c": {
			"chars": {"center": {"id": "pip", "expr": "smiling"}},
			"speaker": "pip",
			"text": "Ha! See? That wasn't so scary! You didn't even burst into flames when somebody said 'thank you'!",
			"next": "ch1_18",
		},
		"ch1_18": {
			"chars": {"center": {"id": "pip", "expr": "warm"}},
			"speaker": "pip",
			"text": "Oh! Almost forgot why I actually sprinted up the cliff! Friday night is the Festival of Floating Lanterns down at the pier. Everybody's launching a wish—or letting go of something heavy.",
			"next": "ch1_19",
		},
		"ch1_19": {
			"chars": {"center": {"id": "pip", "expr": "determined"}},
			"speaker": "pip",
			"text": "And before you say 'I'll just watch from the window,' I already wrote your name on the pier roster in permanent ink. You're coming with us, {name}!",
			"next": "ch1_20",
		},
		"ch1_20": {
			"speaker": "narrator",
			"sfx": "keepsake",
			"keepsake": "brass_compass",
			"text": "Pip grins, flips the mended compass open once to admire the true-north needle, and slides a spare brass pocket-compass casing—etched clumsily with a smiling little sun—across your counter as 'payment.'",
			"next": "ch1_21",
		},
		"ch1_21": {
			"chars": {"center": {"id": "pip", "expr": "smiling"}},
			"speaker": "pip",
			"text": "Keep the spare on your workbench! So whenever your brain tries telling you you're lost, you've got proof you know how to point toward the sun. See ya later, {name}!",
			"next": "ch1_22",
		},
		"ch1_22": {
			"chars": {},
			"speaker": "narrator",
			"text": "The brass bell clatters happily behind him. Quiet settles back over The Mended Wick—except now it feels a little less like an empty cell, and a little more like a room waiting for company.",
			"next": "ch2_start",
		},

		# =====================================================================
		# CHAPTER II — CRACKED PORCELAIN, LIQUID GOLD
		# =====================================================================
		"ch2_start": {
			"chapter": 2,
			"chapter_title": "Chapter II — Cracked Porcelain, Liquid Gold",
			"chapter_sub": "Tuesday Afternoon · Sunlit Sea-Breeze Counter",
			"chapter_card": true,
			"bg": "teahouse_noon",
			"music": "morning",
			"chars": {},
			"speaker": "narrator",
			"text": "By Tuesday afternoon, the turquoise bay below the shop glitters like hammered sea-glass. The wind smells of salt, warm cinnamon, and wet kiln-clay drifting up from the harbor promenade.",
			"next": "ch2_02",
		},
		"ch2_02": {
			"speaker": "narrator",
			"text": "A gentle double-knock taps the open doorframe—unhurried, polite, nothing like Pip's cyclone entrance.",
			"next": "ch2_03",
		},
		"ch2_03": {
			"chars": {"center": {"id": "maren", "expr": "warm"}},
			"speaker": "maren",
			"text": "Smells like roasted oolong up here. Tell me you didn't let that boy drink the whole pot without leaving a cup for the woman who feeds him half the village's cinnamon rolls.",
			"next": "ch2_04",
		},
		"ch2_04": {
			"speaker": "narrator",
			"text": "It is Maren—potter, baker, and the calm heart of Sunbreak Cove. She carries a cloth-wrapped wicker basket balanced neatly against her hip with her right hand. Her left blouse sleeve is folded cleanly and pinned with a brass clasp at the elbow.",
			"next": "ch2_05",
		},
		"ch2_05": {
			"speaker": "narrator",
			"text": "Every time you see that pinned sleeve, an icy weight drops into your stomach. You know where the Glass Archipelago artillery fell five winters ago. You know whose ink signed the barrage orders.",
			"next": "ch2_06",
		},
		"ch2_06": {
			"chars": {"center": {"id": "maren", "expr": "smiling"}},
			"speaker": "maren",
			"text": "Set the kettle on, {name}. I brought fresh honey-cardamom buns—and a project. Dropped my favorite cobalt teacup on the kiln stones this morning. Figured two pairs of stubborn minds could mend it better than one.",
			"next": "ch2_07",
		},
		"ch2_07": {
			"speaker": "narrator",
			"sfx": "teacup",
			"text": "She unwraps five jagged shards of deep ocean-blue stoneware and sets a small jar of shimmering liquid-gold tree-resin lacquer beside your brass tools.",
			"next": "ch2_08",
		},
		"ch2_08": {
			"speaker": "narrator",
			"text": "As you reach for the fine horsehair brush, your sleeve slips back an inch—baring the pale silver-ringed brand of the Iron Covenant high command seared into your wrist.",
			"next": "ch2_09",
		},
		"ch2_09": {
			"speaker": "narrator",
			"text": "Silence stretches across the oak counter. The sea gulls cry far below. Maren's gaze rests steadily on the brand for three full heartbeats—and doesn't flinch.",
			"next": "ch2_10",
		},
		"ch2_10": {
			"chars": {"center": {"id": "maren", "expr": "thoughtful"}},
			"speaker": "maren",
			"text": "Oh, honey. Don't tug your cuff down like a guilty kid hiding a scraped knee. I recognized that scar the third time you bought sourdough from my stall last spring.",
			"next": "ch2_11",
		},
		"ch2_11": {
			"speaker": "player",
			"text": "Wait... you knew? You knew who I was during the Siege of the Archipelago—and you still climb these stairs to bring me bread and sit at my table?!",
			"next": "ch2_12",
		},
		"ch2_12": {
			"chars": {"center": {"id": "maren", "expr": "gentle"}},
			"speaker": "maren",
			"text": "I knew. And trust me, {name}, there were years when I would've thrown a heavy soup tureen at any Covenant officer who walked past my bakery.",
			"next": "ch2_13",
		},
		"ch2_13": {
			"chars": {"center": {"id": "maren", "expr": "warm"}},
			"speaker": "maren",
			"text": "Then I watched you spend four silent months patching widow Halima's leaking roof in the rain without leaving a bill. I watched you give your winter firewood away and sleep in your coat. And I realized something that honestly broke my heart a little.",
			"next": "ch2_14",
		},
		"ch2_14": {
			"speaker": "player",
			"text": "What did you realize?",
			"next": "ch2_15",
		},
		"ch2_15": {
			"chars": {"center": {"id": "maren", "expr": "determined"}},
			"speaker": "maren",
			"text": "That you're still fighting the war—except now you're aiming every last cannon straight at yourself. Tell me honestly, {name}: who does it save when you punish yourself like that?",
			"choices": [
				{
					"text": "\"Nobody... I just thought if I stopped hurting over what I did, it would mean I didn't care.\"",
					"effects": {"honesty": 2, "compassion": 2, "maren": 2},
					"next": "ch2_c1_a",
				},
				{
					"text": "\"I hurt good people, Maren. I ruined whole valleys. How am I supposed to look at myself with kindness after that?\"",
					"effects": {"honesty": 2, "warmth": 1, "maren": 2},
					"next": "ch2_c1_b",
				},
				{
					"text": "\"You have every right to hate me—and instead you brought me cardamom buns. I don't even know what to do with that grace.\"",
					"effects": {"warmth": 2, "compassion": 1, "maren": 2},
					"next": "ch2_c1_c",
				},
			],
		},
		"ch2_c1_a": {
			"chars": {"center": {"id": "maren", "expr": "gentle"}},
			"speaker": "maren",
			"text": "Oh, sweetheart. Caring isn't measured by how cruelly you starve your own heart. You already prove you care every morning you choose to build instead of burn.",
			"next": "ch2_16",
		},
		"ch2_c1_b": {
			"chars": {"center": {"id": "maren", "expr": "warm"}},
			"speaker": "maren",
			"text": "By realizing that self-hatred doesn't unburn a single orchard, {name}. It doesn't grow my arm back, either. All it does is destroy one more person—you. And the world has had quite enough destruction.",
			"next": "ch2_16",
		},
		"ch2_c1_c": {
			"chars": {"center": {"id": "maren", "expr": "laughing"}},
			"speaker": "maren",
			"text": "You eat the cardamom bun while it's still warm, obviously! Never let pride ruin good pastry.",
			"next": "ch2_16",
		},
		"ch2_16": {
			"speaker": "narrator",
			"text": "Maren nudges the cobalt porcelain shards gently toward the center of the workbench. Her eyes soften with the calm focus of a craftsperson who has mended a hundred shattered things.",
			"next": "ch2_17",
		},
		"ch2_17": {
			"chars": {"center": {"id": "maren", "expr": "smiling"}},
			"speaker": "maren",
			"text": "Do you know why I mend pottery with gold lacquer instead of hiding the glue? Because pretending the break never happened is a lie—and throwing the cup in the sea is a waste.",
			"next": "ch2_18",
		},
		"ch2_18": {
			"chars": {"center": {"id": "maren", "expr": "warm"}},
			"speaker": "maren",
			"text": "When we trace the fracture in gold, we say: 'Yes, this broke terribly. Yes, it left a seam forever. AND it still holds warm tea.' Now pick up the brush, {name}. Help me line up this rim.",
			"next": "ch2_19",
		},
		"ch2_19": {
			"speaker": "narrator",
			"text": "Side by side, you steady the ocean-blue clay while Maren dusts powdered gold along the fresh resin seams. The afternoon breeze lifts the linen curtains, and for twenty peaceful minutes, neither of you speaks—just breathing, steadying, mending.",
			"next": "ch2_20",
		},
		"ch2_20": {
			"speaker": "narrator",
			"sfx": "keepsake",
			"keepsake": "kintsugi_cup",
			"text": "When the last shard settles into place, sunlight strikes the rim—and the spiderweb of golden fractures gleams brighter than unbroken glaze ever could.",
			"next": "ch2_21",
		},
		"ch2_21": {
			"chars": {"center": {"id": "maren", "expr": "smiling"}},
			"speaker": "maren",
			"text": "Keep this cup on your front shelf, {name}. Drink out of it every single morning. Not because you're spotless—because you're mended, and you're still worthy of warmth.",
			"choices": [
				{
					"text": "\"Thank you, Maren. I think... for the first time in five years, I'm not ashamed to keep something bright.\"",
					"effects": {"compassion": 2, "warmth": 1, "maren": 1},
					"next": "ch2_c2_a",
				},
				{
					"text": "\"I'll guard every golden seam—and I'll never forget the break that taught me how to mend.\"",
					"effects": {"honesty": 2, "compassion": 1, "maren": 1},
					"next": "ch2_c2_b",
				},
			],
		},
		"ch2_c2_a": {
			"chars": {"center": {"id": "maren", "expr": "gentle"}},
			"speaker": "maren",
			"text": "Good. And if I hear you skipped dinner again, I'm sending Pip up here with a brass trumpet.",
			"next": "ch2_22",
		},
		"ch2_c2_b": {
			"chars": {"center": {"id": "maren", "expr": "warm"}},
			"speaker": "maren",
			"text": "That's the spirit, {name}. Remember the lesson, drop the whip. Oh—before I forget: an old friend of yours is hiding up in the glass conservatory on the north ridge. Might be worth bringing two mugs.",
			"next": "ch2_22",
		},
		"ch2_22": {
			"chars": {},
			"speaker": "narrator",
			"text": "Maren leaves with an easy wave and half a basket of buns still resting on your counter. You lift the gold-seamed teacup to the light—and feel something thawed and steady beating beneath your ribs.",
			"next": "ch3_start",
		},

		# =====================================================================
		# CHAPTER III — THE GHOST IN THE GREENHOUSE
		# =====================================================================
		"ch3_start": {
			"chapter": 3,
			"chapter_title": "Chapter III — The Ghost in the Greenhouse",
			"chapter_sub": "Wednesday Golden Hour · Cliffside Conservatory",
			"chapter_card": true,
			"bg": "greenhouse",
			"music": "rain",
			"chars": {},
			"speaker": "narrator",
			"text": "A soft amber rain rolls in off the bay on Wednesday evening, pattering like gentle fingers across the curved iron-and-glass dome of the old cliffside conservatory.",
			"next": "ch3_02",
		},
		"ch3_02": {
			"speaker": "narrator",
			"text": "Inside, hanging brass lanterns glow against lush trailing ivy and rows of terracotta pots. The air smells of damp cedar bark, rain-washed petals, and something unexpectedly sweet—apple blossom.",
			"next": "ch3_03",
		},
		"ch3_03": {
			"chars": {"center": {"id": "soren", "expr": "thoughtful"}},
			"speaker": "soren",
			"text": "If you're here to tell me my drainage gravel ratio is a tactical disaster, you're five years too late, Commander.",
			"next": "ch3_04",
		},
		"ch3_04": {
			"speaker": "narrator",
			"text": "Standing over a cedar potting bench in faded sage-green canvas overalls, dirt smudged across his forearms and a tiny sprouting green leaf tucked into his chest pocket, is Soren—once your sharpest lieutenant in the Iron Covenant.",
			"next": "ch3_05",
		},
		"ch3_05": {
			"speaker": "player",
			"text": "Soren...? You're wearing overalls. The man who once insisted on ironing his battle-cloak during a hailstorm is wearing gardener's overalls.",
			"next": "ch3_06",
		},
		"ch3_06": {
			"chars": {"center": {"id": "soren", "expr": "laughing"}},
			"speaker": "soren",
			"text": "Hah! Look who's talking—the fearsome Cinder Warden runs a seaside teahouse with embroidered window curtains and a brass bell that goes 'ting-a-ling.'",
			"next": "ch3_07",
		},
		"ch3_07": {
			"speaker": "narrator",
			"text": "To your own astonishment, a genuine laugh escapes your throat—rusty at first, then bright and warm. The rain drums happily on the glass ceiling above you both.",
			"next": "ch3_08",
		},
		"ch3_08": {
			"chars": {"center": {"id": "soren", "expr": "warm"}},
			"speaker": "soren",
			"text": "Gods, we were ridiculous, weren't we? Twenty-something fools wrapped in dramatic black wool, convinced that being terrified and cruel made us look unbreakable.",
			"next": "ch3_09",
		},
		"ch3_09": {
			"speaker": "narrator",
			"text": "Your gaze drifts across the wooden benches. Dozens of slender young saplings lean toward the golden lantern-light, tiny pale-pink buds unfurling along their twigs.",
			"next": "ch3_10",
		},
		"ch3_10": {
			"speaker": "player",
			"text": "Wait... those serrated leaves. Those aren't coastal apples. Those are Oakhaven Russets.",
			"next": "ch3_11",
		},
		"ch3_11": {
			"chars": {"center": {"id": "soren", "expr": "gentle"}},
			"speaker": "soren",
			"text": "Found a charred root-cellar tin three years ago with fourteen stubborn seeds still alive inside. Took me two winters of frozen thumbs and terrible cursing to coax nine of them awake.",
			"next": "ch3_12",
		},
		"ch3_12": {
			"speaker": "narrator",
			"text": "Your chest tightens—not with panic this time, but a deep, aching tenderness. You gave the order that burned Oakhaven's terraces. You thought that story could only end in ash.",
			"next": "ch3_13",
		},
		"ch3_13": {
			"chars": {"center": {"id": "soren", "expr": "thoughtful"}},
			"speaker": "soren",
			"text": "I used to lie awake thinking the only fair ending for people like us was to crawl into a cave and rot quietly so nobody had to forgive us. You ever get trapped in that spiral, {name}?",
			"choices": [
				{
					"text": "\"Every single week. Part of me still thinks feeling happy is stealing something I broke.\"",
					"effects": {"honesty": 2, "compassion": 1, "soren": 2},
					"next": "ch3_c1_a",
				},
				{
					"text": "\"I used to. Now I'm trying to believe that planting new orchards beats brooding over old smoke.\"",
					"effects": {"compassion": 2, "warmth": 1, "soren": 2},
					"next": "ch3_c1_b",
				},
				{
					"text": "\"Only when I'm alone. Being in a warm room with someone who survived the same winter helps more than I expected.\"",
					"effects": {"warmth": 2, "honesty": 1, "soren": 2},
					"next": "ch3_c1_c",
				},
			],
		},
		"ch3_c1_a": {
			"chars": {"center": {"id": "soren", "expr": "gentle"}},
			"speaker": "soren",
			"text": "Yeah. Me too. Until I noticed something hilarious about these apple trees: after a wildfire sweeps a ridge, the ash actually feeds the next generation of roots. Nature never calls a scarred hillside 'unworthy of spring.'",
			"next": "ch3_14",
		},
		"ch3_c1_b": {
			"chars": {"center": {"id": "soren", "expr": "smiling"}},
			"speaker": "soren",
			"text": "Look at you—sounding wiser than both of our old war-councils combined. And honestly? Gardening is way better for the blood pressure than conquering archipelagos.",
			"next": "ch3_14",
		},
		"ch3_c1_c": {
			"chars": {"center": {"id": "soren", "expr": "warm"}},
			"speaker": "soren",
			"text": "Good. Because if I have to carry fifty-pound bags of compost alone all autumn, I'm formally demoting you back to grunt work.",
			"next": "ch3_14",
		},
		"ch3_14": {
			"chars": {"center": {"id": "soren", "expr": "warm"}},
			"speaker": "soren",
			"text": "Here—stop standing there looking polite and get your knuckles dirty. Help me repot Sapling Number Seven before she outgrows her clay pot.",
			"next": "ch3_15",
		},
		"ch3_15": {
			"speaker": "narrator",
			"text": "You pour two steaming cups from the thermos you brought, then plunge both hands into the cool, rich potting soil alongside Soren. Together you lift the fragile white roots and tuck them gently into a wide terracotta vessel.",
			"next": "ch3_16",
		},
		"ch3_16": {
			"chars": {"center": {"id": "soren", "expr": "smiling"}},
			"speaker": "soren",
			"text": "Listen to me, {name}. You were cruel once. I was cruel once. We can't rewrite the chapters already bound in leather. What we CAN do is refuse to let the worst version of us be the final author.",
			"next": "ch3_17",
		},
		"ch3_17": {
			"chars": {"center": {"id": "soren", "expr": "gentle"}},
			"speaker": "soren",
			"text": "And here's the part nobody ever teaches former soldiers: you're allowed to actually LIKE the person you're becoming. You're allowed to root for yourself the way you root for this little tree.",
			"next": "ch3_18",
		},
		"ch3_18": {
			"speaker": "narrator",
			"sfx": "keepsake",
			"keepsake": "apple_seed",
			"text": "Soren carefully trims a tiny, vibrant Oakhaven blossom sprig wrapped in damp linen moss and tucks it into your palm. A single pink petal rests lightly against your old scar.",
			"next": "ch3_19",
		},
		"ch3_19": {
			"chars": {"center": {"id": "soren", "expr": "warm"}},
			"speaker": "soren",
			"text": "Keep it in a glass of water by your window. Oh, and Pip already threatened to paint flames on my wheelbarrow if I miss the Lantern Festival tomorrow night—so I'll see you on the pier, partner.",
			"choices": [
				{
					"text": "\"I'm glad you made it out of the ash, Soren. Truly. I'm glad I did, too.\"",
					"effects": {"compassion": 2, "warmth": 1, "soren": 1},
					"next": "ch3_c2_a",
				},
				{
					"text": "\"Tomorrow night, then. Bring some apple cider—I'll bring the good mugs.\"",
					"effects": {"warmth": 2, "soren": 1},
					"next": "ch3_c2_b",
				},
			],
		},
		"ch3_c2_a": {
			"chars": {"center": {"id": "soren", "expr": "teary"}},
			"speaker": "soren",
			"text": "...Damn it, {name}, warning before you say things like that. I've got pollen in my eye. Get home before the rain cools down—and drink your tea while it's hot.",
			"next": "ch3_20",
		},
		"ch3_c2_b": {
			"chars": {"center": {"id": "soren", "expr": "laughing"}},
			"speaker": "soren",
			"text": "Deal. Wait till you see the crooked monster lantern Pip is building in secret. It's going to look like a floating turnip.",
			"next": "ch3_20",
		},
		"ch3_20": {
			"chars": {},
			"speaker": "narrator",
			"text": "Stepping back out onto the cliff path, the warm rain feels clean against your face. Yet as night falls on Thursday, one last quiet conversation waits at the top of the stone headland.",
			"next": "ch4_start",
		},

		# =====================================================================
		# CHAPTER IV — THE MIRROR BENEATH THE LIGHTHOUSE
		# =====================================================================
		"ch4_start": {
			"chapter": 4,
			"chapter_title": "Chapter IV — The Mirror Beneath the Lighthouse",
			"chapter_sub": "Thursday Midnight · Sunbreak Lantern-Room",
			"chapter_card": true,
			"bg": "lighthouse",
			"music": "rain",
			"chars": {},
			"speaker": "narrator",
			"text": "Midnight on the headland. Earlier this evening, the high tide washed a tattered scrap of dark Covenant wool up onto the shingle beach—just enough to stir the last sleeping ghost inside your chest.",
			"next": "ch4_02",
		},
		"ch4_02": {
			"speaker": "narrator",
			"text": "Unable to sleep, you climbed the spiral steps of Sunbreak Lighthouse and lit a ring of beeswax candles around the great brass Fresnel lens. Outside the arched windows, stars shimmer calmly over a dark velvet sea.",
			"next": "ch4_03",
		},
		"ch4_03": {
			"speaker": "narrator",
			"text": "And there, reflected in the curved golden glass of the lantern lens—not cold, not monstrous, just heartbreakingly young and exhausted—stands someone you have spent five years refusing to look in the eye.",
			"next": "ch4_04",
		},
		"ch4_04": {
			"chars": {"center": {"id": "echo", "expr": "thoughtful"}},
			"speaker": "echo",
			"text": "...You finally came up the stairs without blowing out the candles first.",
			"next": "ch4_05",
		},
		"ch4_05": {
			"speaker": "narrator",
			"text": "It is your own younger voice—the Cinder Warden at twenty-four, wrapped in a frayed navy-and-gold ceremonial coat whose tattered sleeves dissolve softly into drifting candlelight sparks.",
			"next": "ch4_06",
		},
		"ch4_06": {
			"speaker": "player",
			"text": "I thought if I ever saw you clearly again, I'd be furious. I practiced a hundred speeches about how much I hated every order we ever gave.",
			"next": "ch4_07",
		},
		"ch4_07": {
			"chars": {"center": {"id": "echo", "expr": "teary"}},
			"speaker": "echo",
			"text": "Go ahead, then. Say them. Tell me I ruined Oakhaven. Tell me I silenced the Bell-Towers because I was too proud and terrified to disobey a ruthless council. Tell me I don't deserve a single quiet breath.",
			"next": "ch4_08",
		},
		"ch4_08": {
			"speaker": "narrator",
			"text": "Looking closely at the candlelit reflection, you notice what you never let yourself see back then: how terribly thin their shoulders look beneath that heavy collar. How badly their hands trembled whenever the tent flaps closed.",
			"next": "ch4_09",
		},
		"ch4_09": {
			"chars": {"center": {"id": "echo", "expr": "gentle"}},
			"speaker": "echo",
			"text": "Everybody downstairs—Pip, Maren, Soren—they smile at who you are today. But what about ME, {name}? What happens to the part of you that actually did those terrible things? Do you have to lock me in a dungeon forever just to be good?",
			"choices": [
				{
					"text": "\"No. Sit down beside me. What we did was awful—and you were also terrified and lost. Both are true.\"",
					"effects": {"compassion": 3, "honesty": 2, "echo": 3},
					"next": "ch4_c1_a",
				},
				{
					"text": "\"I won't make excuses for the fires we lit. I carry them honestly—so you don't have to keep carrying them alone.\"",
					"effects": {"honesty": 3, "compassion": 2, "echo": 3},
					"next": "ch4_c1_b",
				},
				{
					"text": "\"Come out of the cold. You kept us alive long enough to reach a sunlit cliff. Let me take over from here.\"",
					"effects": {"compassion": 2, "warmth": 2, "echo": 3},
					"next": "ch4_c1_c",
				},
			],
		},
		"ch4_c1_a": {
			"chars": {"center": {"id": "echo", "expr": "teary"}},
			"speaker": "echo",
			"sfx": "warmth_glow",
			"text": "...You're not yelling. Five years, and I braced for a sword—and you offered me a seat by the candles.",
			"next": "ch4_10",
		},
		"ch4_c1_b": {
			"chars": {"center": {"id": "echo", "expr": "teary"}},
			"speaker": "echo",
			"sfx": "warmth_glow",
			"text": "I never wanted excuses either, {name}. I just wanted you to stop acting like my existence poisoned every cup of tea you pour.",
			"next": "ch4_10",
		},
		"ch4_c1_c": {
			"chars": {"center": {"id": "echo", "expr": "teary"}},
			"speaker": "echo",
			"sfx": "warmth_glow",
			"text": "A sunlit cliff... I honestly forgot the ocean could look blue instead of grey smoke.",
			"next": "ch4_10",
		},
		"ch4_10": {
			"speaker": "narrator",
			"text": "You sit cross-legged on the warm stone floor before the golden lens. The candlelight wraps around you both like a wool shawl. For the first time in your life, there is no courtroom in your head—no prosecutor, no executioner.",
			"next": "ch4_11",
		},
		"ch4_11": {
			"chars": {"center": {"id": "echo", "expr": "thoughtful"}},
			"speaker": "echo",
			"text": "Wait—aren't you afraid? If you forgive yourself... if you actually LOVE yourself despite every atrocity on our ledger... won't that turn you careless again?",
			"next": "ch4_12",
		},
		"ch4_12": {
			"speaker": "player",
			"text": "Think about who made us cruel in the first place. It wasn't love. It was fear, shame, and believing we were nothing unless we wore iron.",
			"next": "ch4_13",
		},
		"ch4_13": {
			"speaker": "player",
			"text": "Loving myself doesn't erase what happened. It gives me the strength to stay gentle, stay honest, and keep showing up for the world without breaking under my own weight.",
			"next": "ch4_14",
		},
		"ch4_14": {
			"chars": {"center": {"id": "echo", "expr": "smiling"}},
			"speaker": "echo",
			"text": "...Oh. That actually makes sense. Look at us—fixing brass compasses, mending teacups with gold, planting apples in the rain.",
			"next": "ch4_15",
		},
		"ch4_15": {
			"speaker": "narrator",
			"text": "The Echo slowly unfastens the heavy tarnished clasp of the Warden's coat. As the dark wool slips from their shoulders, it dissolves into a gentle swirl of warm amber fireflies rising toward the starry dome.",
			"next": "ch4_16",
		},
		"ch4_16": {
			"chars": {"center": {"id": "echo", "expr": "warm"}},
			"speaker": "echo",
			"text": "Say it once out loud, {name}. Not just for the townsfolk. For us.",
			"choices": [
				{
					"text": "\"I forgive you. We made terrible mistakes—and I still love who we are, and who we're becoming.\"",
					"effects": {"compassion": 3, "honesty": 1, "echo": 2},
					"next": "ch4_c2_a",
				},
				{
					"text": "\"Thank you for surviving the dark. You can rest now—we are still worth the morning.\"",
					"effects": {"compassion": 2, "warmth": 2, "echo": 2},
					"next": "ch4_c2_b",
				},
			],
		},
		"ch4_c2_a": {
			"chars": {"center": {"id": "echo", "expr": "gentle"}},
			"speaker": "echo",
			"sfx": "lantern_rise",
			"text": "A tear slips down the reflection's cheek—catching the candlelight like liquid gold. They press a warm palm against the glass, matching yours beat for beat.",
			"next": "ch4_17",
		},
		"ch4_c2_b": {
			"chars": {"center": {"id": "echo", "expr": "smiling"}},
			"speaker": "echo",
			"sfx": "lantern_rise",
			"text": "A radiant, unburdened smile breaks across their face—the softest expression you have worn since childhood. Warmth floods straight through your palms.",
			"next": "ch4_17",
		},
		"ch4_17": {
			"speaker": "narrator",
			"sfx": "keepsake",
			"keepsake": "warm_cloak",
			"text": "When you blink away your own warm tears, only your reflection remains in the polished brass lens—eyes clear, shoulders unknotted, wrapped in quiet peace.",
			"next": "ch4_18",
		},
		"ch4_18": {
			"chars": {},
			"speaker": "narrator",
			"text": "Far to the east, the first lavender ribbon of Friday morning kisses the horizon. You blow out the candles gently and walk down the lighthouse steps feeling ten stones lighter.",
			"next": "ch5_start",
		},

		# =====================================================================
		# CHAPTER V — A THOUSAND WARM LIGHTS
		# =====================================================================
		"ch5_start": {
			"chapter": 5,
			"chapter_title": "Chapter V — A Thousand Warm Lights",
			"chapter_sub": "Friday Dawn-Tide · Sunbreak Harbor Pier",
			"chapter_card": true,
			"bg": "festival",
			"music": "lanterns",
			"chars": {},
			"speaker": "narrator",
			"text": "The Festival of Floating Lanterns stretches from late twilight straight into first sunrise—because in Sunbreak Cove, nobody believes a good celebration should end in the dark.",
			"next": "ch5_02",
		},
		"ch5_02": {
			"speaker": "narrator",
			"text": "Hundreds of warm amber paper lanterns drift across the rose-and-indigo sky, mirrored like rivers of liquid gold across the calm harbor tide. String lights sway gently along the wooden pier.",
			"next": "ch5_03",
		},
		"ch5_03": {
			"chars": {
				"left": {"id": "pip", "expr": "laughing"},
				"center": {"id": "maren", "expr": "smiling"},
				"right": {"id": "soren", "expr": "warm"},
			},
			"speaker": "pip",
			"text": "{name}!! YOU MADE IT!! Look, look—hold everything—behold my masterpiece! It's a floating teapot lantern! Okay, Soren says it looks like a glowing turnip, BUT IT FLIES!",
			"next": "ch5_04",
		},
		"ch5_04": {
			"chars": {
				"left": {"id": "pip", "expr": "smiling"},
				"center": {"id": "maren", "expr": "laughing"},
				"right": {"id": "soren", "expr": "laughing"},
			},
			"speaker": "soren",
			"text": "It is objectively a luminous root vegetable, Pip. And I brought hot Oakhaven spiced cider to toast its maiden voyage.",
			"next": "ch5_05",
		},
		"ch5_05": {
			"chars": {
				"left": {"id": "pip", "expr": "warm"},
				"center": {"id": "maren", "expr": "warm"},
				"right": {"id": "soren", "expr": "smiling"},
			},
			"speaker": "maren",
			"text": "Look at your face, {name}. Whatever happened up at the lighthouse last night... you look like you finally slept for the first time in years.",
			"next": "ch5_06",
		},
		"ch5_06": {
			"speaker": "player",
			"text": "I had a long overdue conversation with someone I've been pretty unfair to. Turns out we're going to be okay.",
			"next": "ch5_07",
		},
		"ch5_07": {
			"speaker": "narrator",
			"text": "You lift the lantern you crafted yourself back at The Mended Wick: deep midnight-blue paper, painted carefully across its seams with strokes of shimmering kintsugi gold.",
			"next": "ch5_08",
		},
		"ch5_08": {
			"chars": {
				"left": {"id": "pip", "expr": "gentle"},
				"center": {"id": "maren", "expr": "gentle"},
				"right": {"id": "soren", "expr": "gentle"},
			},
			"speaker": "maren",
			"text": "It's tradition to whisper a vow as you light the wick—not a wish for perfection, just a truth you want the sunrise to carry. What are you sending up, {name}?",
			"choices": [
				{
					"text": "\"For every scar traced in gold—I honor my past without hating my heart. I am whole.\"",
					"effects": {"compassion": 3, "honesty": 3},
					"next": "ch5_launch",
				},
				{
					"text": "\"For this messy, warm found family on the pier—thank you for loving me back to life.\"",
					"effects": {"warmth": 4, "compassion": 1},
					"next": "ch5_launch",
				},
				{
					"text": "\"For quiet mornings, salt wind, and permission to breathe—I am still worth the morning.\"",
					"effects": {"compassion": 3, "warmth": 1},
					"next": "ch5_launch",
				},
			],
		},
		"ch5_launch": {
			"speaker": "narrator",
			"sfx": "keepsake",
			"keepsake": "dawn_lantern",
			"text": "You touch the match to the linen wick. Warm golden flame blooms inside the dark paper, making every painted kintsugi seam shine like a miniature constellation.",
			"next": "ch5_10",
		},
		"ch5_10": {
			"speaker": "narrator",
			"sfx": "lantern_rise",
			"text": "On the count of three—Pip's glorious lopsided teapot-turnip, Maren's terracotta-gold orb, Soren's leaf-stenciled globe, and your mended dawn lantern—you release them together into the rising morning breeze.",
			"next": "ch5_11",
		},
		"ch5_11": {
			"chars": {
				"left": {"id": "pip", "expr": "laughing"},
				"center": {"id": "maren", "expr": "smiling"},
				"right": {"id": "soren", "expr": "warm"},
			},
			"speaker": "pip",
			"text": "WHOA!! Look how high yours is climbing, {name}!! It's practically racing the sunrise!",
			"next": "ch5_branch",
		},
		"ch5_branch": {
			"speaker": "narrator",
			"text": "Rose-gold sunlight crests the quiet sea, warming your cheeks, your hands, and every old scar without asking a single one of them to disappear.",
			"resolve_ending": true,
		},

		# =====================================================================
		# ENDING I — THE GOLDEN SEAM (TRUE ENDING)
		# =====================================================================
		"end_golden_01": {
			"chars": {
				"left": {"id": "pip", "expr": "warm"},
				"center": {"id": "maren", "expr": "gentle"},
				"right": {"id": "soren", "expr": "smiling"},
			},
			"speaker": "maren",
			"text": "Look at the water, {name}. Every seam on your lantern is reflecting straight across the tide like a bridge of gold.",
			"next": "end_golden_02",
		},
		"end_golden_02": {
			"speaker": "player",
			"text": "I used to think loving myself meant pretending I'd never been the Cinder Warden. Now I know it means holding the whole story—the ash, the regret, the mending, and the morning—with open hands.",
			"next": "end_golden_03",
		},
		"end_golden_03": {
			"chars": {
				"left": {"id": "pip", "expr": "smiling"},
				"center": {"id": "maren", "expr": "warm"},
				"right": {"id": "soren", "expr": "warm"},
			},
			"speaker": "soren",
			"text": "To imperfect people who refused to stay frozen in winter. Come on—first round of morning cinnamon rolls is on Maren.",
			"next": "end_golden_04",
		},
		"end_golden_04": {
			"chars": {},
			"speaker": "narrator",
			"sfx": "ending_fanfare",
			"text": "As the harbor bursts into gentle laughter and clinking mugs of spiced cider, you feel a deep, unmistakable radiance settle in your chest. Broken once. Mended in gold. Wholly, fiercely loved—starting with yourself.",
			"ending": "golden_seam",
		},

		# =====================================================================
		# ENDING II — KEEPER OF THE OPEN HEARTH (FOUND FAMILY ENDING)
		# =====================================================================
		"end_hearth_01": {
			"chars": {
				"left": {"id": "pip", "expr": "laughing"},
				"center": {"id": "maren", "expr": "warm"},
				"right": {"id": "soren", "expr": "smiling"},
			},
			"speaker": "pip",
			"text": "Hey! Since the sun's officially up, does that mean The Mended Wick is open for post-festival breakfast?! Because I brought three extra stools and zero impulse control!",
			"next": "end_hearth_02",
		},
		"end_hearth_02": {
			"speaker": "player",
			"text": "The kettle's always on for you lot. Honestly... thank you for refusing to let me lock myself away on that cliff. You taught me I was still worth knowing.",
			"next": "end_hearth_03",
		},
		"end_hearth_03": {
			"chars": {
				"left": {"id": "pip", "expr": "warm"},
				"center": {"id": "maren", "expr": "smiling"},
				"right": {"id": "soren", "expr": "warm"},
			},
			"speaker": "maren",
			"text": "You did the bravest part yourself, {name}—you unlocked the door and poured the tea. Now let's climb that hill before Pip tries to steer a sailboat.",
			"next": "end_hearth_04",
		},
		"end_hearth_04": {
			"chars": {},
			"speaker": "narrator",
			"sfx": "ending_fanfare",
			"text": "Walking home up the sunlit cliff path flanked by laughter, warm mugs, and clattering footsteps, you realize the past can no longer out-shout the joy waiting right inside your own front door.",
			"ending": "open_hearth",
		},

		# =====================================================================
		# ENDING III — GENTLE HORIZONS (QUIET PEACE ENDING)
		# =====================================================================
		"end_horizons_01": {
			"chars": {
				"left": {"id": "pip", "expr": "gentle"},
				"center": {"id": "maren", "expr": "gentle"},
				"right": {"id": "soren", "expr": "warm"},
			},
			"speaker": "soren",
			"text": "Look at that horizon, {name}. Not a single cloud in a hurry. You finally look at ease in your own skin.",
			"next": "end_horizons_02",
		},
		"end_horizons_02": {
			"speaker": "player",
			"text": "I think I finally stopped arguing with the sunrise. I don't need to prove anything to earn a gentle morning—I just get to live inside it kindly.",
			"next": "end_horizons_03",
		},
		"end_horizons_03": {
			"chars": {
				"left": {"id": "pip", "expr": "smiling"},
				"center": {"id": "maren", "expr": "warm"},
				"right": {"id": "soren", "expr": "smiling"},
			},
			"speaker": "maren",
			"text": "Hold onto that calm, sweetheart. Whenever the tide gets loud, remember this pier—and remember how softly the morning held you.",
			"next": "end_horizons_04",
		},
		"end_horizons_04": {
			"chars": {},
			"speaker": "narrator",
			"sfx": "ending_fanfare",
			"text": "You close your eyes for one quiet breath as warm rose-gold light washes over the pier. No armor, no exile, no endless penance—just a steady heart, a warm sea breeze, and a morning that welcomes you home.",
			"ending": "gentle_horizons",
		},
	}
