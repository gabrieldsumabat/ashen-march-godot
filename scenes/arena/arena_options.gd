class_name ArenaOptions
extends RefCounted
## Every command-line flag the arena reads, read once, after "--" (Args). The ones that need
## explaining:
##   --bot-style=light|heavy|shove  the bot swings only lights, only heavies, or shoves a raised guard
##   --load=kg  what you carry (how your shoves land)    --item=<weapon id>  a real weapon, with its weight
##   --report  each fighter's health and breath every two seconds, and how long each kill took
##   --foe-guards  the foe never swings and keeps his guard up whenever he can
##   --style=<gang style>  the waves are dressed and armed as that bandit gang (GangStyles)
##   --faction=<id>  the waves are that faction's men (UnitKits.FACTION_KITS)
##   --boss  each wave is a gang boss behind three men holding a line (Formation)
##   --shield=<id>  you carry that shield    --foe-shield=<id>  so does every foe
##   --wear=<item id>,<item id>  every foe wears these (with --faction, in that side's livery)
##   --rank=<n>  every foe fights at this rank (CombatRank)    --wave=<n>  the wave to begin at
##   --versus=<faction> with --faction=<faction>  a party of each fights the other, --rounds=N times
##   --drill=light|heavy  no enemies: the bot swings the chain in place    --only=<cut>  and only that cut
##   --slow=<scale>  slow the whole game down    --torch  you carry a torch    --torches  so do the foes
##   --watch  no blow touches you, and the number keys bring parties out to fight each other (ArenaWatch)
##   --spawn=1,2  with --watch, bring out those keys' parties at once (for runs with no keyboard)

const DEFAULT_TIME := "dusk"
const DEFAULT_WEAPON := "sword"
const DEFAULT_BOT_STYLE := "mixed"
const DEFAULT_ROUNDS := 10
const BOSS_STYLE := "deserters"

var time := DEFAULT_TIME
var weapon := DEFAULT_WEAPON
var slow := 1.0
var wave_before_first := 0
var rank := 0
var load_kg := INF
var item := ""
var shield := ""
var foe_shield := ""
var wear := PackedStringArray()
var faction := ""
var style := ""
var versus := ""
var rounds := DEFAULT_ROUNDS
var drill := ""
var only := ""
var bot_style := DEFAULT_BOT_STYLE
var duel := false
var boss := false
var heavy := false
var report := false
var foe_guards := false
var turtle := false
var retreat := false
var passive := false
var bot := false
var torch := false
var torches := false
var watch := false
var spawn := PackedStringArray()


static func read() -> ArenaOptions:
	var o := ArenaOptions.new()
	o.time = Args.text("--time", DEFAULT_TIME)
	o.weapon = Args.text("--weapon", DEFAULT_WEAPON)
	o.slow = Args.number("--slow", 1.0)
	o.wave_before_first = Args.whole("--wave", 1) - 1
	o.rank = Args.whole("--rank", 0)
	o.load_kg = Args.number("--load", INF)
	o.item = Args.text("--item")
	o.shield = Args.text("--shield")
	o.foe_shield = Args.text("--foe-shield")
	o.wear = Args.list("--wear")
	o.faction = Args.text("--faction")
	o.boss = Args.has("--boss")
	o.style = Args.text("--style", BOSS_STYLE if o.boss else "")
	o.versus = Args.text("--versus")
	o.rounds = Args.whole("--rounds", DEFAULT_ROUNDS)
	o.drill = Args.text("--drill")
	o.only = Args.text("--only")
	o.bot_style = Args.text("--bot-style", DEFAULT_BOT_STYLE)
	o.duel = Args.has("--duel")
	o.heavy = Args.has("--heavy")
	o.report = Args.has("--report")
	o.foe_guards = Args.has("--foe-guards")
	o.turtle = Args.has("--turtle")
	o.retreat = Args.has("--retreat")
	o.passive = Args.has("--passive") or o.turtle or o.versus != ""
	o.bot = Args.has("--bot") or o.passive or o.retreat or o.drill != ""
	o.torch = Args.has("--torch")
	o.torches = Args.has("--torches")
	o.watch = Args.has("--watch")
	o.spawn = Args.list("--spawn")
	return o
