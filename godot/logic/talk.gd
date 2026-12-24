extends RefCounted
## Everything the neighbours say, as plain lines, and the rules for which of it is said. Nothing drawn.
## All of it is a trial. Rewrite the words freely; the code only looks at the names on the left.
## What is said back and forth with the three keys is in words.gd; the rules for it are at the end here.
## who: edgar (the steward), thomas (dry meadow), perry (bogged meadow), joan (the miller), bram, pike.

const Words := preload("res://logic/words.gd")
const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")

# ---- the first gathering: [who, words, seconds of quiet after] ----

## They talk among themselves.
const OPENING := [
	["edgar", "The stream, then. Same as last quarter day."],
	["thomas", "What stream?"],
	["edgar", "The one the court says you are all to scour. Every holder his own length, by custom."],
	["thomas", "I’d scour mine, if there were any water in it to scour with."],
	["perry", "I have it. All of it. It’s in my meadow."],
	["thomas", "Then send some down, Perry."],
	["perry", "I’d carry it to you in my hat, Tom, if the hat held."],
	["edgar", "Joan?"],
	["joan", "I’ve taken up sweeping. The mill’s never been so clean."],
	["thomas", "She swept the wheel on Saturday."],
	["joan", "It didn’t object."],
	["edgar", "Three holdings, one custom, and not a rod of it done since Michaelmas."],
	["perry", "Michaelmas was wet. You can’t ask a man to clear water in the wet."],
	["thomas", "It’s not wet now."],
	["perry", "Now it’s lambing."],
	["thomas", "You’ve nine sheep."],
	["perry", "Nine lambings, then."],
	["edgar", "The court’s fine is sixpence a rod."],
	["perry", "Whose rods?"],
	["edgar", "Yours. His. Hers."],
	["joan", "And your master’s, Edgar. His bank’s the worst of the lot."],
	["edgar", "My master is in London and sends his regards.", 2.5],
	["thomas", "Two cows I’ve sold since Candlemas. Ask me which I sell next.", 2.5],
	["joan", "I still wake at four, to listen for it. The wheel.", 6.0],
]

## Then somebody sees you, and they all look.
const NOTICE := [
	["perry", "Would you look at that. A stranger."],
	["thomas", "Stranger’s got two arms."],
	["joan", "She has. And nothing to do with them, by the look.", 2.0],
]

## Edgar, to you.
const OFFER := [
	["edgar", "You there. You’ve the look of someone who sleeps under hedges."],
	["edgar", "There’s a cottage beyond the wood. The roof is poor, but it is mostly a roof."],
	["edgar", "Live in it while you clear the stream."],
	["edgar", "If they can say at the next gathering that the water runs, it’s yours for life."],
	["edgar", "Say you will. Or don’t, and we’ll all pretend I never asked."],
]

## If you were not there to be looked at.
const GONE := [
	["edgar", "There was somebody standing just there."],
	["perry", "Gone to look at the trouble. That’s further than we got."],
]

## What Edgar says when he has come to find you.
const FOUND := [
	["edgar", "There you are. You walk off before a man can hire you."],
	["edgar", "There are four jams in this stream. Clear them, and there’s a cottage beyond the wood to live in while you do."],
	["edgar", "If they can say at the next gathering that the water runs, it’s yours for life."],
	["edgar", "Well? A yes will do. I’ve wet feet coming."],
]

## While he waits for an answer.
const PROMPT := ["Yes or no? I’ve a master to disappoint by noon.", "The offer stands. So, unfortunately, do I.", "Say the word, or shout it. Everyone else does."]

const YES := [
	["edgar", "Good. I’ll write you down before you think about it."],
	["perry", "I never saw a woman clear a stream."],
	["joan", "You never saw anybody clear a stream, Perry."],
	["edgar", "Now, plainly. That heap of timber in the stream, just there, is the first jam. There are four, going up."],
	["edgar", "Prod the foot of it with the rod, until the water has gone down slowly. Then have the logs out, top ones first, and up on the bank. Every one."],
	["thomas", "Slowly, he said. Loose it all at once and you’ll drown what I’ve got left."],
	["edgar", "It is eightpence for each day you work, on your own window sill by evening. Begin when you like. I should like it to be now."],
	["joan", "Come by the mill when there’s water. Not before, I’ll only weep."],
	["edgar", "Then we’re done. Same complaints at the next gathering."],
]

## If the stream runs and you never said a word.
const UNSAID := [
	["edgar", "You never did say yes. The water’s running. I’ll take that for one."],
	["edgar", "Now, plainly. Have every log out of that stream and up on the bank. Then there are three more jams, going up. It is eightpence a day, on your window sill."],
]

## Clicked while they are still talking.
const ASIDE := {
	"edgar": ["In a moment. We are still at the stream.", "Wait your turn. There are three of them ahead of you."],
	"thomas": ["Not now. I’m being reasonable.", "Stand by. This is the good part."],
	"perry": ["I’m not here. I’m lambing.", "Don’t look at me, they’ll think I agreed."],
	"joan": ["Hush. Edgar is about to be firm.", "He does this every quarter day."],
}

## Said to you while they wait for you at the last gathering.
const WAITING_ON_YOU := ["We’re met, and waiting on you. Take your time. I’m paid by the year.", "Come and stand by the stone. It’s nearly all good."]

# ---- what they notice, once the work is yours ----

const CASES := {
	"waiting": {
		"edgar": ["The stream is where you left it.", "I have written you down. The page looks lonely with nothing after it."],
		"thomas": ["No water, no hay. But loose it all at once and you’ll drown my meadow instead.", "That’s my ditch. You could ride a cart along it, and I have."],
		"perry": ["My meadow’s still a pond. The ducks have asked me to leave.", "If you want water, I’ve got it. Come and take it."],
		"joan": ["No water, no flour. I’m down to sweeping the sweeping.", "The wheel hasn’t turned since Advent. I talk to it."],
		"bram": ["Juno’s eating her head off. She’d be glad of something to pull.", "Eightpence the day, horse and all. I don’t haggle. She does."],
		"pike": ["New face! I’ve a satchel that would suit it.", "Bought a whole barrel of hooks once. Ask me how."],
	},
	"working": {
		"edgar": ["Timber out of the water. I believe that is a first.", "Don’t stop on my account. I’ve nothing to write yet."],
		"thomas": ["I heard wood shift. Gave me quite a turn.", "Easy, now. Whatever’s on top has to come down somewhere."],
		"perry": ["You’re in there with it? Rather you.", "My meadow’s gone down an inch. The ducks have noticed."],
		"joan": ["There’s a noise in the stream that isn’t complaining. Is that you?", "Every log’s a loaf. I’m not counting. Much."],
		"bram": ["Big ones are what she’s for. Don’t go breaking your own back.", "Heard you knocking about down there. Juno looked round."],
		"pike": ["You’re wet. Wet folk buy things.", "Working! It’ll start a fashion, and then where are we?"],
	},
	"flood": {
		"edgar": ["I hear there was water where no water is wanted. I shall spell it ‘incident’.", "The court takes a view on drowned meadows. So far I have not told it."],
		"thomas": ["My hay was under water. I’ve seen it swim. It’s poor at it.", "You let it all go at once. I’d noticed, being in it."],
		"perry": ["A flood! Now you know how I’ve lived since Michaelmas.", "That wasn’t my water this time. I recognise mine."],
		"joan": ["It came past the mill like a runaway cart, and was gone. Waste of good water.", "Slower, next time. A wheel likes it steady. So does Thomas."],
		"bram": ["Juno got her feet wet. She’s not forgiven anyone yet.", "Saw that lot go over. You want to take the top off first. I’m only saying."],
		"pike": ["Floods are good for trade. Everyone loses a bucket.", "I’ve a very dry blanket, if Thomas is asking."],
	},
	"running": {
		"edgar": ["Water, moving. I shall have to find something else to be grave about.", "It runs. Don’t tell me it’s running until the timber’s out of it."],
		"thomas": ["It’s in the ditch. I stood and watched it like a fool.", "The meadow’s drinking. I can near enough hear it."],
		"perry": ["I can see grass. I’d forgotten I had any.", "My bog’s gone off downstream. Give it my regards, Tom."],
		"joan": ["There’s water at the wheel. Get the sticks out of it and we’ll talk.", "It’s coming. I’ve put the sweeping brush away."],
		"bram": ["Running nicely. Mind the loose ones, they’ll make for the mill.", "Juno had a drink out of it. High praise."],
		"pike": ["Hear that? That’s the sound of people with money again.", "Water in the stream. I’ll have to stock something for it."],
	},
	"well": {
		"edgar": ["Cleared, and nobody drowned. I had a form ready for the other thing.", "That was neatly done. I shan’t say it twice."],
		"thomas": ["Not one rush over my grass. I was braced for it.", "You took it down like a woman unstacking her own plates. Good."],
		"perry": ["That was tidy. It makes the rest of us look bad, which is hard to do.", "No splashing, no shouting. Are you sure you did it?"],
		"joan": ["Clean work. The wheel took it without a hiccough.", "Steady water. You’ve been listening to somebody."],
		"bram": ["Nice work, that. Didn’t need to shut my eyes once.", "Took it in the right order. Juno was nearly impressed."],
		"pike": ["Done proper. You’re spoiling the gossip.", "I had a penny on you making a mess of it. I’ll bring it round."],
	},
	"wheel": {
		"edgar": ["The mill is grinding. My master will think it was him.", "I can hear the wheel from the crossing. So can the accounts."],
		"thomas": ["Hear the wheel? Joan’ll be unbearable.", "Wheel’s going. Bread again, and nobody sold a cow for it."],
		"perry": ["That wheel kept me up all night. Lovely.", "Joan’s smiling. I don’t care for the change."],
		"joan": ["I slept until six. I don’t know what to do with myself.", "Listen. No, don’t say anything. Listen.", "Flour in my eyebrows again. I’d missed it."],
		"bram": ["Wheel’s turning. Juno can have meal in her feed.", "You did that. I’ll deny saying so."],
		"pike": ["Flour! I can sell pie dishes again.", "The mill goes round, the money goes round, and I stand in the middle."],
	},
	"lying": {
		"edgar": ["There is timber all over the bank. The court has a word for that, and a price.", "Those logs will not walk to the pile. I have watched them."],
		"thomas": ["You’ve left logs lying in my way. They make a poor crop.", "Wet wood, lying about. It’ll not stack itself."],
		"perry": ["I see you leave things half done too. We shall get on.", "I tripped on one of yours. I’d only just learned where mine were."],
		"joan": ["One good rain and those will be back in the stream, and then in my wheel.", "Loose timber above a mill. I’ll not sleep."],
		"bram": ["Logs all over. Tie three up neat and she’ll fetch them.", "She’ll not pick them up for you. She’s particular."],
		"pike": ["Firewood going begging! Don’t look at me, I’ve a bad back.", "If you’re not wanting those, I know a man."],
	},
	"days": {
		"edgar": ["It has been some days. I mention it as one who can count.", "The next gathering will come whether or not the water does."],
		"thomas": ["Days go by. The ground’s cracking like an old pot.", "Still here? So’s the jam."],
		"perry": ["No hurry. Speaking as an expert.", "You’ve taken to our way of doing it. Nothing at all."],
		"joan": ["I woke at four again.", "I thought I heard it, last night. It was rain on the sill."],
		"bram": ["Haven’t seen you at it. Juno was asking.", "She’s had a rest. She’s had several."],
		"pike": ["Quiet week. You resting that back?", "Days fly. My stock doesn’t."],
	},
}

## What Thomas says of a flood that was not over his own grass.
const FLOOD_ELSEWHERE := ["I hear it got away from you further up. Better there than here.", "That was a flood I only heard about. I’d like to keep it so."]

# ---- troubles they have before you hear of any help ----

const THICKET := ["Juno can’t get through that. Old way’s been growing over since my dad’s time.", "She’s fifteen hands and she is not a ferret.", "Thorn, bramble, and somebody’s whole ash down across it. She won’t have it, and nor would I."]
const BOG := ["Look at that. A bog, where a man might have had hay.", "My father cut channels through here. Took him a whole summer.", "Silted up now, every one. He’d have had something to say about that."]

# ---- as it happens, shouted by Thomas ----

const NOW := {
	"flood": ["My meadow’s under water! You’ll shore that bank with me, now!", "Water on the grass! Spades! No, you, you’ve the arms!"],
	"running": ["She’s running! She’s running!", "Water! Look at it go!"],
	"wheel": ["That’s the last of it out! Hark at that wheel!"],
	"finished": ["That’s the last of it out!", "Clear! Clear as my pocket!"],
	"high": ["The ditches! She’s running high! Go easy up there!", "Ditches are brimming! Leave it be a minute!"],
}

const GOOD_DAY := {
	"edgar": ["Good day. I’ve noted it.", "And to you, as far as custom requires."],
	"thomas": ["And to you.", "Is it? Ask my hay."],
	"perry": ["Good day! Mind the wet.", "Is it that already?"],
	"joan": ["Good day to you.", "Good day. Wipe your feet."],
}

# ---- word from over the hill ----

const NEWS := [
	["edgar", "I’ve had a man from over the hill, very muddy, with news."],
	["edgar", "There’s a second river there, and a jam on it that would make yours look like kindling."],
	["edgar", "A ferry that can’t cross and a timber yard with nothing to saw."],
	["edgar", "The way is past the gate at the parish bound. Lift the twine yourself. You’re expected."],
	["edgar", "I don’t ask. I only mention it, in your hearing, slowly."],
	["edgar", "But if you were to go: the lane towards the village, then the road off it, to the gate, and on. Clear that river, and no gathering could refuse you the cottage."],
]

# ---- the last gathering ----

const CLOSE := {
	"open": "We’re met again. Say what was done, and I’ll write it.",
	"wheel": "The wheel turns. I sleep till six. I’ve nothing whatever to complain of, and it’s hard.",
	"no_wheel": "The wheel turned, when there was nothing in it. Mind, that was some days.",
	"dry": "Not once did you drown my hay. I had a speech ready.",
	"wet_once": "You drowned my meadow once. It came up sweet after, I’ll not say otherwise.",
	"wet_often": "Under water %s, my meadow was. The ducks think very highly of you.",
	"elsewhere": "It got loose %s where nobody was making hay. The trees have not complained, but they are slow to.",
	"channels": "And you dug my father’s channels with me. He’d have complained about your spade work.",
	"no_channels": "You never dug my father’s channels. You did it the slow way. He’d have liked that even less.",
	"quick": "Done inside the season. I hadn’t even finished not starting.",
	"slow": "It took you %s days. I’d have taken three hundred, so I’ll not crow.",
	"swept": "And the water had you off your feet %s. I saw one. It was very good.",
	"path": "Cut your own way for Juno. She noticed. She doesn’t, as a rule.",
	"no_path": "Never cleared her a way. She stood and watched you heave. I believe she enjoyed it.",
	"clean": "And every stick landed where it should. Not one down the river.",
	"lost": "Good timber went down the river, %s of them. Someone downstream is warm this winter.",
	"satchel": "Bought a satchel off me, too. The one sound decision in this valley.",
	"no_satchel": "Never did buy my satchel. I’m not hurt. I’m a bit hurt.",
	"good": "The water runs. They all say so, and I never heard them agree before.",
	"good_end": "The cottage is yours, for life. It’s written.",
	"grumble": "The water runs. Mostly where it ought to. So they say, with remarks.",
	"grumble_end": "The cottage is yours, with a grumble, which I have also written down.",
	"last": "Go on home.",
}

var turns := {}        # who and case -> how many of those lines have gone by
var last := {}         # who -> the last thing they said

## The next of these for this person: round the list, never the same twice running.
func pick(who: String, what: String, lines: Array) -> String:
	var i: int = turns.get(who + what, 0)
	if lines.size() > 1 and lines[i % lines.size()] == last.get(who):
		i += 1
	turns[who + what] = i + 1
	last[who] = lines[i % lines.size()]
	return last[who]

## Which cases hold, the most pressing first. `facts`: {lying: bool}
func moods(tale: RefCounted, facts := {}) -> Array:
	var flood := _latest(tale, ["flood"])
	var done := _latest(tale, ["finished"])
	var running := _latest(tale, ["running"])
	var out := []
	if flood >= 0 and flood > maxi(done, running) and tale.day - int(tale.events[flood][2]) <= 2:
		out.append("flood")
	if facts.get("lying", false):
		out.append("lying")
	var moved := maxi(_latest(tale, ["log_out"]), maxi(done, maxi(running, _latest(tale, ["work"]))))
	var since: int = tale.day - (int(tale.events[moved][2]) if moved >= 0 else 1)
	if since >= 2 and not tale.has("finished", {jam = 4}):
		out.append("days")
	if done >= 0 and tale.day - int(tale.events[done][2]) <= 1 and not tale.has("flood", {jam = tale.events[done][1].get("jam")}):
		out.append("well")
	if running >= 0 and not tale.has("finished", {jam = tale.events[running][1].get("jam")}):
		out.append("running")
	if tale.has("finished", {jam = 0}):
		out.append("wheel")
	if tale.has("log_out"):
		out.append("working")
	out.append("waiting")
	return out

## Changes whenever there is something new to remark on.
func news_of(tale: RefCounted, facts := {}) -> String:
	var mood: String = moods(tale, facts)[0]
	var cause: Array = {"flood": ["flood"], "well": ["finished"], "running": ["running"]}.get(mood, [])
	return mood + str(_latest(tale, cause))

func remark(who: String, tale: RefCounted, facts := {}) -> String:
	if who == "bram" and Juno.done(tale):
		return pick(who, brams(tale), Words.BRAM[brams(tale)].lines)
	if who == "bram" and Juno.now(tale) == "slow" and slow_day != tale.day and slowed < Words.SLOWING.size():
		slow_day = tale.day
		slowed += 1
		last[who] = Words.SLOWING[slowed - 1]
		return last[who]
	var mood: String = moods(tale, facts)[0]
	if who == "thomas" and mood == "flood" and tale.events[_latest(tale, ["flood"])][1].get("jam", 0) != 0:
		return pick(who, "elsewhere", FLOOD_ELSEWHERE)
	return pick(who, mood, CASES[mood][who])

func _latest(tale: RefCounted, what: Array) -> int:
	for i in range(tale.events.size() - 1, -1, -1):
		if tale.events[i][0] in what:
			return i
	return -1

static func times_word(n: int) -> String:
	return ["not at all", "once", "twice", "three times", "four times", "five times"][n] if n < 6 else "more times than I could write"

static func number_word(n: int) -> String:
	return ["none", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve"][n] if n < 13 else str(n)

## The last gathering, from what really happened: [who, words] in turn. `facts`: {satchel: bool, name: -1 to 1, tongue: bool}
func closing(tale: RefCounted, facts := {}) -> Array:
	var floods: int = tale.times("flood")
	var his: int = tale.times("flood", {jam = 0})      # over Thomas's own grass
	var lost: int = tale.times("log_out", {by = "water"})
	var swept: int = tale.times("swept")
	var out := [["edgar", CLOSE.open]]
	out.append(["joan", CLOSE.wheel if tale.has("finished", {jam = 0}) else CLOSE.no_wheel])
	out.append(["thomas", CLOSE.dry if his == 0 else CLOSE.wet_once if his == 1 else CLOSE.wet_often % times_word(his)])
	if floods > his:
		out.append(["perry", CLOSE.elsewhere % times_word(floods - his)])
	out.append(["thomas", CLOSE.channels if tale.has("helped", {who = "thomas"}) else CLOSE.no_channels])
	out.append(["perry", CLOSE.quick if tale.day <= 6 else CLOSE.slow % number_word(tale.day)])
	if swept > 0:
		out.append(["perry", CLOSE.swept % times_word(swept)])
	out.append(["bram", CLOSE.path if tale.has("helped", {who = "bram"}) else CLOSE.no_path])
	out.append(["bram", CLOSE.clean if lost == 0 else CLOSE.lost % number_word(lost)])
	out.append(["pike", CLOSE.satchel if facts.get("satchel", false) else CLOSE.no_satchel])
	var name: int = facts.get("name", 0)
	for who: String in ended:
		if Words.CLOSE_WITH[ended[who]].has(who):
			out.append([who, Words.CLOSE_WITH[ended[who]][who]])
	if name != 0 or facts.get("tongue", false):
		out.append_array(Words.CLOSE_NAME["ill" if name < 0 else "tongue" if facts.get("tongue", false) else "well"])
	var grumble := floods >= 2 or lost >= 3 or name < 0
	out.append(["edgar", CLOSE.grumble if grumble else CLOSE.good])
	out.append(["edgar", CLOSE.grumble_end if grumble else CLOSE.good_end])
	out.append(["joan", CLOSE.last])
	return out

# ---- talk you steer ----

const OVER := ["ferryman", "foreman"]      # over the hill, where you do not stay for days on end
const SOON := 0.25           # so with them the next step is only this much of a day off

var open := {}               # what lies between you and somebody now: {who, what: step, ask or over, ex, i, last}
var step := {}               # who -> how many steps of their story have gone by
var stepped := {}            # who -> when the last one did, in days
var tones := {}              # who -> {kind, dry, rude}, in their own story only
var ended := {}              # who -> "well" or "ill"
var spoken := {}             # who -> the news you have already been over with them
var topics := {}             # who, topic and tone -> true
var asked := {}              # who -> true, once they have asked their favour
var promised := {}           # who -> the day it is due by
var greeted := {}            # who -> the last day they did
var owed := {}               # who -> [what they mean to say to you about it]
var told := {}               # which jobs have been said plainly
var remarked := {}           # who -> true, once they have said that you are a woman
var slowed := 0              # how much Bram has said of Juno getting slow, and the day he last did
var slow_day := 0
var juno_told := ""          # how he told you that she had died: well, plain or ill
var juno_there := false      # and he asked you to come along, and has more to say there
var heard := {}              # who has spoken to you of her

## The one that goes on from day to day, and over the hill.
static func of(tale: RefCounted) -> RefCounted:
	if not tale.kept.has("talk"):
		tale.kept.talk = new()
	return tale.kept.talk

## Which topic holds with this person.
func topic(who: String, tale: RefCounted, facts := {}) -> String:
	if who in OVER:
		return "good" if tale.has("finished", {jam = 4}) else "slow"
	var mood: String = moods(tale, facts)[0]
	return mood if mood in ["flood", "lying"] else "good" if mood in ["well", "running", "wheel"] else "slow"

func _news(who: String, tale: RefCounted, facts: Dictionary) -> String:
	return topic(who, tale, facts) + (str(_latest(tale, ["flood"])) if who not in OVER else "")

func _flag(what: String, tale: RefCounted) -> bool:
	match what:
		"wheel": return tale.has("finished", {jam = 0})
		"channels": return tale.has("helped", {who = "thomas"})
		"great": return tale.has("finished", {jam = 4})
	return false

func _opening(words: Variant, tale: RefCounted) -> String:
	if words is String:
		return words
	for k: String in words:
		if _flag(k, tale):
			return words[k]
	return words[""]

## You have been hard on them, taking one time with another.
func sour(who: String) -> bool:
	var t: Dictionary = tones.get(who, {})
	return t.get("rude", 0) >= 2 and t.get("rude", 0) > t.get("kind", 0)

## The next step of their own story, or nothing if it is not time for it. `at` is the day, and how much of it is gone.
func next_step(who: String, tale: RefCounted, at: float) -> Dictionary:
	if ended.has(who) or not Words.THREADS.has(who) or (who == "bram" and Juno.done(tale)):
		return {}
	if stepped.has(who):
		var was: float = stepped[who]
		if (at - was < SOON) if who in OVER else (int(at) <= int(was)):
			return {}
	var story: Dictionary = Words.THREADS[who]
	var n: int = step.get(who, 0)
	if n < story.steps.size() and not (who in OVER and _flag("great", tale)):
		return story.steps[n]
	if story.has("needs") and not ended.has(story.needs):
		return {}
	return story["ill" if sour(who) else "well"]

## What they would go on to now: that you are a woman, which they get over first, or their own story.
func _next(who: String, tale: RefCounted, at: float) -> Dictionary:
	if Words.WOMAN.has(who) and not remarked.has(who) and tale.has(Words.WOMAN[who].from[0], Words.WOMAN[who].from[1]):
		return Words.WOMAN[who]
	return next_step(who, tale, at)

func _begin(who: String, s: Dictionary, tale: RefCounted) -> String:
	if s == Words.WOMAN.get(who, {}):
		remarked[who] = true
		open = {who = who, what = "aside", ex = s.ex, i = 0, last = ""}
		last[who] = s.open
		return s.open
	open = {who = who, what = "step", ex = s.ex, i = 0, last = "ill" if s == Words.THREADS[who].ill else "well" if s == Words.THREADS[who].well else ""}
	last[who] = _opening(s.open, tale)
	return last[who]

func _step_done(who: String, at: float) -> void:
	stepped[who] = at
	step[who] = int(step.get(who, 0)) + 1
	if open.last != "":
		ended[who] = open.last

func can_ask(who: String, tale: RefCounted) -> bool:
	if asked.has(who) or not Words.ASKS.has(who) or (who == "bram" and Juno.done(tale)):
		return false
	var a: Dictionary = Words.ASKS[who]
	return tale.has(a.from[0], a.from[1]) and (a.kept_by.is_empty() or not tale.has(a.kept_by[0], a.kept_by[1])) and not (who == "perry" and ended.has(who))

## They have something to say to you without being asked. "" if not.
func call_out(who: String, tale: RefCounted, at: float) -> String:
	if owed.has(who) and who == "bram" and Juno.done(tale):      # what he had to say of her no longer matters
		owed.erase(who)
	if owed.has(who):
		var words: String = owed[who]
		owed.erase(who)
		return words
	if can_ask(who, tale):
		asked[who] = true
		open = {who = who, what = "ask", ex = [Words.ASKS[who].ex], i = 0, last = ""}
		return Words.ASKS[who].open
	var s := _next(who, tale, at)
	return _begin(who, s, tale) if not s.is_empty() else ""

func has_call(who: String, tale: RefCounted, at: float) -> bool:
	return (owed.has(who) and not (who == "bram" and Juno.done(tale))) or can_ask(who, tale) or not _next(who, tale, at).is_empty()

## You say something to them, in one of three ways. {you, them, then (what they go on to of themselves, or ""), mark}
func speak(who: String, how: String, tale: RefCounted, facts := {}, at := 1.0) -> Dictionary:
	if open.get("who", "") != who:
		open = {}
	if not Words.PASS.has(who):
		return _villager(who, how)
	if who == "bram" and Juno.done(tale) and open.get("what", "over") == "over":
		return _bram(how, tale)
	if open.get("what", "over") != "over":
		var pair: Array = open.ex[open.i][how]
		if open.what == "step":
			var t: Dictionary = tones.get_or_add(who, {kind = 0, dry = 0, rude = 0})
			t[how] += 1
		elif open.what == "ask" and how == "kind":
			promised[who] = tale.day + int(Words.ASKS[who].days)
		var out := _said(who, pair)
		if open.what == "ask" and how != "rude":
			out.then = _plainly(who)
		open.i += 1
		if open.i >= open.ex.size():
			if open.what == "step":
				_step_done(who, at)
			open = {who = who, what = "over"}
		return out
	var on: String = topic(who, tale, facts)
	var news := _news(who, tale, facts)
	var of_it: Dictionary = Words.TOPICS[who].get(on, {})
	var next := _next(who, tale, at) if open.is_empty() else {}
	if open.is_empty() and spoken.get(who) != news and not of_it.is_empty() and not topics.has(who + on + how):
		spoken[who] = news
		topics[who + on + how] = true
		var out := _said(who, of_it[how])
		open = {who = who, what = "over"}
		if not next.is_empty():
			out.then = _begin(who, next, tale)
		return out
	if not next.is_empty():
		return {you = pick("you", "hello" + how, Words.HELLO[how]), them = _begin(who, next, tale), then = "", mark = ""}
	open = {who = who, what = "over"}
	return {you = pick("you", "part" + how, Words.PART[how]), them = pick(who, "pass" + how, Words.PASS[who][how]), then = "", mark = ""}

## After a favour is asked: exactly what it is, unless they have said it already.
func _plainly(who: String) -> String:
	var a: Dictionary = Words.ASKS[who]
	if a.has("job"):
		if told.has(a.job):
			return ""
		told[a.job] = true
		last[who] = Words.JOBS[a.job].words
		return last[who]
	if a.has("plain"):
		last[who] = a.plain
	return a.get("plain", "")

## The job this person has for you and has not yet told you of, in plain words. "" if none. `keep`: only asking.
func job(who: String, tale: RefCounted, keep := false) -> String:
	var of_her := _of_juno(who, tale, keep)
	if of_her != "":
		return of_her
	for id: String in Words.JOBS:
		var j: Dictionary = Words.JOBS[id]
		if j.who == who and not told.has(id) and tale.has(j.from[0], j.from[1]) and not tale.has(j.until[0], j.until[1]):
			if not keep:
				told[id] = true
				last[who] = j.words
			return j.words
	return ""

func _said(who: String, pair: Array) -> Dictionary:
	last[who] = pair[1]
	last.you = pair[0]
	return {you = pair[0], them = pair[1], then = "", mark = pair[2] if pair.size() > 2 else ""}

## You went off, or said nothing: they make do without. Returns what they say of it.
func dropped(who: String, walked: bool, at: float) -> String:
	if open.get("who", "") != who or open.what == "over":
		return ""
	if open.what == "step":
		if open.i > 0:
			_step_done(who, at)      # as much of it as you wanted
		else:
			stepped[who] = at        # another day
	var was: String = open.what
	open = {}
	last[who] = (Words.BRAM.left if walked else Words.BRAM.quiet) if was == "juno" else (Words.LEFT if walked else Words.QUIET)[who]
	return last[who]

func close() -> void:
	open = {}

## The first word of the day from someone your name has reached. "" if it has not, or they have said it.
func greeting(who: String, name: int, tale: RefCounted) -> String:
	var day: int = tale.day
	if name == 0 or greeted.get(who, 0) == day or (who == "bram" and Juno.done(tale)):
		return ""
	greeted[who] = day
	last[who] = Words.GREET["well" if name > 0 else "ill"][who]
	return last[who]

## Your word, kept or broken by now: [who, "kept" or "broken"]. They will bring it up when next they see you.
func reckon(tale: RefCounted, morning := false, lying := false) -> Array:
	var out := []
	for who: String in promised.keys():
		var a: Dictionary = Words.ASKS[who]
		var how := ""
		if a.kept_by.is_empty():
			how = ("broken" if lying else "kept") if morning else ""
		elif tale.has(a.kept_by[0], a.kept_by[1]):
			how = "kept"
		elif tale.day > int(promised[who]):
			how = "broken"
		if how != "":
			promised.erase(who)
			owed[who] = a[how]
			out.append([who, how])
	return out

# ---- the village ----

## Whose words somebody in the village has.
static func voice(who: String) -> String:
	var plain := who.to_lower().rstrip("0123456789 ")
	return plain if Words.VILLAGE.has(plain) else "anyone"

func _villager(who: String, how: String) -> Dictionary:
	var pairs: Array = Words.VILLAGE[voice(who)][how]
	var i: int = turns.get(who + how, 0)
	turns[who + how] = i + 1
	open = {who = who, what = "over"}
	return _said(who, pairs[i % pairs.size()])

## What somebody in the village says when you click them.
func passing(who: String, tale: RefCounted) -> String:
	var now := "after" if tale.has("running", {jam = 0}) or tale.has("finished", {jam = 0}) else "before"
	return pick(who, now, Words.VILLAGE[voice(who)][now])

# ---- Juno ----

## Which of Bram's words hold, now that her work is done.
func brams(tale: RefCounted) -> String:
	var how := Juno.now(tale)
	return how if how != "gone" else "after_ill" if juno_told == "ill" else "after"

func _bram(how: String, tale: RefCounted) -> Dictionary:
	if Juno.now(tale) == "gone" and juno_told == "":
		var lines := tell_juno(tale)
		return {you = pick("you", "hello" + how, Words.HELLO[how]), them = lines[0], then = " ".join(lines.slice(1)), mark = ""}
	var on := brams(tale)
	open = {who = "bram", what = "over"}
	if not topics.has("bram" + on + how):
		topics["bram" + on + how] = true
		return _said("bram", Words.BRAM[on][how])
	return {you = pick("you", "part" + how, Words.PART[how]), them = pick("bram", on + "pass" + how, Words.BRAM[on].part[how]), then = "", mark = ""}

## How you have been with the two of them: well, ill, or neither.
func manner(tale: RefCounted) -> String:
	if sour("bram") or ended.get("bram", "") == "ill":
		return "ill"
	var t: Dictionary = tones.get("bram", {kind = 0, rude = 0})
	return "well" if t.kind > t.rude or (Name.of(tale).to("bram") > 0 and t.rude == 0) else "plain"

## He tells you, once. The lines, in turn; then it is for you to say something, or not.
func tell_juno(tale: RefCounted) -> Array:
	juno_told = manner(tale)
	juno_there = juno_told == "well"
	open = {who = "bram", what = "juno", ex = [Words.LAST_OF_JUNO[juno_told]], i = 0, last = ""}
	return Words.LAST_OF_JUNO[juno_told].open

func _of_juno(who: String, tale: RefCounted, keep: bool) -> String:
	if Juno.now(tale) != "gone" or heard.has(who) or not Words.HEARD.has(who):
		return ""
	if juno_told == "":                       # it is for Bram to tell
		if heard.has("bram") or manner(tale) == "well" or who in ["will", "dick", "pike"]:
			return ""
		if not keep:
			heard.bram = true
			last[who] = Words.SEE_BRAM
		return Words.SEE_BRAM
	if not keep:
		heard[who] = true
		last[who] = Words.HEARD[who]
	return Words.HEARD[who]

## A price as folk say it.
static func pence(n: int, small := false) -> String:
	var words: String = Words.PENCE[n] if n < Words.PENCE.size() else str(n) + " pence"
	return words.to_lower() if small else words
