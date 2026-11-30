extends RefCounted
## Shield wall (lane G-shield, step 4): level 0 is easy by the raiders' clumsiness, never by their absence. Two optional
## tier fields (rivals.json tiers.<tier>); absent, nothing is drawn, so the other levels' bots and hashes stay as they were.
## fumble / fumble_late: the share of his defences taken fumble_late frames late (a block raised after the blade lands);
## a block read from your chain, fumbled, rises as your next light lands.
## early / early_m: the share of his attacks swung from early_m metres too far (a whiff the player can punish).


## Frames his defence comes late (0 most of the time), drawn once per defence.
static func late(b) -> int:
	if b.tier.has("fumble") and b._rand() < float(b.tier["fumble"]):
		b._note("fumbled")
		return int(b.tier["fumble_late"])
	return 0


## Frames a block READ from your chain comes late (0 most of the time): fumbled, it rises 2 frames after your next
## light is live (next_active counts to it less his reaction), so the chain's next hit lands.
static func read_late(b, next_active: int) -> int:
	if b.tier.has("fumble") and b._rand() < float(b.tier["fumble"]):
		b._note("fumbled_read")
		return maxi(0, next_active + b.react + 2)
	return 0


## Extra metres he swings from, drawn once per string step while he is out of reach.
static func eager(b, m: String, step: Dictionary) -> float:
	if not (b.tier.has("early") and m in ["light", "heavy", "charged", "bash"]):
		return 0.0
	if b.me.dist() <= float(b.me.moves[m]["reach"]) + float(b.me.moves[m]["lunge"]) + float(step.get("dash", 0.0)) + 0.4:
		return 0.0
	if b.early_serial != b.plan.size() * 1000 + b.attacks:
		b.early_serial = b.plan.size() * 1000 + b.attacks
		b.early_now = b._rand() < float(b.tier["early"])
		if b.early_now:
			b._note("swung_early")
	return float(b.tier["early_m"]) if b.early_now else 0.0
