class_name AudioLoaderUtil
extends RefCounted
## Safe runtime loader for user-selected custom music files (.wav, .ogg, .mp3)
## and custom background image files (.png, .jpg, .jpeg, .webp).
## Works cleanly across Godot 4.x desktop builds with a self-contained RIFF WAV parser.


static func load_image_texture_from_path(path: String) -> ImageTexture:
	if path.is_empty():
		return null
	if path.begins_with("res://"):
		var res: Resource = ResourceLoader.load(path)
		if res is Texture2D:
			var img_res: Image = (res as Texture2D).get_image()
			if img_res != null and not img_res.is_empty():
				return ImageTexture.create_from_image(img_res)
		return null
	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	var err: Error = img.load(path)
	if err != OK or img.is_empty():
		return null
	# Cap ultra-huge user wallpapers cleanly to protect VRAM while staying sharp
	var max_dim: int = 2560
	if img.get_width() > max_dim or img.get_height() > max_dim:
		var scale_f: float = float(max_dim) / float(maxi(img.get_width(), img.get_height()))
		var nw: int = maxi(1, int(round(float(img.get_width()) * scale_f)))
		var nh: int = maxi(1, int(round(float(img.get_height()) * scale_f)))
		img.resize(nw, nh, Image.INTERPOLATE_LANCZOS)
	return ImageTexture.create_from_image(img)


static func load_audio_stream_from_path(path: String) -> AudioStream:
	if path.is_empty():
		return null
	if path.begins_with("res://"):
		var res: Resource = ResourceLoader.load(path)
		if res is AudioStream:
			return res as AudioStream
		return null
	if not FileAccess.file_exists(path):
		return null

	var ext: String = path.get_extension().to_lower()
	match ext:
		"ogg":
			var ogg: AudioStreamOggVorbis = AudioStreamOggVorbis.load_from_file(path)
			if ogg != null:
				ogg.loop = false
			return ogg
		"mp3":
			var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
			if bytes.is_empty():
				return null
			var mp3 := AudioStreamMP3.new()
			mp3.data = bytes
			mp3.loop = false
			return mp3
		"wav":
			return _load_wav_from_file(path)
		_:
			return null


static func _load_wav_from_file(path: String) -> AudioStreamWAV:
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if bytes.size() < 44:
		return null
	var riff: String = bytes.slice(0, 4).get_string_from_ascii()
	var wave: String = bytes.slice(8, 12).get_string_from_ascii()
	if riff != "RIFF" or wave != "WAVE":
		return null

	var audio_fmt: int = 0
	var channels: int = 0
	var sample_rate: int = 44100
	var bits_per_sample: int = 16
	var pcm_start: int = -1
	var pcm_size: int = 0

	var pos: int = 12
	var total_len: int = bytes.size()
	while pos + 8 <= total_len:
		var chunk_id: String = bytes.slice(pos, pos + 4).get_string_from_ascii()
		var chunk_size: int = bytes.decode_u32(pos + 4)
		var data_pos: int = pos + 8
		if data_pos + chunk_size > total_len:
			chunk_size = maxi(0, total_len - data_pos)

		if chunk_id == "fmt " and chunk_size >= 16:
			audio_fmt = bytes.decode_u16(data_pos)
			channels = bytes.decode_u16(data_pos + 2)
			sample_rate = bytes.decode_u32(data_pos + 4)
			bits_per_sample = bytes.decode_u16(data_pos + 14)
			# Handle WAVE_FORMAT_EXTENSIBLE (0xFFFE) reading subformat GUID tag
			if audio_fmt == 0xFFFE and chunk_size >= 26:
				audio_fmt = bytes.decode_u16(data_pos + 24)
		elif chunk_id == "data":
			pcm_start = data_pos
			pcm_size = chunk_size
			break

		pos = data_pos + chunk_size + (chunk_size & 1)

	if pcm_start < 0 or pcm_size <= 0 or channels <= 0 or sample_rate <= 0:
		return null

	var raw_pcm: PackedByteArray = bytes.slice(pcm_start, pcm_start + pcm_size)
	var out_wav := AudioStreamWAV.new()
	out_wav.mix_rate = sample_rate
	out_wav.stereo = channels >= 2
	out_wav.loop_mode = AudioStreamWAV.LOOP_DISABLED

	# Standard 16-bit integer PCM (mono or stereo)
	if audio_fmt == 1 and bits_per_sample == 16 and channels <= 2:
		out_wav.format = AudioStreamWAV.FORMAT_16_BITS
		out_wav.data = raw_pcm
		return out_wav

	# 8-bit unsigned PCM -> Godot AudioStreamWAV expects signed 8-bit PCM
	if audio_fmt == 1 and bits_per_sample == 8 and channels <= 2:
		var signed_buf := PackedByteArray()
		signed_buf.resize(raw_pcm.size())
		for i in range(raw_pcm.size()):
			var s: int = int(raw_pcm[i]) - 128
			signed_buf[i] = s & 0xFF
		out_wav.format = AudioStreamWAV.FORMAT_8_BITS
		out_wav.data = signed_buf
		return out_wav

	# 24-bit integer PCM -> downsample cleanly to 16-bit signed PCM
	if audio_fmt == 1 and bits_per_sample == 24 and channels <= 2:
		var sample_count: int = raw_pcm.size() / 3
		var out16 := PackedByteArray()
		out16.resize(sample_count * 2)
		for i in range(sample_count):
			# Keep upper 16 bits of little-endian 24-bit sample
			out16[i * 2] = raw_pcm[i * 3 + 1]
			out16[i * 2 + 1] = raw_pcm[i * 3 + 2]
		out_wav.format = AudioStreamWAV.FORMAT_16_BITS
		out_wav.data = out16
		return out_wav

	# 32-bit IEEE float PCM -> convert to 16-bit signed PCM
	if audio_fmt == 3 and bits_per_sample == 32 and channels <= 2:
		var sample_count: int = raw_pcm.size() / 4
		var out16 := PackedByteArray()
		out16.resize(sample_count * 2)
		for i in range(sample_count):
			var fval: float = clampf(raw_pcm.decode_float(i * 4), -1.0, 1.0)
			var iv: int = int(round(fval * 32767.0))
			out16[i * 2] = iv & 0xFF
			out16[i * 2 + 1] = (iv >> 8) & 0xFF
		out_wav.format = AudioStreamWAV.FORMAT_16_BITS
		out_wav.data = out16
		return out_wav

	return null
