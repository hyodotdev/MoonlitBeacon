extends RefCounted
## Pure functions for the server's delivery contracts (see code_push.gd): the archive format,
## the package hash, the code signature, and rollout. No state and no file access.

const TAR_BLOCK := 512
const MAX_LONG_NAME_BYTES := 4096


static func sha256(bytes: PackedByteArray) -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	# HashingContext.update() rejects an empty array.
	if not bytes.is_empty():
		context.update(bytes)
	return context.finish()


static func is_package_hash(value: Variant) -> bool:
	if not value is String or value.length() != 64:
		return false
	for character: String in value:
		if not character in "0123456789abcdef":
			return false
	return true


## Decompresses one zstd frame. Returns an empty array when the frame is not
## valid, does not state its size, or is larger than [param max_size].
static func decompress_zstd(bytes: PackedByteArray, max_size: int) -> PackedByteArray:
	var size := _zstd_content_size(bytes)
	if size <= 0 or size > max_size:
		return PackedByteArray()
	var output := bytes.decompress(size, FileAccess.COMPRESSION_ZSTD)
	return output if output.size() == size else PackedByteArray()


## The size in the frame header (RFC 8878, section 3.1.1.1), or -1.
static func _zstd_content_size(bytes: PackedByteArray) -> int:
	if bytes.size() < 18 or bytes.decode_u32(0) != 0xFD2FB528:
		return -1
	var descriptor := bytes[4]
	var size_flag := descriptor >> 6
	var single_segment := (descriptor >> 5) & 1
	var offset: int = 5 + (1 - single_segment) + [0, 1, 2, 4][descriptor & 3]
	match size_flag:
		0:
			return bytes[offset] if single_segment == 1 else -1
		1:
			return bytes.decode_u16(offset) + 256
		2:
			return bytes.decode_u32(offset)
	return bytes.decode_s64(offset)


## Reads the ustar profile of PROTOCOL.md, "Full Bundle Archive Format".
## Returns { "files": { path: PackedByteArray } } or { "error": String }.
static func read_tar(bytes: PackedByteArray) -> Dictionary:
	var files := {}
	var offset := 0
	var long_name := ""
	while offset + TAR_BLOCK <= bytes.size():
		var header := bytes.slice(offset, offset + TAR_BLOCK)
		if header.count(0) == TAR_BLOCK:
			if long_name != "":
				return { "error": "long name without a file" }
			return { "files": files }
		if header.slice(257, 262).get_string_from_ascii() != "ustar":
			return { "error": "not a ustar header" }
		if _tar_octal(header, 148, 8) != _tar_checksum(header):
			return { "error": "header checksum mismatch" }

		var size := _tar_octal(header, 124, 12)
		var data_start := offset + TAR_BLOCK
		if size < 0 or data_start + size > bytes.size():
			return { "error": "truncated entry" }
		var data := bytes.slice(data_start, data_start + size)
		offset = data_start + ceili(size / float(TAR_BLOCK)) * TAR_BLOCK

		var type := header[156]
		if type == 0x4C: # 'L'
			if long_name != "" or size < 2 or size > MAX_LONG_NAME_BYTES + 1 or data[size - 1] != 0:
				return { "error": "invalid long name" }
			long_name = data.slice(0, size - 1).get_string_from_utf8()
			continue
		if type != 0x30 and type != 0:
			return { "error": "unsupported entry type %d" % type }

		var path := long_name
		long_name = ""
		if path == "":
			path = _tar_string(header, 0, 100)
			var prefix := _tar_string(header, 345, 155)
			if prefix != "":
				path = prefix + "/" + path
		if not is_safe_path(path):
			return { "error": "unsafe path" }
		if files.has(path):
			return { "error": "duplicate path" }
		files[path] = data
	return { "error": "missing end of archive" }


static func is_safe_path(path: String) -> bool:
	if path == "" or path.contains("\\"):
		return false
	for segment in path.split("/"):
		if segment in ["", ".", ".."]:
			return false
	return true


static func _tar_string(header: PackedByteArray, start: int, length: int) -> String:
	var field := header.slice(start, start + length)
	var end := field.find(0)
	return (field if end < 0 else field.slice(0, end)).get_string_from_utf8()


static func _tar_octal(header: PackedByteArray, start: int, length: int) -> int:
	var value := 0
	var digits := 0
	for index in range(start, start + length):
		var byte := header[index]
		if byte >= 0x30 and byte <= 0x37:
			value = value * 8 + byte - 0x30
			digits += 1
		elif byte == 0x20 or byte == 0:
			if digits > 0:
				break
		else:
			return -1
	return value if digits > 0 else -1


static func _tar_checksum(header: PackedByteArray) -> int:
	var sum := 0
	for index in TAR_BLOCK:
		sum += 0x20 if index >= 148 and index < 156 else header[index]
	return sum


## package_hash_v1: SHA-256 of JSON.stringify(sorted "path:sha256" entries).
static func package_hash(files: Dictionary) -> String:
	var entries: Array[String] = []
	for path: String in files:
		if path.begins_with("__MACOSX/") or path.get_file() == ".DS_Store":
			continue
		entries.append("%s:%s" % [path, sha256(files[path]).hex_encode()])
	# String comparison is by code point, the same order as UTF-8 bytes.
	entries.sort()
	var quoted := PackedStringArray()
	for entry in entries:
		quoted.append(_js_string(entry))
	return sha256(("[%s]" % ",".join(quoted)).to_utf8_buffer()).hex_encode()


## JSON.stringify as JavaScript does it. Godot's own escapes other characters.
static func _js_string(value: String) -> String:
	var escaped := value.replace("\\", "\\\\").replace("\"", "\\\"")
	for code in range(1, 0x20):
		var character := char(code)
		if not escaped.contains(character):
			continue
		var short: String = { 8: "\\b", 9: "\\t", 10: "\\n", 12: "\\f", 13: "\\r" }.get(code, "\\u%04x" % code)
		escaped = escaped.replace(character, short)
	return "\"%s\"" % escaped


## True when [param jwt] is an RS256 token over [param content_hash].
static func verify_signature(jwt: String, content_hash: String, public_key_pem: String) -> bool:
	var parts := jwt.split(".")
	if parts.size() != 3:
		return false
	var header: Variant = JSON.parse_string(_base64url(parts[0]).get_string_from_utf8())
	var claims: Variant = JSON.parse_string(_base64url(parts[1]).get_string_from_utf8())
	if not header is Dictionary or header.get("alg") != "RS256":
		return false
	if not claims is Dictionary or claims.get("contentHash") != content_hash:
		return false
	var key := CryptoKey.new()
	if key.load_from_string(public_key_pem, true) != OK:
		return false
	var digest := sha256((parts[0] + "." + parts[1]).to_utf8_buffer())
	return Crypto.new().verify(HashingContext.HASH_SHA256, digest, _base64url(parts[2]), key)


static func _base64url(value: String) -> PackedByteArray:
	var base64 := value.replace("-", "+").replace("_", "/")
	while base64.length() % 4 != 0:
		base64 += "="
	return Marshalls.base64_to_raw(base64)


## Unix milliseconds of an ISO 8601 date-time with "Z" or an offset, or 0 when unknown.
static func parse_time_ms(value: Variant) -> int:
	if not value is String:
		return 0
	var pattern := RegEx.create_from_string("^(\\d{4}-\\d{2}-\\d{2}T\\d{2}:\\d{2}:\\d{2})(\\.\\d+)?(?:Z|([+-])(\\d{2}):(\\d{2}))$")
	var found := pattern.search(value)
	if found == null:
		return 0
	var milliseconds := Time.get_unix_time_from_datetime_string(found.get_string(1)) * 1000
	milliseconds += int(found.get_string(2).to_float() * 1000)
	var offset := (found.get_string(4).to_int() * 60 + found.get_string(5).to_int()) * 60000
	return maxi(0, milliseconds + (offset if found.get_string(3) == "-" else -offset))


## The device's rollout bucket for a release, 0 to 99.
static func rollout_bucket(device_id: String, release_label: String) -> int:
	return ("%s-%s" % [device_id, release_label]).md5_text().substr(0, 8).hex_to_int() % 100
