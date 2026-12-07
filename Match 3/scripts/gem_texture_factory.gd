class_name GemTextureFactory
extends RefCounted
## Provides cached textures, display colors, and names for all 7 Match-3 jewel tokens.
## Loads crisp pre-rendered PNGs from `res://assets/gems/` with a clean procedural fallback.

const GEM_PATHS: PackedStringArray = [
	"res://assets/gems/gem_0_passion.png",
	"res://assets/gems/gem_1_romance.png",
	"res://assets/gems/gem_2_flirt.png",
	"res://assets/gems/gem_3_talent.png",
	"res://assets/gems/gem_4_sentiment.png",
	"res://assets/gems/gem_5_joy.png",
	"res://assets/gems/gem_6_prism.png",
]

const GEM_COLORS: Array[Color] = [
	Color("#F42F63"), # 0: Passion (Ruby Heart)
	Color("#FF66B8"), # 1: Romance (Rose Blossom)
	Color("#28B3FA"), # 2: Flirt (Sapphire Star)
	Color("#22C97D"), # 3: Talent (Emerald Clover)
	Color("#FFAE1F"), # 4: Sentiment (Amber Sun)
	Color("#9666FF"), # 5: Joy (Violet Teardrop)
	Color("#1EDBC8"), # 6: Prism (Teal Diamond)
]

const GEM_LIGHT_COLORS: Array[Color] = [
	Color("#FFB3C6"),
	Color("#FFD4EE"),
	Color("#B8ECFF"),
	Color("#B8FFD9"),
	Color("#FFF2B2"),
	Color("#E5D4FF"),
	Color("#BAFFF7"),
]

const GEM_NAMES: PackedStringArray = [
	"Passion",
	"Romance",
	"Flirt",
	"Talent",
	"Sentiment",
	"Joy",
	"Prism",
]

static var _cache: Dictionary = {} # int -> Texture2D


static func get_texture(kind: int) -> Texture2D:
	var idx: int = clampi(kind, 0, GEM_PATHS.size() - 1)
	if _cache.has(idx):
		return _cache[idx] as Texture2D
	var path: String = GEM_PATHS[idx]
	if ResourceLoader.exists(path):
		var loaded: Resource = ResourceLoader.load(path)
		if loaded is Texture2D:
			_cache[idx] = loaded
			return loaded as Texture2D
	var fallback: ImageTexture = _build_fallback_gem(idx)
	_cache[idx] = fallback
	return fallback


static func get_color(kind: int) -> Color:
	return GEM_COLORS[clampi(kind, 0, GEM_COLORS.size() - 1)]


static func get_light_color(kind: int) -> Color:
	return GEM_LIGHT_COLORS[clampi(kind, 0, GEM_LIGHT_COLORS.size() - 1)]


static func get_gem_name(kind: int) -> String:
	return GEM_NAMES[clampi(kind, 0, GEM_NAMES.size() - 1)]


static func _build_fallback_gem(idx: int) -> ImageTexture:
	var sz: int = 64
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var base: Color = get_color(idx)
	var hi: Color = get_light_color(idx)
	var center := Vector2(32.0, 32.0)
	var max_r: float = 24.0
	for y in range(sz):
		for x in range(sz):
			var p := Vector2(float(x), float(y)) - center
			var d: float = p.length()
			if d <= max_r:
				var t: float = clampf(d / max_r, 0.0, 1.0)
				var col: Color = hi.lerp(base, pow(t, 0.7)).darkened(t * 0.25)
				col.a = clampf((max_r - d) * 1.4, 0.0, 1.0)
				img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)
