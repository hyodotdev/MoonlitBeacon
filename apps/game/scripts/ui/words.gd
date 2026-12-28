class_name Words

## Korean breaks between words, not inside them.
##
## The engine follows the Unicode default and may end a line between any two Hangul
## syllables ("유성 / 우"). An invisible word joiner between the syllables of one word keeps the
## word whole. Other languages pass through untouched.

const JOINER: String = "\u2060"
const FIRST_SYLLABLE: int = 0xAC00
const LAST_SYLLABLE: int = 0xD7A3


static func kept(text: String) -> String:
	var out: String = ""
	var from: int = 0
	for index in range(1, text.length()):
		if _hangul(text.unicode_at(index)) and _hangul(text.unicode_at(index - 1)):
			out += text.substr(from, index - from) + JOINER
			from = index
	return text if from == 0 else out + text.substr(from)


## The text as it was written.
static func plain(text: String) -> String:
	return text.replace(JOINER, "")


static func _hangul(code: int) -> bool:
	return code >= FIRST_SYLLABLE and code <= LAST_SYLLABLE
