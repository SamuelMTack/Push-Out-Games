class_name LyricComposer
extends RefCounted
## Backward-Rhyming + 3-Chunk Compositional Lyric Engine for Spark Lyrics.
##
## Core Design:
##   1. Anchor First: Given a chosen end-word (from Step A or user input), builds grammatically
##      airtight 3-chunk lines ([Opening] · [Bridge] · [Tail -> anchor]) across 4 distinct flavors:
##        - literal  ("Literal / Grounded")
##        - poetic   ("Poetic / Metaphorical")
##        - raw      ("Conversational / Raw")
##        - wildcard ("Vivid / Wildcard")
##   2. Airtight Grammar Contracts: Every frame enforces exact subject-verb & complement agreement
##      across all Chunk 0 x Chunk 1 x Chunk 2 combinations, so locking any subset of chunks and
##      cycling the unlocked piece ALWAYS reads like natural, human songwriting.
##   3. Subtle Meter Matching: Quietly ranks candidates by syllable count & stressed beats,
##      honoring live Mood Tray chips and Nudge buttons (shorter, sadder, vivid, weirder).

const FLAVOR_META := {
	"literal": {"label": "Literal / Grounded", "short": "Grounded"},
	"poetic": {"label": "Poetic / Metaphorical", "short": "Poetic"},
	"raw": {"label": "Conversational / Raw", "short": "Raw"},
	"wildcard": {"label": "Vivid / Wildcard", "short": "Vivid"},
}

# =============================================================================
# AIRTIGHT GRAMMATICAL CHUNK BANKS
# =============================================================================

# Scene/participle openings for "while_pl" and "while_sg" frames (all valid adverbial openers!)
const C0_PARTICIPLE := [
	{"t": "Humming low", "m": "quiet,night,road,rain", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Half awake", "m": "night,quiet,dream,heartbreak", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Counting cracks", "m": "city,rain,quiet,heartbreak", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "Breathing slow", "m": "quiet,letting_go,hope,winter", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Leaning back", "m": "road,night,quiet,letting_go", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Tracing fog", "m": "rain,winter,quiet,memory", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "Holding still", "m": "quiet,night,heartbreak,rain", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Windows cracked", "m": "rain,road,night,city", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "Pockets cold", "m": "winter,rain,city,heartbreak", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "Static low", "m": "city,night,dream,road", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "Paper thin", "m": "heartbreak,memory,dream,quiet", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "Velvet dark", "m": "night,dream,love,quiet", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "Barely here", "m": "heartbreak,letting_go,quiet,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Still awake", "m": "night,heartbreak,quiet,rain", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Tapping glass", "m": "rain,night,road,quiet", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "Eyes half shut", "m": "night,dream,road,quiet", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Coat pulled tight", "m": "winter,rain,city,letting_go", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "Hands unclenched", "m": "letting_go,hope,quiet,love", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "Neon soft", "m": "city,night,rain,fire", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "Quietly", "m": "quiet,letting_go,night,rain", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "Slowly now", "m": "letting_go,quiet,hope,love", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "At the curb", "m": "city,rain,night,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "By the sill", "m": "rain,quiet,night,memory", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "In the glow", "m": "night,fire,city,love,dream", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "Under clouds", "m": "rain,ocean,road,hope", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Down the block", "m": "city,night,rain,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "By the door", "m": "quiet,letting_go,rain,memory", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "Near the coast", "m": "ocean,rain,night,quiet", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "In the haze", "m": "dream,night,fire,city", "f": "poetic", "s": false, "v": true, "w": true},
]

# Plural-subject while/as bridges -> pairs strictly with PLURAL verb tails ("drift on past", "fade too fast")
const C1_WHILE_PL := [
	{"t": "while the headlights", "m": "night,road,rain,city", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "as the streetlights", "m": "night,city,rain,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "while the shadows", "m": "night,quiet,heartbreak,dream", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "as the raindrops", "m": "rain,night,quiet,winter", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "while our footsteps", "m": "city,memory,letting_go,rain", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "as the taillights", "m": "road,night,letting_go,city", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "while the hours", "m": "night,quiet,heartbreak,memory", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "as old echoes", "m": "memory,quiet,letting_go,heartbreak", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "while the embers", "m": "fire,night,love,letting_go", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "as the cold waves", "m": "ocean,winter,letting_go,heartbreak", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "while paper ghosts", "m": "dream,memory,heartbreak,letting_go", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "as crooked stars", "m": "dream,night,hope,road", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "while the cars", "m": "road,city,night,rain", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "while the moments", "m": "memory,letting_go,love,quiet", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "as the curtains", "m": "quiet,night,rain,dream", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "while neon signs", "m": "city,night,rain,fire", "f": "literal", "s": false, "v": true, "w": true},
]

# Singular-subject while/as bridges -> pairs strictly with 3RD-PERSON SINGULAR verb tails ("drifts on past", "fades too fast")
const C1_WHILE_SG := [
	{"t": "while the midnight", "m": "night,city,rain,quiet", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "as the cold rain", "m": "rain,winter,heartbreak,night", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "while the silence", "m": "quiet,night,heartbreak,letting_go", "f": "poetic", "s": true, "v": false, "w": false},
	{"t": "as the highway", "m": "road,night,letting_go,hope", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "while the skyline", "m": "city,night,rain,hope", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "as the evening", "m": "night,quiet,letting_go,memory", "f": "poetic", "s": false, "v": false, "w": false},
	{"t": "while the warm tide", "m": "ocean,love,dream,hope", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "as the whole room", "m": "quiet,night,heartbreak,rain", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "while the static", "m": "city,night,dream,heartbreak", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "as the moonlight", "m": "dream,rain,night,ocean", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "while a slow train", "m": "road,city,night,letting_go", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "as the pale moon", "m": "night,winter,ocean,dream", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "while the morning", "m": "hope,quiet,rain,letting_go", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "as the fever", "m": "fire,love,heartbreak,city", "f": "poetic", "s": true, "v": true, "w": true},
]

# Frame "i_prep": [Complete S+V+O] + [Prepositional bridge ending in a noun] + ["of/before/against/through the [noun]"]
const C0_FIRST_PERSON := [
	{"t": "I keep my hands", "m": "quiet,winter,heartbreak,letting_go", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "I fold the map", "m": "road,letting_go,memory,quiet", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "I trace the edge", "m": "rain,quiet,memory,heartbreak", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "I leave the keys", "m": "letting_go,quiet,heartbreak,road", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "We trade our words", "m": "love,night,quiet,heartbreak", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "We hide the sparks", "m": "fire,love,night,memory", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "I hear the hum", "m": "city,night,quiet,rain", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "I carry pieces", "m": "memory,heartbreak,letting_go,road", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "I pack the ghosts", "m": "letting_go,memory,heartbreak,dream", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "I drop the weight", "m": "letting_go,quiet,hope,heartbreak", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "You left a light", "m": "love,memory,night,heartbreak", "f": "raw", "s": true, "v": true, "w": false},
	{"t": "I watch the smoke", "m": "fire,night,letting_go,city", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "We chase the glow", "m": "city,road,hope,love,night", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "I close my eyes", "m": "quiet,night,dream,letting_go", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "I catch the salt", "m": "ocean,rain,heartbreak,memory", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "I tune the static", "m": "city,night,road,dream", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "We drank the dusk", "m": "night,dream,love,memory", "f": "poetic", "s": false, "v": true, "w": true},
]

const C1_PREP_OBJECT := [
	{"t": "inside the echoes", "m": "quiet,memory,heartbreak,night", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "deep in the pockets", "m": "winter,rain,quiet,letting_go", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "out on the border", "m": "road,letting_go,city,ocean", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "along the margin", "m": "memory,quiet,dream,letting_go", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "under the ceiling", "m": "night,quiet,rain,heartbreak", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "across the pavement", "m": "rain,city,night,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "behind the curtain", "m": "night,quiet,dream,memory", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "through silver static", "m": "dream,city,night,rain", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "down by the water", "m": "ocean,rain,quiet,memory", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "in quiet corners", "m": "quiet,night,heartbreak,memory", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "out in the weather", "m": "rain,winter,road,letting_go", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "between the lines", "m": "memory,quiet,love,heartbreak", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "beneath the neon", "m": "city,night,rain,fire", "f": "literal", "s": false, "v": true, "w": false},
]

# Frame "raw_modal": Conversational / Raw reflection + subject+modal + base-verb predicate!
# e.g. [Never thought] · [all these nights would] · [fade too fast]
# e.g. [Still can't tell if] · [something quiet could] · [really last]
const C0_RAW_MODAL := [
	{"t": "Never thought", "m": "heartbreak,memory,letting_go,love", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Funny how", "m": "memory,letting_go,heartbreak,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Could've sworn", "m": "memory,dream,heartbreak,night", "f": "raw", "s": true, "v": false, "w": true},
	{"t": "Still can't tell if", "m": "heartbreak,night,quiet,love", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Hard to tell if", "m": "quiet,heartbreak,letting_go,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Used to swear", "m": "memory,heartbreak,love,letting_go", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Truth is now", "m": "letting_go,hope,heartbreak,quiet", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Even now", "m": "memory,love,heartbreak,quiet", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Maybe soon", "m": "hope,letting_go,quiet,road", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Strange to think", "m": "dream,memory,letting_go,quiet", "f": "raw", "s": false, "v": false, "w": true},
]

const C1_RAW_MODAL := [
	{"t": "all these nights would", "m": "night,heartbreak,memory,rain", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "a quiet heart could", "m": "quiet,love,heartbreak,hope", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "something good could", "m": "hope,love,letting_go,memory", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "all this rain will", "m": "rain,night,letting_go,winter", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "all the noise might", "m": "city,quiet,night,letting_go", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "half of what we made could", "m": "heartbreak,memory,letting_go", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "every heavy storm will", "m": "rain,hope,ocean,letting_go", "f": "raw", "s": false, "v": true, "w": false},
	{"t": "even hollow rooms can", "m": "quiet,heartbreak,dream,night", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "you and I might", "m": "love,heartbreak,road,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "nothing in this town can", "m": "city,road,letting_go,night", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "every little spark will", "m": "fire,hope,love,night", "f": "raw", "s": false, "v": true, "w": false},
	{"t": "borrowed silver ghosts might", "m": "dream,memory,night,heartbreak", "f": "poetic", "s": true, "v": true, "w": true},
]

# Frame "raw_noun": Conversational / Raw opener + gerund/preposition bridge + NOUN anchor!
# e.g. [Guess I'm done] · [trying to outrun] · [all the past]
# e.g. [I don't mind] · [listening closely to] · [the pouring rain]
const C0_RAW_NOUN := [
	{"t": "Guess I'm done", "m": "letting_go,heartbreak,quiet,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "I don't mind", "m": "quiet,rain,night,letting_go,love", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "All this time", "m": "memory,letting_go,love,heartbreak", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Lying here", "m": "night,quiet,heartbreak,dream,rain", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Still awake", "m": "night,quiet,heartbreak,city", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Sitting quiet", "m": "quiet,rain,memory,letting_go", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Half asleep", "m": "night,dream,quiet,road", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Spent the night", "m": "night,city,heartbreak,road", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Maybe I'm", "m": "letting_go,hope,quiet,heartbreak", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Almost free", "m": "letting_go,hope,road,ocean", "f": "raw", "s": false, "v": false, "w": false},
]

const C1_RAW_NOUN := [
	{"t": "trying to outrun", "m": "letting_go,road,heartbreak,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "making peace with", "m": "letting_go,hope,quiet,heartbreak", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "staring out into", "m": "night,rain,ocean,city,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "listening to", "m": "quiet,rain,night,city,ocean", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "holding pieces of", "m": "memory,heartbreak,letting_go,love", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "leaving behind", "m": "letting_go,road,memory,heartbreak", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "chasing echoes of", "m": "memory,night,dream,city", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "falling into", "m": "dream,night,love,ocean,rain", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "trading static for", "m": "city,dream,hope,night", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "still remembering", "m": "memory,heartbreak,love,quiet", "f": "raw", "s": true, "v": false, "w": false},
]

# Frame "poetic_pl" & "poetic_sg": Metaphorical Subject + Verb+Object + Prepositional Image Tail
# e.g. [Silver rain] · [turns the highway] · [into glass]
# e.g. [Paper ghosts] · [keep the echoes] · [of the past]
const C0_POETIC_SUBJ := [
	{"t": "Silver rain", "m": "rain,night,city,dream", "f": "poetic", "s": false, "v": true, "w": false, "pl": false},
	{"t": "Paper ghosts", "m": "memory,heartbreak,letting_go,dream", "f": "poetic", "s": true, "v": true, "w": true, "pl": true},
	{"t": "Distant trains", "m": "road,night,city,letting_go", "f": "poetic", "s": true, "v": true, "w": false, "pl": true},
	{"t": "Velvet static", "m": "dream,night,city,quiet", "f": "poetic", "s": false, "v": true, "w": true, "pl": false},
	{"t": "Crooked moons", "m": "dream,night,ocean,winter", "f": "poetic", "s": false, "v": true, "w": true, "pl": true},
	{"t": "Amber streetlamps", "m": "city,night,rain,road", "f": "poetic", "s": false, "v": true, "w": false, "pl": true},
	{"t": "Quiet waves", "m": "ocean,quiet,letting_go,hope", "f": "poetic", "s": false, "v": true, "w": false, "pl": true},
	{"t": "Faded letters", "m": "memory,heartbreak,letting_go,love", "f": "poetic", "s": true, "v": true, "w": false, "pl": true},
	{"t": "Hollow bells", "m": "quiet,winter,city,heartbreak", "f": "poetic", "s": true, "v": true, "w": true, "pl": true},
	{"t": "Midnight air", "m": "night,quiet,rain,winter", "f": "poetic", "s": false, "v": false, "w": false, "pl": false},
	{"t": "Golden smoke", "m": "fire,night,dream,love", "f": "poetic", "s": false, "v": true, "w": true, "pl": false},
	{"t": "Cold headlights", "m": "road,night,rain,winter", "f": "literal", "s": true, "v": true, "w": false, "pl": true},
	{"t": "Morning light", "m": "hope,quiet,love,letting_go", "f": "poetic", "s": false, "v": true, "w": false, "pl": false},
	{"t": "Borrowed weather", "m": "rain,dream,letting_go,winter", "f": "poetic", "s": true, "v": true, "w": true, "pl": false},
	{"t": "Neon puddles", "m": "city,rain,night,dream", "f": "poetic", "s": false, "v": true, "w": true, "pl": true},
	{"t": "Heavy clouds", "m": "rain,heartbreak,ocean,night", "f": "literal", "s": true, "v": true, "w": false, "pl": true},
	{"t": "Warm embers", "m": "fire,love,memory,night", "f": "poetic", "s": false, "v": true, "w": false, "pl": true},
]

const C1_POETIC_PL := [
	{"t": "paint the puddles", "m": "rain,city,night,dream", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "spill their secrets", "m": "night,quiet,memory,dream", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "keep the echoes", "m": "memory,quiet,heartbreak,letting_go", "f": "poetic", "s": true, "v": false, "w": false},
	{"t": "wash the pavement", "m": "rain,city,letting_go,hope", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "hold the silence", "m": "quiet,night,winter,heartbreak", "f": "poetic", "s": true, "v": false, "w": false},
	{"t": "bend the skyline", "m": "city,dream,night,fire", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "carry shadows", "m": "night,memory,heartbreak,road", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "trace the edges", "m": "rain,ocean,quiet,memory", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "trade their static", "m": "city,dream,night,road", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "scatter silver", "m": "rain,ocean,night,hope,dream", "f": "poetic", "s": false, "v": true, "w": false},
]

const C1_POETIC_SG := [
	{"t": "turns the highway", "m": "road,rain,night,city", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "paints the window", "m": "rain,night,quiet,winter", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "fills the hallway", "m": "quiet,night,heartbreak,memory", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "keeps the ashes", "m": "fire,heartbreak,letting_go,memory", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "bends the moonlight", "m": "night,ocean,dream,love", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "melts the concrete", "m": "city,fire,rain,dream", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "holds the morning", "m": "hope,quiet,love,rain", "f": "poetic", "s": false, "v": false, "w": false},
	{"t": "drinks the silence", "m": "quiet,night,dream,heartbreak", "f": "poetic", "s": true, "v": true, "w": true},
	{"t": "leaves a shimmer", "m": "rain,ocean,hope,memory", "f": "poetic", "s": false, "v": true, "w": false},
]

# Compact 5–7 syllable frame ("short_pl") for the "Shorter" nudge & tight chorus hooks!
const C0_SHORT := [
	{"t": "Quiet room,", "m": "quiet,night,heartbreak,rain", "f": "literal", "s": true, "v": false, "w": false},
	{"t": "Cold rain,", "m": "rain,winter,heartbreak,night", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "Late night,", "m": "night,city,road,quiet", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Half light,", "m": "night,dream,hope,quiet", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "Still here,", "m": "quiet,heartbreak,love,night", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "Let go,", "m": "letting_go,hope,quiet,ocean", "f": "raw", "s": false, "v": false, "w": false},
	{"t": "Neon hum,", "m": "city,night,rain,dream", "f": "poetic", "s": false, "v": true, "w": true},
	{"t": "Open road,", "m": "road,hope,letting_go,fire", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "Slow breath,", "m": "quiet,hope,letting_go,winter", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "Low tide,", "m": "ocean,quiet,night,letting_go", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "Soft glow,", "m": "fire,night,love,dream", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "Thin smoke,", "m": "fire,letting_go,night,dream", "f": "poetic", "s": true, "v": true, "w": true},
]

const C1_SHORT_PL := [
	{"t": "cars outside", "m": "road,city,night,rain", "f": "literal", "s": false, "v": false, "w": false},
	{"t": "streetlights all", "m": "city,night,rain,road", "f": "literal", "s": false, "v": true, "w": false},
	{"t": "hours just", "m": "night,quiet,heartbreak,memory", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "shadows all", "m": "night,quiet,dream,heartbreak", "f": "poetic", "s": true, "v": true, "w": false},
	{"t": "raindrops all", "m": "rain,night,quiet,winter", "f": "literal", "s": true, "v": true, "w": false},
	{"t": "moments just", "m": "memory,letting_go,love,quiet", "f": "raw", "s": true, "v": false, "w": false},
	{"t": "clouds above", "m": "rain,hope,ocean,dream", "f": "poetic", "s": false, "v": false, "w": false},
	{"t": "waves below", "m": "ocean,letting_go,night,dream", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "embers all", "m": "fire,night,love,letting_go", "f": "poetic", "s": false, "v": true, "w": false},
	{"t": "echoes just", "m": "quiet,memory,heartbreak,dream", "f": "poetic", "s": true, "v": true, "w": true},
]

# Opening Spark Templates (when starting Line 1 purely from Mood Tray seeds!)
const OPENING_SPARKS := [
	{"chunks": ["Watching streetlights", "blur across", "the glass"], "m": "night,rain,city,quiet", "f": "literal"},
	{"chunks": ["Rain keeps tapping", "softly on", "the pane"], "m": "rain,quiet,night,winter", "f": "literal"},
	{"chunks": ["Quarter past three", "and the whole room's", "still"], "m": "night,quiet,heartbreak", "f": "raw"},
	{"chunks": ["Silver headlights", "wash the empty", "road"], "m": "road,night,rain,city", "f": "poetic"},
	{"chunks": ["Left your jacket", "folded by", "the door"], "m": "letting_go,heartbreak,memory,quiet", "f": "literal"},
	{"chunks": ["Cold salt wind", "is pulling at", "the tide"], "m": "ocean,letting_go,winter,rain", "f": "poetic"},
	{"chunks": ["Neon puddles", "burning in", "the dark"], "m": "city,night,rain,fire", "f": "wildcard"},
	{"chunks": ["Maybe letting go", "is just a", "whisper"], "m": "letting_go,quiet,hope,heartbreak", "f": "raw"},
	{"chunks": ["Coffee cooling", "in the amber", "light"], "m": "quiet,hope,memory", "f": "literal"},
	{"chunks": ["Paper shadows", "floating on", "the wall"], "m": "night,dream,quiet,memory", "f": "poetic"},
	{"chunks": ["Radio hums", "a half-forgotten", "tune"], "m": "road,memory,night,city", "f": "raw"},
	{"chunks": ["Golden sparks", "still drifting through", "the smoke"], "m": "fire,love,night,letting_go", "f": "poetic"},
	{"chunks": ["Snow falls quiet", "over all", "we knew"], "m": "winter,quiet,memory,heartbreak", "f": "poetic"},
	{"chunks": ["I kept your name", "like thunder in", "my chest"], "m": "heartbreak,love,rain,fire", "f": "raw"},
	{"chunks": ["Windows down", "and chasing down", "the dawn"], "m": "road,hope,letting_go,fire", "f": "literal"},
	{"chunks": ["Crooked moonlight", "sleeping on", "the floor"], "m": "dream,night,quiet,winter", "f": "wildcard"},
	{"chunks": ["Every mile", "is quieter", "than home"], "m": "road,quiet,letting_go,memory", "f": "raw"},
	{"chunks": ["Blue horizon", "opening up", "so wide"], "m": "ocean,hope,road,dream", "f": "poetic"},
]

var _phonetics: PhoneticsEngine


func _init(phonetics: PhoneticsEngine) -> void:
	_phonetics = phonetics


# =============================================================================
# OPENING SPARKS & BACKWARD-RHYME BRIDGE CARD GENERATION
# =============================================================================
func generate_opening_sparks(
	tray_items: Array[String],
	nudge: String = "",
	shuffle_seed: int = 0
) -> Array[Dictionary]:
	var mood_w: Dictionary = _phonetics.infer_mood_weights(tray_items, nudge)
	var scored: Array[Dictionary] = []

	for idx in range(OPENING_SPARKS.size()):
		var sp: Dictionary = OPENING_SPARKS[idx]
		var chunks: Array[String] = []
		for c in sp["chunks"]:
			chunks.append(String(c))
		var full_line: String = _join_chunks(chunks)
		var meter: Dictionary = _phonetics.analyze_line_meter(full_line)
		var sc: float = _score_mood_str(String(sp["m"]), mood_w)
		for chip in tray_items:
			var lc: String = chip.strip_edges().to_lower()
			if not lc.is_empty() and full_line.to_lower().find(lc) >= 0:
				sc += 1.6
		if nudge == "shorter":
			sc += maxf(0.0, float(10 - int(meter["syllables"])) * 0.45)
		elif nudge == "weirder" and String(sp["f"]) == "wildcard":
			sc += 1.4
		elif nudge == "vivid" and (String(sp["f"]) == "poetic" or String(sp["f"]) == "wildcard"):
			sc += 0.9
		sc += sin(float(idx * 17 + shuffle_seed * 31)) * 0.45
		var anchor: String = _phonetics.extract_last_word(full_line)
		scored.append({
			"chunks": chunks,
			"locks": [false, false, false],
			"text": full_line,
			"anchor": anchor,
			"frame": "opening",
			"flavor": String(sp["f"]),
			"flavor_label": String(FLAVOR_META.get(String(sp["f"]), FLAVOR_META["literal"])["label"]),
			"meter": meter,
			"score": sc,
		})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var picked: Array[Dictionary] = []
	var seen_f: Dictionary = {}
	for cand in scored:
		if picked.size() >= 4:
			break
		var fl: String = String(cand["flavor"])
		if not seen_f.has(fl):
			seen_f[fl] = true
			picked.append(cand)
	for cand2 in scored:
		if picked.size() >= 4:
			break
		if not picked.has(cand2):
			picked.append(cand2)
	return picked


func generate_bridge_cards(
	anchor_word: String,
	tray_items: Array[String],
	target_syl: int = 9,
	target_beats: int = 4,
	nudge: String = "",
	existing_lines: Array[String] = [],
	shuffle_seed: int = 0
) -> Array[Dictionary]:
	## Step B — Given a chosen Rhyme Anchor (e.g. "past"), produces 4 coherent, meter-matched
	## 3-chunk lyric cards across 4 distinct flavors (Literal, Poetic, Conversational/Raw, Wildcard).
	var anchor: String = _phonetics.clean_word(anchor_word)
	if anchor.is_empty():
		return generate_opening_sparks(tray_items, nudge, shuffle_seed)

	var eff_target_syl: int = clampi(target_syl if target_syl > 0 else 9, 5, 13)
	if nudge == "shorter":
		eff_target_syl = maxi(5, eff_target_syl - 2)
	var eff_target_beats: int = maxi(2, target_beats if target_beats > 0 else int(round(float(eff_target_syl) * 0.48)))

	var mood_w: Dictionary = _phonetics.infer_mood_weights(tray_items, nudge)
	var a_info: Dictionary = _phonetics.analyze_word(anchor)
	var a_pos: String = String(a_info["pos"])
	var tails: Array[Dictionary] = _build_anchor_tails(anchor, a_pos)

	var existing_set: Dictionary = {}
	for ex in existing_lines:
		existing_set[ex.strip_edges().to_lower()] = true

	var all_candidates: Array[Dictionary] = []

	for t_idx in range(tails.size()):
		var tail: Dictionary = tails[t_idx]
		var frame: String = String(tail["frame"])
		var t_text: String = String(tail["t"])
		var pairs: Array[Dictionary] = _sample_c0_c1_for_frame(frame, mood_w, nudge, shuffle_seed + t_idx * 7)
		for pr in pairs:
			var c0: String = String(pr["c0"])
			var c1: String = String(pr["c1"])
			if _has_clumsy_repeat(c0, c1, t_text, anchor):
				continue
			var chunks: Array[String] = [c0, c1, t_text]
			var full_text: String = _join_chunks(chunks)
			if existing_set.has(full_text.to_lower()):
				continue

			var meter: Dictionary = _phonetics.analyze_line_meter(full_text, eff_target_syl, eff_target_beats)
			var syl_diff: int = absi(int(meter["syllables"]) - eff_target_syl)
			var beat_diff: int = absi(int(meter["beats"]) - eff_target_beats)
			if syl_diff > 4:
				continue

			var fl: String = String(pr["flavor"])
			if frame == "raw_modal" or frame == "raw_noun":
				fl = "raw"
			elif frame == "poetic_pl" or frame == "poetic_sg":
				fl = "poetic"
			if bool(pr.get("weird", false)):
				fl = "wildcard"

			var meter_sc: float = 3.2 - float(syl_diff) * 0.92 - float(beat_diff) * 0.45
			var mood_sc: float = float(pr["mood_sc"]) + float(tail.get("bonus", 0.0))
			for chip in tray_items:
				var lc: String = chip.strip_edges().to_lower()
				if lc.length() >= 3 and full_text.to_lower().find(lc) >= 0:
					mood_sc += 1.25

			var nudge_sc: float = 0.0
			if nudge == "shorter":
				nudge_sc += maxf(0.0, float(eff_target_syl + 1 - int(meter["syllables"])) * 0.72)
				if frame == "short_pl":
					nudge_sc += 0.9
			elif nudge == "sadder" and bool(pr.get("sad", false)):
				nudge_sc += 1.45
			elif nudge == "vivid" and bool(pr.get("vivid", false)):
				nudge_sc += 1.45
			elif nudge == "weirder" and bool(pr.get("weird", false)):
				nudge_sc += 2.25

			var jitter: float = sin(float(full_text.hash() + shuffle_seed * 97)) * 0.36
			var total_sc: float = meter_sc + minf(mood_sc, 5.5) * 0.58 + nudge_sc + jitter

			all_candidates.append({
				"chunks": chunks,
				"locks": [false, false, false],
				"text": full_text,
				"anchor": anchor,
				"frame": frame,
				"flavor": fl,
				"flavor_label": String(FLAVOR_META.get(fl, FLAVOR_META["literal"])["label"]),
				"meter": meter,
				"score": total_sc,
			})

	all_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))

	# Pick the best 4 cards guaranteeing distinct flavors (Literal, Poetic, Raw, Vivid/Wildcard)
	var chosen: Array[Dictionary] = []
	var used_c0: Dictionary = {}
	var used_c2: Dictionary = {}
	for want_flavor in ["literal", "poetic", "raw", "wildcard"]:
		for cand in all_candidates:
			if String(cand["flavor"]) != want_flavor:
				continue
			var k0: String = String(cand["chunks"][0])
			var k2: String = String(cand["chunks"][2])
			if used_c0.has(k0) or (used_c2.has(k2) and all_candidates.size() > 14):
				continue
			used_c0[k0] = true
			used_c2[k2] = true
			chosen.append(cand)
			break

	for cand2 in all_candidates:
		if chosen.size() >= 4:
			break
		var dup: bool = false
		for ex_c in chosen:
			if String(ex_c["text"]) == String(cand2["text"]):
				dup = true
				break
		if not dup and not used_c0.has(String(cand2["chunks"][0])):
			used_c0[String(cand2["chunks"][0])] = true
			chosen.append(cand2)

	for cand3 in all_candidates:
		if chosen.size() >= 4:
			break
		var dup3: bool = false
		for ex_c3 in chosen:
			if String(ex_c3["text"]) == String(cand3["text"]):
				dup3 = true
				break
		if not dup3:
			chosen.append(cand3)

	return chosen


# =============================================================================
# LEVEL 2: CHUNK CYCLING (HONORS LOCKS, CLAUSE GRAMMAR, RHYME ANCHOR & METER!)
# =============================================================================
func cycle_chunk(
	chunks: Array[String],
	locks: Array[bool],
	chunk_idx: int,
	frame: String,
	anchor_word: String,
	tray_items: Array[String],
	target_syl: int = 9,
	nudge: String = "",
	step_count: int = 1
) -> String:
	if chunk_idx < 0 or chunk_idx >= chunks.size():
		return ""
	if locks.size() > chunk_idx and locks[chunk_idx]:
		return chunks[chunk_idx]

	var cur_text: String = chunks[chunk_idx].strip_edges()
	var mood_w: Dictionary = _phonetics.infer_mood_weights(tray_items, nudge)
	var other_syl: int = 0
	for i in range(chunks.size()):
		if i != chunk_idx:
			other_syl += int(_phonetics.analyze_line_meter(chunks[i])["syllables"])
	var eff_target: int = clampi(target_syl if target_syl > 0 else 9, 5, 13)
	if nudge == "shorter":
		eff_target = maxi(5, eff_target - 2)
	var want_chunk_syl: int = clampi(eff_target - other_syl, 2, 6)

	var pool: Array[String] = []
	var effective_frame: String = frame if not frame.is_empty() and frame != "opening" and frame != "custom" else "while_pl"
	var anchor: String = _phonetics.clean_word(anchor_word)

	if chunk_idx == 2:
		if anchor.is_empty():
			anchor = _phonetics.extract_last_word(cur_text)
		var a_pos: String = String(_phonetics.analyze_word(anchor)["pos"])
		var tails: Array[Dictionary] = _build_anchor_tails(anchor, a_pos)
		for t in tails:
			if String(t["frame"]) == effective_frame or frame == "custom" or frame == "opening":
				var tt: String = String(t["t"])
				if not pool.has(tt):
					pool.append(tt)
		if pool.size() < 3:
			for t2 in tails:
				var tt2: String = String(t2["t"])
				if not pool.has(tt2):
					pool.append(tt2)
	elif chunk_idx == 0:
		for item in _get_c0_bank(effective_frame, nudge):
			pool.append(String(item["t"]))
	else:
		for item in _get_c1_bank(effective_frame):
			pool.append(String(item["t"]))

	if pool.is_empty():
		return cur_text

	var ranked: Array[Dictionary] = []
	for cand in pool:
		if cand.to_lower() == cur_text.to_lower():
			continue
		var c_syl: int = int(_phonetics.analyze_line_meter(cand)["syllables"])
		var diff: int = absi(c_syl - want_chunk_syl)
		var sc: float = 3.0 - float(diff) * 0.9
		for chip in tray_items:
			var lc: String = chip.strip_edges().to_lower()
			if lc.length() >= 3 and cand.to_lower().find(lc) >= 0:
				sc += 1.1
		ranked.append({"t": cand, "sc": sc})

	if ranked.is_empty():
		return cur_text
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["sc"]) > float(b["sc"]))
	var top_n: int = mini(ranked.size(), 9)
	var pick_i: int = (maxi(1, step_count) - 1) % top_n
	var chosen: String = String(ranked[pick_i]["t"])
	if chunk_idx == 0 and not chosen.is_empty():
		chosen = chosen.substr(0, 1).to_upper() + chosen.substr(1)
	return chosen


func split_line_into_chunks(line_text: String) -> Array[String]:
	## Splits any user-typed freeform line into 3 natural playable chunks!
	var words: PackedStringArray = line_text.strip_edges().split(" ", false)
	var n: int = words.size()
	var res: Array[String] = ["", "", ""]
	if n == 0:
		return res
	if n == 1:
		res[2] = words[0]
		return res
	if n == 2:
		res[0] = words[0]
		res[2] = words[1]
		return res
	if n == 3:
		res[0] = words[0]
		res[1] = words[1]
		res[2] = words[2]
		return res

	var cut1: int = maxi(1, int(floor(float(n) / 3.0)))
	var cut2: int = maxi(cut1 + 1, n - maxi(2, int(round(float(n) / 3.0))))
	if cut2 >= n:
		cut2 = n - 1
	if cut1 < cut2 - 1 and words[cut1 - 1].to_lower() in ["the", "a", "an", "my", "your", "our", "in", "on", "of", "to"]:
		cut1 -= 1
	if cut2 < n - 1 and words[cut2 - 1].to_lower() in ["the", "a", "an", "my", "your", "our"]:
		cut2 -= 1

	var p0 := PackedStringArray()
	var p1 := PackedStringArray()
	var p2 := PackedStringArray()
	for i in range(n):
		if i < cut1:
			p0.append(words[i])
		elif i < cut2:
			p1.append(words[i])
		else:
			p2.append(words[i])
	res[0] = " ".join(p0)
	res[1] = " ".join(p1)
	res[2] = " ".join(p2)
	return res


# =============================================================================
# AIRTIGHT ANCHOR-TAIL BUILDER (100% AGREEMENT PER CLAUSE FRAME!)
# =============================================================================
func _build_anchor_tails(anchor: String, pos: String) -> Array[Dictionary]:
	var tails: Array[Dictionary] = []

	# Bespoke handcrafted landings for standout songwriting anchors
	match anchor:
		"past":
			tails.append({"frame": "while_pl", "t": "drift on past", "bonus": 1.6})
			tails.append({"frame": "while_pl", "t": "roll on past", "bonus": 1.3})
			tails.append({"frame": "while_sg", "t": "drifts on past", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "slips on past", "bonus": 1.4})
			tails.append({"frame": "poetic_pl", "t": "of the past", "bonus": 1.5})
			tails.append({"frame": "poetic_sg", "t": "of the past", "bonus": 1.4})
			tails.append({"frame": "i_prep", "t": "of the past", "bonus": 1.5})
			tails.append({"frame": "raw_noun", "t": "all the past", "bonus": 1.6})
			tails.append({"frame": "raw_modal", "t": "drift on past", "bonus": 1.4})
			tails.append({"frame": "short_pl", "t": "drift on past", "bonus": 1.3})
		"pass":
			tails.append({"frame": "while_pl", "t": "slowly pass", "bonus": 1.5})
			tails.append({"frame": "while_pl", "t": "fade and pass", "bonus": 1.4})
			tails.append({"frame": "while_sg", "t": "starts to pass", "bonus": 1.4})
			tails.append({"frame": "raw_modal", "t": "quietly pass", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "slowly pass", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "slowly pass", "bonus": 1.3})
		"last":
			tails.append({"frame": "while_pl", "t": "never last", "bonus": 1.6})
			tails.append({"frame": "while_pl", "t": "barely last", "bonus": 1.4})
			tails.append({"frame": "while_sg", "t": "starts to last", "bonus": 1.4})
			tails.append({"frame": "raw_modal", "t": "ever last", "bonus": 1.6})
			tails.append({"frame": "raw_modal", "t": "really last", "bonus": 1.5})
			tails.append({"frame": "poetic_sg", "t": "to the last", "bonus": 1.3})
			tails.append({"frame": "short_pl", "t": "barely last", "bonus": 1.3})
		"fast":
			tails.append({"frame": "while_pl", "t": "fade too fast", "bonus": 1.6})
			tails.append({"frame": "while_pl", "t": "move too fast", "bonus": 1.4})
			tails.append({"frame": "while_sg", "t": "moves too fast", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "slips so fast", "bonus": 1.4})
			tails.append({"frame": "raw_modal", "t": "fade too fast", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "fade too fast", "bonus": 1.4})
		"half":
			tails.append({"frame": "while_sg", "t": "breaks in half", "bonus": 1.5})
			tails.append({"frame": "while_pl", "t": "split in half", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "break in half", "bonus": 1.5})
			tails.append({"frame": "poetic_sg", "t": "into half", "bonus": 1.2})
			tails.append({"frame": "short_pl", "t": "break in half", "bonus": 1.3})
		"ask":
			tails.append({"frame": "raw_modal", "t": "dare to ask", "bonus": 1.6})
			tails.append({"frame": "raw_modal", "t": "stop to ask", "bonus": 1.4})
			tails.append({"frame": "while_pl", "t": "never ask", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "doesn't ask", "bonus": 1.4})
			tails.append({"frame": "short_pl", "t": "never ask", "bonus": 1.3})
		"glass":
			tails.append({"frame": "poetic_sg", "t": "into glass", "bonus": 1.6})
			tails.append({"frame": "poetic_pl", "t": "into glass", "bonus": 1.5})
			tails.append({"frame": "while_pl", "t": "hit the glass", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "taps the glass", "bonus": 1.5})
			tails.append({"frame": "i_prep", "t": "of the glass", "bonus": 1.3})
			tails.append({"frame": "raw_noun", "t": "the foggy glass", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "hit the glass", "bonus": 1.3})
		"rain":
			tails.append({"frame": "while_pl", "t": "blur in rain", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "turns to rain", "bonus": 1.6})
			tails.append({"frame": "poetic_pl", "t": "into rain", "bonus": 1.5})
			tails.append({"frame": "poetic_sg", "t": "into rain", "bonus": 1.5})
			tails.append({"frame": "i_prep", "t": "of the rain", "bonus": 1.4})
			tails.append({"frame": "raw_noun", "t": "the pouring rain", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "shine in rain", "bonus": 1.3})
		"night":
			tails.append({"frame": "while_pl", "t": "fade at night", "bonus": 1.4})
			tails.append({"frame": "poetic_pl", "t": "of the night", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "owns the night", "bonus": 1.5})
			tails.append({"frame": "i_prep", "t": "of the night", "bonus": 1.4})
			tails.append({"frame": "raw_noun", "t": "the quiet night", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "own the night", "bonus": 1.3})
		"light":
			tails.append({"frame": "while_pl", "t": "catch the light", "bonus": 1.6})
			tails.append({"frame": "while_sg", "t": "dims the light", "bonus": 1.5})
			tails.append({"frame": "poetic_sg", "t": "into light", "bonus": 1.5})
			tails.append({"frame": "raw_noun", "t": "the amber light", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "catch the light", "bonus": 1.4})
		"gone":
			tails.append({"frame": "while_pl", "t": "all are gone", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "is almost gone", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "soon be gone", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "all are gone", "bonus": 1.3})
		"stay":
			tails.append({"frame": "while_pl", "t": "beg to stay", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "wants to stay", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "want to stay", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "beg to stay", "bonus": 1.3})
		"away":
			tails.append({"frame": "while_pl", "t": "drift away", "bonus": 1.6})
			tails.append({"frame": "while_sg", "t": "slips away", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "fade away", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "drift away", "bonus": 1.4})
		"alone":
			tails.append({"frame": "while_pl", "t": "stand alone", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "feels alone", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "feel alone", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "stand alone", "bonus": 1.3})
		"home":
			tails.append({"frame": "while_pl", "t": "lead us home", "bonus": 1.5})
			tails.append({"frame": "while_sg", "t": "feels like home", "bonus": 1.6})
			tails.append({"frame": "raw_modal", "t": "feel like home", "bonus": 1.6})
			tails.append({"frame": "raw_noun", "t": "the road back home", "bonus": 1.4})
			tails.append({"frame": "short_pl", "t": "lead us home", "bonus": 1.3})
		"slow":
			tails.append({"frame": "while_pl", "t": "burn so slow", "bonus": 1.6})
			tails.append({"frame": "while_sg", "t": "moves so slow", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "burn so slow", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "burn so slow", "bonus": 1.4})
		"go":
			tails.append({"frame": "while_pl", "t": "come and go", "bonus": 1.6})
			tails.append({"frame": "while_sg", "t": "starts to go", "bonus": 1.4})
			tails.append({"frame": "raw_modal", "t": "let you go", "bonus": 1.6})
			tails.append({"frame": "short_pl", "t": "come and go", "bonus": 1.4})
		"still":
			tails.append({"frame": "while_pl", "t": "hold so still", "bonus": 1.6})
			tails.append({"frame": "while_sg", "t": "turns so still", "bonus": 1.5})
			tails.append({"frame": "raw_modal", "t": "turn so still", "bonus": 1.5})
			tails.append({"frame": "short_pl", "t": "hold so still", "bonus": 1.4})

	# Universal POS-aware airtight grammatical templates for EVERY lexicon & custom typed word!
	match pos:
		"noun":
			var art: String = "the " if not anchor.ends_with("s") else ""
			tails.append({"frame": "i_prep", "t": "of %s%s" % [art, anchor], "bonus": 0.95})
			tails.append({"frame": "i_prep", "t": "before %s%s" % [art, anchor], "bonus": 0.85})
			tails.append({"frame": "poetic_pl", "t": "into %s%s" % [art, anchor], "bonus": 1.0})
			tails.append({"frame": "poetic_sg", "t": "into %s%s" % [art, anchor], "bonus": 1.0})
			tails.append({"frame": "poetic_pl", "t": "of %s%s" % [art, anchor], "bonus": 0.95})
			tails.append({"frame": "poetic_sg", "t": "of %s%s" % [art, anchor], "bonus": 0.95})
			tails.append({"frame": "while_pl", "t": "touch %s%s" % [art, anchor], "bonus": 0.85})
			tails.append({"frame": "while_pl", "t": "chase %s%s" % [art, anchor], "bonus": 0.90})
			tails.append({"frame": "while_sg", "t": "holds %s%s" % [art, anchor], "bonus": 0.90})
			tails.append({"frame": "while_sg", "t": "finds %s%s" % [art, anchor], "bonus": 0.85})
			tails.append({"frame": "raw_noun", "t": "%s%s" % [art if not art.is_empty() else "all the ", anchor], "bonus": 0.95})
			tails.append({"frame": "raw_modal", "t": "find %s%s" % [art, anchor], "bonus": 0.90})
			tails.append({"frame": "short_pl", "t": "chase %s%s" % [art, anchor], "bonus": 0.85})
		"verb":
			var sg_v: String = _to_third_person_sg(anchor)
			tails.append({"frame": "while_pl", "t": "softly %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "while_pl", "t": "slowly %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_pl", "t": "start to %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "while_sg", "t": "starts to %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_sg", "t": "slowly %s" % sg_v, "bonus": 0.90})
			tails.append({"frame": "raw_modal", "t": "slowly %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "raw_modal", "t": "ever %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "poetic_pl", "t": "till they %s" % anchor, "bonus": 0.90})
			tails.append({"frame": "poetic_sg", "t": "till we %s" % anchor, "bonus": 0.90})
			tails.append({"frame": "short_pl", "t": "slowly %s" % anchor, "bonus": 0.90})
		"adj":
			tails.append({"frame": "while_pl", "t": "turn so %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_pl", "t": "feel so %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "while_sg", "t": "turns so %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_sg", "t": "stays so %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "raw_modal", "t": "feel so %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "raw_modal", "t": "turn so %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "poetic_sg", "t": "soft and %s" % anchor, "bonus": 0.90})
			tails.append({"frame": "poetic_pl", "t": "cold and %s" % anchor, "bonus": 0.85})
			tails.append({"frame": "short_pl", "t": "turn so %s" % anchor, "bonus": 0.90})
		_:
			tails.append({"frame": "while_pl", "t": "drift %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_pl", "t": "fade %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "while_sg", "t": "slips %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "while_sg", "t": "settles %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "raw_modal", "t": "drift %s" % anchor, "bonus": 1.0})
			tails.append({"frame": "raw_modal", "t": "slip %s" % anchor, "bonus": 0.95})
			tails.append({"frame": "poetic_pl", "t": "drifting %s" % anchor, "bonus": 0.90})
			tails.append({"frame": "poetic_sg", "t": "slipping %s" % anchor, "bonus": 0.90})
			tails.append({"frame": "short_pl", "t": "fade %s" % anchor, "bonus": 0.90})

	return tails


func _to_third_person_sg(v: String) -> String:
	if v.ends_with("s") or v.ends_with("sh") or v.ends_with("ch") or v.ends_with("x") or v.ends_with("z"):
		return v + "es"
	if v.ends_with("y") and v.length() >= 3 and "aeiou".find(v.substr(v.length() - 2, 1)) < 0:
		return v.substr(0, v.length() - 1) + "ies"
	if v == "go":
		return "goes"
	return v + "s"


func _get_c0_bank(frame: String, nudge: String) -> Array:
	match frame:
		"while_pl", "while_sg":
			return C0_SHORT if nudge == "shorter" else C0_PARTICIPLE
		"i_prep":
			return C0_FIRST_PERSON
		"raw_modal":
			return C0_RAW_MODAL
		"raw_noun":
			return C0_RAW_NOUN
		"poetic_pl":
			var pl_only: Array = []
			for p in C0_POETIC_SUBJ:
				if bool(p.get("pl", false)):
					pl_only.append(p)
			return pl_only
		"poetic_sg":
			var sg_only: Array = []
			for p in C0_POETIC_SUBJ:
				if not bool(p.get("pl", false)):
					sg_only.append(p)
			return sg_only
		"short_pl":
			return C0_SHORT
		_:
			return C0_PARTICIPLE


func _get_c1_bank(frame: String) -> Array:
	match frame:
		"while_pl":
			return C1_WHILE_PL
		"while_sg":
			return C1_WHILE_SG
		"i_prep":
			return C1_PREP_OBJECT
		"raw_modal":
			return C1_RAW_MODAL
		"raw_noun":
			return C1_RAW_NOUN
		"poetic_pl":
			return C1_POETIC_PL
		"poetic_sg":
			return C1_POETIC_SG
		"short_pl":
			return C1_SHORT_PL
		_:
			return C1_WHILE_PL


func _sample_c0_c1_for_frame(frame: String, mood_w: Dictionary, nudge: String, seed_off: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var b0: Array = _get_c0_bank(frame, nudge)
	var b1: Array = _get_c1_bank(frame)
	if b0.is_empty() or b1.is_empty():
		return out

	var s0: Array[Dictionary] = _rank_chunk_bank(b0, mood_w, nudge, seed_off)
	var s1: Array[Dictionary] = _rank_chunk_bank(b1, mood_w, nudge, seed_off + 19)
	var n0: int = mini(5, s0.size())
	var n1: int = mini(4, s1.size())
	for i in range(n0):
		for j in range(n1):
			var e0: Dictionary = s0[i]
			var e1: Dictionary = s1[j]
			var fl: String = String(e0["f"])
			if String(e1["f"]) == "poetic" and fl != "raw":
				fl = "poetic"
			out.append({
				"c0": String(e0["t"]),
				"c1": String(e1["t"]),
				"flavor": fl,
				"mood_sc": float(e0["_sc"]) + float(e1["_sc"]),
				"sad": bool(e0.get("s", false)) or bool(e1.get("s", false)),
				"vivid": bool(e0.get("v", false)) or bool(e1.get("v", false)),
				"weird": bool(e0.get("w", false)) or bool(e1.get("w", false)),
			})
	return out


func _rank_chunk_bank(bank: Array, mood_w: Dictionary, nudge: String, seed_off: int) -> Array[Dictionary]:
	var ranked: Array[Dictionary] = []
	for idx in range(bank.size()):
		var item: Dictionary = bank[idx]
		var sc: float = _score_mood_str(String(item["m"]), mood_w)
		if nudge == "sadder" and bool(item.get("s", false)):
			sc += 1.5
		elif nudge == "vivid" and bool(item.get("v", false)):
			sc += 1.4
		elif nudge == "weirder" and bool(item.get("w", false)):
			sc += 2.2
		sc += sin(float(idx * 23 + seed_off * 13)) * 0.55
		var cp: Dictionary = item.duplicate()
		cp["_sc"] = sc
		ranked.append(cp)
	ranked.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["_sc"]) > float(b["_sc"]))
	return ranked


func _score_mood_str(moods_csv: String, mood_w: Dictionary) -> float:
	var sc: float = 0.0
	for part in moods_csv.split(","):
		var k: String = part.strip_edges()
		if mood_w.has(k):
			sc += float(mood_w[k])
	return sc


static func _join_chunks(chunks: Array[String]) -> String:
	var parts := PackedStringArray()
	for c in chunks:
		var s: String = c.strip_edges()
		if not s.is_empty():
			parts.append(s)
	var line: String = " ".join(parts)
	if not line.is_empty():
		line = line.substr(0, 1).to_upper() + line.substr(1)
	return line


func _has_clumsy_repeat(c0: String, c1: String, c2: String, anchor: String) -> bool:
	var w0: PackedStringArray = c0.to_lower().split(" ", false)
	var w1: PackedStringArray = c1.to_lower().split(" ", false)
	var w2: PackedStringArray = c2.to_lower().split(" ", false)
	if not w0.is_empty() and not w1.is_empty() and _phonetics.clean_word(w0[w0.size() - 1]) == _phonetics.clean_word(w1[0]):
		return true
	if not w1.is_empty() and not w2.is_empty() and _phonetics.clean_word(w1[w1.size() - 1]) == _phonetics.clean_word(w2[0]):
		return true
	for x in w0:
		if _phonetics.clean_word(x) == anchor:
			return true
	for y in w1:
		if _phonetics.clean_word(y) == anchor:
			return true
	var content_seen: Dictionary = {}
	for w in w0:
		var cw: String = _phonetics.clean_word(w)
		if cw.length() >= 4 and not PhoneticsEngine.FUNCTION_WORDS.has(cw):
			content_seen[cw] = true
	for w in w1:
		var cw2: String = _phonetics.clean_word(w)
		if content_seen.has(cw2):
			return true
	return false
