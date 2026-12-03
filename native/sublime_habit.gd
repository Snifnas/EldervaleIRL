extends RefCounted
# Native-only, owner-assigned, untimed real-life ritual.
const ID="sublime-glimpse"
const OWNER="nuninhooo"
const NAME="Glimpses of the Sublime"
const SKILL="Prayer"
const XP=5
const DESCRIPTION="Give something ordinary your undivided attention for a few seconds. Notice its beauty or complexity without forcing a feeling."

static func augment(c: Dictionary) -> void:
	if not c.get("habits") is Array: return
	for habit in c["habits"]:
		if habit.get("id")==ID: return
	c["habits"].append({"id":ID,"owner":OWNER,"name":NAME,"skill":SKILL,"minimum":0,"xp":XP,"gp":0,"untimed":true,"description":DESCRIPTION})
