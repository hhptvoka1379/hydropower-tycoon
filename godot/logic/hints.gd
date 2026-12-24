extends RefCounted
## What Hob has to say, and when he may say it. Nothing drawn and no clock of its own: hob.gd tells it the time.
## A key or a thing to do stands between stars, and is written larger.

const QUIET := 60.0          # never twice in this many seconds, unless you call him or a knot fails
const AGAIN := 200.0         # and a thing you still have not done is said once more after this
const STUCK := 90.0          # with nothing got done he comes, and then not again for twice as long, and twice that

const SAY := {
	walk = ["*W A S D*, that’s walking. *Shift*, that’s running. Go on, they’re shouting about something."],
	edgar = ["That one, in black. That’s Edgar. *Click* him and the work’s yours. Mind, then it’s yours."],
	listen = ["Let them grumble it out. Go and stand nearer. Then *click* the one in black."],
	talk = ["You’ve a tongue? *1* is kind, *2* is dry, *3* is rude. I only ever use the one."],
	map = ["*P*. That’s your map, and the numbers on it are your jobs. Press a *number* and you’re there."],
	bleed = ["*O* till you’ve the long rod. *Click* low, at the foot of it. She’ll bleed off slow. Fast is how you drown.", "The rod, I said. *O*, then *click* the bottom of the heap. Three good shoves, no more."],
	brush = ["All twigs, that one. *O* for the billhook, *click* the twigs, and let it swing. One good chop."],
	lever = ["*O* for the lever. *Click* that top one, once, and put your back in it. Tops first. Never the bottom. Never.", "Up here! This one. *O* for the lever and *click*. A big heave, and then another. No pecking."],
	loose = ["This one’s loose. *Click* the end of it, walk it up the bank, *click* and it lies. Not on your foot.", "Still here, this one. *Click* it, walk, *click*. It’s a log, not a cow."],
	whistle = ["That’s me whistling for the lads. *Click* this one and walk: they’ll take the other end. *Click*, and it lies."],
	hands = ["Too fat for one, so I’ve whistled up two. *O* till the lever’s away, *click* it, wait for the lads, and walk."],
	heavy = ["Too fat for you. *O* for the rope, *click* it, and it’s Juno’s. She likes a fat one."],
	pry = ["Too fat to drag. *O* for the lever, stand on the wet side of it, and *click*. It rolls the way you face.", "*Lever*. Wet side. Face the bank. *Click*, and wait for it to roll. Then again. Slow? Buy a horse."],
	tow = ["Fat, but it’s swimming, so it’s light. *Click* it, haul it to the bank till it sticks. Then the *lever*."],
	held = ["Got it? Walk. *Click* again and it’s down. Lay it beside another and you’re halfway to a bunch."],
	three = ["Three together! *O* till you’ve the rope. *Click* this one. That’s a bunch, that is.", "Rope. *O*. This one. *Click*. I’ll stand on it till you do."],
	horse = ["That wants a horse. Bram’s got one. *Click* him: eightpence the day, and she’s worth nine."],
	poor = ["No pence, no horse. So *drag* them to the pile yourself. Wage comes at half past five."],
	tie = ["Now it’s Juno’s. Rope in your hand, *O*, and *click* the bunch."],
	clear = ["Not with the lads down there! *U*, turn it to “Stand clear!”, *click*. Then pull."],
	pull = ["Tied? Good. *U*, turn it to “Pull!”, and *click*. Then stand well out of it."],
	last = ["%s more in the water and she’s done. *That way*, by the red rag. I’m not wet for my health."],
	straw = ["That’s your *roof* you’re carrying. Home with it! This way. Or *P*, and press the number."],
	hazel = ["Pegs next, or it’ll all blow to Norwich. *O* for the billhook, *click* that hazel, three rods of it."],
	ladder = ["*Click* the hole up there and the ladder comes to it. *Click* again and up you go."],
	hole = ["Now *click* the hole. Straw. *Click* again. Peg. Straw, peg, straw, peg, till I can’t see in."],
	pegs = ["Out of pegs. *Click* the ladder and you’re down. Then the hazel again, with the *billhook*."],
	down = ["This side’s sound. *Click* the ladder and you’re down. Then round the back: there’s another hole."],
	bed = ["Owls are up. *P*, press the number for your bed, and *click* it. Or sleep in a hedge. I do."],
	wage = ["There’s money lying on your windowsill! *P*, and press its number. I’ve not touched it. Much."],
	way = ["Bram’s road, under all that. *O* for the billhook, *click* what grows: one swing, one bush. *Lever* for the boughs."],
	bough = ["Heavy? Good. *Walk* it off the path and *click* to drop it. Off the path, I said."],
	spade = ["Spade’s on the gate. *Click* it. It won’t bite. I might."],
	dig = ["*Click* the choked ditch with that spade. Start at the stream and work up, or it all fills in again."],
	twine = ["That’s twine. *Click* a log that has two by it and round it goes. *O* puts it away."],
	gate = ["Edgar’s sent word. So *click* the gate, and down the lane with you. It’s a big one, over there."],
	go = ["Legs tired? Mine too, and look at them. Press *\\*, write *go mill*, and you’re there."],
	lads = ["Those two will work for you. *Click* one for his price. *Click* again and he’s bought."],
	thatch = ["Rain’s coming in at yours. Ann has straw by the ricks, in the village. *Click* the heap."],
	next = ["It’s not here you’re wanted. *P*, and press the number that isn’t struck out."],
	idle = ["Nothing wants doing. Sit on a wall. It’s what walls are for."],
	# When the rope will not hold.
	great = ["That? In a bunch? That goes to Juno by itself. *Click* it with the rope and no others by."],
	wet = ["It’s swimming! You can’t rope a thing that’s leaving. *Drag* it up till it lies still."],
	few = ["%s’s not a bunch. Three is. Fetch *this one* and lay it alongside."],
	far = ["Too far off! *This one*. *Click* it, bring it up beside, *click*. Then the rope."],
	swims = ["*This one* here is still swimming. *Drag* it up by the other, and then the rope."],
	none = ["Three make a bunch, and there’s no third. *Lever* another out of the heap."],
}

var kept: Dictionary         # {told = {what: [times, when last]}, spoke, dull, waits}

func _init(kept_: Dictionary) -> void:
	kept = kept_
	for k: String in ["told", "done"]:
		kept.get_or_add(k, {})
	kept.get_or_add("spoke", -1000.0)
	kept.get_or_add("dull", 0.0)
	kept.get_or_add("waits", STUCK)

## May this be said now, as something new? Once, and once more if it is still not done a good while later.
func may(what: String, now: float) -> bool:
	if kept.done.has(what) or now - float(kept.spoke) < QUIET:
		return false
	var t: Array = kept.told.get(what, [0, -1000.0])
	return t[0] == 0 or (t[0] == 1 and now - t[1] > AGAIN)

## You have done it: he need not say so.
func done(what: String) -> void:
	kept.done[what] = true

## Something got done. He leaves you to it.
func stirred(now: float) -> void:
	kept.dull = now
	kept.waits = STUCK

func stuck(now: float) -> bool:
	return now - float(kept.dull) > float(kept.waits) and now - float(kept.spoke) > QUIET

## He says it: the words, a different way the second time if there is one.
func say(what: String, now: float, with: Variant = null) -> String:
	var t: Array = kept.told.get(what, [0, 0.0])
	var ways: Array = SAY[what]
	var words: String = ways[int(t[0]) % ways.size()]
	kept.told[what] = [t[0] + 1, now]
	kept.spoke = now
	if now - float(kept.dull) > float(kept.waits):
		kept.dull = now
		kept.waits = minf(float(kept.waits) * 2.0, STUCK * 8.0)
	return words % with if "%s" in words else words
