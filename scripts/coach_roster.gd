extends RefCounted
class_name CoachRoster

# Names identify the public Chess.com coach feature; all in-game writing and portraits are original.
const COACHES := [
	{"name": "Coach David", "tag": "THE FOUNDATIONS", "focus": "Clear fundamentals", "tone": "Steady", "color": Color("4b87bd"), "initials": "D"},
	{"name": "Magnus Carlsen", "tag": "POSITIONAL PLAY", "focus": "Long-term pressure", "tone": "Measured", "color": Color("487b70"), "initials": "MC"},
	{"name": "Hikaru Nakamura", "tag": "TACTICAL VISION", "focus": "Fast calculation", "tone": "Energetic", "color": Color("5968bd"), "initials": "HN"},
	{"name": "Levy Rozman", "tag": "OPENING IDEAS", "focus": "Practical plans", "tone": "Expressive", "color": Color("b15c48"), "initials": "LR"},
	{"name": "Danny Rensch", "tag": "CHESS THINKING", "focus": "Decision process", "tone": "Curious", "color": Color("9b7142"), "initials": "DR"},
	{"name": "Anna Cramling", "tag": "CONFIDENT CHESS", "focus": "Creative play", "tone": "Encouraging", "color": Color("9c658d"), "initials": "AC"},
	{"name": "Alexandra Botez", "tag": "BOLD IDEAS", "focus": "Active positions", "tone": "Lively", "color": Color("b6514f"), "initials": "AB"},
	{"name": "Andrea Botez", "tag": "ATTACKING CHESS", "focus": "Initiative", "tone": "Playful", "color": Color("8661ad"), "initials": "AB"},
	{"name": "Mittens", "tag": "MYSTERY LEVEL", "focus": "Unexpected moves", "tone": "Cryptic", "color": Color("c07c45"), "initials": "M"},
	{"name": "Dr. Wolf", "tag": "THOUGHTFUL STUDY", "focus": "Why each move works", "tone": "Patient", "color": Color("526c89"), "initials": "W"},
	{"name": "Sloane", "tag": "CONFIDENCE", "focus": "Consistent choices", "tone": "Poised", "color": Color("9178b9"), "initials": "S"},
	{"name": "Ruben", "tag": "PRACTICAL PLAY", "focus": "Street-smart tactics", "tone": "Direct", "color": Color("528568"), "initials": "R"},
	{"name": "Calvin", "tag": "LEVEL UP", "focus": "Modern patterns", "tone": "Upbeat", "color": Color("bd8a39"), "initials": "C"},
]

const LEVEL_NAMES := ["STARTER", "CASUAL", "CLUB", "COMPETITIVE", "EXPERT", "MASTER", "ELITE", "GRANDMASTER", "LEGEND", "MAX"]
const LEVEL_RATINGS := [300, 500, 700, 900, 1100, 1300, 1500, 1700, 1900, 2100]
const ORIGINAL_FRAMES := [
	"Fundamentals first. ",
	"Look at the squares around the king. ",
	"Check the forcing moves. ",
	"Keep the plan practical. ",
	"Name the threat before you answer it. ",
	"Stay curious about the position. ",
	"Look for an active piece. ",
	"Keep the initiative in view. ",
	"Consider the unexpected reply. ",
	"Take a moment to explain the idea. ",
	"Build confidence one choice at a time. ",
	"Look for the direct plan. ",
	"Track the pattern and adapt. ",
]


static func feedback_line(coach_index: int, grade: String, san: String, loss: int) -> String:
	var framing: String = ORIGINAL_FRAMES[clampi(coach_index, 0, ORIGINAL_FRAMES.size() - 1)]
	match grade:
		"BRILLIANT":
			return framing + "%s is a bold find. The follow-up matters, so check what your opponent can capture next." % san
		"GREAT":
			return framing + "Strong choice: %s keeps your plan moving and leaves very little for your opponent." % san
		"BEST":
			return framing + "%s is the top engine choice here. Keep looking for the same kind of active move." % san
		"EXCELLENT":
			return framing + "Nice work. %s stays close to the strongest continuation." % san
		"GOOD":
			return framing + "%s is playable. Before your next move, check your opponent's most forcing reply." % san
		"INACCURACY":
			return framing + "%s gives away a little of the position. Look at checks, captures, and threats first." % san
		"MISTAKE":
			return framing + "There was a stronger option than %s. Pause and scan every attacked piece before committing." % san
		"BLUNDER":
			return framing + "%s drops a major advantage. Find the opponent's immediate threat, then make a fresh plan." % san
		_:
			return framing + "%s is on the board. Stay patient and improve your least active piece." % san
