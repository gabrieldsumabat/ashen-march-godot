# Co-op over the network

Drop-in co-op on the host's session (decided 2026-11-26), carried by Godot's high-level
multiplayer over ENet: host on a port, join by address and port. No Steam, no NAT punch-through:
a LAN, the same machine, or a forwarded port. This plan was agreed on 2026-11-28 and is built as
written (`game/net/`, `systems/party/`); what it left out is listed below.

## Who owns what

| | Owner | Why |
|---|---|---|
| The raid: clock, containers and their loot, exits, captives, bodies | Host | One truth for what is where (`RaidState` already counts searchers by member id) |
| The director: parties, arrivals, horns, the church, the gangs | Host | Only the host rolls and steps it |
| Every enemy: his brain, his body, his health, his death | Host | Guests see puppets |
| Your own body: movement, swing, guard, health, wounds | Each player | Your blows and your guard feel as they do alone; the usual co-op trust among friends |
| Your kit, stash, levels, save | Each player | Guests bring their own kit and keep what they carry |
| The campaign that moves on (day, quests, factions) | Host | As the party rules say |

## The pieces

- **`Net` autoload (`game/net/`)**: an `ENetMultiplayerPeer`, hosting (default port 24565) or
  joining. One RPC each way carries a `PartyWire` message as JSON text: reliable for events,
  unreliable-ordered for the 20-a-second streams. Everything that arrives is decoded and checked by
  `PartyWire` (new kinds added, each tested), so nothing from the wire is trusted.
- **The main menu**: Host co-op (your campaign's camp, listening; the camp's top bar shows the
  port and who has joined) and Join co-op (your name, the address and port; then your own camp, with
  "Go up" saying the host leads the way).
- **`Party`** (already written and tested) is fed by the transport: up to four, joining at camp or
  dropping in mid-raid at the host's way in, leaving.

## Keeping the raid in step

1. **Going up.** When the host goes up, every guest at camp goes too. The host sends `raid`: the
   map, the way in, the seed, the day, the weather and event, the clock, every container (id, kind,
   place, label, searched, empty, locked), the roads rolled open and the captives. The guest builds
   the same map from it; what a container holds stays on the host until it is opened. A guest who
   joins mid-raid gets the same, with the men already standing, and comes in at the host's way in.
   **The raid begins for everyone at once** (2026-12-07; `PartyReady`, `RaidScene._wait_for_the_party`).
   The moment the host chooses to go up it sends `loading` (the map): every guest's loading screen
   comes up with the host's, and the guest reads what a raid reads from the disk while the host
   builds its own. When a guest has built the raid it says `loaded`; the host's screen names who
   is still making ready, and when nobody is it sends `go` and begins. The two began 0.23 s apart
   in a test on one machine. The host waits 60 s at most for a guest and a guest 90 s for the
   word, then each begins anyway; a guest who joins a raid already begun gets `go` as soon as it
   says `loaded`. Nothing in the raid moves, and the host tells nothing of it, until it begins.
   A machine building a raid answers the network as it goes (`LongWork.breathe`): one that did
   not made the host's messages to it back off, and the word to begin reached it 14 s late.
2. **Players** (each way, 20 a second, unreliable): position, facing, look, velocity, crouching,
   guard, the swing (phase, cut, heavy), dead; their weapon, shield and armour when they change.
   Other players are the forged man in their own kit with a sash in their colour, walking and
   strafing by their velocity and swinging with the enemies' authored moves for their weapon. On the
   host each guest is a **remote player**: a Fighter on your side that enemies see, hear, read the
   wind-ups of, shove and strike, exactly as they do you.
3. **Enemies** (host to guests, 15 a second, unreliable): each man's position, facing, the clip he
   plays and how far through it, guard up, his health. Reliable events: a party arriving
   (its id, men, kits and colours, so `Muster` dresses them the same on every machine), a death (each
   machine ragdolls its own), his cries and words, steel on steel. On a guest the men are puppets:
   `Raider`s with no brain, moved and posed from the stream.
4. **Blows.**
   - A guest's blade crosses a puppet (found on the guest's machine, as now): `hit` {man, zone,
     harm, heavy, kind, stagger, pen}. The host builds the `Blow` from that guest's remote player
     and the real man takes it: his guard, his parry, his armour and his death are decided there,
     and come back to everyone through the stream. The guest sees the bounce at once if the puppet's
     guard is up.
   - A man's blow reaches a guest's remote player on the host: `struck` {man, zone, harm, heavy,
     crushing, unblockable, kind, pen}. The guest's own player takes it (their guard, parry, body)
     and answers with how it went, so a parried man recoils on the host.
   - No friendly fire between players.
5. **Containers.** One searcher at a time (`RaidState.open_container` by member id). A guest asks
   `open` {container, the keys they carry}; the host claims it for them and sends what it holds; the
   guest searches it in the usual inventory screen; closing sends `close` with what is left, which
   the host takes as its contents, and every machine updates its glow. A body dropped on the host is
   announced to all. A party stripping a body leaves alone one a player has open.
6. **The director's news**: every message (horns, arrivals, the bell) goes to everyone; a party's
   herald (horn, shouts, howl) plays from its road on each machine; the clock goes out every second
   so the light and the dusk rule for the exits agree.
7. **Captives**: `free` asks the host; the host frees and tells everyone; the captive runs on every
   machine.
8. **Getting out.** Each player gets out or falls on their own; `out` {outcome, exit} tells the
   host. A guest's own game then applies the raid to the guest's own campaign (kit kept or lost,
   kills, quests, wounds; no night passes for a guest) and goes back to the guest's camp, still in
   the party. The host's raid runs on until everyone is out; a host out first waits ("Your party is
   still in the ruins"), then the night passes for the host.
9. **Leaving.** A guest who drops is "left": they keep what they carried. If the host goes, every
   guest goes home keeping what they carry.

## How hard (decided 2026-11-28)

Each extra player is a full share: a party of two meets twice a solo raid's men and elites, four
four times. All of it comes as bigger parties drawn from their own make-up (a leader's place in the
copy is a plain man of his kind), up to 12 men a party; never more parties, never tougher men.
Four of a party may be in the fight for each player up. A guest who drops in brings a party of
reinforcements by a road, and what comes after is sized for the bigger party. The campaign keeps a
solo pace: unnamed deaths weigh their share in the gangs' renown and the Host's notice.
`PartyScale` (`systems/director/party_scale.gd`), applied in `RaidDirector.add`.

## Left out of the first version

- Enemies' footfalls on a guest's machine come from their movement there. (Ragdolls were each
  machine's own at first; since 2026-11-28 the host's is sent and every machine's body lies as it
  does, except the host's own body, which only guests have and each lets fall.)
- Fights between parties are played in 3D wherever they meet on the map; none is settled on
  paper (since 2026-12-02).
- Esc does not pause a raid with a party in it.

## Checks

- `PartyWire`'s new kinds: every field checked and clamped, unknown and malformed refused
  (`tests/party/test_party_wire.gd`).
- The session: going up together, dropping in, getting out, leaving (`Party`, `CoopLobby`).
- A raid through the wire and back (`RaidSnapshot`): the same map, clock, containers and captives.
- By capture: two copies on one machine, each seeing the other walk, swing and fight the same men.
  The host with `--no-save --host --name=Hal --go-up`, the guest with
  `--no-save --new-game --save=guest --join=127.0.0.1 --name=Wat`; in the raid `--still --watch
  --swing` keeps each looking at the other and striking, `--at=x,z` puts them somewhere, `--seed=N`
  (host) fixes the raid, `--net-trace` prints what arrives, and the capture tool's `--after=S`
  waits S seconds before counting frames.
