class_name Muffle
## Ce qu'on comprend d'une réplique entendue derrière une porte : environ la moitié
## des mots est remplacée par « … ». Les mots en [b]gras[/b] restent toujours lisibles
## (ce sont les informations importantes), sauf quand on ne comprend pas la conversation
## (porte verrouillée dont on n'a pas la clé). Le résultat est toujours le même pour une
## même réplique : on ne peut pas « relancer » le hasard en écoutant à nouveau.

const HIDDEN: String = "…"
## Part des mots ordinaires qu'on ne comprend pas.
const HIDDEN_RATIO: float = 0.5


## Le texte étouffé. seed_text sert de graine (en général l'identifiant de la réplique).
## Si keep_key_words est faux, les mots en gras sont cachés eux aussi.
static func muffle(text: String, seed_text: String, keep_key_words: bool = true) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(seed_text)
	var parts := PackedStringArray()
	var last_hidden := false
	for segment: Array in _split_bold(text):
		var segment_text: String = segment[0]
		if segment[1] and not keep_key_words:
			if not last_hidden:
				parts.append(HIDDEN)
			last_hidden = true
			continue
		if segment[1]:
			parts.append("[b]%s[/b]" % segment_text)
			last_hidden = false
			continue
		for word: String in segment_text.split(" ", false):
			if rng.randf() < HIDDEN_RATIO:
				if not last_hidden:
					parts.append(HIDDEN)
				last_hidden = true
			else:
				parts.append(word)
				last_hidden = false
	return " ".join(parts)


## Découpe le texte en morceaux [texte, en_gras]. Les autres balises sont retirées.
static func _split_bold(text: String) -> Array[Array]:
	var result: Array[Array] = []
	var rest := text
	while not rest.is_empty():
		var open := rest.find("[b]")
		if open < 0:
			result.append([_strip_tags(rest), false])
			break
		if open > 0:
			result.append([_strip_tags(rest.substr(0, open)), false])
		var close := rest.find("[/b]", open)
		if close < 0:
			result.append([_strip_tags(rest.substr(open + 3)), true])
			break
		result.append([_strip_tags(rest.substr(open + 3, close - open - 3)), true])
		rest = rest.substr(close + 4)
	return result


static func _strip_tags(text: String) -> String:
	return RegEx.create_from_string("\\[[^\\]]*\\]").sub(text, "", true).strip_edges()
