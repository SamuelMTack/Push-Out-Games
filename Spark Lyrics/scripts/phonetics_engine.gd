class_name PhoneticsEngine
extends RefCounted
## Context-Aware Phonetic Rhyme, Slant-Rhyme, Syllable & Beat-Meter Engine for Spark Lyrics.
## - Curated ~380-word songwriting lexicon with exact stressed vowel nuclei, coda classes,
##   syllable stress patterns ("01", "10", etc.), parts of speech, and semantic mood tags.
## - Algorithmic English fallback so ANY custom word the user types gets real syllables,
##   stress dots, exact rhymes, and story-relevant slant rhymes.
## - Scores rhymes by Mood Tray relevance + rhyme smoothness + freshness (zero nursery-rhyme dumps).

# Unstressed function words for natural spoken/sung English meter
const FUNCTION_WORDS := {
	"a": true, "an": true, "the": true, "and": true, "or": true, "but": true, "nor": true,
	"of": true, "in": true, "on": true, "at": true, "to": true, "for": true, "by": true,
	"with": true, "from": true, "as": true, "if": true, "than": true, "that": true,
	"this": true, "is": true, "am": true, "are": true, "was": true, "were": true, "be": true,
	"been": true, "has": true, "have": true, "had": true, "do": true, "does": true, "did": true,
	"will": true, "would": true, "could": true, "should": true, "can": true, "may": true,
	"my": true, "your": true, "our": true, "his": true, "her": true, "its": true, "their": true,
	"i": true, "you": true, "we": true, "they": true, "he": true, "she": true, "it": true,
	"me": true, "us": true, "them": true, "him": true, "so": true, "into": true, "onto": true,
	"i'm": true, "you're": true, "we're": true, "they're": true, "it's": true, "that's": true,
	"there's": true, "don't": true, "can't": true, "won't": true, "didn't": true, "couldn't": true,
}

# Coda consonant acoustic families for authentic musical slant rhymes (e.g. glass <-> past/last/fast/half/ask!)
const CODA_FAMILY := {
	"": "open",
	"S": "sibilant", "Z": "sibilant", "SH": "sibilant", "CH": "sibilant", "J": "sibilant",
	"ST": "sibilant_stop", "SK": "sibilant_stop", "FT": "fricative_stop", "F": "fricative", "V": "fricative", "TH": "fricative",
	"T": "stop_vless", "P": "stop_vless", "K": "stop_vless", "KT": "stop_vless", "PT": "stop_vless",
	"D": "stop_vcd", "B": "stop_vcd", "G": "stop_vcd",
	"N": "nasal", "M": "nasal", "NG": "nasal", "ND": "nasal_stop", "NT": "nasal_stop", "NK": "nasal_stop", "MP": "nasal_stop",
	"L": "liquid", "LD": "liquid_stop", "LT": "liquid_stop", "LF": "fricative", "LM": "liquid",
	"R": "rhotic", "RD": "rhotic_stop", "RT": "rhotic_stop", "RN": "rhotic_nasal", "RM": "rhotic_nasal", "RK": "rhotic_stop", "RS": "rhotic_sib",
}

# Related coda groups that sound natural together in modern indie/pop/folk slant rhyming
const SLANT_CODA_COMPAT := {
	"sibilant": ["sibilant", "sibilant_stop", "fricative", "fricative_stop", "stop_vless"],
	"sibilant_stop": ["sibilant", "sibilant_stop", "stop_vless", "fricative", "fricative_stop"],
	"fricative": ["fricative", "fricative_stop", "sibilant", "sibilant_stop", "stop_vless"],
	"fricative_stop": ["fricative", "fricative_stop", "sibilant_stop", "stop_vless", "sibilant"],
	"stop_vless": ["stop_vless", "sibilant_stop", "fricative_stop", "stop_vcd", "sibilant"],
	"stop_vcd": ["stop_vcd", "stop_vless", "nasal_stop", "liquid_stop", "rhotic_stop"],
	"nasal": ["nasal", "nasal_stop", "liquid", "rhotic_nasal"],
	"nasal_stop": ["nasal", "nasal_stop", "stop_vcd", "stop_vless", "liquid_stop"],
	"liquid": ["liquid", "liquid_stop", "nasal", "open", "rhotic"],
	"liquid_stop": ["liquid", "liquid_stop", "stop_vcd", "nasal_stop"],
	"rhotic": ["rhotic", "rhotic_stop", "rhotic_nasal", "rhotic_sib", "open", "liquid"],
	"rhotic_stop": ["rhotic", "rhotic_stop", "stop_vcd", "stop_vless"],
	"rhotic_nasal": ["rhotic", "rhotic_nasal", "nasal"],
	"rhotic_sib": ["rhotic", "rhotic_sib", "sibilant"],
	"open": ["open", "liquid", "rhotic", "nasal"],
}

# Near-vowel neighbors for soft consonance / family slant rhymes
const NEAR_VOWELS := {
	"AE": ["EH", "AA"],
	"EH": ["AE", "IH", "EY"],
	"IH": ["IY", "EH", "AH"],
	"IY": ["IH", "EY"],
	"EY": ["EH", "IY", "AY"],
	"AY": ["EY", "AA", "AE"],
	"AA": ["AO", "AH", "AE"],
	"AO": ["AA", "OW", "AH"],
	"OW": ["AO", "UW", "AW"],
	"UW": ["OW", "UH", "AH"],
	"UH": ["UW", "AH", "IH"],
	"AH": ["AA", "AO", "ER", "IH"],
	"ER": ["AH", "EH", "AO"],
	"AW": ["OW", "AA"],
	"OY": ["OW", "AY"],
}

# Keyword -> Mood domain mapping so ANY freeform Mood Tray word steers the engine intelligently!
const MOOD_KEYWORDS := {
	"night": ["night", "late", "midnight", "dark", "moon", "star", "stars", "3am", "2am", "shadow", "shadows", "sleep", "insomnia", "awake", "dusk", "twilight", "evening", "streetlight", "streetlights", "headlight", "headlights", "after hours"],
	"rain": ["rain", "rainy", "storm", "wet", "drizzle", "puddle", "puddles", "thunder", "cloud", "clouds", "mist", "fog", "grey", "gray", "umbrella", "window", "glass", "pour", "pouring", "weather", "drop", "drops"],
	"quiet": ["quiet", "silence", "silent", "still", "stillness", "soft", "hush", "whisper", "peace", "calm", "empty", "gentle", "slow", "breathe", "breath", "alone", "room", "bedroom", "echo", "hollow"],
	"letting_go": ["letting go", "let go", "leaving", "leave", "goodbye", "farewell", "move on", "moving on", "over", "done", "fade", "fading", "forget", "release", "drifting", "drift", "closure", "end", "ending", "past", "gone", "loose", "free"],
	"heartbreak": ["heartbreak", "broken", "hurt", "ache", "pain", "cry", "tears", "miss", "missing", "lonely", "ghost", "ghosts", "cold", "bruise", "scar", "sorry", "regret", "apart", "empty", "sad", "sadder", "blue", "lost"],
	"love": ["love", "kiss", "hold", "warm", "warmth", "close", "heart", "sweet", "touch", "skin", "stay", "forever", "home", "mine", "yours", "darling", "slow dance", "tender", "hand", "hands", "eyes", "smile"],
	"road": ["road", "highway", "drive", "driving", "car", "dashboard", "miles", "exit", "headlights", "taillights", "runaway", "train", "station", "window", "tracks", "wheel", "horizon", "town", "far", "west", "south"],
	"city": ["city", "neon", "street", "streets", "downtown", "alley", "concrete", "rooftop", "subway", "traffic", "sirens", "bar", "diner", "skyline", "bridge", "tower", "static", "radio", "lights", "avenue", "glow"],
	"memory": ["memory", "memories", "remember", "nostalgia", "old", "polaroid", "photograph", "photo", "letter", "letters", "yesterday", "rewind", "tape", "cassette", "summer", "youth", "childhood", "back", "echo", "dust", "rust"],
	"ocean": ["ocean", "sea", "tide", "waves", "wave", "salt", "shore", "coast", "beach", "sand", "water", "drown", "swim", "deep", "drift", "river", "harbor", "blue", "horizon", "current"],
	"fire": ["fire", "flame", "burn", "burning", "spark", "sparks", "smoke", "ash", "ashes", "wild", "gold", "golden", "heat", "ember", "embers", "lightning", "electric", "wire", "fever", "bright", "sun"],
	"hope": ["hope", "morning", "dawn", "sunrise", "light", "bright", "new", "bloom", "spring", "grow", "heal", "healing", "open", "sky", "wings", "rise", "better", "tomorrow", "fresh", "clear", "awake", "free"],
	"winter": ["winter", "snow", "frost", "ice", "frozen", "cold", "coat", "shiver", "chill", "december", "january", "white", "pale", "breath", "wind", "pine", "grey"],
	"dream": ["dream", "dreams", "dreaming", "float", "floating", "velvet", "haze", "silver", "cosmic", "orbit", "cloud", "blur", "surreal", "weird", "mirror", "halo", "glow", "spell", "wonder"],
}

# Lexicon populated once on construction: word -> {v, c, st, pos, moods, weird}
var lexicon: Dictionary = {}
var _all_words: Array[String] = []


func _init() -> void:
	_build_lexicon()


func _add(w: String, vowel: String, coda: String, stress: String, pos: String, moods_str: String, is_vivid: bool = false) -> void:
	var m_arr: Array[String] = []
	for part in moods_str.split(","):
		var s: String = part.strip_edges()
		if not s.is_empty():
			m_arr.append(s)
	lexicon[w] = {
		"word": w,
		"v": vowel,
		"c": coda,
		"st": stress,
		"syl": stress.length(),
		"pos": pos,
		"moods": m_arr,
		"vivid": is_vivid,
	}
	_all_words.append(w)


func _build_lexicon() -> void:
	# ---- AE FAMILY (glass, pass, last, fast, half, past, ask, back, flash, ash...) ----
	_add("glass", "AE", "S", "1", "noun", "rain,night,city,quiet,heartbreak", true)
	_add("pass", "AE", "S", "1", "verb", "road,night,letting_go,city,memory", false)
	_add("last", "AE", "ST", "1", "verb", "letting_go,love,memory,night,quiet", false)
	_add("fast", "AE", "ST", "1", "adv", "road,city,night,letting_go,fire", false)
	_add("past", "AE", "ST", "1", "noun", "letting_go,memory,heartbreak,night,quiet", false)
	_add("half", "AE", "F", "1", "noun", "heartbreak,quiet,night,letting_go", false)
	_add("ask", "AE", "SK", "1", "verb", "quiet,heartbreak,letting_go,love", false)
	_add("mask", "AE", "SK", "1", "noun", "city,heartbreak,night,dream", true)
	_add("cast", "AE", "ST", "1", "verb", "night,dream,ocean,fire", true)
	_add("vast", "AE", "ST", "1", "adj", "ocean,night,dream,road,hope", true)
	_add("back", "AE", "K", "1", "adv", "memory,letting_go,road,heartbreak", false)
	_add("black", "AE", "K", "1", "adj", "night,rain,city,heartbreak,fire", true)
	_add("track", "AE", "K", "1", "noun", "road,memory,city,night", true)
	_add("crack", "AE", "K", "1", "noun", "heartbreak,city,quiet,rain", true)
	_add("flash", "AE", "SH", "1", "noun", "city,rain,fire,night,memory", true)
	_add("crash", "AE", "SH", "1", "verb", "ocean,heartbreak,fire,rain,city", true)
	_add("ash", "AE", "SH", "1", "noun", "fire,heartbreak,letting_go,winter", true)
	_add("laugh", "AE", "F", "1", "verb", "memory,love,hope,quiet", false)
	_add("path", "AE", "TH", "1", "noun", "road,hope,letting_go,quiet", false)
	_add("hand", "AE", "ND", "1", "noun", "love,letting_go,heartbreak,quiet", false)
	_add("sand", "AE", "ND", "1", "noun", "ocean,memory,letting_go,dream", true)
	_add("stand", "AE", "ND", "1", "verb", "hope,rain,heartbreak,road", false)
	_add("land", "AE", "ND", "1", "noun", "road,ocean,hope,dream", false)
	_add("map", "AE", "P", "1", "noun", "road,memory,city,letting_go", true)
	_add("photograph", "AE", "F", "101", "noun", "memory,heartbreak,letting_go,love", true)
	_add("aftermath", "AE", "TH", "101", "noun", "rain,fire,heartbreak,letting_go,quiet", true)

	# ---- EY FAMILY (rain, stay, fade, late, break, flame, haze, grey...) ----
	_add("rain", "EY", "N", "1", "noun", "rain,night,quiet,heartbreak,letting_go", true)
	_add("train", "EY", "N", "1", "noun", "road,city,night,letting_go,memory", true)
	_add("lane", "EY", "N", "1", "noun", "road,city,night,rain", true)
	_add("stain", "EY", "N", "1", "noun", "memory,heartbreak,rain,fire", true)
	_add("pain", "EY", "N", "1", "noun", "heartbreak,letting_go,rain", false)
	_add("pane", "EY", "N", "1", "noun", "rain,quiet,night,winter", true)
	_add("remain", "EY", "N", "01", "verb", "letting_go,memory,quiet,heartbreak", false)
	_add("stay", "EY", "NONE", "1", "verb", "love,letting_go,night,quiet,heartbreak", false)
	_add("away", "EY", "NONE", "01", "adv", "letting_go,road,ocean,heartbreak,night", false)
	_add("grey", "EY", "NONE", "1", "adj", "rain,winter,quiet,heartbreak,city", true)
	_add("day", "EY", "NONE", "1", "noun", "hope,memory,letting_go,love", false)
	_add("way", "EY", "NONE", "1", "noun", "road,letting_go,hope,city", false)
	_add("sway", "EY", "NONE", "1", "verb", "dream,ocean,night,love,quiet", true)
	_add("fade", "EY", "D", "1", "verb", "letting_go,memory,night,dream,heartbreak", true)
	_add("shade", "EY", "D", "1", "noun", "night,dream,quiet,memory", true)
	_add("made", "EY", "D", "1", "verb", "memory,love,heartbreak,hope", false)
	_add("late", "EY", "T", "1", "adj", "night,city,heartbreak,letting_go,road", false)
	_add("wait", "EY", "T", "1", "verb", "quiet,love,night,rain,hope", false)
	_add("weight", "EY", "T", "1", "noun", "heartbreak,quiet,letting_go,winter", true)
	_add("gate", "EY", "T", "1", "noun", "road,night,memory,city", true)
	_add("break", "EY", "K", "1", "verb", "heartbreak,ocean,fire,hope,rain", false)
	_add("wake", "EY", "K", "1", "verb", "hope,night,dream,ocean,quiet", false)
	_add("ache", "EY", "K", "1", "noun", "heartbreak,quiet,memory,rain", true)
	_add("lake", "EY", "K", "1", "noun", "ocean,quiet,winter,memory", true)
	_add("flame", "EY", "M", "1", "noun", "fire,love,night,heartbreak", true)
	_add("name", "EY", "M", "1", "noun", "memory,love,heartbreak,letting_go,quiet", false)
	_add("frame", "EY", "M", "1", "noun", "memory,quiet,rain,city", true)
	_add("same", "EY", "M", "1", "adj", "memory,heartbreak,letting_go", false)
	_add("trace", "EY", "S", "1", "noun", "memory,letting_go,rain,night,dream", true)
	_add("space", "EY", "S", "1", "noun", "quiet,letting_go,dream,night", false)
	_add("place", "EY", "S", "1", "noun", "road,memory,home,city,hope", false)
	_add("face", "EY", "S", "1", "noun", "love,memory,heartbreak,rain", false)
	_add("grace", "EY", "S", "1", "noun", "hope,quiet,letting_go,love", true)
	_add("haze", "EY", "Z", "1", "noun", "dream,city,night,fire,rain", true)
	_add("days", "EY", "Z", "1", "noun", "memory,letting_go,hope,love", false)
	_add("blaze", "EY", "Z", "1", "noun", "fire,city,night,hope", true)
	_add("wave", "EY", "V", "1", "noun", "ocean,letting_go,dream,hope", true)
	_add("save", "EY", "V", "1", "verb", "love,heartbreak,hope,memory", false)
	_add("safe", "EY", "F", "1", "adj", "love,quiet,hope,rain", false)
	_add("page", "EY", "J", "1", "noun", "memory,letting_go,quiet,hope", true)
	_add("pale", "EY", "L", "1", "adj", "winter,night,quiet,dream", true)
	_add("rail", "EY", "L", "1", "noun", "road,city,rain,ocean", true)

	# ---- AY FAMILY (night, light, quiet, mind, time, fire, sky, eyes, tide, wild...) ----
	_add("night", "AY", "T", "1", "noun", "night,city,rain,quiet,dream", false)
	_add("light", "AY", "T", "1", "noun", "hope,night,city,love,dream,fire", true)
	_add("bright", "AY", "T", "1", "adj", "hope,fire,city,night,love", true)
	_add("white", "AY", "T", "1", "adj", "winter,quiet,dream,night", true)
	_add("sight", "AY", "T", "1", "noun", "road,letting_go,memory,night", false)
	_add("flight", "AY", "T", "1", "noun", "letting_go,road,dream,hope", true)
	_add("tight", "AY", "T", "1", "adv", "love,heartbreak,quiet,winter", false)
	_add("midnight", "AY", "T", "11", "noun", "night,city,rain,quiet,dream", true)
	_add("streetlight", "AY", "T", "11", "noun", "night,city,rain,road", true)
	_add("headlight", "AY", "T", "11", "noun", "night,road,city,rain", true)
	_add("quiet", "AY", "T", "10", "adj", "quiet,night,rain,winter,letting_go", true)
	_add("mind", "AY", "ND", "1", "noun", "quiet,night,heartbreak,memory,letting_go", false)
	_add("find", "AY", "ND", "1", "verb", "hope,road,love,night", false)
	_add("blind", "AY", "ND", "1", "adj", "night,rain,heartbreak,city", true)
	_add("kind", "AY", "ND", "1", "adj", "love,quiet,hope,memory", false)
	_add("behind", "AY", "ND", "01", "adv", "letting_go,road,memory,heartbreak", false)
	_add("rewind", "AY", "ND", "01", "verb", "memory,heartbreak,night,dream", true)
	_add("time", "AY", "M", "1", "noun", "memory,letting_go,night,hope,love", false)
	_add("line", "AY", "N", "1", "noun", "road,city,memory,letting_go", false)
	_add("shine", "AY", "N", "1", "verb", "hope,night,rain,fire,love", true)
	_add("fine", "AY", "N", "1", "adj", "letting_go,heartbreak,quiet", false)
	_add("sign", "AY", "N", "1", "noun", "road,city,night,hope", true)
	_add("wine", "AY", "N", "1", "noun", "night,love,quiet,memory", true)
	_add("pine", "AY", "N", "1", "noun", "winter,quiet,road,memory", true)
	_add("fire", "AY", "R", "1", "noun", "fire,love,night,heartbreak,hope", true)
	_add("wire", "AY", "R", "1", "noun", "city,fire,night,rain", true)
	_add("higher", "AY", "R", "10", "adv", "hope,fire,dream,love", false)
	_add("sky", "AY", "NONE", "1", "noun", "hope,night,rain,ocean,dream", true)
	_add("high", "AY", "NONE", "1", "adj", "hope,city,dream,road", false)
	_add("sigh", "AY", "NONE", "1", "noun", "quiet,letting_go,heartbreak,rain", true)
	_add("dry", "AY", "NONE", "1", "adj", "rain,heartbreak,fire,letting_go", false)
	_add("try", "AY", "NONE", "1", "verb", "heartbreak,hope,love,letting_go", false)
	_add("goodbye", "AY", "NONE", "01", "noun", "letting_go,heartbreak,rain,road", false)
	_add("wild", "AY", "LD", "1", "adj", "fire,ocean,road,dream,love", true)
	_add("mile", "AY", "L", "1", "noun", "road,letting_go,night,city", false)
	_add("smile", "AY", "L", "1", "noun", "love,memory,hope,heartbreak", false)
	_add("while", "AY", "L", "1", "noun", "quiet,night,letting_go,memory", false)
	_add("eyes", "AY", "Z", "1", "noun", "love,night,heartbreak,dream,rain", false)
	_add("skies", "AY", "Z", "1", "noun", "rain,hope,night,ocean,dream", true)
	_add("lies", "AY", "Z", "1", "noun", "heartbreak,letting_go,night", false)
	_add("rise", "AY", "Z", "1", "verb", "hope,ocean,fire,dream", true)
	_add("tide", "AY", "D", "1", "noun", "ocean,letting_go,night,dream,memory", true)
	_add("side", "AY", "D", "1", "noun", "love,road,quiet,heartbreak", false)
	_add("wide", "AY", "D", "1", "adj", "road,ocean,hope,night", false)
	_add("hide", "AY", "D", "1", "verb", "night,quiet,heartbreak,rain", false)
	_add("ride", "AY", "D", "1", "noun", "road,night,city,love", false)
	_add("slide", "AY", "D", "1", "verb", "rain,road,letting_go,dream", true)
	_add("drive", "AY", "V", "1", "verb", "road,night,city,letting_go", false)
	_add("alive", "AY", "V", "01", "adj", "hope,fire,love,night,city", true)

	# ---- OW FAMILY (go, slow, glow, snow, alone, home, cold, hold, gold, ghost, road, smoke...) ----
	_add("go", "OW", "NONE", "1", "verb", "letting_go,road,night,heartbreak", false)
	_add("slow", "OW", "NONE", "1", "adv", "quiet,night,rain,love,letting_go,dream", false)
	_add("glow", "OW", "NONE", "1", "noun", "night,city,fire,dream,love,hope", true)
	_add("snow", "OW", "NONE", "1", "noun", "winter,quiet,night,memory", true)
	_add("low", "OW", "NONE", "1", "adv", "quiet,night,rain,heartbreak,city", false)
	_add("know", "OW", "NONE", "1", "verb", "heartbreak,love,letting_go,quiet", false)
	_add("flow", "OW", "NONE", "1", "verb", "ocean,rain,dream,quiet", true)
	_add("shadow", "OW", "NONE", "10", "noun", "night,quiet,heartbreak,memory,dream", true)
	_add("window", "OW", "NONE", "10", "noun", "rain,night,quiet,road,memory", true)
	_add("echo", "OW", "NONE", "10", "noun", "quiet,memory,heartbreak,letting_go,night", true)
	_add("radio", "OW", "NONE", "100", "noun", "road,night,city,memory,quiet", true)
	_add("alone", "OW", "N", "01", "adj", "quiet,night,heartbreak,rain,letting_go", false)
	_add("stone", "OW", "N", "1", "noun", "quiet,ocean,winter,heartbreak,memory", true)
	_add("bone", "OW", "N", "1", "noun", "winter,heartbreak,fire,quiet", true)
	_add("phone", "OW", "N", "1", "noun", "night,city,heartbreak,letting_go", false)
	_add("tone", "OW", "N", "1", "noun", "quiet,city,heartbreak,memory", true)
	_add("home", "OW", "M", "1", "noun", "love,road,quiet,hope,memory,rain", false)
	_add("roam", "OW", "M", "1", "verb", "road,night,dream,letting_go", true)
	_add("foam", "OW", "M", "1", "noun", "ocean,rain,dream,memory", true)
	_add("cold", "OW", "LD", "1", "adj", "winter,rain,heartbreak,night,quiet", false)
	_add("hold", "OW", "LD", "1", "verb", "love,letting_go,quiet,heartbreak", false)
	_add("gold", "OW", "LD", "1", "noun", "hope,fire,memory,love,city,dream", true)
	_add("old", "OW", "LD", "1", "adj", "memory,letting_go,road,quiet", false)
	_add("fold", "OW", "LD", "1", "verb", "quiet,letting_go,memory,winter", true)
	_add("ghost", "OW", "ST", "1", "noun", "memory,heartbreak,night,letting_go,dream", true)
	_add("close", "OW", "S", "1", "adj", "love,quiet,night,heartbreak", false)
	_add("coast", "OW", "ST", "1", "noun", "ocean,road,letting_go,hope,dream", true)
	_add("road", "OW", "D", "1", "noun", "road,letting_go,night,rain,hope", false)
	_add("smoke", "OW", "K", "1", "noun", "fire,night,city,letting_go,dream", true)
	_add("broke", "OW", "K", "1", "verb", "heartbreak,letting_go,city,rain", false)
	_add("spoke", "OW", "K", "1", "verb", "quiet,memory,heartbreak,love", false)
	_add("open", "OW", "N", "10", "adj", "hope,road,letting_go,love,ocean", false)
	_add("broken", "OW", "N", "10", "adj", "heartbreak,city,rain,memory", false)
	_add("frozen", "OW", "N", "10", "adj", "winter,heartbreak,quiet,night", true)
	_add("over", "OW", "R", "10", "adv", "letting_go,heartbreak,rain,memory", false)

	# ---- IY FAMILY (sleep, deep, keep, street, breathe, leave, free, sea, dream, gleam, neon...) ----
	_add("sleep", "IY", "P", "1", "noun", "night,quiet,dream,rain,heartbreak", false)
	_add("deep", "IY", "P", "1", "adj", "ocean,night,quiet,love,dream", false)
	_add("keep", "IY", "P", "1", "verb", "love,memory,letting_go,quiet", false)
	_add("sweep", "IY", "P", "1", "verb", "rain,ocean,night,city", true)
	_add("street", "IY", "T", "1", "noun", "city,night,rain,road,memory", false)
	_add("sweet", "IY", "T", "1", "adj", "love,memory,dream,hope", false)
	_add("beat", "IY", "T", "1", "noun", "city,love,night,fire", false)
	_add("heat", "IY", "T", "1", "noun", "fire,love,city,road", true)
	_add("concrete", "IY", "T", "01", "noun", "city,rain,night,road", true)
	_add("breathe", "IY", "TH", "1", "verb", "quiet,hope,letting_go,love,rain", false)
	_add("leave", "IY", "V", "1", "verb", "letting_go,road,heartbreak,night", false)
	_add("sleeve", "IY", "V", "1", "noun", "winter,rain,love,memory,quiet", true)
	_add("believe", "IY", "V", "01", "verb", "hope,love,dream,heartbreak", false)
	_add("grief", "IY", "F", "1", "noun", "heartbreak,quiet,rain,winter", true)
	_add("free", "IY", "NONE", "1", "adj", "letting_go,hope,road,ocean,dream", false)
	_add("sea", "IY", "NONE", "1", "noun", "ocean,letting_go,dream,quiet", true)
	_add("key", "IY", "NONE", "1", "noun", "quiet,memory,letting_go,home", true)
	_add("tree", "IY", "NONE", "1", "noun", "rain,winter,quiet,memory,hope", false)
	_add("dream", "IY", "M", "1", "noun", "dream,night,hope,love,quiet", true)
	_add("gleam", "IY", "M", "1", "noun", "rain,city,night,hope,ocean", true)
	_add("stream", "IY", "M", "1", "noun", "rain,ocean,quiet,dream", true)
	_add("green", "IY", "N", "1", "adj", "hope,rain,city,dream,memory", true)
	_add("screen", "IY", "N", "1", "noun", "night,city,heartbreak,quiet", true)
	_add("clean", "IY", "N", "1", "adj", "rain,letting_go,hope,quiet,winter", false)
	_add("between", "IY", "N", "01", "prep", "quiet,heartbreak,letting_go,dream", false)
	_add("feel", "IY", "L", "1", "verb", "love,heartbreak,quiet,hope", false)
	_add("real", "IY", "L", "1", "adj", "dream,love,heartbreak,hope", false)
	_add("wheel", "IY", "L", "1", "noun", "road,night,city,letting_go", true)
	_add("steel", "IY", "L", "1", "noun", "city,winter,rain,road", true)
	_add("heal", "IY", "L", "1", "verb", "hope,letting_go,heartbreak,quiet", false)

	# ---- AA / AO FAMILY (gone, dawn, song, long, fall, wall, dark, spark, heart, star, lost, door, storm...) ----
	_add("gone", "AO", "N", "1", "adj", "letting_go,heartbreak,night,memory,quiet", false)
	_add("dawn", "AO", "N", "1", "noun", "hope,night,quiet,road,rain", true)
	_add("drawn", "AO", "N", "1", "adj", "quiet,memory,dream,rain", true)
	_add("song", "AO", "NG", "1", "noun", "memory,love,quiet,night,hope", false)
	_add("long", "AO", "NG", "1", "adj", "road,night,memory,letting_go,quiet", false)
	_add("wrong", "AO", "NG", "1", "adj", "heartbreak,letting_go,night", false)
	_add("strong", "AO", "NG", "1", "adj", "hope,fire,ocean,love", false)
	_add("belong", "AO", "NG", "01", "verb", "love,hope,road,quiet,memory", false)
	_add("fall", "AO", "L", "1", "verb", "rain,heartbreak,winter,night,letting_go", false)
	_add("call", "AO", "L", "1", "verb", "night,heartbreak,love,quiet", false)
	_add("wall", "AO", "L", "1", "noun", "quiet,city,heartbreak,rain,memory", false)
	_add("hall", "AO", "L", "1", "noun", "quiet,memory,night,heartbreak", false)
	_add("small", "AO", "L", "1", "adj", "quiet,winter,heartbreak,hope", false)
	_add("dark", "AA", "RK", "1", "noun", "night,rain,quiet,heartbreak,city", true)
	_add("spark", "AA", "RK", "1", "noun", "fire,hope,love,night,city", true)
	_add("park", "AA", "RK", "1", "noun", "city,rain,memory,quiet", false)
	_add("mark", "AA", "RK", "1", "noun", "memory,heartbreak,fire,letting_go", true)
	_add("heart", "AA", "RT", "1", "noun", "love,heartbreak,fire,hope,quiet", false)
	_add("apart", "AA", "RT", "01", "adv", "heartbreak,letting_go,rain,night", false)
	_add("start", "AA", "RT", "1", "noun", "hope,road,love,letting_go", false)
	_add("star", "AA", "R", "1", "noun", "night,hope,dream,ocean,road", true)
	_add("far", "AA", "R", "1", "adv", "road,letting_go,ocean,night,dream", false)
	_add("car", "AA", "R", "1", "noun", "road,night,rain,city", false)
	_add("scar", "AA", "R", "1", "noun", "heartbreak,fire,memory,letting_go", true)
	_add("lost", "AO", "ST", "1", "adj", "heartbreak,night,rain,road,letting_go", false)
	_add("frost", "AO", "ST", "1", "noun", "winter,quiet,night,heartbreak", true)
	_add("cross", "AO", "S", "1", "verb", "road,city,letting_go,ocean", false)
	_add("soft", "AO", "FT", "1", "adj", "quiet,rain,love,snow,dream", true)
	_add("clock", "AA", "K", "1", "noun", "night,quiet,memory,letting_go", true)
	_add("block", "AA", "K", "1", "noun", "city,night,rain,road", false)
	_add("lock", "AA", "K", "1", "noun", "quiet,heartbreak,letting_go,city", true)
	_add("walk", "AO", "K", "1", "verb", "rain,city,quiet,road,letting_go", false)
	_add("talk", "AO", "K", "1", "verb", "night,quiet,love,heartbreak", false)
	_add("warm", "AO", "RM", "1", "adj", "love,fire,hope,quiet,rain", true)
	_add("storm", "AO", "RM", "1", "noun", "rain,ocean,fire,heartbreak", true)
	_add("door", "AO", "R", "1", "noun", "letting_go,quiet,memory,rain,hope", false)
	_add("floor", "AO", "R", "1", "noun", "quiet,night,heartbreak,rain", false)
	_add("shore", "AO", "R", "1", "noun", "ocean,letting_go,hope,memory,dream", true)
	_add("more", "AO", "R", "1", "adv", "heartbreak,letting_go,love,night", false)
	_add("pour", "AO", "R", "1", "verb", "rain,night,ocean,heartbreak", true)
	_add("torn", "AO", "RN", "1", "adj", "heartbreak,letting_go,rain,memory", true)
	_add("morning", "AO", "NG", "10", "noun", "hope,quiet,rain,love,letting_go", true)
	_add("neon", "AA", "N", "10", "noun", "city,night,rain,dream,fire", true)

	# ---- EH FAMILY (left, breath, step, edge, red, bed, end, bend, friend, bell, rest, heavy, weather...) ----
	_add("left", "EH", "FT", "1", "verb", "letting_go,heartbreak,quiet,memory", false)
	_add("breath", "EH", "TH", "1", "noun", "quiet,winter,love,night,letting_go", true)
	_add("step", "EH", "P", "1", "noun", "road,rain,city,hope,letting_go", false)
	_add("kept", "EH", "PT", "1", "verb", "memory,love,quiet,heartbreak", false)
	_add("edge", "EH", "J", "1", "noun", "night,ocean,city,heartbreak,dream", true)
	_add("ledge", "EH", "J", "1", "noun", "city,rain,night,quiet", true)
	_add("red", "EH", "D", "1", "adj", "city,fire,night,road,heartbreak", true)
	_add("bed", "EH", "D", "1", "noun", "night,quiet,heartbreak,love,rain", false)
	_add("said", "EH", "D", "1", "verb", "heartbreak,memory,letting_go,quiet", false)
	_add("thread", "EH", "D", "1", "noun", "memory,heartbreak,dream,quiet", true)
	_add("head", "EH", "D", "1", "noun", "night,quiet,heartbreak,dream", false)
	_add("end", "EH", "ND", "1", "noun", "letting_go,road,night,heartbreak", false)
	_add("bend", "EH", "ND", "1", "verb", "road,rain,hope,letting_go", true)
	_add("mend", "EH", "ND", "1", "verb", "hope,heartbreak,love,quiet", true)
	_add("friend", "EH", "ND", "1", "noun", "memory,love,quiet,hope", false)
	_add("pretend", "EH", "ND", "01", "verb", "heartbreak,letting_go,night,dream", false)
	_add("again", "EH", "N", "01", "adv", "memory,hope,rain,heartbreak,letting_go", false)
	_add("bell", "EH", "L", "1", "noun", "quiet,winter,city,memory", true)
	_add("fell", "EH", "L", "1", "verb", "rain,heartbreak,night,winter", false)
	_add("tell", "EH", "L", "1", "verb", "quiet,heartbreak,love,night", false)
	_add("shell", "EH", "L", "1", "noun", "ocean,quiet,heartbreak,memory", true)
	_add("spell", "EH", "L", "1", "noun", "dream,night,love,fire", true)
	_add("melt", "EH", "LT", "1", "verb", "winter,rain,fire,love,dream", true)
	_add("felt", "EH", "LT", "1", "verb", "memory,heartbreak,love,quiet", false)
	_add("rest", "EH", "ST", "1", "noun", "quiet,night,letting_go,hope,rain", false)
	_add("chest", "EH", "ST", "1", "noun", "heartbreak,love,quiet,fire", true)
	_add("west", "EH", "ST", "1", "noun", "road,ocean,hope,letting_go", true)
	_add("less", "EH", "S", "1", "adv", "letting_go,quiet,heartbreak", false)
	_add("guess", "EH", "S", "1", "verb", "quiet,heartbreak,letting_go,night", false)
	_add("heavy", "EH", "NONE", "10", "adj", "rain,heartbreak,quiet,night", true)
	_add("steady", "EH", "NONE", "10", "adj", "hope,rain,love,road,quiet", false)
	_add("empty", "EH", "NONE", "10", "adj", "quiet,heartbreak,night,city,letting_go", true)
	_add("weather", "EH", "R", "10", "noun", "rain,winter,letting_go,road,ocean", true)
	_add("letter", "EH", "R", "10", "noun", "memory,heartbreak,letting_go,quiet", true)
	_add("better", "EH", "R", "10", "adj", "hope,letting_go,heartbreak,love", false)
	_add("forever", "EH", "R", "010", "adv", "love,memory,letting_go,dream", false)
	_add("never", "EH", "R", "10", "adv", "heartbreak,letting_go,memory,night", false)
	_add("air", "EH", "R", "1", "noun", "quiet,rain,winter,hope,night,fire", false)
	_add("there", "EH", "R", "1", "adv", "memory,letting_go,quiet,road", false)
	_add("care", "EH", "R", "1", "verb", "love,heartbreak,letting_go", false)
	_add("bare", "EH", "R", "1", "adj", "winter,quiet,heartbreak,rain", true)

	# ---- IH FAMILY (still, wind, skin, drift, mist, bridge, silver, river, winter, ring...) ----
	_add("still", "IH", "L", "1", "adj", "quiet,night,rain,winter,ocean,letting_go", true)
	_add("hill", "IH", "L", "1", "noun", "road,city,night,hope,memory", false)
	_add("spill", "IH", "L", "1", "verb", "rain,night,city,fire,heartbreak", true)
	_add("chill", "IH", "L", "1", "noun", "winter,rain,night,quiet", true)
	_add("wind", "IH", "ND", "1", "noun", "rain,winter,ocean,road,letting_go,quiet", true)
	_add("skin", "IH", "N", "1", "noun", "love,rain,winter,fire,heartbreak", true)
	_add("thin", "IH", "N", "1", "adj", "winter,quiet,heartbreak,dream", true)
	_add("spin", "IH", "N", "1", "verb", "dream,city,night,road", true)
	_add("begin", "IH", "N", "01", "verb", "hope,letting_go,love,road", false)
	_add("dim", "IH", "M", "1", "adj", "night,quiet,city,rain,memory", true)
	_add("swim", "IH", "M", "1", "verb", "ocean,dream,night,rain", true)
	_add("hymn", "IH", "M", "1", "noun", "quiet,rain,night,hope,memory", true)
	_add("drift", "IH", "FT", "1", "verb", "letting_go,ocean,dream,night,rain,quiet", true)
	_add("shift", "IH", "FT", "1", "verb", "letting_go,night,dream,city", true)
	_add("lift", "IH", "FT", "1", "verb", "hope,rain,letting_go,dream", false)
	_add("cliff", "IH", "F", "1", "noun", "ocean,road,night,heartbreak", true)
	_add("slip", "IH", "P", "1", "verb", "letting_go,rain,night,quiet", true)
	_add("drip", "IH", "P", "1", "verb", "rain,quiet,night,city", true)
	_add("mist", "IH", "ST", "1", "noun", "rain,ocean,winter,dream,quiet", true)
	_add("wrist", "IH", "ST", "1", "noun", "love,heartbreak,quiet,memory", true)
	_add("kiss", "IH", "S", "1", "noun", "love,memory,rain,night", false)
	_add("miss", "IH", "S", "1", "verb", "heartbreak,memory,letting_go,night", false)
	_add("wish", "IH", "SH", "1", "noun", "hope,dream,night,love", false)
	_add("bridge", "IH", "J", "1", "noun", "city,road,rain,night,ocean", true)
	_add("silver", "IH", "R", "10", "adj", "rain,night,dream,ocean,winter", true)
	_add("river", "IH", "R", "10", "noun", "ocean,rain,road,letting_go,memory", true)
	_add("shiver", "IH", "R", "10", "verb", "winter,rain,heartbreak,night", true)
	_add("winter", "IH", "R", "10", "noun", "winter,quiet,heartbreak,memory", true)
	_add("whisper", "IH", "R", "10", "noun", "quiet,night,love,rain,dream", true)
	_add("flicker", "IH", "R", "10", "verb", "night,city,fire,rain,memory", true)
	_add("mirror", "IH", "R", "10", "noun", "dream,quiet,heartbreak,memory,rain", true)
	_add("linger", "IH", "R", "10", "verb", "memory,letting_go,quiet,night,love", true)
	_add("ring", "IH", "NG", "1", "verb", "quiet,city,memory,night", false)
	_add("sing", "IH", "NG", "1", "verb", "hope,love,quiet,rain,night", false)
	_add("wing", "IH", "NG", "1", "noun", "hope,dream,letting_go", true)
	_add("spring", "IH", "NG", "1", "noun", "hope,rain,love,memory", true)
	_add("clear", "IH", "R", "1", "adj", "hope,rain,ocean,quiet,letting_go", false)
	_add("near", "IH", "R", "1", "adv", "love,quiet,night,ocean", false)
	_add("here", "IH", "R", "1", "adv", "quiet,love,heartbreak,night", false)
	_add("disappear", "IH", "R", "001", "verb", "letting_go,night,rain,dream,heartbreak", true)

	# ---- AH / ER FAMILY (sun, run, done, dust, rust, hush, touch, love, hum, burn, turn, blur, world...) ----
	_add("sun", "AH", "N", "1", "noun", "hope,fire,road,ocean,love", true)
	_add("run", "AH", "N", "1", "verb", "road,city,fire,letting_go", false)
	_add("done", "AH", "N", "1", "adj", "letting_go,heartbreak,quiet", false)
	_add("one", "AH", "N", "1", "noun", "love,heartbreak,night,quiet", false)
	_add("begun", "AH", "N", "01", "verb", "hope,road,love,rain", false)
	_add("dust", "AH", "ST", "1", "noun", "memory,road,letting_go,quiet,fire", true)
	_add("rust", "AH", "ST", "1", "noun", "memory,city,rain,heartbreak,road", true)
	_add("trust", "AH", "ST", "1", "noun", "love,heartbreak,hope,letting_go", false)
	_add("hush", "AH", "SH", "1", "noun", "quiet,night,rain,winter,love", true)
	_add("rush", "AH", "SH", "1", "noun", "city,road,fire,ocean,love", true)
	_add("crush", "AH", "SH", "1", "verb", "heartbreak,love,fire,city", true)
	_add("touch", "AH", "CH", "1", "noun", "love,heartbreak,quiet,memory", false)
	_add("enough", "AH", "F", "01", "adv", "letting_go,heartbreak,quiet,hope", false)
	_add("love", "AH", "V", "1", "noun", "love,heartbreak,memory,hope", false)
	_add("above", "AH", "V", "01", "adv", "night,hope,rain,dream,ocean", false)
	_add("flood", "AH", "D", "1", "noun", "rain,ocean,heartbreak,memory", true)
	_add("blood", "AH", "D", "1", "noun", "fire,heartbreak,love,night", true)
	_add("hum", "AH", "M", "1", "noun", "quiet,night,city,road,rain", true)
	_add("numb", "AH", "M", "1", "adj", "heartbreak,winter,night,quiet", true)
	_add("come", "AH", "M", "1", "verb", "hope,rain,night,love", false)
	_add("drum", "AH", "M", "1", "noun", "rain,city,fire,night", true)
	_add("summer", "AH", "R", "10", "noun", "memory,love,hope,road,ocean", true)
	_add("thunder", "AH", "R", "10", "noun", "rain,fire,night,ocean", true)
	_add("under", "AH", "R", "10", "adv", "rain,ocean,night,quiet", false)
	_add("wonder", "AH", "R", "10", "verb", "dream,night,quiet,hope,memory", true)
	_add("burn", "ER", "RN", "1", "verb", "fire,heartbreak,night,city,love", true)
	_add("turn", "ER", "RN", "1", "verb", "road,letting_go,memory,hope", false)
	_add("learn", "ER", "RN", "1", "verb", "letting_go,hope,heartbreak,quiet", false)
	_add("return", "ER", "RN", "01", "verb", "memory,road,letting_go,hope", false)
	_add("hurt", "ER", "RT", "1", "verb", "heartbreak,letting_go,rain", false)
	_add("earth", "ER", "TH", "1", "noun", "rain,hope,quiet,ocean,road", true)
	_add("blur", "ER", "R", "1", "verb", "rain,night,city,road,dream,memory", true)
	_add("stir", "ER", "R", "1", "verb", "quiet,night,ocean,fire,dream", true)
	_add("word", "ER", "RD", "1", "noun", "quiet,heartbreak,love,memory,letting_go", false)
	_add("heard", "ER", "RD", "1", "verb", "quiet,memory,night,rain", false)
	_add("world", "ER", "LD", "1", "noun", "hope,night,city,road,dream,quiet", false)

	# ---- UW FAMILY (blue, true, through, moon, room, bloom, cool, loose, roof, move, bruise...) ----
	_add("blue", "UW", "NONE", "1", "adj", "rain,ocean,night,heartbreak,dream,quiet", true)
	_add("true", "UW", "NONE", "1", "adj", "love,hope,memory,quiet", false)
	_add("through", "UW", "NONE", "1", "adv", "letting_go,rain,night,road,hope", false)
	_add("new", "UW", "NONE", "1", "adj", "hope,letting_go,road,love", false)
	_add("knew", "UW", "NONE", "1", "verb", "memory,heartbreak,love,letting_go", false)
	_add("view", "UW", "NONE", "1", "noun", "road,city,ocean,hope,night", false)
	_add("moon", "UW", "N", "1", "noun", "night,ocean,dream,quiet,love", true)
	_add("room", "UW", "M", "1", "noun", "quiet,night,heartbreak,rain,memory", false)
	_add("tune", "UW", "N", "1", "noun", "quiet,memory,night,city,love", true)
	_add("bloom", "UW", "M", "1", "verb", "hope,fire,love,dream,rain", true)
	_add("gloom", "UW", "M", "1", "noun", "rain,night,winter,heartbreak", true)
	_add("soon", "UW", "N", "1", "adv", "hope,letting_go,night,road", false)
	_add("cool", "UW", "L", "1", "adj", "rain,night,ocean,winter,quiet", false)
	_add("pool", "UW", "L", "1", "noun", "rain,ocean,night,city,dream", true)
	_add("loose", "UW", "S", "1", "adj", "letting_go,road,dream,ocean,fire", true)
	_add("truth", "UW", "TH", "1", "noun", "heartbreak,hope,quiet,letting_go", false)
	_add("youth", "UW", "TH", "1", "noun", "memory,road,dream,hope", true)
	_add("roof", "UW", "F", "1", "noun", "rain,city,night,quiet", true)
	_add("move", "UW", "V", "1", "verb", "letting_go,road,city,ocean", false)
	_add("bruise", "UW", "Z", "1", "noun", "heartbreak,fire,rain,city", true)
	_add("lose", "UW", "Z", "1", "verb", "heartbreak,letting_go,night", false)
	_add("smooth", "UW", "TH", "1", "adj", "ocean,quiet,road,dream", false)

	# ---- AW FAMILY (down, town, drown, sound, ground, found, round, cloud, loud, out, doubt, house, now...) ----
	_add("down", "AW", "N", "1", "adv", "rain,night,heartbreak,letting_go,road", false)
	_add("town", "AW", "N", "1", "noun", "road,city,memory,night,rain", false)
	_add("drown", "AW", "N", "1", "verb", "ocean,rain,heartbreak,night", true)
	_add("crown", "AW", "N", "1", "noun", "fire,dream,city,hope", true)
	_add("sound", "AW", "ND", "1", "noun", "quiet,rain,night,city,ocean,memory", true)
	_add("ground", "AW", "ND", "1", "noun", "rain,road,hope,winter,quiet", false)
	_add("found", "AW", "ND", "1", "verb", "hope,love,memory,road", false)
	_add("around", "AW", "ND", "01", "adv", "city,night,road,dream,quiet", false)
	_add("cloud", "AW", "D", "1", "noun", "rain,dream,hope,ocean,night", true)
	_add("loud", "AW", "D", "1", "adj", "city,quiet,fire,rain,heartbreak", false)
	_add("crowd", "AW", "D", "1", "noun", "city,night,heartbreak,letting_go", false)
	_add("out", "AW", "T", "1", "adv", "letting_go,fire,night,road,city", false)
	_add("doubt", "AW", "T", "1", "noun", "heartbreak,quiet,night,letting_go", false)
	_add("south", "AW", "TH", "1", "noun", "road,ocean,hope,letting_go", true)
	_add("house", "AW", "S", "1", "noun", "quiet,memory,rain,heartbreak", false)
	_add("now", "AW", "NONE", "1", "adv", "letting_go,hope,love,night,quiet", false)

	# ---- OY FAMILY (voice, noise, choice, coin, void...) ----
	_add("voice", "OY", "S", "1", "noun", "quiet,memory,love,heartbreak,night", true)
	_add("noise", "OY", "Z", "1", "noun", "city,quiet,rain,night,letting_go", true)
	_add("choice", "OY", "S", "1", "noun", "letting_go,heartbreak,road,hope", false)
	_add("void", "OY", "D", "1", "noun", "night,quiet,heartbreak,dream", true)
	_add("coin", "OY", "N", "1", "noun", "city,memory,road,dream", true)


# =============================================================================
# MOOD TRAY INTERPRETATION
# =============================================================================
func infer_mood_weights(tray_items: Array[String], nudge: String = "") -> Dictionary:
	## Converts user's freeform Mood Tray chips (e.g. ["late night", "rain", "quiet", "letting go"])
	## into normalized semantic weights across all 14 mood domains.
	var weights: Dictionary = {}
	for raw_item in tray_items:
		var item: String = raw_item.strip_edges().to_lower()
		if item.is_empty():
			continue
		var tokens: PackedStringArray = item.split(" ", false)
		for mood_id in MOOD_KEYWORDS.keys():
			var kws: Array = MOOD_KEYWORDS[mood_id]
			for kw in kws:
				var kw_s: String = String(kw)
				if item == kw_s:
					weights[mood_id] = float(weights.get(mood_id, 0.0)) + 2.4
				elif item.find(kw_s) >= 0 or kw_s.find(item) >= 0:
					weights[mood_id] = float(weights.get(mood_id, 0.0)) + 1.35
				else:
					for tok in tokens:
						if tok == kw_s:
							weights[mood_id] = float(weights.get(mood_id, 0.0)) + 1.5
		# Also inherit mood tags directly if the chip word itself is in our lexicon!
		if lexicon.has(item):
			for m in lexicon[item]["moods"]:
				weights[m] = float(weights.get(m, 0.0)) + 1.2

	# Apply gentle nudge boosts
	match nudge:
		"sadder":
			weights["heartbreak"] = float(weights.get("heartbreak", 0.0)) + 2.6
			weights["quiet"] = float(weights.get("quiet", 0.0)) + 1.4
			weights["rain"] = float(weights.get("rain", 0.0)) + 1.1
			weights["letting_go"] = float(weights.get("letting_go", 0.0)) + 1.3
		"vivid":
			weights["city"] = float(weights.get("city", 0.0)) + 1.1
			weights["fire"] = float(weights.get("fire", 0.0)) + 1.0
			weights["ocean"] = float(weights.get("ocean", 0.0)) + 0.9
		"weirder":
			weights["dream"] = float(weights.get("dream", 0.0)) + 2.6
			weights["night"] = float(weights.get("night", 0.0)) + 1.0

	if weights.is_empty():
		weights["night"] = 1.0
		weights["quiet"] = 1.0
		weights["memory"] = 0.8
	return weights


func get_top_moods(weights: Dictionary, count: int = 3) -> Array[String]:
	var pairs: Array = []
	for k in weights.keys():
		pairs.append({"m": String(k), "w": float(weights[k])})
	pairs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["w"]) > float(b["w"]))
	var out: Array[String] = []
	for i in range(mini(count, pairs.size())):
		out.append(String(pairs[i]["m"]))
	return out


# =============================================================================
# WORD PHONETICS, SYLLABLES & STRESS ESTIMATION (CURATED + ALGORITHMIC FALLBACK)
# =============================================================================
func clean_word(raw: String) -> String:
	var s: String = raw.strip_edges().to_lower()
	var out := ""
	for i in range(s.length()):
		var ch: String = s.substr(i, 1)
		if (ch >= "a" and ch <= "z") or ch == "'":
			out += ch
	return out.strip_edges().trim_prefix("'").trim_suffix("'")


func extract_last_word(line: String) -> String:
	var parts: PackedStringArray = line.strip_edges().split(" ", false)
	for i in range(parts.size() - 1, -1, -1):
		var cw: String = clean_word(parts[i])
		if not cw.is_empty():
			return cw
	return ""


func analyze_word(raw_word: String) -> Dictionary:
	var w: String = clean_word(raw_word)
	if w.is_empty():
		return {"word": "", "v": "AH", "c": "", "st": "0", "syl": 0, "pos": "noun", "moods": [], "vivid": false}
	if lexicon.has(w):
		return lexicon[w]

	# Check simple plural / past / -ing stems against curated lexicon for high accuracy!
	if w.ends_with("s") and w.length() > 3 and lexicon.has(w.substr(0, w.length() - 1)):
		var base: Dictionary = lexicon[w.substr(0, w.length() - 1)].duplicate(true)
		base["word"] = w
		if base["c"] == "NONE" or base["c"] == "":
			base["c"] = "Z"
		elif not String(base["c"]).ends_with("S") and not String(base["c"]).ends_with("Z"):
			base["c"] = "S" if String(base["c"]) in ["T", "P", "K", "F"] else "Z"
		return base
	if w.ends_with("ing") and w.length() > 5:
		var stem: String = w.substr(0, w.length() - 3)
		var base_ing: Dictionary = {}
		if lexicon.has(stem):
			base_ing = lexicon[stem]
		elif lexicon.has(stem + "e"):
			base_ing = lexicon[stem + "e"]
		if not base_ing.is_empty():
			var d_ing: Dictionary = base_ing.duplicate(true)
			d_ing["word"] = w
			d_ing["st"] = String(base_ing["st"]) + "0"
			d_ing["syl"] = String(d_ing["st"]).length()
			d_ing["v"] = "IH"
			d_ing["c"] = "NG"
			d_ing["pos"] = "verb"
			return d_ing

	# Algorithmic English phoneme + syllable + stress estimator for ANY custom word!
	var syl: int = estimate_syllables(w)
	var st: String = _estimate_stress(w, syl)
	var vc: Dictionary = _estimate_vowel_and_coda(w)
	var pos_guess: String = "noun"
	if w.ends_with("ing") or w.ends_with("ed"):
		pos_guess = "verb"
	elif w.ends_with("ly"):
		pos_guess = "adv"
	elif w.ends_with("ful") or w.ends_with("less") or w.ends_with("ous") or w.ends_with("y"):
		pos_guess = "adj"
	return {
		"word": w,
		"v": vc["v"],
		"c": vc["c"],
		"st": st,
		"syl": syl,
		"pos": pos_guess,
		"moods": [],
		"vivid": false,
	}


func estimate_syllables(w: String) -> int:
	if w.is_empty():
		return 0
	if lexicon.has(w):
		return int(lexicon[w]["syl"])
	if w.length() <= 3:
		return 1

	var s: String = w.replace("'", "")
	# Count vowel clusters
	var vowels := "aeiouy"
	var count: int = 0
	var prev_v: bool = false
	for i in range(s.length()):
		var is_v: bool = vowels.find(s.substr(i, 1)) >= 0
		if is_v and not prev_v:
			count += 1
		prev_v = is_v

	# Adjust silent trailing -e (except -le after consonant like "little", "candle")
	if s.ends_with("e") and not s.ends_with("le") and not s.ends_with("ye") and count > 1:
		count -= 1
	elif s.ends_with("le") and s.length() >= 3 and vowels.find(s.substr(s.length() - 3, 1)) >= 0 and count > 1:
		count -= 1
	# Adjust silent -ed (unless after t/d like "faded", "wanted")
	if s.ends_with("ed") and s.length() >= 4:
		var pre: String = s.substr(s.length() - 3, 1)
		if pre != "t" and pre != "d" and count > 1:
			count -= 1
	# Diphthongs that add a beat (e.g. "quiet", "poet", "neon", "radio")
	for hi in ["ia", "io", "eo", "ua", "ui"]:
		if s.find(hi) >= 0 and not s.ends_with("tion") and not s.ends_with("sion"):
			count += 1
			break
	return maxi(1, count)


func _estimate_stress(w: String, syl: int) -> String:
	if FUNCTION_WORDS.has(w):
		return "0".repeat(maxi(1, syl))
	if syl <= 1:
		return "1"
	if syl == 2:
		# Prefixes like a-, be-, re-, de-, un-, for-, pre- usually push stress to syllable 2 ("01")
		for pref in ["a", "be", "re", "de", "un", "in", "en", "ex", "for", "pre", "pro", "dis", "con", "com", "to", "al"]:
			if w.begins_with(pref) and w.length() >= pref.length() + 3:
				return "01"
		return "10"
	if syl == 3:
		if w.ends_with("tion") or w.ends_with("sion") or w.ends_with("ic") or w.begins_with("re") or w.begins_with("for"):
			return "010"
		return "100"
	var out := ""
	for i in range(syl):
		out += "1" if (i % 2 == 0) else "0"
	return out


func _estimate_vowel_and_coda(w: String) -> Dictionary:
	var s: String = w.replace("'", "")
	if s.length() <= 1:
		return {"v": "AH", "c": "NONE"}
	var has_silent_e: bool = s.ends_with("e") and s.length() >= 3 and not s.ends_with("ee") and not s.ends_with("ye")
	var core: String = s.substr(0, s.length() - 1) if has_silent_e else s

	var vowels := "aeiouy"
	var v_end: int = -1
	for i in range(core.length() - 1, -1, -1):
		if vowels.find(core.substr(i, 1)) >= 0:
			v_end = i
			break
	if v_end < 0:
		return {"v": "AH", "c": "NONE"}
	var v_start: int = v_end
	while v_start > 0 and vowels.find(core.substr(v_start - 1, 1)) >= 0:
		v_start -= 1

	var v_str: String = core.substr(v_start, v_end - v_start + 1)
	var c_str: String = core.substr(v_end + 1).to_upper()
	if c_str.is_empty():
		c_str = "NONE"
	elif c_str.ends_with("SS"):
		c_str = "S"
	elif c_str.ends_with("LL"):
		c_str = "L"
	elif c_str.ends_with("CK"):
		c_str = "K"
	elif c_str.ends_with("GH") or c_str.ends_with("GHT"):
		c_str = "T" if c_str.ends_with("T") else "NONE"
	elif c_str.length() > 2:
		c_str = c_str.substr(c_str.length() - 2)

	var v_code: String = "AH"
	match v_str:
		"ai", "ay", "ei", "ey": v_code = "EY"
		"ee", "ea", "ie": v_code = "IY"
		"oo", "ew", "ue", "ou": v_code = "AW" if v_str == "ou" and c_str in ["N", "ND", "T", "S", "D", "TH"] else "UW"
		"oa", "ow": v_code = "AW" if v_str == "ow" and c_str in ["N", "NONE"] and s.ends_with("own") else "OW"
		"oi", "oy": v_code = "OY"
		"au", "aw": v_code = "AO"
		"igh", "y": v_code = "AY" if (s.length() <= 4 or v_str == "igh") else "IY"
		"a":
			if has_silent_e: v_code = "EY"
			elif c_str.begins_with("R"): v_code = "AA"
			elif c_str in ["L", "LL", "LT", "LK"]: v_code = "AO"
			else: v_code = "AE"
		"e":
			if has_silent_e: v_code = "IY"
			elif c_str.begins_with("R"): v_code = "ER"
			else: v_code = "EH"
		"i":
			if has_silent_e or c_str in ["ND", "LD", "GHT"]: v_code = "AY"
			elif c_str.begins_with("R"): v_code = "ER"
			else: v_code = "IH"
		"o":
			if has_silent_e or c_str in ["LD", "ST"]: v_code = "OW"
			elif c_str.begins_with("R") or c_str in ["NG", "SS", "FT"]: v_code = "AO"
			else: v_code = "AA"
		"u":
			if has_silent_e: v_code = "UW"
			elif c_str.begins_with("R"): v_code = "ER"
			else: v_code = "AH"
	return {"v": v_code, "c": c_str}


# =============================================================================
# STEP A: CONTEXT-AWARE RHYME ANCHOR PICKER (EXACT + MUSICAL SLANT + MOOD WEIGHTED)
# =============================================================================
func evaluate_rhyme_pair(word_a: String, word_b: String) -> Dictionary:
	var a: Dictionary = analyze_word(word_a)
	var b: Dictionary = analyze_word(word_b)
	var wa: String = String(a["word"])
	var wb: String = String(b["word"])
	if wa.is_empty() or wb.is_empty() or wa == wb:
		return {"kind": "none", "score": 0.0}

	var va: String = String(a["v"])
	var vb: String = String(b["v"])
	var ca: String = String(a["c"])
	var cb: String = String(b["c"])
	if ca == "NONE": ca = ""
	if cb == "NONE": cb = ""

	# Avoid identical compound/prefix rhymes like "night" / "midnight" being scored as cheap exact unless needed
	var same_suffix: bool = (wa.length() >= 4 and wb.ends_with(wa)) or (wb.length() >= 4 and wa.ends_with(wb))

	if va == vb and ca == cb:
		return {"kind": "exact", "score": 0.72 if same_suffix else 1.0}

	var fa: String = String(CODA_FAMILY.get(ca, "stop_vless"))
	var fb: String = String(CODA_FAMILY.get(cb, "stop_vless"))

	# Rich Assonance Slant Rhyme (same stressed vowel + compatible coda family — e.g. glass <-> past/last/fast/half/ask!)
	if va == vb:
		var compat: Array = SLANT_CODA_COMPAT.get(fa, [])
		if compat.has(fb):
			# Extra boost when coda shares a phoneme letter (e.g. S <-> ST/SK!)
			var shared_bonus: float = 0.12 if (not ca.is_empty() and not cb.is_empty() and (ca.find(cb.substr(0, 1)) >= 0 or cb.find(ca.substr(0, 1)) >= 0)) else 0.0
			return {"kind": "slant", "score": 0.80 + shared_bonus}
		return {"kind": "slant", "score": 0.62}

	# Family Consonance Slant Rhyme (near vowel + identical coda — e.g. rain <-> thin/gone, cold <-> world)
	var near_v: Array = NEAR_VOWELS.get(va, [])
	if near_v.has(vb) and ca == cb and not ca.is_empty():
		return {"kind": "slant", "score": 0.58}

	return {"kind": "none", "score": 0.0}


func get_rhyme_anchors(
	target_word: String,
	tray_items: Array[String],
	rhyme_scheme: String = "AABB",
	used_end_words: Array[String] = [],
	nudge: String = "",
	limit: int = 6,
	shuffle_offset: int = 0
) -> Array[Dictionary]:
	## Returns 6 context-aware, story-relevant exact & slant rhyme anchors weighted by the Mood Tray!
	var mood_w: Dictionary = infer_mood_weights(tray_items, nudge)
	var target_clean: String = clean_word(target_word)
	var used_map: Dictionary = {}
	for uw in used_end_words:
		used_map[clean_word(uw)] = true
	if not target_clean.is_empty():
		used_map[target_clean] = true

	var candidates: Array[Dictionary] = []
	for w in _all_words:
		if used_map.has(w):
			continue
		var entry: Dictionary = lexicon[w]
		var r_info: Dictionary = evaluate_rhyme_pair(target_clean, w) if not target_clean.is_empty() else {"kind": "fresh", "score": 0.75}
		var r_score: float = float(r_info["score"])
		if not target_clean.is_empty() and r_score < 0.52:
			continue

		# Compute Mood Tray semantic relevance
		var mood_score: float = 0.0
		var matched_mood: String = ""
		var best_mw: float = 0.0
		for m in entry["moods"]:
			var mw: float = float(mood_w.get(m, 0.0))
			if mw > 0.0:
				mood_score += mw
				if mw > best_mw:
					best_mw = mw
					matched_mood = String(m)
		# Direct boost if this word (or its root) appears in the user's Mood Tray!
		for chip in tray_items:
			if chip.to_lower().find(w) >= 0:
				mood_score += 2.2

		# Balance exact vs slant based on selected Rhyme Pattern
		var rhyme_weight: float = r_score * 2.2
		if rhyme_scheme == "SLANT" and String(r_info["kind"]) == "slant":
			rhyme_weight += 0.55
		elif (rhyme_scheme == "AABB" or rhyme_scheme == "ABAB") and String(r_info["kind"]) == "exact":
			rhyme_weight += 0.35

		var vivid_bonus: float = 0.45 if (nudge == "vivid" or nudge == "weirder") and bool(entry["vivid"]) else (0.15 if bool(entry["vivid"]) else 0.0)
		var short_bonus: float = 0.45 if nudge == "shorter" and int(entry["syl"]) == 1 else 0.0
		var total: float = rhyme_weight + minf(mood_score, 4.5) * 0.62 + vivid_bonus + short_bonus

		candidates.append({
			"word": w,
			"kind": String(r_info["kind"]),
			"score": total,
			"syl": int(entry["syl"]),
			"dots": stress_to_dots(String(entry["st"])),
			"pos": String(entry["pos"]),
			"mood_hint": matched_mood.replace("_", " "),
		})

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))

	# Ensure a rich mix of exact + slant rhymes when available, with shuffle support for "More Rhymes"
	var pool_size: int = mini(candidates.size(), maxi(limit * 3, 18))
	var selected: Array[Dictionary] = []
	if pool_size == 0:
		return selected
	var start_i: int = (shuffle_offset * 3) % maxi(1, pool_size)
	for step in range(pool_size):
		if selected.size() >= limit:
			break
		var idx: int = (start_i + step) % pool_size
		selected.append(candidates[idx])
	return selected


func get_fresh_mood_anchors(
	tray_items: Array[String],
	used_end_words: Array[String] = [],
	nudge: String = "",
	limit: int = 6,
	shuffle_offset: int = 0
) -> Array[Dictionary]:
	## When starting a new rhyme group (e.g. Line 1 or Line 3 of AABB), suggests 6 resonant
	## mood-aligned end-words with diverse vowels so each stanza opens cleanly!
	var mood_w: Dictionary = infer_mood_weights(tray_items, nudge)
	var used_map: Dictionary = {}
	for uw in used_end_words:
		used_map[clean_word(uw)] = true

	var scored: Array[Dictionary] = []
	for w in _all_words:
		if used_map.has(w):
			continue
		var entry: Dictionary = lexicon[w]
		var m_sc: float = 0.0
		var best_m: String = ""
		var best_mw: float = 0.0
		for m in entry["moods"]:
			var mw: float = float(mood_w.get(m, 0.0))
			if mw > 0.0:
				m_sc += mw
				if mw > best_mw:
					best_mw = mw
					best_m = String(m)
		for chip in tray_items:
			if chip.to_lower().find(w) >= 0:
				m_sc += 2.6
		if bool(entry["vivid"]):
			m_sc += 0.55
		if int(entry["syl"]) <= 2:
			m_sc += 0.30
		scored.append({
			"word": w,
			"kind": "spark",
			"score": m_sc,
			"v": String(entry["v"]),
			"syl": int(entry["syl"]),
			"dots": stress_to_dots(String(entry["st"])),
			"pos": String(entry["pos"]),
			"mood_hint": best_m.replace("_", " "),
		})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var pool: int = mini(scored.size(), 28)
	var out: Array[Dictionary] = []
	var seen_vowels: Dictionary = {}
	var start_i: int = (shuffle_offset * 4) % maxi(1, pool)
	for step in range(pool):
		if out.size() >= limit:
			break
		var cand: Dictionary = scored[(start_i + step) % pool]
		var v_key: String = String(cand["v"])
		if seen_vowels.size() < 4 and seen_vowels.has(v_key):
			continue
		seen_vowels[v_key] = true
		out.append(cand)
	# Backfill if vowel-diversity filter skipped too many
	for step2 in range(pool):
		if out.size() >= limit:
			break
		var c2: Dictionary = scored[(start_i + step2) % pool]
		var dup: bool = false
		for ex in out:
			if String(ex["word"]) == String(c2["word"]):
				dup = true
				break
		if not dup:
			out.append(c2)
	return out


# =============================================================================
# SUBTLE METER & BEAT-DOT ANALYZER (· ● · ● · ●)
# =============================================================================
static func stress_to_dots(st: String) -> String:
	var parts := PackedStringArray()
	for i in range(st.length()):
		parts.append("●" if st.substr(i, 1) == "1" else "·")
	return " ".join(parts)


func analyze_line_meter(line_text: String, target_syl: int = 0, target_beats: int = 0) -> Dictionary:
	var words: PackedStringArray = line_text.strip_edges().split(" ", false)
	var full_st := ""
	var total_syl: int = 0
	var total_beats: int = 0
	var word_meters: Array[Dictionary] = []

	for raw_w in words:
		var cw: String = clean_word(raw_w)
		if cw.is_empty():
			continue
		var info: Dictionary = analyze_word(cw)
		var st: String = String(info["st"])
		if FUNCTION_WORDS.has(cw):
			st = "0".repeat(maxi(1, st.length()))
		full_st += st
		total_syl += st.length()
		var w_beats: int = 0
		for k in range(st.length()):
			if st.substr(k, 1) == "1":
				w_beats += 1
		total_beats += w_beats
		word_meters.append({
			"raw": raw_w,
			"clean": cw,
			"syl": st.length(),
			"st": st,
			"dots": stress_to_dots(st),
		})

	# Ensure the line has musical bounce (avoid all-zeros on short function-only phrases)
	if total_beats == 0 and total_syl > 0:
		full_st = full_st.substr(0, full_st.length() - 1) + "1"
		total_beats = 1

	var match_score: float = 1.0
	var match_label: String = "Steady Flow"
	var match_tier: String = "good"  # "good" | "close" | "drift"
	if target_syl > 0 and total_syl > 0:
		var diff_s: int = absi(total_syl - target_syl)
		var diff_b: int = absi(total_beats - target_beats) if target_beats > 0 else 0
		var penalty: float = float(diff_s) * 0.14 + float(diff_b) * 0.10
		match_score = clampf(1.0 - penalty, 0.15, 1.0)
		if diff_s <= 1 and diff_b <= 1:
			match_label = "Smooth Match"
			match_tier = "good"
		elif diff_s <= 2:
			match_label = "Loose Groove"
			match_tier = "close"
		elif total_syl > target_syl + 2:
			match_label = "Runs Long (+%d)" % (total_syl - target_syl)
			match_tier = "drift"
		else:
			match_label = "Short Punch (%d)" % (total_syl - target_syl)
			match_tier = "close"

	return {
		"syllables": total_syl,
		"beats": total_beats,
		"stress": full_st,
		"dots": stress_to_dots(full_st),
		"words": word_meters,
		"match_score": match_score,
		"match_label": match_label,
		"match_tier": match_tier,
	}
