class_name PeopleDb
extends RefCounted
## The traders as people: who each is, what they call you, how they sound, and what they say about
## the day, about trade, and how they pass on what they hear. Their quests' stories are QuestStory;
## which line comes when is Talk. Every line is [mood, words]; the mood sets their face (glad,
## stern, sad, sly, angry or plain).
##   calls_you  how they address you
##   voice      pitch (1 = a man's middle voice) and murmur (how quickly the murmur runs while
##              they talk)
##   greet      by situation: first (meeting them), morning, ready (a quest of theirs is ready),
##              hurt, fell (you were carried home), hungry (the larder is short), nearly (the road
##              south nearly ready), talent (points to spend)
##   trade      buy and sell: a word as you deal
##   rumour     how they pass news on, "%s" the news

const PEOPLE := {
	"maud": {
		"calls_you": "Grey",
		"who": "Kept the alehouse, and now the cellar under it. Her man Hob marched with the levy and never came back. She counts every portion and every head.",
		"voice": {"pitch": 1.3, "murmur": 1.0},
		"greet": {
			"first": [["plain", "You're awake. You came down my steps half dead. Grey cloak, Grey Company. Grey will do for a name."]],
			"morning": [["plain", "Morning, Grey. The fire's lit, which is more than yesterday."],
				["glad", "Still here? Good. I'd have had to find another soldier."],
				["plain", "Mind the third step. Everyone does."],
				["stern", "Eat something before you go up. I'm not carrying you down again."]],
			"ready": [["glad", "You've done what I asked. Come and take what's owed you."]],
			"hurt": [["sad", "Sit down before you fall down. You're bleeding on my floor."]],
			"fell": [["sad", "They carried you down those steps like a sack of turnips. Don't do that to me again."]],
			"hungry": [["stern", "The larder's near empty, Grey. Tonight we eat what you bring down."]],
			"nearly": [["glad", "We're nearly ready. I can feel it in my knees. That, or it's going to rain."]],
		},
		"trade": {"buy": [["plain", "Fair enough. Don't spill it."], ["plain", "That'll keep a while."]],
			"sell": [["plain", "I'll take it. It'll be worth something to someone."]]},
		"rumour": ["Word came down the steps: %s", "The folk are saying it: %s", "You'll want to hear this, Grey. %s"],
	},
	"ysolde": {
		"calls_you": "captain",
		"who": "A pedlar who walked the March with a pack before the war. Sells trinkets and keys, takes tallies, and hears everything on every road.",
		"voice": {"pitch": 1.4, "murmur": 1.35},
		"greet": {
			"first": [["sly", "So you're the soldier in the cellar. I pictured someone taller. Ysolde. I sell things. You'll be buying."]],
			"morning": [["sly", "Captain! What are you after today?"],
				["plain", "I heard things on the road last night. I always hear things."],
				["sly", "Prices are fair today. Fair for me."],
				["glad", "Look at that face. Somebody's been up and come back with pockets full."]],
			"ready": [["glad", "Captain, you've earned your pay. Don't make me chase you with it."]],
			"hurt": [["plain", "You look terrible. I'd sell you a bandage, but the monk does it for less."]],
			"fell": [["sly", "They said you'd died. I'd already priced your boots."]],
			"hungry": [["plain", "Maud's counting crusts again. Bring food down, captain, or she'll start counting you."]],
			"nearly": [["sly", "South, is it? I know a man in every town on the way. Most of them owe me."]],
		},
		"trade": {"buy": [["sly", "A pleasure, captain."], ["glad", "You'll thank me for that one."], ["sly", "Don't tell the others what you paid."]],
			"sell": [["sly", "I'll take it off your hands. Charitable of me."], ["plain", "Not worth much, captain, but I'm feeling kind."]]},
		"rumour": ["Heard it on the road, captain: %s", "A carter told me, and carters never lie: %s", "Here's one for free: %s"],
	},
	"osric": {
		"calls_you": "soldier",
		"who": "Dunmere's smith. The Host kept him roped in his own smithy to mend their kit, and he has not forgiven a single nail of it. Few words, all of them iron.",
		"voice": {"pitch": 0.8, "murmur": 0.75},
		"greet": {
			"first": [["plain", "Soldier. You cut me loose."], ["plain", "...Thank you."]],
			"morning": [["plain", "Soldier."],
				["plain", "Fire's hot. What needs mending?"],
				["stern", "They're still up there. Wearing kit I mended."],
				["plain", "Brought me any iron? No. Thought not."]],
			"ready": [["plain", "It's done. Take it."]],
			"hurt": [["stern", "You're dented. Go and see the monk."]],
			"fell": [["sad", "Thought we'd lost you."]],
			"hungry": [["plain", "Can't hammer on an empty belly."]],
			"nearly": [["glad", "She'll roll. I'll see to it."]],
		},
		"trade": {"buy": [["plain", "Mind the edge."], ["plain", "It'll hold."]],
			"sell": [["plain", "Scrap. I'll use it."]]},
		"rumour": ["%s That's what I hear.", "Heard it at the bench: %s"],
	},
	"anselm": {
		"calls_you": "friend",
		"who": "Infirmarer of St Osyth's Abbey, who came down to tend Dunmere's sick and was taken for ransom by the White Hart. Gentle and learned, and the cellar's conscience about the church war.",
		"voice": {"pitch": 0.95, "murmur": 0.85},
		"greet": {
			"first": [["glad", "Friend. You paid for me, I hear. I hope I prove worth the silver."]],
			"morning": [["plain", "Peace be with you, friend. Let me look at you."],
				["sad", "I said the office for the dead this morning. There were a great many names."],
				["plain", "Yarrow for the bleeding, willow for the fever. Remember it."],
				["glad", "The children slept through the night. A small mercy, but a mercy."]],
			"ready": [["glad", "You've done it, friend. Come, let me thank you properly."]],
			"hurt": [["stern", "Sit. No, sit. Let me see that before it festers."]],
			"fell": [["sad", "They brought you down grey as ash. God was kind. Do not test Him again."]],
			"hungry": [["sad", "The little ones are hungry. Hunger heals nothing."]],
			"nearly": [["glad", "The road south. I will pray for good weather, and pack the chest myself."]],
		},
		"trade": {"buy": [["plain", "Use it well, friend."], ["plain", "Clean the wound before you bind it."]],
			"sell": [["plain", "It will do more good down here than in your pack."]]},
		"rumour": ["I heard it from the sick, friend: %s", "Pray for them, whoever they are. %s"],
	},
	"brand": {
		"calls_you": "corporal",
		"who": "The last of the Grey Company's sergeants, and its quartermaster. Black Tom kept him in chains to sell back to the Host. Barks like a drill yard and grieves for the Company in the same breath.",
		"voice": {"pitch": 0.85, "murmur": 1.1},
		"greet": {
			"first": [["glad", "Corporal! On your feet in front of a sergeant, or have you forgotten everything?"]],
			"morning": [["stern", "Up, corporal. The Host doesn't sleep in."],
				["plain", "Done your drill this morning? No? Thought not."],
				["sad", "Dreamt of the river again. We should have held."],
				["glad", "Kit clean, blade sharp? Good. That's half of living."]],
			"ready": [["glad", "Well done, corporal. Come and collect."]],
			"hurt": [["stern", "You're leaking. Get it seen to. That's an order."]],
			"fell": [["stern", "Dragged home again. The Company would have left you, you know. I wouldn't."]],
			"hungry": [["plain", "Short rations. I've had worse. So have you."]],
			"nearly": [["glad", "A proper march south, with a cart and all. Almost like the old days."]],
			"talent": [["stern", "You learned something up there and you've done nothing with it. The You tab, corporal."]],
		},
		"trade": {"buy": [["stern", "Look after it, corporal, and it'll look after you."], ["glad", "That's proper kit."]],
			"sell": [["plain", "I'll find a use for it. I always do."]]},
		"rumour": ["Scouting report, corporal: %s", "Old soldiers hear things: %s"],
	},
}
const MOODS := ["plain", "glad", "stern", "sad", "sly", "angry"]


static func person(trader_id: String) -> Dictionary:
	return PEOPLE.get(trader_id, {})


## What they call you ("Grey", "captain", "soldier", "friend", "corporal").
static func calls_you(trader_id: String) -> String:
	return str(person(trader_id).get("calls_you", "friend"))
