extends RefCounted
## Everything the neighbours say, as plain lines, and the rules for which of it is said. Nothing drawn.
## All of it is a trial. Rewrite the words freely; the code only looks at the names on the left.
## who: edgar (the steward), thomas (dry meadow), perry (bogged meadow), joan (the miller), bram, pike.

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
	["joan", "And nothing to do with them, by the look.", 2.0],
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
	["edgar", "Clear this stream and there’s a cottage beyond the wood to live in while you do."],
	["edgar", "If they can say at the next gathering that the water runs, it’s yours for life."],
	["edgar", "Well? A yes will do. I’ve wet feet coming."],
]

## While he waits for an answer.
const PROMPT := ["Yes or no? I’ve a master to disappoint by noon.", "The offer stands. So, unfortunately, do I.", "Say the word, or shout it. Everyone else does."]

const YES := [
	["edgar", "Good. I’ll write you down before you think about it."],
	["perry", "Mind the jam. It’s been holding since before I was married."],
	["thomas", "Go easy. Loose it all at once and you’ll drown what I’ve got left."],
	["joan", "Come by the mill when there’s water. Not before, I’ll only weep."],
	["edgar", "Then we’re done. Same complaints at the next gathering."],
]

## If the stream runs and you never said a word.
const UNSAID := [
	["edgar", "You never did say yes. The water’s running. I’ll take that for one."],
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
		"thomas": ["Not one rush over my grass. I was braced for it.", "You took it down like a man unstacking his own plates. Good."],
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
	["edgar", "The way is past the gate at the parish bound. I’ll see that it’s untied."],
	["edgar", "I don’t ask. I only mention it, in your hearing, slowly."],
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

## The last gathering, from what really happened: [who, words] in turn. `facts`: {satchel: bool}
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
	var grumble := floods >= 2 or lost >= 3
	out.append(["edgar", CLOSE.grumble if grumble else CLOSE.good])
	out.append(["edgar", CLOSE.grumble_end if grumble else CLOSE.good_end])
	out.append(["joan", CLOSE.last])
	return out
