extends RefCounted
## What is said when you talk to people with the three keys: 1 kind, 2 dry, 3 rude. Only words live here, so rewrite them freely.
## The rules for which is said when are in talk.gd.
##
## A pair is [what you say, what they answer]. A third word may follow: "liked" (rude, and they laughed: it does your
## name no harm) or "hurt" (it went in, and is told further). {you} is what they call you: you, stranger or neighbour.
## Each answer has to leave the door open for any of the three that may come next, so read down as well as across.

# ---- when nothing in particular is between you ----

## You speak first. What they answer is where their own story has got to.
const HELLO := {
	kind = ["Good day to you.", "How is it with you?", "Are you keeping well?"],
	dry = ["Still upright, I see.", "Here we both are, then.", "I was just passing. Twice."],
	rude = ["What is it now?", "You’re in my road.", "Say it, if you’re going to."],
}

## You take your leave, or as good as.
const PART := {
	kind = ["I’ll not keep you.", "Mind how you go.", "If I’m wanted, I’m by the water."],
	dry = ["Well, this won’t shift timber.", "I’ll leave you to the weather.", "That’s the talking done, then."],
	rude = ["That’s enough of that.", "I’ve heard hens with more to say.", "Stand there, then. See if it helps."],
}

const PASS := {
	joan = {
		kind = ["Keep your feet dry. That’s all anyone can do.", "Get along. You’ve a stream to see to, and I’ve a floor."],
		dry = ["Off you go, before one of us says something.", "I’ve had longer talks with the cat. Not better."],
		rude = ["I’ve been growled at by millstones. Go and have your dinner.", "You’ll feel that one at about four in the morning."],
	},
	thomas = {
		kind = ["You do the same.", "There’s not many stop to say so."],
		dry = ["That’ll do us till Sunday.", "We’ve said too much as it is."],
		rude = ["I’d a cow like you. She’s a pair of boots now.", "You’ll find the stream where you left it."],
	},
	perry = {
		kind = ["If I’m not here, try the deep end.", "You’re too good to me. I’d look into that."],
		dry = ["I’ll keep that one and use it on Tom.", "And they say I’m poor company."],
		rude = ["I’ve been called worse by better ducks.", "There’s the bog, if you want somewhere to put that."],
	},
	edgar = {
		kind = ["I shall make a note of it.", "Good day. That was very nearly a conversation."],
		dry = ["Quite so. I shall put it under ‘other business’.", "I find I have nothing to add, and have added it."],
		rude = ["I have a column for that.", "You will want something of me by Friday. I mention it."],
	},
	bram = {
		kind = ["Aye. And you.", "She’d say the same, if she’d done chewing."],
		dry = ["Walk on, then.", "I’ve had less sense out of drovers. Not much less."],
		rude = ["She kicks for less than that.", "Save your breath for the big ones."],
	},
	pike = {
		kind = ["Come again! Bring money, if it’s no trouble.", "Always a pleasure. It’s free, too. I must see about that."],
		dry = ["You’ll be back. I’m the only stall.", "That’s what they all say, and then it rains."],
		rude = ["No charge for that one.", "I’ll put it in the barrel with the rest."],
	},
	will = {
		kind = ["Right you are.", "You want to watch the one on the left. It’s always the one on the left."],
		dry = ["Is that it? I thought there was more coming.", "You talk like my uncle. He’s a sexton."],
		rude = ["Mam says worse, and she likes us.", "I’m telling Dick you said that."],
	},
	dick = {
		kind = ["I will. I do.", "You’re not so bad, close to."],
		dry = ["I don’t know what that means, but I’ll use it.", "Will does that as well. Says things."],
		rude = ["I’ve a frog that does that.", "You’ve gone red."],
	},
	ann = {
		kind = ["And you. Come by when you’re short of straw, or only short.", "Bless you. Mind the wind on that side."],
		dry = ["I’ve straw to see to. It’s better company than it looks.", "Is that so. There’s always something."],
		rude = ["You’ve chaff in your hair. I wasn’t going to say.", "It was a quiet day till now."],
	},
	ferryman = {
		kind = ["Go easy. It’s deeper than it looks. Most things are.", "Come back and tell me how it is out there."],
		dry = ["I’ll be here. I generally am.", "That’s us landed, then."],
		rude = ["I’ve put better than you over the side.", "It’s a wide river. We needn’t stand so near."],
	},
	foreman = {
		kind = ["Right. Good.", "You’ll do. Go on."],
		dry = ["Ha.", "I’ve men to shout at. You’ll excuse me."],
		rude = ["I’ve split harder than you before breakfast.", "Say it to the saw."],
	},
	hayward = {
		kind = ["I’ll be here. It’s what they pay me for.", "And you. It’s good to see a face with nobody’s cattle behind it."],
		dry = ["I’ll tell the gate.", "That’s more than I’ve said since Sunday."],
		rude = ["It opens the same for rude folk. I’ve complained of it.", "I’m paid to lean, not to listen."],
	},
}

## You walked off in the middle; and you stood there and said nothing.
const LEFT := {
	joan = "Off, then. I’ll finish it to the wall.",
	thomas = "I’ll tell it to the ditch. It stays put.",
	perry = "That was my best one coming, and you’ve missed it.",
	edgar = "I was speaking. I believe I was.",
	bram = "That’s us told, Juno.",
	pike = "There was a bargain in the next part!",
	will = "Oi! I’d not finished!",
	dick = "Bye, then.",
	ann = "Well. That’s the wind for you.",
	ferryman = "They all go off like that, once they’re over.",
	foreman = "And they say my men don’t listen.",
	hayward = "Mind the lane.",
}
const QUIET := {
	joan = "No matter. I was only saying it aloud.",
	thomas = "No. I’d not know what to say to it either.",
	perry = "Nothing? I’ve been to buryings that went better.",
	edgar = "I shall enter that as ‘no reply’.",
	bram = "She does that too. Stands there. You get used to it.",
	pike = "No hurry. I’ve only the one customer.",
	will = "Never mind. It’ll keep.",
	dick = "You can say something. It’s free.",
	ann = "I talk to the rick as well. It’s much the same.",
	ferryman = "The river’s like that. You say a thing to it and it goes by.",
	foreman = "Deaf. It’ll be the sawing.",
	hayward = "I’ll put that down as a no.",
}

## The first word of the day, once your name has gone before you.
const GREET := {
	well = {
		joan = "There you are. I was only now saying so to the wheel.",
		thomas = "Come in by the wall, {you}. It’s out of the wind.",
		perry = "Look out, it’s somebody useful.",
		edgar = "Good day. I say that, and find I mean it.",
		bram = "Juno heard you coming. Ears up and all.",
		pike = "My best customer! I’ve told the others.",
		will = "Is there work? We’d sooner it was you.",
		dick = "It’s you! I’ll tell Will. No, he’s seen.",
		ann = "They speak kindly of you at the well, {you}. That’s a hard place to be spoken of.",
		ferryman = "You’ve been talked of, {you}. It came down the river ahead of you.",
		foreman = "You’re the one, are you? They say you know which end of a log is which.",
		hayward = "They said to let you by and be civil. I was only going to do the one.",
	},
	ill = {
		joan = "Oh. It’s you. I’d hoped it was rain.",
		thomas = "If it’s trouble, I’ve got some.",
		perry = "I’d get up, but I’d have to mean it.",
		edgar = "I have been hearing about you. I have had to buy more paper.",
		bram = "She’s laid her ears back. I’d stand over there.",
		pike = "Ready money only, from you. It’s not personal. It’s a bit personal.",
		will = "Mam says we’re to see the money first, with you.",
		dick = "I’m not to stand too near you.",
		ann = "I’ve heard you spoken of this week. I was sorry to.",
		ferryman = "I’ve heard. Word comes over that hill faster than folk do.",
		foreman = "You’re the one, are you? I’ll count my tools.",
		hayward = "They said to watch you. I’m watching. Don’t expect a great deal of it.",
	},
}

## What {you} is, by your name: badly spoken of, nobody in particular, well thought of.
const CALLED := ["you", "stranger", "neighbour"]

# ---- the first gathering, and the last ----

## Your answer to Edgar's offer. The first two are a yes.
const OFFERED := {
	kind = ["I’ll do it. And thank you for asking me.", ""],
	dry = ["Mostly a roof is more than I had last night.", ""],
	rude = ["And if I’d sooner have the hedge?", "Then the hedge is yours, for life. That one isn’t written down. The offer stands."],
}

## You speak up while they are saying what you did.
const HUSH := ["Hush. This is the part about you.", "You’ll have your turn. It’s when we’ve all gone home."]

## What Juno is told, and what Bram has to say to it.
const JUNO := {
	kind = ["You’re a good old girl.", "She knows. She likes it said, though. So do I."],
	dry = ["You look the way I feel.", "She’s heard that one. She thinks you look worse."],
	rude = ["Shift, you great larder.", "She’ll remember that. She’ll wait till you’re bending down."],
}

# ---- what they talk of, by how the work stands ----

## slow: not much to show yet. lying: timber left about. flood. good: the water runs.
const TOPICS := {
	joan = {
		slow = {
			kind = ["It’s coming, Joan. It’s only coming slowly.", "I don’t mind slow. It’s nothing at all I can’t abide, and we’d a deal of that before you."],
			dry = ["I’ve been looking at it very hard.", "That’s what the last one did. He looked at it till he went to Bristol."],
			rude = ["Shout at the water, not at me.", "I have. It’s better manners than you, and it still won’t come."],
		},
		lying = {
			kind = ["I’ll have those logs up before dark.", "Good. I’d sooner hear you curse them up here than hear them come knocking at my wheel."],
			dry = ["They’re resting.", "They’ll rest in my wheel, first good rain. Then we’ll all have a rest."],
			rude = ["Walk round them, then.", "I’m sixty-four. I’ll go down like a sack of meal, and you’ll carry me home like one."],
		},
		flood = {
			kind = ["Did it do you any harm?", "It went by the door in a great hurry and never stopped to grind a thing. No. Ask Thomas, and take your hat off first."],
			dry = ["You did say you wanted water.", "By the cupful. You sent the whole week’s round at once."],
			rude = ["It’s only water.", "It’s only water I had a cousin out of, by the hair. Take the top off first, next time."],
		},
		good = {
			kind = ["That’s a better sound.", "It is. I’ve stood here with a cloth in my hand since breakfast, listening, and dusted nothing."],
			dry = ["I hope it won’t keep you awake.", "It will. I’ll lie there wide awake all night and never have been so comfortable."],
			rude = ["You’ll find something wrong with it.", "Give me a day. No, I have it. It’s too loud in the left ear.", "liked"],
		},
	},
	thomas = {
		slow = {
			kind = ["I’ll get there, Thomas.", "I know you will. It’s the grass I’m not sure of. Nobody’s told it."],
			dry = ["The jam’s thinking it over.", "Then it’s ahead of the rest of us. Has it said anything?"],
			rude = ["You’ve two arms. Come down and use them.", "I’ve one back. I lent it to that stream every spring till I was fifty, and I’ve not had it returned."],
		},
		lying = {
			kind = ["I’ll clear them out of your way.", "Do that. I’m not a hard man. I’ve only a soft meadow."],
			dry = ["I’d thought of them as a fence.", "I’ve a fence. It’s had the goodness to stand up."],
			rude = ["They’re doing your grass no harm.", "They’re doing it no good either, and that’s all I’ve asked of anything this year."],
		},
		flood = {
			kind = ["That got away from me. I’m sorry for it.", "Aye, well. You’re the first that’s said so. The water never did."],
			dry = ["It came on quicker than I’d planned.", "You’d a plan? I’d have come out and watched it go by."],
			rude = ["Grass likes water.", "It likes a drink. It doesn’t like being held under.", "hurt"],
		},
		good = {
			kind = ["There’s your water.", "There it is. I put my hand in it. Don’t tell Perry, he’ll want to know was it his."],
			dry = ["I suppose you’d like it warmer.", "I’d like it in August. It’ll do. It’ll do very well. That’s as much as you’ll get, so take it home with you."],
			rude = ["You might say thank you.", "I might. I’ve been walking round it since morning, trying to find which end you pick it up by.", "liked"],
		},
	},
	perry = {
		slow = {
			kind = ["I’ll have your meadow dry yet.", "Take your time. I’ve got to know the ducks. There’d be a parting."],
			dry = ["I’m following your example.", "Then God help us. One of me is custom. Two’s a calamity."],
			rude = ["You could lift a stick yourself.", "I could. I did, once. You’d be surprised what comes of it."],
		},
		lying = {
			kind = ["I’ll see to those logs.", "There’s no shame in it. Put one on top of another and folk take it for a plan."],
			dry = ["I heard you were partial to timber lying about.", "Who said so? Who said that? Ha. No. Leave it where you like."],
			rude = ["You’re a fine one to talk.", "I’m the finest. Of things left lying, I could sing you the psalm."],
		},
		flood = {
			kind = ["Nobody was hurt?", "Only Tom’s opinion of you, and that was never a big thing. It’ll grow back."],
			dry = ["I thought they’d like a change.", "They’ve gone off change. I’ve been offering them a bog since Michaelmas, and not one taker."],
			rude = ["Don’t you laugh.", "I’m not. It’s how my face goes. It’s a rotten thing, isn’t it, when it’s gone and you can’t call it back."],
		},
		good = {
			kind = ["There’ll be grass under that, Perry.", "So I’m told. I’ll have to do something with it, I suppose. I’d got out of the way of having a meadow."],
			dry = ["The ducks will be going to law.", "They’ve a case. I’d speak for them."],
			rude = ["You did nothing for it.", "I did worse than nothing. I stood about, I mean. You did it well. There, I’ve said it plain, the once."],
		},
	},
	edgar = {
		slow = {
			kind = ["You’ll have something to write soon.", "I have a page ready. I have ruled the lines. It is the best part of my day, ruling the lines."],
			dry = ["How’s the paper?", "White. It is the whitest it has been since I took the post."],
			rude = ["Write down that I’m busy.", "I have written down that you say so."],
		},
		lying = {
			kind = ["I’ll have it stacked by night.", "Then I shall not have seen it until morning. I am very slow to see a thing when I am asked nicely."],
			dry = ["What is the court’s word for it?", "Nuisance. It sounds better in Latin, and costs the same."],
			rude = ["Fine me, then.", "I should only be taking it out of the purse I put it in. We should both look foolish."],
		},
		flood = {
			kind = ["I let it go too fast. That was my doing.", "Thank you. Nobody in this valley has ever told me that. I hardly know where to enter it."],
			dry = ["How is ‘incident’ spelled?", "With care."],
			rude = ["Write what you like.", "I write what happened. I find that is usually enough."],
		},
		good = {
			kind = ["The court may have its stream.", "The court will ask who did it. I look forward to that. I so seldom have an answer."],
			dry = ["You’ll miss the old complaints.", "I had eleven ways of writing that nothing had been done. One grows fond of them."],
			rude = ["Put that in your book.", "I have. I used the good ink. I do not know what came over me.", "liked"],
		},
	},
	bram = {
		slow = {
			kind = ["How’s Juno bearing it?", "Eating. She bears most things that way. Give a shout when there’s something worth her getting up for."],
			dry = ["I’m saving the big ones for her.", "She’ll be touched. She’s saving them for you."],
			rude = ["Your horse does less than I do.", "She does. She’s better at it.", "liked"],
		},
		lying = {
			kind = ["Would she fetch those, if I tied them?", "If you tied them. Three, side by side, ends even. She’s not fussy. She’s only right about everything."],
			dry = ["I’ve laid them out for her to choose.", "She’s chosen. She’s chosen that grass over there."],
			rude = ["That’s what your horse is for.", "She’s for pulling. Tidying up after folk is extra, and you’ve not the money."],
		},
		flood = {
			kind = ["Is the horse all right?", "Wet to the hock and wants it known. She’ll do. Most folk ask about the logs."],
			dry = ["It was meant to look like that.", "It did look as if it meant it."],
			rude = ["She’ll dry off, won’t she?", "She will. So will you. I know which of you I’d fetch a blanket for."],
		},
		good = {
			kind = ["Give her a scratch from me.", "Behind the left ear. The right’s for Sundays."],
			dry = ["She looks pleased with herself.", "She thinks she did it. I’d let her."],
			rude = ["And not a word from you.", "That was it. That noise I made. That was the word.", "liked"],
		},
	},
	pike = {
		slow = {
			kind = ["How’s trade?", "Thin. But a cheerful sort of thin. I sold a button on Tuesday, and I’ve been telling people about it since."],
			dry = ["I’m making the stream last.", "That’s the way. Never sell all your stock the first day. I’ve never had to, but that’s the way."],
			rude = ["Have you nothing to do?", "I’ve this. This is it. You’re looking at the whole of it."],
		},
		lying = {
			kind = ["Could you sell them?", "I could sell one. Then I’d be a timber merchant, and there’d be no talking to me."],
			dry = ["Mind you don’t fall over the goods.", "I’ve been over every one of them already. That’s how you get to know goods."],
			rude = ["Pick them up yourself.", "With my back? You’d have it on your conscience. You’ve one somewhere. Everybody has. I may have one in the barrel."],
		},
		flood = {
			kind = ["I hope you lost nothing.", "One bucket. I found three. I’d call that a good flood."],
			dry = ["I did it for trade.", "I knew it! I said to them, that’s somebody with a feeling for buckets."],
			rude = ["Laugh, and you’ll go in after it.", "I can’t swim. I’d be very cheap to drown. I’ll say nothing about it till Thursday."],
		},
		good = {
			kind = ["Folk look happier.", "They do. It’s dreadful. A man with water in his ditch stands and admires it, and buys nothing."],
			dry = ["You’ll be putting your prices up.", "I’d not do that. I’d tie a ribbon on, and see."],
			rude = ["And you’ll say you helped.", "I’ve been saying it since breakfast. You’re in it too. I gave you a good part.", "liked"],
		},
	},
	will = {
		flood = {
			kind = ["Did it catch you?", "It got my shoes. They’d a hole already, so it only went in one way and out the other."],
			dry = ["You wanted a wash.", "That’s what Mam said. You’ve not met. You’d get on."],
			rude = ["You should have moved.", "You should have shouted!"],
		},
		good = {
			kind = ["You can tell them you saw it go.", "I have. I’ve told them twice, and it was bigger the second time."],
			dry = ["What will you do for threepence now?", "There’s always another jam. You look the sort that finds them."],
			rude = ["Don’t stand there grinning.", "I’m not standing. I’m on my way somewhere. I’m only doing it slowly.", "liked"],
		},
	},
	dick = {
		flood = {
			kind = ["Were you frightened?", "No. Is Will there? Then yes."],
			dry = ["You went up that bank like a cat.", "I did, didn’t I? I’d like to have seen it."],
			rude = ["You squealed.", "That was Will. It was somebody near Will.", "liked"],
		},
		good = {
			kind = ["Listen to that.", "I know. I keep thinking somebody’s coming."],
			dry = ["It’ll be all frogs by summer.", "Good. I know a place to put frogs. Will sleeps in it."],
			rude = ["Go and fall in it.", "It’s too shallow now. You’ve spoiled it.", "liked"],
		},
	},
	ann = {
		flood = {
			kind = ["Did it come as far as the village?", "Only the talk of it. That was about up to the knee."],
			dry = ["You’ll have heard, then.", "Twice. Once going by, and once from Pike."],
			rude = ["What are you looking at?", "Somebody who wants straw. You’ve a wet look."],
		},
		good = {
			kind = ["There’ll be meal again, down here.", "There will. There’s been a deal of turnip. I’d not say a word against a turnip, but I’d like to stop."],
			dry = ["You’ll have no more complaining.", "I will, though. They’ll only change the tune."],
			rude = ["Much the village did for it.", "We hoped. It’s tiring work, and nobody brings you a drink."],
		},
	},
	ferryman = {
		slow = {
			kind = ["I’ll have her afloat again.", "Don’t hurry on my account. There’s a good deal goes on in mud, once you sit down to it."],
			dry = ["If it takes me with it, I’ll wave.", "Wave early. It’s when they wave late that I get wet."],
			rude = ["You might lend a hand.", "I’ve only the two, and there’s oars on the ends of them. They’ve grown that way."],
		},
		good = {
			kind = ["There’s your river.", "That’s her. Walked back in as if she’d only been out for milk."],
			dry = ["I hope you kept the oars.", "I kept them. I talked to them, too. That’ll have to stop."],
			rude = ["That’s a crossing you owe me.", "It’s yours. One. You can have it there or back, so think which side you mean to live.", "liked"],
		},
	},
	foreman = {
		slow = {
			kind = ["Which would you have out first?", "Whatever’s on top. I’ve seen men go for the big one at the bottom. I’ve seen where they fetched up, too."],
			dry = ["It’s a good deal of wood.", "You’ve an eye. I’ll tell the men they can stop counting."],
			rude = ["It’s your mess, by rights.", "It’s the storm’s. Mine’s in lengths, with a tarred end."],
		},
		good = {
			kind = ["There’s your oak, loose.", "It is. Half of it’s split and all of it’s wet, and I’ve never been so glad of a mess."],
			dry = ["You’ll want something else to shout about.", "I’ve eight men and a saw pit. I’ll manage."],
			rude = ["You’d still be stood there looking at it.", "I would. I’d got quite good at it. It was well done. Get off my bank before I say it again.", "liked"],
		},
	},
	hayward = {
		slow = {
			kind = ["It’s cold work, standing.", "It’s the standing that’s cold. The work’s no trouble, there isn’t any."],
			dry = ["Busy?", "There was a wren, about eleven."],
			rude = ["A dog could do your work.", "One did. He left.", "liked"],
		},
	},
}

# ---- everyone's own story, a step on each day you ask ----

## `steps` in order, each [open, exchanges]; then `well` or `ill`, by how you have spoken to them so far. `open` is theirs,
## to begin it. Where it depends on what has happened: {"" = otherwise, wheel, channels, great = the great jam is out}.
const THREADS := {
	joan = {
		steps = [
			{open = {"": "Four o’clock again. There’s a deal of night in a night, when nothing’s turning.", "wheel": "I slept till six, and woke in a fright. Thirty years I’ve woken at four."}, ex = [
				{
					kind = ["What was it you listened for?", "The wheel starting. My husband went down in the dark to let the water on, and I lay and waited for the sound."],
					dry = ["Most folk lie awake for thieves.", "What would they take? No, it was for the wheel. My husband went down to let the water on, and I waited for the sound."],
					rude = ["It’s a cock you want, not a wheel.", "I had one. He was late. My husband never was. Down in the dark he went, to let the water on, and I lay and waited."],
				}, {
					kind = ["And then you slept.", "Then I slept. If it turned, he’d not gone in off the boards. They were always wet."],
					dry = ["And was he grateful, for all that listening?", "He never knew of it. The boards were wet, and he couldn’t swim. If it turned, he’d not gone in."],
					rude = ["So you lay warm while he did it.", "I did. I lay there warm, and counted. The boards were wet and he couldn’t swim. You can count quite high.", "hurt"],
				}]},
			{open = "Eleven years he’s been in the churchyard, my husband. They still say what a miller he was.", ex = [
				{
					kind = ["What was he like?", "Loud. Kind. No more notion of a millstone than a hen has. I dressed the stones. He talked to the customers."],
					dry = ["I’ve heard what’s said of millers.", "That they’ve golden thumbs. He’d not have known where to put his. I dressed the stones. He talked to the customers."],
					rude = ["They say he gave short measure.", "He couldn’t have found the measure. I ran that mill. I dressed the stones. He talked to the customers."],
				}, {
					kind = ["Then it was you they were praising.", "Twenty years of it. I stood behind him, flour to the elbow, and thought, well, somebody’s pleased."],
					dry = ["And whose thumb was in the dish?", "What a thing to ask a widow. One part in sixteen I took, as the custom is. In a bad winter I took one in twenty, and told him I’d lost count."],
					rude = ["He got the name and you got the work.", "He’d have given me the name, if I’d asked for it. I never asked. It’s a daft thing to be cross with a gravestone about."],
				}]},
		],
		well = {open = {"": "I heard the wheel this morning, at four. There was no wheel. I lay there and was glad of it all the same.", "wheel": "I sent the boy down to let the water on, and stopped in bed. I heard it start. Nobody had fallen in."}, ex = [{
			kind = ["You might lie later tomorrow.", "I might. There’s only me to fall in now, and I know where the boards are."],
			dry = ["Five o’clock next. Then noon.", "Not noon. Five, perhaps. A body should have something to be up for."],
			rude = ["All those years awake for nothing.", "It was for him. That’s not nothing. It’s only finished."],
		}]},
		ill = {open = "I was up at four, since you’ll want to know. I’ll not say what for. I told you once.", ex = [{
			kind = ["I was sharp with you. I’m sorry for it.", "You were. I’ve had worse from the stones. We’ll say good day, you and I. The rest of him I’ll keep."],
			dry = ["I can be quiet too.", "Then you’ve a use after all."],
			rude = ["I never asked you to.", "No. You only stood there as if you had. I’ll know the difference again."],
		}]},
	},
	thomas = {
		steps = [
			{open = {"": "My father cut channels through the top meadow. Thirty years I’ve let them go.", "channels": "Water in my father’s channels. Thirty years I’d let them go."}, ex = [
				{
					kind = ["There’s always a nearer job.", "There is. That’s what I told him. He’d walk up there of a Sunday and look at them."],
					dry = ["That’s a long rest, for a spade.", "The spade was glad of it. He wasn’t. He never said so. He’d walk up there of a Sunday and look at them."],
					rude = ["So it’s your own doing you’ve no hay.", "Some of it. I’ve neighbours I can blame for the most part, but not for that. He’d walk up there of a Sunday and look at them."],
				}, {
					kind = ["What would he have said, if he’d said it?", "‘They’ll want doing before winter.’ It was always before winter. We never had a quarrel. I’d have liked one."],
					dry = ["A whole sermon, then.", "I’ve sat through easier. He’d come home, hang his hat up, and ask was there any cheese."],
					rude = ["He should have taken a strap to you.", "I was eight and twenty, and he’d one good arm. I’d have held still for it, I think."],
				}]},
			{open = "My boy asked me which cow goes next. I said none. He went and counted them.", ex = [
				{
					kind = ["He’d not have meant it as a slight.", "No. He’s given them names, that’s why. I told him, never name what you may have to sell."],
					dry = ["How many did he make it?", "Six. The same as I did. He’s given them names, the fool. I told him, never name what you may have to sell."],
					rude = ["He knows what your word’s worth, then.", "He can count. I’ll settle for that. He’s given them names, mind. I told him, never name what you may have to sell."],
				}, {
					kind = ["What did your father call his?", "Blossom. Every one, for forty years. That way he never had to say she’d gone."],
					dry = ["What’s the thin one called?", "Thomas. He thinks I’ve not heard."],
					rude = ["Sell the boy and keep the cows.", "I asked about. They wanted a shilling to take him.", "liked"],
				}]},
		],
		well = {open = {"": "I went up and looked at those channels, Sunday. Stood there with my hat on, saying nothing. It was like meeting him.", "channels": "I took the boy up to see the water in the channels. I told him, they’ll want doing before winter."}, ex = [{
			kind = ["He’d have been content with that.", "He’d have asked was there any cheese. There was, as it happens. I’d brought some."],
			dry = ["It’s a short road to being your own father.", "Downhill all the way. I’ve his knees already."],
			rude = ["Say what you mean, next time. It costs nothing.", "It costs a good deal. That’s why none of us could ever do it. I’ll try it on the boy."],
		}]},
		ill = {open = "I told you a thing about my father. I’d like it back.", ex = [{
			kind = ["You can have it. I’ll not use it.", "Well. That’s civil. You dig better than you talk, so we’ll leave it at digging."],
			dry = ["It’s hardly been worn.", "It’s thirty years old, and you’ve had your boots on it."],
			rude = ["I’d forgotten it already.", "Good. Then there’s one of us can."],
		}]},
	},
	perry = {
		steps = [
			{open = "Do you know how many jokes there are about a bog? Eleven. I’ve used nine.", ex = [
				{
					kind = ["You needn’t spend one on me.", "What would we talk of, then? Not the stump. Nobody ever mentions the stump. They’re very good about it."],
					dry = ["Keep one back for when it dries.", "I’ll want it sooner. People will come and stand by that stump. Then I have to be quick."],
					rude = ["I’ve not heard a good one yet.", "Then I’ve eleven left. You’re not looking at the stump, are you? Nobody looks at the stump. They’re very good about it."],
				}, {
					kind = ["What stood on it?", "A willow. A great big one. It came down at Michaelmas. They do that, willows. You’ve only to be standing near with an axe."],
					dry = ["It’s a clean stump, for a storm.", "Isn’t it? It was a tidy sort of storm. It came by on a Tuesday, about dinner time."],
					rude = ["That was an axe.", "Was it? You’ve good eyes. Nobody else in this valley has any eyes at all, and I’ve been that grateful for it."],
				}]},
			{open = "That willow. It went in the stream, and I meant to draw it out on the Monday.", ex = [
				{
					kind = ["Which Monday?", "The next one. It was only ever the next one. Then an ash came down on top of mine, and after that it was everybody’s."],
					dry = ["There’s been a Monday or two since.", "I’ve waved to all of them. Then an ash came down on top of mine, and after that it was everybody’s."],
					rude = ["You drowned your own meadow.", "And dried out Tom’s. I’m thorough. Then an ash came down on top of mine, and after that it was everybody’s."],
				}, {
					kind = ["Have you told Thomas?", "I went to his door. I had it all ready. Then he opened it, and I told him the one about the duck."],
					dry = ["And nobody’s asked.", "Tom did. ‘What began it, Perry?’ Water, I said. He laughed. He’d two more cows then than he has now."],
					rude = ["And you let him sell his cows.", "I held the gate for him while they went through it.", "hurt"],
				}]},
		],
		well = {open = "I told Tom about the willow. I’d a joke ready, in case, and I never used it.", ex = [{
			kind = ["What did he say?", "Nothing, for a good while. Then he said would I give him a hand on Thursday. I’ve never been so glad to be asked for anything."],
			dry = ["That’s a first.", "I know. I felt quite undressed. He said he’d counted the rings on that stump in October. He’d been waiting to see how long I could keep it up."],
			rude = ["About time.", "He said that. He said it was about time in October, too. It’s the longest speech I ever had from him."],
		}]},
		ill = {open = "I’d half a mind to tell Tom about the willow. Then I thought of you, and how it went.", ex = [{
			kind = ["Don’t go by me. Tell him.", "You’d a fair point. You made it with your elbow, that’s all. I’ll see how I feel on Monday."],
			dry = ["I’m honoured.", "Don’t be. I’ve two jokes left, and I’d sooner be laughed at than looked at."],
			rude = ["He’ll hear it from me, then.", "He won’t, though. You’d have to be somebody he listens to."],
		}]},
	},
	edgar = {
		steps = [
			{open = "My master sends you his regards. I was to be sure and give them.", ex = [
				{
					kind = ["That’s good of him.", "It is. It is just the sort of thing he would say. He thinks of the valley often."],
					dry = ["How does he know I’m here?", "He is informed. I write every quarter day. Six pages. He thinks of the valley often."],
					rude = ["He can bring them himself.", "He is much taken up. There is a great deal of London. He thinks of the valley often."],
				}, {
					kind = ["When did he see it last?", "He was nine. He fell off a gate, and was taken home. He speaks of the gate."],
					dry = ["And what does he think of it?", "That it ought to pay more. And there was a gate he was fond of."],
					rude = ["Not so often that he’d come and look.", "No. I have a room aired for him. It has been aired for some years. It is the healthiest room in the county."],
				}]},
			{open = "There has been a letter from London. It says to carry on.", ex = [
				{
					kind = ["You don’t look glad of it.", "It is a good letter. It is well put. I ought to know. I was up till eleven."],
					dry = ["In his own hand?", "In a hand. It is a very like hand. I was up till eleven."],
					rude = ["Show me, then.", "The ink is not. That is, it came a long way, in the wet. I was up till eleven with it."],
				}, {
					kind = ["How long since he truly wrote?", "Three years, last Lady Day. Two lines, about a horse. The rest I have had to guess at."],
					dry = ["He writes a good letter, your master.", "He does, doesn’t he? He has grown fairer as he’s gone on. I have been quite proud of him."],
					rude = ["You wrote it yourself.", "Somebody must. If there is nobody to send his regards, there is nobody to scour a ditch for."],
				}]},
		],
		well = {open = "I put your cottage in my letter. I asked him plainly. Then I sat down and answered plainly.", ex = [{
			kind = ["And his answer?", "Let it be done, he said, and be quick about it. I thought it rather fine of him."],
			dry = ["Did he take much persuading?", "An hour. He is careful with property. I brought him round with the roof."],
			rude = ["So it’s a forged house I’m to have.", "The house is perfectly sound. It is the master who wants mending.", "liked"],
		}]},
		ill = {open = "My master writes that he has heard about you. He is disappointed.", ex = [{
			kind = ["Tell him I’ll mend my manners.", "I shall. He will be slow to believe it. He reads everything twice."],
			dry = ["He writes oftener than he did.", "He finds he has more to say. None of it is long."],
			rude = ["We both know who wrote that.", "Then you know exactly who is disappointed."],
		}]},
	},
	bram = {
		steps = [
			{open = "She’s fourteen, is Juno. She’s been fourteen a good while now.", ex = [
				{
					kind = ["She carries it well.", "Going out, she does. Coming home, she stops at the top of the hill and looks at the view. She never cared for a view."],
					dry = ["What was she before that?", "Thirteen, for years. She stops at the top of the hill now, and looks at the view. She never cared for a view."],
					rude = ["She’s twenty if she’s a day.", "Keep your voice down, she’s only there. She stops at the top of the hill now. Looking at the view, I tell folk."],
				}, {
					kind = ["And what do you do?", "I look at it too. Twenty years up and down that hill, and I’d never once turned round."],
					dry = ["Is it a good one?", "You can see the mill. We give it as long as it needs."],
					rude = ["Sell her while she still walks.", "A man named me a price, at the fair. I’d only to lead her over to him. She’d have come, too. That’s the trouble with her.", "hurt"],
				}]},
			{open = "She went down on her knees at the ford. Only the once. She got up as if she’d meant it.", ex = [
				{
					kind = ["Is she hurt?", "In her pride. I walked in front the rest of the way, so she’d not think I was watching."],
					dry = ["I’ve done the same, in company.", "So have I. I looked at a tree till she’d finished. Then I walked in front, so she’d not think I was watching."],
					rude = ["That horse is done.", "That horse slipped. I walked in front, after. I didn’t look round. I could hear her."],
				}, {
					kind = ["What will you do, when it comes to it?", "There’s a bit of grass behind the church wants eating. I’ve asked what they’d take for it. I said it was for a cow."],
					dry = ["You’ll be carrying her packs next.", "I’ve the two light ones now. She’s not said anything, and nor have I."],
					rude = ["She’ll go to the hounds, like the rest.", "I’ve done that walk with four horses. I know what it is, and you don’t. Not her.", "hurt"],
				}]},
		],
		well = {open = "I’ve been to see about a colt. Bay. As much sense as a bucket. She’ll have to teach him.", ex = [{
			kind = ["She’ll like the company.", "She’ll bite him. Then she’ll like it. Come winter she can stand at a gate, and watch him do it all wrong."],
			dry = ["And who taught her?", "Nobody’s dared. She’ll walk in front. He’s not to know she’s watching."],
			rude = ["That’s another mouth to feed.", "That’s three, with mine. I’ll eat less. She won’t.", "liked"],
		}]},
		ill = {open = "She’s well. That’s all there is to say about her.", ex = [{
			kind = ["I’m glad of it. I mean that.", "Happen you do. She’d take an apple off you. She’s no judge, but she’d take it."],
			dry = ["I’ll ask her myself.", "Do. She’ll tell you what I would, only with her foot."],
			rude = ["She looked lame to me.", "There’s other horses at the fair. It’s nine miles. I’d start now."],
		}]},
	},
	pike = {
		steps = [
			{open = "You’ve not asked about the barrel of hooks. Everybody asks, sooner or later.", ex = [
				{
					kind = ["How did you come by it?", "It was sold me for herring. I paid for herring. I carried it home nine miles, and thought, that’s very quiet herring."],
					dry = ["I was saving it up.", "Very wise. I bought it for herring. Nine miles I carried it home. I did think it rattled."],
					rude = ["I’ve no use for a hook.", "Nor had anyone! That’s the whole tale. I bought it for herring, and carried it nine miles."],
				}, {
					kind = ["What did you do with them all?", "Sold four, in eleven years. Two were to my sister. I’ve a hook for everything I own, and then I’ve nine hundred hooks."],
					dry = ["And the man who sold it you?", "A lovely fellow. I’d buy from him again. I did buy from him again. Don’t ask me about the spectacles."],
					rude = ["You were robbed.", "I was. But I tell it three times a week, and there’s always somebody laughs. It’s very nearly paid for. You’ve not laughed, so you still owe."],
				}]},
			{open = "Now, when I was in London. Did I say I’d been in London?", ex = [
				{
					kind = ["What’s it like?", "Big. Tall. The chimneys! And a bridge, with a whole street on the top of it. So they say. So I saw."],
					dry = ["Which part?", "The middle. You’d not know it, they’ve moved it since the fire. There’s a bridge with a whole street on top. So they say."],
					rude = ["You’ve never set foot in it.", "I’ve been there as often as any man in this valley. There’s a bridge with a whole street on the top of it. So they say."],
				}, {
					kind = ["You’ve not been, have you?", "As far as the last hill. You can see the smoke. I thought, I’ll go down tomorrow. And there was the stall to think of."],
					dry = ["Did you go over it, or under?", "I went as far as the last hill. You can see the smoke from there. I ate my dinner at it, and came home."],
					rude = ["What’s the river called?", "Wet. I got as far as the last hill, and saw the smoke. It went all the way along. So I came home."],
				}]},
		],
		well = {open = "I’ve had a thought. I could go to London. I’ve told so many folk about it, I’d know my way.", ex = [{
			kind = ["You should go.", "I might, after hay. And if it’s not so good as I’ve made it, nobody need ever know."],
			dry = ["Take the hooks.", "The hooks! Nine hundred hooks, and a whole city with nowhere to hang its hat. I’ll need a cart."],
			rude = ["You’ll be robbed by dinner time.", "But in London! That’s a better tale than the herring by a mile.", "liked"],
		}]},
		ill = {open = "It’s a dull sort of place, London, now I think of it. I shan’t go on about it.", ex = [{
			kind = ["Go on about it. I’d like it.", "Would you? No. I’d hear myself, now, while I was telling it. That’s the pity of it."],
			dry = ["What about the chimneys?", "There’s the usual number."],
			rude = ["You’d know, would you?", "No. I wouldn’t. There, you’ve had the whole of it, and it didn’t cost you a penny."],
		}]},
	},
	will = {
		steps = [
			{open = "Dick can’t swim. You’re not to say I said.", ex = [
				{
					kind = ["I’ll keep an eye on him.", "Don’t let him see you do it. I stand upstream of him. He thinks it’s so I get the best branches."],
					dry = ["Can you?", "No. I don’t make a noise about it, that’s all. I stand upstream of him. He thinks it’s for the best branches."],
					rude = ["Then what’s he doing in a stream?", "Same as me. Threepence. I stand upstream of him, so it’ll get me first."],
				}, {
					kind = ["You’re a good friend to him.", "I’m not. He was just always there, from when I was small. You can’t be a friend to that. It’s like being a friend to your foot."],
					dry = ["And does he like the branches he gets?", "He’s told everybody I’m a pig about it. So it’s working."],
					rude = ["Much use you’d be to him, drowned.", "I’d be company."],
				}]},
			{open = "I’m to be bound at Michaelmas. To a wheelwright. Seven years. I’ve not told Dick.", ex = [{
				kind = ["It’s a good trade, at the end of it.", "It’s nineteen miles. He’ll say he doesn’t mind. He’ll go on saying it for about a week."],
				dry = ["He’ll get the best branches.", "He will, won’t he? I’d not thought of that. That’s how I’ll put it to him."],
				rude = ["He’ll find somebody else to follow about.", "He might. I’d as soon he didn’t find one straight off."],
			}]},
		],
		well = {open = "I told him about the wheelwright. He said he’d known since Candlemas.", ex = [{
			kind = ["Did he take it well?", "He hit me. Then he asked could he have my rod. So, yes."],
			dry = ["And what did you say?", "I said why didn’t you say, and he said why didn’t you. Then we threw things in the stream. We took them out again, after."],
			rude = ["All that creeping about for nothing.", "I know. He’s a better liar than I am. I’m that proud of him."],
		}]},
		ill = {open = "I told Dick what you said about him. He’s not speaking to you.", ex = [{
			kind = ["Tell him I was wrong to.", "You tell him. He’ll make out he can’t hear. He can."],
			dry = ["How will I know?", "You’ll notice. He’s hard not to notice, when he stops."],
			rude = ["I’ll try to bear it.", "You do that. We’ve got each other. Who’ve you got?"],
		}]},
	},
	dick = {
		needs = "will",             # his last step waits until Will has told him
		steps = [
			{open = "Will stands upstream of me so it’ll hit him first. He thinks I don’t know.", ex = [{
				kind = ["Why not tell him you know?", "He’d stop. Then he’d stand there fretting and be no use. This way he’s happy, and I get the shallow end."],
				dry = ["And what do you say to him?", "That he’s a pig about the branches. He likes that. It means it’s working."],
				rude = ["You’re a pair of fools.", "We are. But we’re a pair.", "liked"],
			}]},
			{open = "Will’s going off to be a wheelwright. He’s not told me. He goes red when there’s a cart.", ex = [{
				kind = ["He’ll be afraid you’ll mind.", "I do mind. I’m going to do it after, though, when he’s gone. No sense both of us minding now."],
				dry = ["You might mention a wheel or two.", "I did. I asked him how they get the iron on. He fell in."],
				rude = ["So you’ll be left behind.", "Somebody’s got to be. Else where’s he come back to?"],
			}]},
		],
		well = {open = "He’s told me. I made out I’d no notion, for as long as I could. About a breath.", ex = [{
			kind = ["What will you do now?", "Practise. It’s nineteen miles. I’ve done four, to see. It’s not so far, four."],
			dry = ["That’s a long time, for you.", "It is, with him looking at you. Then I hit him."],
			rude = ["You’ll have forgotten him by Christmas.", "I’ll have forgotten you by Christmas.", "liked"],
		}]},
		ill = {open = "Will says I’m to be civil to you. So. Good day.", ex = [{
			kind = ["Good day, Dick.", "That’s it. That’s all the civil there was."],
			dry = ["Handsomely done.", "I practised. I did it to the horse first."],
			rude = ["Run home to your mam.", "I will. She thinks well of me."],
		}]},
	},
	ann = {
		steps = [
			{open = "That cottage of yours, past the wood. It always let the rain in over the bed.", ex = [
				{
					kind = ["You know the house?", "I was born in it. My mother moved the bed every autumn, and the drip came after."],
					dry = ["It’s come on since. There’s three places now.", "It was always a house with hopes. I was born in it. My mother moved the bed every autumn, and the drip came after."],
					rude = ["You might have said, before I slept there.", "And spoil it for you? I was born under that drip. My mother moved the bed every autumn, and it came after her."],
				}, {
					kind = ["Is there anything of yours there still?", "There were marks by the door, to say how tall I was. They’ve been limed over since. They’re there, though. Underneath."],
					dry = ["A drip that knew its own mind.", "We called it Uncle. ‘Uncle’s come,’ she’d say, and put the pan down."],
					rude = ["And then you’d the sense to get out.", "The rent went up a shilling. It’s a different walk, that one, when you’ve the pan to carry.", "hurt"],
				}]},
			{open = "You can see that roof from the church, if you know where to stand. I don’t stand there. I only say you can.", ex = [{
				kind = ["Come and see it close, some day.", "I’d only look for things. You might put a light in the window. I’d see that from the church."],
				dry = ["It’s best from a distance.", "Most places I’ve lived are. Is there smoke? There was always smoke. It never once went up the chimney."],
				rude = ["It’s my roof now.", "It is. I’d not have it back as a gift. You’ll want the long straw on the ridge. My mother never would be told."],
			}]},
		],
		well = {open = "I went round by the wood last night, as far as your gatepost. I’d brought the pan. I don’t know what I thought I’d do with it.", ex = [{
			kind = ["Bring it in, next time.", "I will. We’ll set it by the bed, for old times, and sit and hear nothing come in."],
			dry = ["I’ve a good place for a pan.", "I know just where you mean. A foot to the left of that. It’ll surprise you."],
			rude = ["You might have knocked.", "At my own door? No. You’re right. I’ll knock."],
		}]},
		ill = {open = "There was more to tell you about that house. It’ll keep.", ex = [{
			kind = ["I’d be glad to hear it.", "I dare say. See to the roof. A house will tell you things itself, if you’re quiet in it."],
			dry = ["Is it the drip?", "It isn’t the drip."],
			rude = ["It’s only a house.", "Then you’ll not miss what I haven’t told you."],
		}]},
	},
	ferryman = {
		steps = [
			{open = "Thirty year I’ve rowed this river, and never once got out at the other side. I’d have had to tie up.", ex = [
				{
					kind = ["You could wade it now, and see.", "I could. I’ve stood here and looked at it. And now it’d be no trouble, I find I don’t like to."],
					dry = ["What do you suppose is there?", "Grass. But they go off into it as if it were something. I could walk it now, and I find I don’t like to."],
					rude = ["That’s a waste of legs.", "I’ve good arms. I could walk it now, the same as anybody. I find I don’t like to."],
				}, {
					kind = ["What stops you?", "If it’s only grass, I’ve told myself a tale for thirty year. If it isn’t, I’ve been a fool for thirty year. You see how it is."],
					dry = ["There’s a gate, and then a cow.", "What sort of gate? No. Don’t tell me."],
					rude = ["You’re afraid of a field.", "Of that one. I’ve been in others."],
				}]},
			{open = "There’s a girl comes over Fridays with eggs. She used to sit and talk. Now she walks across, and nods.", ex = [{
				kind = ["She’ll sit again, when there’s water.", "I ought to be glad her feet are dry. Mostly I want the river up, so she’ll have to tell me what the hens have done."],
				dry = ["What did she talk about?", "Hens. You’d not think there was so much in it. There was one called the Bishop."],
				rude = ["She was only being civil.", "She was. A river’s width of it, every Friday. You’d not know what that comes to in a year.", "hurt"],
			}]},
		],
		well = {open = {"": "I went over. On my own feet, this morning, with nobody by. There’s a gate.", "great": "First thing I did, with the river up, I rowed over, and tied up, and got out. There’s a gate."}, ex = [{
			kind = ["And past the gate?", "I didn’t open it. I put my hand on it. That’ll do me a year or two."],
			dry = ["I’d heard there was.", "I went through, and shut it after me. Then I came back, and shut it again. It’s got a lovely latch."],
			rude = ["Thirty years, for a gate.", "It’s a good gate. You go through them all day long, I suppose, and never look."],
		}]},
		ill = {open = {"": "You’ll be wanting to cross. Wade where it’s pale.", "great": "She floats. If you’re crossing, get in and sit still."}, ex = [{
			kind = ["I’d sooner stop and talk.", "I’ve done my talking. It’s a thing for the middle of a river. It doesn’t suit standing."],
			dry = ["That’s short.", "It’s a short crossing."],
			rude = ["Keep your river.", "I’ve had to. Nobody else would take it."],
		}]},
	},
	foreman = {
		steps = [
			{open = "Forty winters I’ve felled oak. That storm did more in a night, and stacked it worse.", ex = [
				{
					kind = ["It must have been a night.", "We sat under the table, my wife and I and the dog, and heard them go. You could tell the oaks. They took their time."],
					dry = ["Has it asked for wages?", "It’s had them. We sat under the table, my wife and I and the dog, and heard them go. You could tell the oaks. They took their time."],
					rude = ["Then you’re out of a trade.", "I’ve more on the ground than I’ll saw before I die. That’s not a trade. We sat under the table, with the dog, and heard them go."],
				}, {
					kind = ["And in the morning?", "In the morning you could see the church. Forty years, and I never knew you could see the church from my door."],
					dry = ["What did the dog make of it?", "He went out, after, and stood about. He’d nothing to go behind."],
					rude = ["You’d have had them down yourself, in time.", "One by one, I would, and each for something. A barn. A door. These came down for nothing. That’s what sticks."],
				}]},
			{open = "There’s one left standing, right up on the top. My men want to know when we’re having it.", ex = [{
				kind = ["And when are you?", "I’ve told them it’s got the rot. It’s sound as a bell. I go up of an evening and knock on it."],
				dry = ["What do you tell them?", "That it’s rotten right through. I said it in front of the tree. I felt badly about that."],
				rude = ["A sawyer, gone soft on a tree.", "Say that louder and I’ll have you in lengths. It’s the one. Leave a man the one.", "liked"],
			}]},
		],
		well = {open = "I’ve put acorns in. Two hundred, round the one on the top. I’ll not see them up to my knee.", ex = [{
			kind = ["Somebody will.", "That’s what he’ll have said, whoever set the last lot. And look what he got. Still. It was a good wood to have been in."],
			dry = ["The pigs will be pleased.", "I’ve thought of pigs. If I can only keep the pigs off for a hundred years, we’ll have something."],
			rude = ["All that, for another man to cut down.", "That’s the idea of it. I’ve left word he’s to say thank you."],
		}]},
		ill = {open = {"": "You’ve come for the jam. It’s there. I’ve nothing else to show you.", "great": "It’s shifted. I’ll say it was well done, and I’ll say it once."}, ex = [{
			kind = ["How’s the one on the top?", "Standing. That’s between it and me."],
			dry = ["I’ve had warmer welcomes.", "You had one here. You spent it."],
			rude = ["I’ll send you the reckoning.", "Send it by water. It’s how I’ve had everything else this year."],
		}]},
	},
}

# ---- things they ask of you ----

## A kind answer is your word given. It is kept when `kept_by` happens, and broken once `days` have gone by. `from`: not before this.
## Unless you are rude they then say exactly what they want: `plain`, or the words of that `job` below.
const ASKS := {
	thomas = {from = ["running", {jam = 1}], kept_by = ["helped", {who = "thomas"}], days = 4,
		open = "There’s a day’s digging in my father’s channels, and one of me. Would you come?",
		ex = {
			kind = ["I’ll come. You have my word.", "Then I’ll find the other spade. I’ll believe it when it’s muddy."],
			dry = ["If the jam lets me off.", "That’s a no with its hat on. Well. You know where it is."],
			rude = ["Dig your own ditches.", "I shall. I’m slower than I was, that’s all. It’s not a thing I ask often."],
		}, job = "grips",
		kept = "You said you’d come, and you came. I’d nearly given up on the sort.",
		broken = "You gave me your word about that digging. I’ve put it with the others."},
	bram = {from = ["running", {jam = 0}], kept_by = ["helped", {who = "bram"}], days = 4,
		open = "There’s an old way through the wood, grown shut. Cut, she’d go up it like a girl. Is that a thing you’d do?",
		ex = {
			kind = ["I’ll cut it. My word on it.", "I’ll not tell her yet. She gets her hopes up."],
			dry = ["Does she hold the other end?", "She holds opinions. Think on it."],
			rude = ["Let her eat her way through.", "She would, for some."],
		}, job = "way",
		kept = "Cut right through, as you said. She walked it with her head up. Did you see?",
		broken = "That old way’s still shut. I told her, in the end. I wish I hadn’t."},
	joan = {from = ["work", {}], kept_by = ["finished", {jam = 0}], days = 3,
		open = "Tell me straight. The wheel. Is it soon, or do I leave off listening?",
		ex = {
			kind = ["Soon. I promise you.", "Then I’ll grease it. If you’re wrong I’ll have greased it for nothing, and I’ll tell you so."],
			dry = ["When would suit you?", "Last week. I’ll take whatever comes."],
			rude = ["Listen to something else.", "There isn’t anything else, at that hour. You’ve not tried it."],
		}, plain = "It wants the last of the timber out of that first jam. Every stick. One against my wheel, and she stops.",
		kept = "Soon, you said. And it was.",
		broken = "I greased that wheel. I said I’d tell you, if it was for nothing."},
	edgar = {from = ["log_out", {}], kept_by = [], days = 1,          # kept if no timber is lying next morning
		open = "The court is troubled about timber left lying. May I tell them there will be none of yours tonight?",
		ex = {
			kind = ["You may. It’ll be on the pile.", "Then I shall tell them so, and go to bed early."],
			dry = ["You may tell them anything.", "I generally do. I had hoped, for once, for some help from the facts."],
			rude = ["Tell them to come and lift it.", "The youngest of them is seventy. I should like to see it. So would he."],
		}, plain = "On the pile by the jam, then, before you sleep. Not in the water, and not on anybody’s grass.",
		kept = "Not a stick left lying. I told them so, and it was true. It was a curious feeling.",
		broken = "I told the court there would be nothing lying. They went and looked. They never look."},
	perry = {from = ["running", {jam = 1}], kept_by = ["finished", {jam = 2}], days = 99,
		open = "When you get to the jam under my bog. Would you not say what you find at the bottom?",
		ex = {
			kind = ["I’ll have seen wood and water.", "That’s all there is. A great deal of both. Thank you."],
			dry = ["What would I find?", "Nothing! A willow. Willows are nothing."],
			rude = ["I’ll shout it from the church.", "They’ll take it for the bell. You wouldn’t. Would you?"],
		},
		kept = "You got to the bottom of it, and you never said. I was listening.",
		broken = ""},
}

# ---- the work, said plainly ----

## Whoever has a job for you says once what they want and where, when you are near or click them. `from` and `until` are what has
## happened. Edgar's first is with the gathering, in talk.gd. The names on the left are those of logic/jobs.gd.
const JOBS := {
	jam1 = {who = "edgar", from = ["running", {jam = 0}], until = ["finished", {jam = 1}],
		words = "There is a second jam. I had hoped you might not ask. It is up the stream, in the wood. Let the water down, and have every log out, as you did here."},
	way = {who = "bram", from = ["running", {jam = 0}], until = ["helped", {who = "bram"}],
		words = "It’s this. Cut the old way through the wood, from the pack path to the second jam. Billhook for the thorn, lever for what’s fallen. Then Juno can come up and pull."},
	grips = {who = "thomas", from = ["running", {jam = 1}], until = ["helped", {who = "thomas"}],
		words = "It’s this. Up by the third jam, my gate, with a spade on it. Dig out the silted channels, and begin at the stream. Then that jam can go, and my hay needn’t."},
	jam2 = {who = "perry", from = ["running", {jam = 1}], until = ["finished", {jam = 2}],
		words = "The third one’s mine. I mean it’s under my top bog, up past the wood, you’ll smell it. Dig Thomas’s channels, then have that jam out. In that order, he says."},
	jam3 = {who = "edgar", from = ["running", {jam = 2}], until = ["finished", {jam = 3}],
		words = "The fourth jam is at the very top of the stream, above the bog. Clear it as you did the others. It is the last of ours. I have looked forward to saying that."},
	great = {who = "foreman", from = ["work", {}], until = ["finished", {jam = 4}],
		words = "Here’s what’s wanted. The near side first. Then the great trunks in the middle. Then the far side, by the ferry. And not a stick left in the water."},
	ferry = {who = "ferryman", from = ["work", {}], until = ["finished", {jam = 4}],
		words = "What I want’s soon said. All that timber out of her, this bank to that, so I can float. Let her down gently. I’ve only the one boat."},
	meet = {who = "hayward", from = ["finished", {jam = 4}], until = ["given", {what = "cottage"}],
		words = "They’re met where the paths cross, all of them, and it’s you they’re waiting on. Down the road and up the lane. I’d walk with you, only I’m leaning."},
}

# ---- that you are a woman ----

## Some of them have to say so, once. Joan does not need to.
const WOMAN := {
	thomas = {from = ["finished", {jam = 0}], open = "My wife asked was it true, a woman in the stream. I said I’d not noticed. I had noticed.", ex = [{
		kind = ["And what did she say?", "She said, is she any good. I said, better than me. She said that wasn’t what she’d asked."],
		dry = ["I did wonder about the staring.", "I wasn’t staring. I was looking at the water, and you were in the road of it."],
		rude = ["Did you think the logs would mind?", "I thought you might. That was my mistake, and I’ve had it pointed out to me at home."],
	}]},
	edgar = {from = ["running", {jam = 0}], open = "The wage book says ‘the man, his hire’. It is printed so. I have been obliged to use the margin.", ex = [{
		kind = ["What did you put in it?", "‘She.’ It looked very well there. I have written it four times since."],
		dry = ["I can go back, if I’m the wrong sort.", "By no means. You are entirely the right sort. It is the column that is wrong."],
		rude = ["Cross him out, then.", "One does not cross out. One writes it again underneath, correctly. I have found that true of most things."],
	}]},
	pike = {from = ["log_out", {}], open = "I’d a ribbon looked out for you. Then I saw you lift that log, and I put the ribbon away.", ex = [{
		kind = ["I might like a ribbon.", "Would you? It’s blue. It was blue. It’s been out in the weather, it can’t decide. I’ll keep it by."],
		dry = ["What does a woman with a log buy?", "Rope! String! Hooks! I’ve never once had a woman in for hooks. I’ve never had anybody in for hooks."],
		rude = ["Wear it yourself.", "I have. It lifts me, on a wet day.", "liked"],
	}]},
	dick = {from = ["log_out", {}], open = "Will used to say girls can’t. He’s not said it since you came.", ex = [{
		kind = ["They told me the same, at your age.", "And what did you do? No. I can see what you did."],
		dry = ["Can’t what?", "He never got that far. He looked at the log, and then he looked at you."],
		rude = ["Will can’t lift his own dinner.", "He can. He lifts mine.", "liked"],
	}]},
	foreman = {from = ["work", {}], open = "They told me the one with the lever was a woman. I said, a lever’s a lever.", ex = [{
		kind = ["That’s handsome of you.", "It isn’t. I’d a shilling on you being six foot. You’ve cost me money already, so go careful."],
		dry = ["Did it put the men off their dinners?", "Nothing does. My wife had the bottom end of the saw nine years, and I had the wages. She’s mentioned it."],
		rude = ["And which end do you lift?", "The shouting end. My wife says that, and in that voice."],
	}]},
	hayward = {from = ["work", {}], open = "I was told to look out for a labouring man. I looked out for him all morning.", ex = [{
		kind = ["He’ll not be coming. It’s me.", "I’m glad. I’d got tired of him."],
		dry = ["Did you see him?", "Only you, the twice. I did begin to wonder."],
		rude = ["Look harder.", "I’m paid by the day, not by the look."],
	}]},
}

# ---- the village, and the church ----

## Those who have no story, only a tongue in their heads. scripts/villagers.gd puts them there under these names (a number after the
## name is let pass, so child1 and child2 are both "child"; a name that is not here speaks as "anyone").
## `before` and `after` the stream runs: what they say of themselves when you click. Then two answers to each tone.
## The women are merry, and loud. In church it is all said low.
const VILLAGE := {
	mercy = {      # at the well, a widow, the loudest of them
		before = ["Down it goes, and up comes half of it. I’ve wrung more out of a stocking.", "Mind that rope. It’s had a man’s hat off him. He was looking in at the time."],
		after = ["Listen to that bucket! It’s singing!", "Full to the brim, and so am I. I laughed so hard I’ve had to draw it twice."],
		kind = [["Let me take one of those.", "Take both! No, take the one. If I walk about with empty hands they’ll think somebody’s died."],
			["You’re in good heart.", "I’m a widow with a sound rope, my love. There’s nothing wrong with me a dry shoe wouldn’t mend."]],
		dry = [["Is it deep?", "I dropped a spoon in at Easter, and I’m still waiting to hear."], ["You draw a crowd.", "They come for the water. They stop for me!"]],
		rude = [["Do you never leave off talking?", "I left off once. They sent for the parson!", "liked"], ["You’re slopping it on my feet.", "Then that’s them washed! Oh, look at her face!", "liked"]],
	},
	hannah = {     # washing
		before = ["The same water since Monday. We’re not washing them now, we’re only moving it about.", "Is that yours, on your back? Off with it, then. Nobody’s looking. Everybody’s looking!"],
		after = ["Clean water! I’ve found out my apron’s blue!", "It’s you that let the stream out! I could kiss you. I’ll do your shift instead."],
		kind = [["That’s hard on the hands.", "Feel that! You could strike a light on it. Give me yours. Ha! She’s the same!"], ["I’ve a shift that wants doing.", "I know you have. I knew it when you were by the church!"]],
		dry = [["Whose are those?", "The steward’s. Don’t laugh. Well, laugh. He’ll never know what at."], ["They’ll never come white.", "No more shall I, and I’ve been left out in all weathers!"]],
		rude = [["You’ve missed a bit.", "I miss nothing, in this village. Sit down and I’ll tell you all of it."], ["It’s a poor sort of work.", "Says she, with a frog in her pocket! There is, look! No. But you looked.", "liked"]],
	},
	sal = {        # brews and sells the ale
		before = ["No water, no ale. I’ve men sat in there looking at a jug.", "That’s the last of the March brewing. It’s the last of the March water, come to that."],
		after = ["First brew in a month! Stand clear of the door, they’ve heard!", "Drink up! I’ve told them all you’re paying. I’ve not. I have!"],
		kind = [["You keep a cheerful house.", "I’ve got to be cheerful. Have you seen who comes in?"], ["They think well of you here.", "They do, by nine o’clock. In the morning they can’t recall why!"]],
		dry = [["Is it strong?", "Strong! My husband took a cup to the sow, and she’s asked him to sit down."], ["Is it good ale?", "It’s wet, it’s brown, and it’s the only one. I’m the same, and I’ve been married twice!"]],
		rude = [["I’ve had better.", "So’s everybody, somewhere else! And here they all are!", "liked"], ["It tastes of the barrel.", "It’s the barrel you pay for. The ale’s only there to keep it damp.", "liked"]],
	},
	prue = {       # with the cow
		before = ["This is Duchess. She’s not mine, I’m hers.", "Don’t stand behind her. Don’t stand before her, either. She’s very fine in her ways."],
		after = ["She drank for so long I had to sit down!", "Look at the belly on her! That’s your stream in there!"],
		kind = [["That’s a handsome cow.", "Don’t tell her! She’ll want a hat!"], ["Is she a good milker?", "She is now. Before the water it was a thimble a day, and a look with it."]],
		dry = [["Which of you is taking which?", "We’ve not settled it. We’ve been to that gate and back four times."], ["She’s looking at me.", "She likes a big strong girl. She’s one herself!"]],
		rude = [["Get that beast off the road.", "You get her off it! I’ll hold your hat! I’d pay to see it!", "liked"], ["She smells.", "She’s saying the same of you. Look at that nose go!", "liked"]],
	},
	abel = {       # the smith, who is not merry, but has his moments
		before = ["Iron I’ve got. It’s the quenching. I’ve been spitting on horseshoes.", "If it’s a straight lever you want, that’s one. If it’s a bent one, I’ve several."],
		after = ["Hear that hiss? That’s water in my trough. I’ve done it six times, for no reason.", "Mind the sparks. They go for strangers."],
		kind = [["That’s fine work.", "It’s a hinge. But thank you. Nobody ever says so to a hinge."], ["Are you warm enough?", "On the one side. I turn round at dinner time."]],
		dry = [["What’s it going to be?", "A gate latch. It’ll be a hook, if I look away again."], ["Do you never miss?", "The once. I’ve nine and a half of them now."]],
		rude = [["What a din.", "What?"], ["I could do that.", "You could. You’ve the arms for it. It’s knowing when to stop I’d have to teach you."]],
	},
	giles = {      # on the bench, with Wat
		before = ["That’s her. That’s the one I said.", "We’re watching you. It’s better than the pigs."],
		after = ["I said it’d run. Wat says I never. Ask him.", "I felt it in my knee, the day it came. The wet knee."],
		kind = [["Is it a good seat?", "There’s none better. We got here early. We got here before the houses."], ["You’ll have seen some changes.", "One. They moved the trough."]],
		dry = [["Don’t get up.", "We weren’t going to. We’d talked it over."], ["What’s the news?", "You are. You’ll do till Thursday."]],
		rude = [["Is this all you do?", "We’ve done the rest. You should have seen it.", "liked"], ["Stare at somebody else.", "There’s only Wat, and I’ve seen him."]],
	},
	wat = {
		before = ["He’s deaf on that side. Go round. He’s deaf on that side as well.", "I’ve sat here since I was sixty. It was a good seat then."],
		after = ["He never said it’d run. He’s only said it since.", "There’s water going by, and my feet are dry. I’ve waited eighty years for that."],
		kind = [["Can I fetch you anything?", "No. Sit down. He’s going to tell the one about the sow."], ["How are the knees?", "There’s one of them still speaks to me."]],
		dry = [["Has he always talked like that?", "Since he was four. I keep thinking he’ll get to the end."], ["Which of you’s the elder?", "He is, by a day. I’ve never been let forget what the weather was."]],
		rude = [["He talks enough for two.", "He does. I do the thinking. It comes out about even.", "liked"], ["You’ve dinner on your coat.", "That’s Sunday’s. I’m saving it."]],
	},
	noll = {       # the carter
		before = ["Nine miles there and nine miles back, and the same hole both ways.", "It’s turnips. Yesterday it was turnips. I’ll let you guess at tomorrow."],
		after = ["Meal on the cart! I went round twice, to let folk see it.", "The ford’s wet. I was never so glad to be stuck."],
		kind = [["Safe road to you.", "It’s never the road. It’s the wheel."], ["Is it a long day?", "It’s the same as yours, only sat down."]],
		dry = [["Any news from off?", "There’s a man in the next parish has two hats. I thought you’d want to know."], ["You’re late.", "I’m early for tomorrow. Today’s went by at six."]],
		rude = [["Move your cart.", "It goes when he goes, and he goes when there’s grass. Take it up with him."], ["You’re in my way.", "I’m in everybody’s. It’s a narrow lane. It’s how I meet people.", "liked"]],
	},
	child = {
		before = ["Are you her that fights the river?", "You’ve got a stick in your hair. You have. It’s got a leaf on it."],
		after = ["We made a jam! Come and unjam it!", "I can hold my breath as far as the church. I went purple!"],
		kind = [["What are you playing at?", "Floods! He’s Thomas. He’s got to shout."], ["Mind the water.", "Mind it yourself! You’ve been in it more than us!"]],
		dry = [["Shouldn’t you be working?", "Shouldn’t you?"], ["What have you got there?", "It was a newt. I’ve opened my hand now. That’s your fault."]],
		rude = [["Be off with you.", "We were off! We only came back to look at you!", "liked"], ["Wipe your nose.", "It’s his turn!", "liked"]],
	},
	anyone = {
		before = ["It’s dry, and it’s dear, and it’s only Tuesday.", "They say you’re to clear it. They’ve said that before, but not of a woman."],
		after = ["You can hear it from the lane, of a night. I leave the window open.", "I had a wash. I’d no reason. I only could."],
		kind = [["Good day to you, and yours.", "And to you. Mine’s asleep, but I’ll pass it on."], ["You’ve a good place here.", "It leans. But it leans all together."]],
		dry = [["Busy day.", "There was a cart."], ["I’m told this is the village.", "This is all of it. Don’t blink."]],
		rude = [["What are you gaping at?", "I’ve not decided. Turn round."], ["Haven’t you a door to shut?", "I have, and it’s a good one. Watch."]],
	},
	church = {     # in the pews
		before = ["I come for the sitting down. I’ve told Him so. He’s never minded.", "I prayed for rain. Then I thought, no. I prayed for somebody with a lever."],
		after = ["I came to say thank you. I’ve said it. I’m stopping on, it’s cool.", "You can hear it in here, if you hold your breath. The water. There."],
		kind = [["Say one for me.", "I did. I’d not your name, so I said ‘her in the stream’. He’ll know."], ["I’ll sit by you a while.", "Do. You needn’t pray. You can only be out of the wind, if you like."]],
		dry = [["Does it work?", "It’s like your jam. You don’t leave off because the first pull did nothing."], ["It’s cold in here.", "It always was. It keeps us short."]],
		rude = [["Much good may it do you.", "It does, a bit. Keep your voice down."], ["You were asleep.", "I was listening with my eyes shut. You might try it with your mouth."]],
	},
	widow = {      # and one, by herself, near the front
		before = ["I’ve a boy at sea. I do him first, and then the cows.", "Hush a minute. I’ve lost my place, and it was a long one."],
		after = ["That’s the same water, you know. It gets to him in the end.", "I’ve told him about you. Well. I’ve told it, in here. It goes the same road."],
		kind = [["Is there word of him?", "At Candlemas. He’d seen a fish as long as this church. He always was a liar. I’ve got it here."], ["What’s he called?", "Thomas. Half of them are. I say which."]],
		dry = [["Who gets the longer prayer?", "The cows. He’d laugh at that. I’m saving it to tell him."], ["That’s a hard bench.", "I’ve worn it. That dip’s mine. It took me nine years."]],
		rude = [["The sea won’t hear you.", "No. It isn’t the sea I’m talking to.", "hurt"], ["You’ll wear your knees out.", "Then I’ll sit. He’s not particular."]],
	},
}
const LOW := ["church", "widow"]      # those who speak low

# ---- money and the lads ----

## By your name: ill, nobody in particular, well. %s is the price, said as folk say it.
const HORSE := {
	hire = ["%s, and I’ll count it. She’s yours for the day. Big logs or a bound bunch, and she’ll not be shouted at.",
		"%s, and Juno’s yours for the day. Big logs or a bound bunch. She’ll not be bothered for sticks.",
		"%s, to you, and Juno’s yours for the day. Big logs or a bound bunch. She asked for you."],
	dear = ["%s the day for the horse. I’ll see it first.", "%s the day for the horse. She eats whether she works or no.", "%s the day, to you. I’d make it less, but she can hear me."],
	hay = ["%s, it being hay time, and it being you. She’s yours till dark.", "%s, it being hay time. She’s yours till dark.", "%s, it being hay time. I’ve turned two away. She’s yours till dark."],
	hay_dear = ["%s while the grass is down. Every man in the parish wants her, and most of them ask nicely.", "%s while the grass is down. Every man in the parish wants her.", "%s while the grass is down. I’d keep her for you, if you had it."],
}
const LADS := {
	ask = [["%s the day. It’s more, for you. Mam said.", "%s, same as him. It’s for the shouting."],
		["%s the day, and I’ll cut your brush and carry what’s light.", "%s, same as him. I’ll not lift the great ones, mind."],
		["%s the day. We’d do it for less, but not much.", "%s, same as him. I’d carry a great one, for you. A small great one."]],
	hired = ["Done! Shout when you want me.", "%s! Shout, and I’ll set to."],
	short = "Not without the %s.",
	slow = ["When I’ve done this.", "In a bit."],          # called, by somebody they do not care for
	dusk = ["That’s sundown. That’s what you paid for.", "It’s dark enough. I’m off after Will."],
}
const SATCHEL := {
	sold = ["%s, and it’s yours. No, I’ll bite it first. There.", "%s, and she’s yours. That’ll carry more than your pouch.", "%s, to you. I’d meant to ask more. That’ll carry twice what your pouch does."],
	dear = ["%s for the satchel. In the hand, if you please.", "%s for the satchel. Come back when you have it.", "%s for the satchel. I’ll keep it under the cloth for you."],
	only = "That’s the only one I had. Mind the strap.",
}
const PENCE := ["Nothing", "A penny", "Twopence", "Threepence", "Fourpence", "Fivepence", "Sixpence", "Sevenpence", "Eightpence", "Ninepence", "Tenpence",
	"Elevenpence", "Twelvepence", "Thirteen pence", "Fourteen pence", "Fifteen pence", "Sixteen pence", "Seventeen pence", "Eighteen pence"]

# ---- Juno ----

## Bram, since the third jam. One a day, in this order.
const SLOWING := [
	"She did well by that third one. She’s not said so. She’s asleep.",
	"I’ve let her collar out a hole. She’s no stouter. I don’t know what she is.",
	"She’ll pull whatever you tie on. It’s the walking home she thinks about.",
	"There’s that river over the hill. She’s stood and looked that way. She wants to go, God knows why.",
]

## Bram, once her work is done. rest: she has pulled her last. grass: her one day behind the church. after: he has told you.
## `lines` when you click him or pass by; the three tones once each, and then `part`.
const BRAM := {
	rest = {
		lines = ["That’s her done. She’ll not go in a collar again. That was a river, that was.", "She’s not for hire. She’s looking at nothing, and she’s earned it."],
		kind = ["Thank her from me.", "I’ll tell her. I’ll say you said it before anybody."],
		dry = ["She had a river out by the roots.", "She did. She’ll want it in writing."],
		rude = ["You’ll be wanting paid twice, for that.", "I’ll want nothing. I was there and I saw it. That’ll do me."],
		part = {kind = ["Go easy. We mean to.", "She’d say the same, if she was awake."], dry = ["You walk on. We’ve done ours.", "That’s us sat down, the two of us."], rude = ["Not today. We’re resting.", "She’s asleep. Lower your voice, or lower yourself."]},
	},
	grass = {
		lines = ["There. Nobody’s but hers. I said it was for a cow.", "She started at the wall, and she means to do it in rows.", "She’ll not look round. She knows we’re here."],
		kind = ["She looks well on it.", "She does. I’ve been stood here since it got light. I’d a day’s work to go to, and I’ve not gone."],
		dry = ["It’s a fine view, for one who never cared for them.", "You can see the mill from here. She’s got her back to it."],
		rude = ["All that work, for grass.", "All that, for grass. Aye. What do you do it for?"],
		part = {kind = ["Stop as long as you like. She’s no objection.", "It’s warm, by the wall."], dry = ["Mind where you stand. That bit’s for this afternoon.", "I’d talk, but I’d miss some."], rude = ["Not here. Not today.", "Go and do that somewhere else."]},
	},
	after = {
		lines = ["No horse. There’s a colt, Thursday. He’s no sense.", "I went to fill her pail, this morning. I’d got as far as the well.", "I still walk on the left. The right was hers."],
		kind = ["How is it, Bram?", "Quiet. I’d not have said she made a noise."],
		dry = ["You’ve your hands full of nothing.", "I have. I keep looking to see what I’ve put down."],
		rude = ["You can’t stand about for ever.", "No. I’ll stand about till Thursday."],
		part = {kind = ["You’re all right. Go on.", "Aye. And you. That was from me, that time."], dry = ["Walk on. There. I still say it.", "Go on, then. I’ll stop here a bit."], rude = ["I’ve not the heart to answer that.", "She’d have kicked you for less. I miss it."]},
	},
	after_ill = {
		lines = ["No horse.", "There’s nothing here for you to hire."],
		kind = ["I should have been civiller to her.", "You should. She’d not have held it against you. I’m slower."],
		dry = ["You’re well rid of me, then.", "I’ll not argue."],
		rude = ["Still here?", "It’s where she is."],
		part = {kind = ["Aye. Well.", "I heard you."], dry = ["That’ll do.", "As you like."], rude = ["Leave me be.", "Go on. There’s a road."]},
	},
	left = "Go on, then.",
	quiet = "No. There isn’t much to say.",
	pull = ["Not today. She’s done with that.", "There’s nobody to say it to."],
}

## He tells you. well: you were good to the two of them, so he comes to your gate for you. plain, and ill: you find him behind the church.
## `there` is said beside her grass, if you came.
const LAST_OF_JUNO := {
	well = {
		open = ["She’s gone. In the night, lying down.", "She’d the one day of it.", "I’m going up there now, to see it done right. Would you come? You’d not have to say anything."],
		kind = ["I’ll come.", "Good. Bring nothing. There’s nothing wants lifting, for once."],
		dry = ["I’ll walk in front.", "She’d have seen through that. Come on, then."],
		rude = ["It was a horse, Bram.", "It was. I’ve said so myself, for years. Come or don’t.", "hurt"],
		there = ["I’ve hung her collar up. I couldn’t find where to put it down.", "You always asked after her. Most folk asked after the logs.", "You go when you like. I’ll give it as long as it needs."],
	},
	plain = {
		open = ["She went in the night. Juno. Lying down.", "I’d thought she’d have the summer."],
		kind = ["I’m sorry, Bram.", "Aye. She was a good horse. That’s the whole of it, and it doesn’t sound much."],
		dry = ["She pulled a river.", "She did. I’ll have that. I’ll tell it that way."],
		rude = ["There’s other horses.", "There’s one. Bay. I was to go and see a man today. I’ve not gone.", "hurt"],
		there = [],
	},
	ill = {
		open = ["Horse is dead. There’s none to hire."],
		kind = ["I’m sorry for it, Bram.", "You’d not much to say to her when she could hear it."],
		dry = ["When was it?", "In the night. It’s nothing to you, and I’d as soon it stayed so."],
		rude = ["You’ll get another.", "Go home.", "hurt"],
		there = [],
	},
}

## The others: before you know, the first of them you meet; and after, each of them once.
const SEE_BRAM := "Bram’s up behind the church, if you’ve not seen him. I’d go."
const HEARD := {
	joan = "She’d stop at the mill door of a morning, Juno, and look in. I’d put the crust out today before I thought.",
	thomas = "I took my hat off, going by that wall. To a horse. I’d do it again.",
	perry = "I’ve not a joke about it. I looked.",
	edgar = "There is no column for a horse. I have put her down under ‘tenants’.",
	pike = "I was shut for an hour this morning, for Juno. Nobody came. It wasn’t for that.",
	will = "Dick’s not been crying. I’m to say so if anybody asks.",
	dick = "Will cried. I only had something in both eyes.",
	ann = "I’d sent some straw up for her, the good wheat straw. He says she’d lain down on it.",
}

# ---- your own door, and the page ----

## What you say when you come home from the last gathering: the roof mended, or not.
const DOOR := {whole = "It’s all roof, now.", poor = "Mostly a roof. And mine."}

## Edgar's page. [name, what stands after it]; or by how their story ended: well, ill, or "" for neither.
const PAGE := {
	head = "The Names of those who have Water",
	under = "as they stood this Summer, set down by Edgar, steward",
	names = [
		["Joan", {"": "miller", "well": "miller, and always was", "ill": "miller"}],
		["Thomas", {"": "who has hay", "well": "his father’s son", "ill": "who has hay"}],
		["Perry", {"": "who had all of it", "well": "who felled the willow, and said so", "ill": "who had a joke for this"}],
		["Edgar", {"": "who wrote it down", "well": "and his Master, in one hand", "ill": "who wrote it down"}],
		["Bram and Juno", "who drew what could not be lifted"],
		["Pike", {"": "who helped, he says", "well": "of London, very nearly", "ill": "who helped, he says"}],
		["Will", {"": "who stood upstream", "well": "wheelwright, in seven years", "ill": "who stood upstream"}],
		["Dick", {"": "who had the shallow end", "well": "who knew", "ill": "who had the shallow end"}],
		["Ann", {"": "born in the house", "well": "born in the house, who lit the fire", "ill": "born in the house"}],
		["The ferryman", {"": "thirty year afloat", "well": "who has been across", "ill": "thirty year afloat"}],
		["The foreman", "and one oak"],
		["The hayward", "leaning"],
	],
	you = {"ill": ["And one other", "who has the house, for life"], "": ["And a stranger", "who has the house, for life"], "well": ["And a neighbour", "who has the house, for life"]},
	last = "for whoever cleared it",
}

# ---- the last gathering ----

## A word from each whose story you heard to its end, whichever end it was.
const CLOSE_WITH := {
	well = {
		joan = "I’ve told her things I’d not told the wheel.",
		thomas = "She knows about my father, that one. I’ve not been sorry for it.",
		perry = "It was my willow, under that third jam. There. It’s easier to say with grass to stand on.",
		bram = "Juno has the bit of grass behind the church. It was never for a cow.",
		pike = "I’m for London, after hay. I’ll tell them there’s a valley.",
		edgar = "My master writes that he is well pleased. I have never known him so warm.",
	},
	ill = {
		joan = "I’d a thing to say here, and I’ll keep it.",
		thomas = "It’s done. I’ll not ask who to thank.",
		perry = "I’d a joke for this. I find I’ll save it.",
		bram = "Juno’s no opinion. I have.",
		pike = "I’d say a few words, but I’m told I go on.",
		edgar = "My master has been told of it. He had expected no better.",
	},
}
## And what is said of your name. `tongue`: your work made it good and your mouth did not.
const CLOSE_NAME := {
	well = [["perry", "We’ll have to be civil to each other now. There’s a woman watching who knows how."],
		["edgar", "Somebody has written ‘a good neighbour’ in my margin. I know the hand. It is four hands."]],
	ill = [["perry", "I’ll say this. We’ve not agreed so well in years as we have about you."],
		["edgar", "It is said, by several, that they wish it had been somebody else. It was not. I have written that too."]],
	tongue = [["thomas", "She works like an ox, and talks like a gate. I’d hire the ox again."]],
}
