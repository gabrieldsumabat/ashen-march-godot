class_name QuestStory
extends RefCounted
## Each quest told by its giver: what they say when they ask it (offer), while it is under way
## (nudge), and when it is done (done), which leads into what comes next. Every line is [mood,
## words] (PeopleDb.MOODS). The quests themselves, their objectives and rewards, are QuestDb; the
## day's contracts and the bounties are told from DAILY by their kind.

const STORIES := {
	# ---------------------------------------------------------------- Act I: the cellar
	"m_first_light": {
		"offer": [["plain", "You're awake. Good. I wasn't sure, the state you came down those steps in."],
			["stern", "There's a village up there that was mine yesterday, Grey. Now it's the Duke's men and the hill rats picking its bones."],
			["plain", "Go up. Look about. Come back down alive, that's all I ask today. Find a road out with a green light on it, and take it."]],
		"nudge": [["stern", "Up, look, back. Don't get clever. Clever men are buried men."]],
		"done": [["glad", "Well. You came back. Most don't."], ["plain", "Now we talk about what we eat."]],
	},
	"m_mouths": {
		"offer": [["sad", "Count them with me. Children, the old, two who can't walk. Every one of them eats."],
			["stern", "Fifteen portions in the larder, Grey, and I'll stop counting heads at night. Bread, roots, salt meat, whatever isn't burnt."],
			["plain", "Bring it down and put it in the larder. The button over the stash does it, or right-click a loaf."]],
		"nudge": [["stern", "A full belly first. Glory after."]],
		"done": [["glad", "Fifteen. I can sleep tonight. Maybe."],
			["plain", "Brother Anselm's another matter. The White Hart has him, and they want silver for him."]],
	},
	"m_teeth": {
		"offer": [["angry", "The hill men are in my neighbours' houses before the ash is cold. Laughing, I heard them."],
			["stern", "Put three of them in the ground, Grey. Not for me. For the doors they kicked in."],
			["plain", "Watch their hands. A man winds up before he swings. Block it, or step out of it, and hit him while he's open."]],
		"nudge": [["stern", "Three. They won't be missed."]],
		"done": [["plain", "Three fewer. They'll come in bigger packs now, mind."],
			["stern", "And somebody gives them their orders. Black Tom, they call him. Remember the name."]],
	},
	"m_free_osric": {
		"offer": [["glad", "Osric's alive! The smith. Great lump of a man, burns his eyebrows off twice a year."],
			["angry", "The Host have him roped in his own smithy, mending their mail for them."],
			["plain", "Cut him loose and he'll run for the nearest road out. Get out yourself after him, or he's caught again."]],
		"nudge": [["plain", "His smithy's at the north end of the village. You'll hear the hammer."]],
		"done": [["glad", "He's home. He's eating his own weight in my bread, and I don't mind one bit."],
			["plain", "Go and talk to him. He's not one for talking, mind."]],
	},
	"y_tallies": {
		"offer": [["sly", "Captain! They said there was a soldier in the cellar. I pictured someone taller."],
			["plain", "Business, then. The Host's paymasters give every man a notched stick, a tally, for his wages."],
			["sly", "Bring me six, taken off the dead with your own hands. Not bought, mind. I can smell a bought tally."]],
		"nudge": [["sly", "Six sticks, captain. The Host's men wear them on their belts. They won't be needing them."]],
		"done": [["glad", "Six! Lovely. Notched and a little bloody."], ["sly", "Now let's see if you can haggle."]],
	},
	"y_fair_deal": {
		"offer": [["plain", "Silver's well enough, but up here goods buy goods. Leather for bread, iron for a blade."],
			["sly", "Go to the Market and make a barter. Any barter. Then I'll know you're not a fool."]],
		"nudge": [["sly", "One barter, captain. It won't bite."]],
		"done": [["glad", "There. You'll make a trader yet."],
			["plain", "Everything anybody here sells is in the Market. If a thing's shut to you, it tells you what opens it."]],
	},
	# ---------------------------------------------------------------- Act II: getting strong
	"o_forge": {
		"offer": [["plain", "Soldier."],
			["angry", "They had me shoeing their horses with a rope round my neck. In my own forge."],
			["stern", "Go and stand in it. See what they left. My tongs hung by the hearth. Bring a pair back."]],
		"nudge": [["plain", "The smithy. Tongs. That's all."]],
		"done": [["plain", "...Good tongs."], ["stern", "A smith wants a bench. Next."]],
	},
	"o_bench": {
		"offer": [["plain", "Tongs and no bench is a man with a spoon and no bowl."],
			["stern", "Timber, nails, a bloom of iron. Build me a bench in the cellar and I can mend what you wear."]],
		"nudge": [["plain", "Under Build. Hand the stuff over as you find it."]],
		"done": [["glad", "That's a bench."],
			["plain", "Bring me your dented things. And think about a cart, soldier. Nobody walks south with the old ones on their backs."]],
	},
	"m_ransom_anselm": {
		"offer": [["sad", "Brother Anselm came down from St Osyth's to tend our sick, and the White Hart took him for his trouble."],
			["angry", "Two hundred silver they want. For a monk."],
			["plain", "Sell what we can spare. The Market takes it, and whoever pays most gets it. Then pay them here."]],
		"nudge": [["plain", "Two hundred. Count it out of the purse, not your pockets."]],
		"done": [["glad", "He's down here. Already scolding me about the damp."], ["plain", "He'll want yarrow and linen. He always does."]],
	},
	"a_physic": {
		"offer": [["glad", "Friend. I owe you my liberty, and I am afraid I mean to ask for more."],
			["sad", "I have nothing to work with. A healer without herbs is a man praying with his hands tied."],
			["plain", "Four bundles of yarrow, four of linen. And when you bleed up there, bind it: a bandage for a cut, a ligature for a bad one."]],
		"nudge": [["plain", "Yarrow grows by walls and in the old herb beds. Linen is in chests, and on the dead."]],
		"done": [["glad", "Thank you. Truly. Somebody will live because of this."],
			["plain", "Now, the road. If we mean to go south, we will need a chest of physic for it."]],
	},
	"a_chest": {
		"offer": [["stern", "The road south is long and cold, and the sick do not wait for a town."],
			["plain", "Put physic by in the chest, a little at a time. Bandages, salves, the pots I make. Six to begin with."]],
		"nudge": [["plain", "The chest is one of the four things the road needs. Small steps, friend."]],
		"done": [["glad", "Six. A beginning. The chest will want more before we go, but it is a beginning."]],
	},
	"m_black_tom": {
		"offer": [["angry", "Black Tom. He sits in the Reeve's Hall like he owns it, and the hill men do as he says."],
			["plain", "He has a prisoner, they say. One of yours. A sergeant."],
			["stern", "Kill Tom and the rest are a rabble. Watch him, Grey. When his blade glints red, nothing stops it. Get out of its way."]],
		"nudge": [["stern", "The Reeve's Hall. He keeps his best men round him."]],
		"done": [["glad", "Tom's dead. The hills are already singing about it, badly."],
			["plain", "And your sergeant's downstairs. He's asked for you three times."]],
	},
	"b_steel": {
		"offer": [["glad", "Corporal! Look at you. Alive. The Grey Company doesn't die easy, eh?"],
			["stern", "Look at you, though. Soft. You fight like a man who's forgotten his drill."],
			["stern", "The Host's elites wear mail and know their trade. Kill three. And learn something while you're at it: there's a talent going begging. The You tab, corporal."]],
		"nudge": [["stern", "Three elites and one lesson. Move."]],
		"done": [["glad", "That's more like it. That's the corporal I remember."], ["sad", "Tom took our colours. I want them back."]],
	},
	"b_colours": {
		"offer": [["sad", "The Grey Company's colours. Tom hung them in his strongroom like a stag's head."],
			["stern", "There's a key to that room somewhere on his people. Find it, open the door, bring the colours home."],
			["sad", "I'll not leave the March without them. We left enough here."]],
		"nudge": [["stern", "The strongroom. A key opens it, and the key stays in the lock."]],
		"done": [["sad", "...Thank you, corporal."], ["plain", "Now. A cart. Osric's been muttering about one."]],
	},
	# ---------------------------------------------------------------- Act III: the way out
	"o_frame": {
		"offer": [["plain", "You'll want a cart, soldier. Folk can't carry the old ones south."],
			["stern", "Timber and nails for the frame. Build it, and the fen road opens to you. The abbey."],
			["plain", "Deeper in, better pickings. More iron."]],
		"nudge": [["plain", "The frame. Under Build."]],
		"done": [["glad", "It's a frame. Ugly. It'll hold."], ["plain", "Wheels next. Wheels want iron."]],
	},
	"o_wheels": {
		"offer": [["plain", "A cart wants iron-shod wheels."],
			["stern", "Four blooms of iron and I'll shoe one for you. The abbey's undercroft has iron. The Hold's armoury has more."]],
		"nudge": [["plain", "Four blooms."]],
		"done": [["glad", "One wheel. Find me another, and the iron to fix them on, and she'll roll."]],
	},
	"y_route": {
		"offer": [["sly", "So you mean to go south, captain. With a cart, a crowd of villagers and a monk."],
			["plain", "You'll need the drovers' roads. The Host's pickets don't know half of them."],
			["sly", "The Host's courier in the east camp carries a map. He won't hand it over, I expect."]],
		"nudge": [["sly", "The courier, captain. East camp. He's the one who looks important."]],
		"done": [["glad", "There it is. Every drove road from here to the coast."], ["plain", "That's your way south. Now go and feed them for it."]],
	},
	"a_ledger": {
		"offer": [["stern", "The tithe ledger proves whose land this is, and who owes whom."],
			["sad", "The Order and the Sultan's men are killing each other over a church and a casket. Neither cares whose land it is."],
			["plain", "It was in the undercroft by the barn. Stand in the church first, friend, and pray for them. Whoever they are."]],
		"nudge": [["plain", "The church first. Then the undercroft."]],
		"done": [["sad", "So. It is written down. Somebody will read it, one day."],
			["plain", "What you do with the casket, if you find it, is your own affair. But both sides remember."]],
	},
	"m_provisions": {
		"offer": [["plain", "Ten days to safe country, Grey. And every one of us eating every one of them."],
			["stern", "Fill the larder for the road. Not a crumb less."]],
		"nudge": [["stern", "Count it on Today. Ten days for every mouth."]],
		"done": [["glad", "It's full. I never thought I'd see this larder full."],
			["sad", "Hob would have laughed at it. My man. He marched with the levy and never came back."]],
	},
	"m_road_south": {
		"offer": [["plain", "Food, physic, a cart and a road. When we have all four, we go."], ["stern", "And we don't look back at what's burning."]],
		"nudge": [["plain", "All four, Grey. Then we go."]],
		"done": [["glad", "We're going. All of us. Because of you."]],
	},
	# ---------------------------------------------------------------- off the path
	"o_stragglers": {
		"offer": [["angry", "They made me shoe their horses with a rope round my neck."],
			["stern", "Kill five of the Host, anywhere. One for every nail I drove for them."]],
		"nudge": [["plain", "Five."]],
		"done": [["plain", "Five. ...It doesn't help as much as I thought it would."]],
	},
}

## The day's contracts and the bounties, by kind (their id says it), each told in its giver's voice:
## a word about the day before the quest's own words.
const DAILY := {
	"hunt": {"maud": ["stern", "There are too many of them up there today, Grey. Thin them out."]},
	"errand": {"maud": ["plain", "I'm short of something today."], "ysolde": ["sly", "A customer of mine is waiting, captain."],
		"osric": ["plain", "Need something for the bench."], "anselm": ["plain", "I am short of something, friend."],
		"brand": ["stern", "Quartermaster's business, corporal."]},
	"bounty": {"maud": ["angry", "There's a price on a head, Grey. A gang boss who's done us harm."],
		"brand": ["stern", "There's a price on a head, corporal. Collect it."]},
}
