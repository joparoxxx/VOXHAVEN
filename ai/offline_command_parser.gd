extends RefCounted
## Strict, local grammar. Input is never executed as code or forwarded.
const MAX_TEXT := 160
const MAX_TARGET := 1000
const VERSION := 1

static func parse(raw: String) -> Dictionary:
	if raw.length() > MAX_TEXT: return {}
	var text := raw.strip_edges().to_lower()
	if text.ends_with("?") or text.ends_with("."): text = text.left(-1).strip_edges()
	# Normalize only the Tagalog verb; never erase signs from quantities.
	if text.begins_with("mag-ipon "): text = "mag ipon "+text.substr(9)
	var words := text.split(" ",false)
	var normalized := " ".join(words)
	if normalized in ["status","wood status","ilan ang wood","ilang wood","how much wood","kamusta ang wood","progress"]: return {"v":VERSION,"action":"status"}
	if normalized in ["cancel","cancel objective","kanselahin","itigil ang objective"]: return {"v":VERSION,"action":"cancel"}
	if normalized in ["pause","pause objective","ihinto muna"]: return {"v":VERSION,"action":"pause"}
	if normalized in ["resume","resume objective","ituloy"]: return {"v":VERSION,"action":"resume"}
	if normalized in ["help","tulong"]: return {"v":VERSION,"action":"help"}
	var amount := ""
	var action := "gather_wood"
	if words.size() == 3 and words[0] in ["gather","collect","ipon","magtipon"] and words[2] in ["wood","kahoy"]:
		amount = words[1]
	elif words.size() == 4 and words[0] == "mag" and words[1] == "ipon" and words[3] in ["wood","kahoy"]:
		amount = words[2]
	elif words.size() == 5 and words[0] == "mag" and words[1] == "ipon" and words[2] == "ng" and words[4] in ["wood","kahoy"]:
		amount = words[3]
	elif words.size() == 3 and words[0] == "dagdagan" and words[2] in ["wood","kahoy"]:
		amount = words[1]
		action = "increase_wood"
	elif words.size() == 5 and words[0] == "dagdagan" and words[1] == "mo" and words[2] == "pa" and words[3] == "ng":
		amount = "2" if words[4] == "dalawa" else words[4]
		action = "increase_wood"
	if amount.is_empty() or amount.length() > 4: return {}
	for i in amount.length():
		var digit := amount.unicode_at(i)
		if digit < 48 or digit > 57: return {}
	var count := amount.to_int()
	if count <= 0 or count > MAX_TARGET: return {}
	return {"v":VERSION,"action":action,"count":count}

static func valid(intent: Dictionary) -> bool:
	if not intent.get("v") is int or intent.get("v") != VERSION: return false
	var action = intent.get("action")
	if action in ["status","cancel","pause","resume","help"]: return intent.size() == 2
	if action not in ["gather_wood","increase_wood"] or intent.size() != 3: return false
	var count = intent.get("count")
	return count is int and count > 0 and count <= MAX_TARGET
