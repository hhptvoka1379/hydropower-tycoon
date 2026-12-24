extends RefCounted
## How it stands with Juno, worked out from what has happened. The great jam is her last work. The morning after the
## last gathering she is on her own grass behind the church, and in the night after that she dies, lying down.
## Nothing you do brings it on. What Bram says of it is in words.gd, and which of it in talk.gd.

## "" as ever; "slow" since the third jam; "rest" once the great jam is out; "grass" for one day; then "gone".
static func now(tale: RefCounted) -> String:
	if not done(tale):
		return "slow" if tale.has("finished", {jam = 2}) else ""
	for e: Array in tale.events:
		if e[0] == "given" and e[1].get("what") == "cottage":
			return "rest" if tale.day <= e[2] else "grass" if tale.day == e[2] + 1 else "gone"
	return "rest"

## She pulls no more, and is not for hire.
static func done(tale: RefCounted) -> bool:
	return tale.has("finished", {jam = 4})
