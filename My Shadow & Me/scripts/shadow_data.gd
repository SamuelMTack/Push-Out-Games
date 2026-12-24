class_name ShadowData
extends RefCounted
## Complete Catalog for My Shadow & Me:
## - 6 Shared Life Chapters (Ages 6 -> 80+) where BOTH You and Your Shadow grow older together
## - 6 Poetic Shadow Treats
## - 8 Learnable Living Shadow-Puppet Forms & Tricks
## - Handcrafted Age-Aware Branching Conversations with Personality Shaping.

const LIFE_STAGES := [
	{
		"id": "childhood",
		"title": "Childhood",
		"min_age": 6,
		"height_scale": 0.66,
		"shadow_col": Color(0.11, 0.10, 0.20, 0.88),
		"eye_col": Color(1.0, 0.90, 0.56),
		"stars": 0,
		"milestone": "Found each other on a sunny afternoon floor.",
	},
	{
		"id": "youth",
		"title": "Youth",
		"min_age": 13,
		"height_scale": 0.84,
		"shadow_col": Color(0.10, 0.11, 0.23, 0.90),
		"eye_col": Color(0.98, 0.88, 0.64),
		"stars": 3,
		"milestone": "Grew taller overnight — still sneaking shadow-tricks past bedtime.",
	},
	{
		"id": "young_adult",
		"title": "Young Adult",
		"min_age": 20,
		"height_scale": 1.00,
		"shadow_col": Color(0.12, 0.10, 0.22, 0.91),
		"eye_col": Color(0.96, 0.84, 0.58),
		"stars": 6,
		"milestone": "Stepped into a bigger world, our footprints matching stride for stride.",
	},
	{
		"id": "midlife",
		"title": "Midlife",
		"min_age": 35,
		"height_scale": 1.02,
		"shadow_col": Color(0.14, 0.11, 0.24, 0.92),
		"eye_col": Color(0.96, 0.88, 0.70),
		"stars": 11,
		"milestone": "Learned the quiet comfort of simply sitting together in warm light.",
	},
	{
		"id": "golden",
		"title": "Golden Years",
		"min_age": 55,
		"height_scale": 0.95,
		"shadow_col": Color(0.16, 0.13, 0.28, 0.92),
		"eye_col": Color(0.98, 0.93, 0.78),
		"stars": 18,
		"milestone": "Silver edges in the afternoon light — gentler, slower, never apart.",
	},
	{
		"id": "elder",
		"title": "Timeless Elder",
		"min_age": 75,
		"height_scale": 0.90,
		"shadow_col": Color(0.18, 0.15, 0.34, 0.93),
		"eye_col": Color(1.0, 0.96, 0.86),
		"stars": 28,
		"milestone": "A whole lifetime braided together in sunbeams and starlight.",
	},
]

const TREATS := [
	{"id": "dusk_crumb", "name": "Pinch of Dusk", "cost": 0, "nourish": 18.0, "joy": 4.0, "energy": 3.0, "bond": 2.0, "col": Color(0.62, 0.54, 0.86), "desc": "Soft twilight crumbs. Always free & cozy."},
	{"id": "candle_flicker", "name": "Warm Candle Flicker", "cost": 6, "nourish": 28.0, "joy": 12.0, "energy": 6.0, "bond": 4.0, "col": Color(1.0, 0.76, 0.34), "desc": "Makes your shadow stretch warmly & giggle."},
	{"id": "moon_wafer", "name": "Moonbeam Wafer", "cost": 12, "nourish": 32.0, "joy": 10.0, "energy": 20.0, "bond": 5.0, "col": Color(0.88, 0.92, 1.0), "desc": "Crisp silver light biscuit that restores Energy."},
	{"id": "firefly_bite", "name": "Jarred Firefly Treat", "cost": 18, "nourish": 24.0, "joy": 26.0, "energy": 10.0, "bond": 7.0, "col": Color(0.96, 0.92, 0.42), "desc": "Buzzy sweet glow-snack! Huge Joy boost."},
	{"id": "rain_tea", "name": "Raindrop Puddle Tea", "cost": 22, "nourish": 26.0, "joy": 14.0, "energy": 24.0, "bond": 10.0, "col": Color(0.58, 0.84, 0.90), "desc": "Quiet warm sip brewed from window rain."},
	{"id": "star_mallow", "name": "Starlight Marshmallow", "cost": 35, "nourish": 40.0, "joy": 30.0, "energy": 22.0, "bond": 16.0, "col": Color(1.0, 0.86, 0.94), "desc": "Toasted over twilight embers. Unforgettable!"},
]

const TRICKS := [
	{"id": "normal", "name": "True Shadow", "req_lvl": 0, "desc": "Your shadow's natural affectionate silhouette mirroring you."},
	{"id": "bunny", "name": "Origami Bunny", "req_lvl": 1, "desc": "Classic tall hopping shadow-puppet rabbit ears!"},
	{"id": "crow", "name": "Soaring Crow", "req_lvl": 2, "desc": "Spreads fluttering ink-black shadow wings across the floor."},
	{"id": "cat", "name": "Crescent Cat", "req_lvl": 3, "desc": "Curls into a stretching twilight cat with a swishing tail."},
	{"id": "wolf", "name": "Howling Wolf", "req_lvl": 4, "desc": "Proud storybook wolf silhouette howling softly at dust motes."},
	{"id": "umbrella", "name": "Rain Umbrella", "req_lvl": 5, "desc": "Opens a protective shadow canopy whenever you need shelter."},
	{"id": "flame", "name": "Dancing Flame", "req_lvl": 6, "desc": "Flickers like a warm hearth spirit without ever burning."},
	{"id": "crown", "name": "Starlight Crown", "req_lvl": 7, "desc": "Wears a luminous royal crescent crown dusted in twilight stars."},
]

# Age-aware branching conversations (grouped by life stage id!)
const CONVERSATIONS := {
	"childhood": [
		{
			"prompt": "Hey! Look at the window! Do clouds have shadows too? Can we race them?",
			"choices": [
				{"text": "Let's race! Ready, set, hop!", "trait": "playful", "reply": "Hehe! I'm ALREADY ahead of you on the floorboards!", "joy": 14.0, "bond": 8.0},
				{"text": "Only if you promise not to get lost.", "trait": "gentle", "reply": "Never! My feet are glued right to your heels forever.", "joy": 8.0, "bond": 12.0},
				{"text": "I wonder where cloud shadows go at night.", "trait": "curious", "reply": "Ooh... maybe they curl up inside puddles to sleep!", "joy": 10.0, "bond": 10.0},
			],
		},
		{
			"prompt": "Why do I get super tall and stretchy when the afternoon sun gets low?",
			"choices": [
				{"text": "Because you're practicing being a giant!", "trait": "playful", "reply": "ROAR! Look! I can almost touch the opposite wall!", "joy": 15.0, "bond": 8.0},
				{"text": "So you can wrap a bigger hug around the room.", "trait": "gentle", "reply": "Aww... my edges feel extra warm when you say that.", "joy": 10.0, "bond": 13.0},
				{"text": "It's how sunlight angles across the earth.", "trait": "curious", "reply": "Whoa, the whole sun moves just to give us different shapes!", "joy": 9.0, "bond": 11.0},
			],
		},
		{
			"prompt": "Are you ever scared of the dark? Because I'm kinda made of it...",
			"choices": [
				{"text": "Never when you're right beside me.", "trait": "gentle", "reply": "*hugs your ankles softly* Then I'll guard your floor every night.", "joy": 11.0, "bond": 14.0},
				{"text": "You're way too goofy to be scary!", "trait": "playful", "reply": "Hey! I can make super spooky bunny ears—look!", "joy": 14.0, "bond": 9.0},
				{"text": "The dark is just where stars wait to shine.", "trait": "wise", "reply": "That's the nicest thing anyone ever said about the dark.", "joy": 10.0, "bond": 12.0},
			],
		},
	],
	"youth": [
		{
			"prompt": "Everyone at school walks so fast lately. Promise we won't forget our weird shadow tricks?",
			"choices": [
				{"text": "Never. We're keeping the Bunny Ears till we're 90.", "trait": "playful", "reply": "Deal! Pinky-promise on the sunny spot by the door.", "joy": 14.0, "bond": 11.0},
				{"text": "You're the one place I don't have to pretend.", "trait": "gentle", "reply": "You never have to pretend with me. I know every slouch and smile.", "joy": 10.0, "bond": 15.0},
				{"text": "Maybe growing up means inventing new tricks too.", "trait": "curious", "reply": "True... teach me something cool next time we train!", "joy": 11.0, "bond": 11.0},
			],
		},
		{
			"prompt": "I noticed you're taller this year! Wait—that means I'm taller too!",
			"choices": [
				{"text": "Look at us—practically towering over the desk.", "trait": "playful", "reply": "We're unstoppable! Remember when I barely reached the rug?", "joy": 14.0, "bond": 10.0},
				{"text": "Sometimes growing up feels a little strange.", "trait": "wise", "reply": "It's okay if it feels weird. We'll figure it out one step at a time.", "joy": 9.0, "bond": 14.0},
				{"text": "Stay close while everything changes, okay?", "trait": "gentle", "reply": "Right here. Every hallway, every late night, every morning.", "joy": 10.0, "bond": 15.0},
			],
		},
		{
			"prompt": "Stay up five more minutes? The moonlight on the floorboards looks like silver water.",
			"choices": [
				{"text": "Just five minutes—let's watch the dust float.", "trait": "gentle", "reply": "Best five minutes of the whole week.", "joy": 12.0, "bond": 13.0},
				{"text": "What do you think we'll be like when we're older?", "trait": "curious", "reply": "Hopefully kinder, a bit wiser, and still terrible at going to bed early.", "joy": 11.0, "bond": 12.0},
				{"text": "Only if we sneak a Moonbeam Wafer.", "trait": "playful", "reply": "Midnight snacks are strictly mandatory in our contract!", "joy": 15.0, "bond": 10.0},
			],
		},
	],
	"young_adult": [
		{
			"prompt": "Your shoulders look a little heavy today. Want to set the weight down for a minute?",
			"choices": [
				{"text": "Thanks for noticing. Let's just breathe.", "trait": "gentle", "reply": "*softens its outline warmly* Take your time. I'll hold the quiet for you.", "joy": 10.0, "bond": 16.0},
				{"text": "Show me a silly trick to break the tension.", "trait": "playful", "reply": "One emergency dramatic spin-hop coming right up!", "joy": 15.0, "bond": 11.0},
				{"text": "It's wild how much we've carried since we were kids.", "trait": "wise", "reply": "And look how strong your stride got. I'm genuinely proud of you.", "joy": 11.0, "bond": 14.0},
			],
		},
		{
			"prompt": "Even when we move to a brand new room, the afternoon light still finds us.",
			"choices": [
				{"text": "Home is just wherever you land on the floor.", "trait": "gentle", "reply": "Oh... now my eyes are glowing twice as bright.", "joy": 12.0, "bond": 16.0},
				{"text": "New floorboards mean fresh space to play!", "trait": "playful", "reply": "And zero creaky spots yet—watch me slide!", "joy": 14.0, "bond": 11.0},
				{"text": "Every window teaches us a slightly different light.", "trait": "curious", "reply": "And we've collected every single shade of dusk together.", "joy": 11.0, "bond": 13.0},
			],
		},
	],
	"midlife": [
		{
			"prompt": "Did you notice tiny stars appearing inside my edges lately? I think they're memories.",
			"choices": [
				{"text": "Every firefly we caught left a little spark.", "trait": "gentle", "reply": "I keep every one of them safe—even the tiny ordinary Tuesdays.", "joy": 12.0, "bond": 16.0},
				{"text": "Does that mean we're getting distinguished?", "trait": "playful", "reply": "Extremely distinguished! Very refined twilight aesthetics.", "joy": 15.0, "bond": 12.0},
				{"text": "Time didn't take anything away; it layered us.", "trait": "wise", "reply": "Yes... like rings inside an old oak tree, warm and steady.", "joy": 11.0, "bond": 16.0},
			],
		},
		{
			"prompt": "Your footsteps are so much calmer than when you were twelve. I love matching this pace.",
			"choices": [
				{"text": "We finally learned we don't have to rush.", "trait": "wise", "reply": "Slow sunbeams last twice as long anyway.", "joy": 12.0, "bond": 15.0},
				{"text": "Still got a hop left in us if you want to play!", "trait": "playful", "reply": "Always! Never too old for one more round of Firefly Tag.", "joy": 15.0, "bond": 12.0},
				{"text": "Thank you for staying patient with me all these years.", "trait": "gentle", "reply": "Walking beside you has never been patience—it's been my joy.", "joy": 11.0, "bond": 17.0},
			],
		},
	],
	"golden": [
		{
			"prompt": "Look at how silver your hair catches the afternoon window. My edges are silver too now.",
			"choices": [
				{"text": "We match just as well as we did at age six.", "trait": "gentle", "reply": "Even better, I think. Soft gold and gentle silver.", "joy": 13.0, "bond": 18.0},
				{"text": "Careful—we're becoming the coolest duo in town.", "trait": "playful", "reply": "Ha! Nobody else has a star-dusted shadow with this much style.", "joy": 15.0, "bond": 13.0},
				{"text": "What's your favorite afternoon we've ever shared?", "trait": "wise", "reply": "Honestly? Whichever one we're sitting inside right now.", "joy": 12.0, "bond": 17.0},
			],
		},
		{
			"prompt": "Whenever you lean on your cane, I'll lean right under it so the floor feels softer.",
			"choices": [
				{"text": "You've always had my back, old friend.", "trait": "gentle", "reply": "Since the very first sunbeam, and for every sunbeam still ahead.", "joy": 12.0, "bond": 19.0},
				{"text": "Let's share a cup of Raindrop Tea together.", "trait": "wise", "reply": "Nothing in the whole world sounds sweeter than that.", "joy": 13.0, "bond": 16.0},
				{"text": "Bet I can still beat you at Mirror Dance!", "trait": "playful", "reply": "Oh, you're ON! Slowly and gracefully, of course!", "joy": 16.0, "bond": 14.0},
			],
		},
	],
	"elder": [
		{
			"prompt": "A whole lifetime of sunrises, rainy afternoons, and giggles on wooden floors. We did good, didn't we?",
			"choices": [
				{"text": "We did wonderfully. Thank you for being my friend.", "trait": "gentle", "reply": "*curls warmly around your chair in gentle starlight* Always, always yours.", "joy": 14.0, "bond": 22.0},
				{"text": "And we're still not done collecting cozy days!", "trait": "playful", "reply": "Not even close! Toss me a Starlight Marshmallow whenever you're ready.", "joy": 16.0, "bond": 18.0},
				{"text": "Even shadows are made of light, aren't they?", "trait": "wise", "reply": "You can only have a shadow when the sun is shining on someone loved.", "joy": 15.0, "bond": 22.0},
			],
		},
		{
			"prompt": "I remember the very first time you waved at me by the window. You were so tiny.",
			"choices": [
				{"text": "And you waved back immediately.", "trait": "gentle", "reply": "I've been waving back for a lifetime.", "joy": 13.0, "bond": 20.0},
				{"text": "Do the Origami Bunny for me one more time?", "trait": "playful", "reply": "*lifts tall shimmering starlit bunny ears* Just like the old days!", "joy": 17.0, "bond": 19.0},
				{"text": "Every version of us is still right here in this room.", "trait": "wise", "reply": "Every laugh, every quiet nap, glowing gently inside the dust motes.", "joy": 14.0, "bond": 20.0},
			],
		},
	],
}


static func get_stage_for_age(age: float) -> Dictionary:
	var best: Dictionary = LIFE_STAGES[0]
	for st in LIFE_STAGES:
		if age >= float(st["min_age"]):
			best = st
	return best


static func get_stage_index_for_age(age: float) -> int:
	var idx: int = 0
	for i in range(LIFE_STAGES.size()):
		if age >= float(LIFE_STAGES[i]["min_age"]):
			idx = i
	return idx


static func get_treat(tid: String) -> Dictionary:
	for t in TREATS:
		if String(t["id"]) == tid:
			return t
	return TREATS[0]
