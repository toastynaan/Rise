# The Necromancy school

Green and black. Three moves raise the dead, five throw or raise bones. The pictures are in `art_source/necromancy/`.

| Move | What it does | Starts with |
|---|---|---|
| Raise Warrior | A skeleton of bare bones with a long burning blade fights in front of you and holds enemies in place | 1 warrior, one blow cuts 1 enemy |
| Raise Archer | A hooded skeleton stays close to you and shoots | 1 archer, 1 arrow for 1 enemy |
| Raise Rogue | A skeleton with a burning face stalks beside you. Every 4 s it vanishes in black smoke, stabs the toughest enemy in the back and returns | 1 rogue, 1 enemy |
| Bone Spear | A long spear of bone, straight and hard. It breaks in the one it hits | 1 spear that pierces 1 |
| Death Bolt | Soul fire around a black core. It bends after one enemy. Whoever it kills gives a Soul | 1 bolt, 1 enemy |
| Grave Hands | Hands burst out of the thickest group. Each grabs one enemy and holds it for 0.9 s | 4 hands, 1 enemy each |
| Bone Shards | A splinter, thrown fast and not far | 1 shard that pierces 1 |
| Skull Bomb | A burning skull, thrown in an arc into the thickest group | 1 skull, everyone within 1.8 m |

## The dead with a name

Four moves have a second Epic form: somebody with a name joins you. He costs no Souls, hits harder with every damage upgrade of his move, and is back 12 seconds after he falls. He leaves with the move.

| Who | Move | What he does | His skill |
|---|---|---|---|
| Corvane, the knight | Raise Warrior | Cuts everyone before him with a great sword and holds five | Every 6 s he splits the ground: a row of bone spears, 9.5 m long |
| Urgan, the barbarian | Grave Hands | Walks into the thickest group and smashes it | Every 5 s he leaps into the middle of another group |
| Vesk, the rogue | Raise Rogue | Cuts everyone close to him with two curved swords | Every 5 s he is gone in smoke and cuts five enemies, one after the other |
| Ossian, the mage | Death Bolt | Floats beside you and throws your own Death Bolts, at 80%. His kills give Souls | Every 6.5 s six bolts rise out of his book, each for another enemy |

Raise Archer, Bone Spear, Bone Shards and Skull Bomb have nobody. Their numbers are in `resources/summons/`, what they do is in `named/`: one script each, on `named/named_dead.gd`, which also says how to make another one.

Bone Colossus and Grave Eruption are older moves that are not on the designer's list. They are still in `scripts/abilities/necromancy/` and only got the new colours. So are the passives and the class skills.

## The rules

- **Souls.** Raising the dead again costs Souls. Every few kills give one, and every kill of Death Bolt does. See `scripts/progression/souls.gd`.
- **One enemy at a time.** Warriors, archers and every shot begin with one. More comes from upgrades and forms.
- **Side effects stop there.** Splinters, small bolts, flying heads and the spear from below are `is_secondary`. They never set off another one.
- **Nobody is pushed out of a grip.** Grave Hands have no force. Heavy enemies are held half as long, bosses not at all.

## The look

- Black is the body of everything, green is only the fire in it: in cracks, eyes, joints, hems and edges. The green is `#0FDB75` by day, hue 150, as in the pictures.
- The fire is hard and torn: straight zigzag lines, a black border, a black heart. No soft edge.
- Bones are ash, not black, so that a skull can be read from far away. Cloth and iron are black.
- In the dark the same green would bleach to white, so `soul_light()` dims it there. Every new shader must use it.
- Effects stay lower than a body (`_MOST_HEIGHT` in `shared/necro_fx.gd`).

| Piece | What it is |
|---|---|
| `shared/soul_fire.gdshaderinc` | The colours and how every flame is painted. Change the green here |
| `shared/raised_body.gdshader` | All seven bodies: how they walk, strike, climb out and fall apart. `strike_kind` is the sort of strike |
| `shared/raised_bodies.gd` | Which body belongs to which summon, and how it holds its arms |
| `shared/black_bone.gdshader` | The bones that fly. `grip` closes the fingers of the hand |
| `shared/bone_props.gd` | Gives you one of the bones: skull, spear, shard, hand, arrow |
| `shared/bone_shot.gd` | How a spear or a shard flies, hits and breaks |
| `shared/necro_fx.gd` | Whole effects: a hit, a blast, black smoke, something that comes out of the floor |
| `shared/soul_rope.gd` | The tails |
| `shared/necro_move.gd` | What the five bone moves share |
| `shared/raise_summons.gd` | What the three raising moves share |

The bodies and bones come from Blender, from Python files in `art_source/necromancy/`:

| File | What is in it |
|---|---|
| `raised.py` | The three base bodies |
| `named.py` | The four with a name |
| `bones.py` | What flies and what comes out of the ground |
| `dead_body.py` | The bones of a body, and its measures |
| `dead_gear.py` | Cloth, leather and iron |
| `dead_arms.py` | Swords, bow, book and candle |
| `dead_paint.py` | The colours, and the shading that is baked in |
| `dead_shapes.py` | The simple shapes under all of it |

Base bodies are built `plain`, with fewer sides, because a whole army wears them. After a change:

```sh
cd art_source/necromancy
/Applications/Blender.app/Contents/MacOS/Blender --background --factory-startup --python build.py
```

Take pictures of the bodies without starting a run. It stays in the back:

```sh
TEST=looks_raised tests/run_gallery.sh out=/some/dir bodies=warrior,knight sheet=turn
```

`sheet` is `turn`, `poses`, `face`, `lineup` or `cost`. See `tests/test_looks_raised.gd`.

The sounds are in `necromancy_sounds()` in `tools/make_sounds.py`.

## Trying it

Press F5, then Escape, then "Practice yard". Q and E change the school, the arrow keys the move and its tier. For the dead with a name: go to Epic, then press F for the second form. Normal runs do not deal this school yet: add it to `open_schools` in `scripts/progression/level_up_flow.gd`.

Tests: `tests/run_all.sh necro_moves necromancy army`
