# 04 — Horde, Gore and Destruction Tech

This doc says how the game puts 300+ enemies on screen with ragdolls, slicing, blood and breakable walls. It is the plan M0 proves.

## Performance target

- **500 enemies alive at 60 fps** on the dev machine (MacBook Pro, M3 Max, 36 GB), at native fullscreen resolution.
- The dev machine is fast. 500 here gives headroom so 300 holds on weaker machines.
- The horde simulation gets a budget of 4 ms per physics tick.

## Rule: an enemy is data, not a node

A swarm enemy is a row in a set of arrays: position, velocity, health, type, timers. It has no node, no physics body and no script of its own. One loop moves all of them.

An enemy only becomes a real physics object at the moment it is grabbed, launched or killed.

Mini-bosses and the guardian are the exception. They are normal scene nodes with their own scripts.

## Horde systems

| System | Job |
|---|---|
| Agent store | The arrays. Add and remove enemies. |
| Nav grid | A 2D grid over the floor, 1.5 m cells. Each cell stores its floor height and whether it is walkable. Built once by ray casts at floor start. Cells are re-sampled when a wall breaks. |
| Flow field | One shared field that tells every cell which way to step to reach the player. Rebuilt when the player changes cell. The work is spread over several ticks. |
| Spatial grid | Buckets enemies by cell each tick. Answers "who is near this point" for separation and for attacks. |
| Steering | Per tick: follow the flow field, go straight at the player when close, keep apart from neighbours, slide along walls, climb ledges, apply knockback. |
| Contact | Enemies touching the player deal damage on a per-enemy cooldown. The crowd pushes the player. |
| Renderer | One batched draw for every enemy (MultiMesh). Positions are interpolated between physics ticks so motion is smooth at any frame rate. |
| Spawner | Keeps the alive count at the target for the current clock time. |

### Verticality

- The flow field lets enemies drop any height and climb up to 2.5 m at an extra path cost.
- An enemy at the foot of a ledge rises along it for about a second, then steps on.
- Full-height walls are more than 2.5 m and cannot be climbed.

### Enemy animation

- Prototype: the mannequin is one merged mesh. A vertex shader swings the arms and legs by walk phase. No skeleton.
- With real art: animations are baked into textures and played in the shader, so batching still works.

### If GDScript is too slow

Measure first. If the simulation exceeds its budget at 500, apply these in order:

1. Update separation for half the enemies each tick.
2. Lower the nav and separation resolution for enemies far from the player.
3. Move the steering loop to a GDExtension (C++). The data layout already suits it.

## Hits

Player attacks do not use physics areas against the swarm. They ask the spatial grid for enemies in a shape and call damage on them.

Every hit carries: damage, kind (**cut** or **blunt**), direction, launch force and, for cuts, the height of the cut.

## Death: three tiers

Each kill is routed to one tier by the death director.

| Tier | What happens | Cost | Limit |
|---|---|---|---|
| Full | A physics ragdoll built from the mannequin parts. A cut removes the joints at the seam so the pieces fall apart. | High | 25 ragdolls at once. At most 12 new per second. |
| Cheap | The body, or its two halves, is thrown along a calculated arc with a tumble. It bounces once and bursts. No physics solver. | Low | 300 pieces at once. |
| Minimal | Blood burst and floor splat only. | Very low | — |

Routing:

- Kills near the camera and kills by heavy hits get the full tier first.
- When the full tier is at its limit, the kill drops to cheap.
- When cheap is at its limit, the kill drops to minimal.
- Every tier leaves blood.

Ragdolls and pieces fade after about 4 seconds. They collide with the world only, not with each other.

## Slicing

Bodies split at fixed seams. They are not cut as free-form meshes. This holds at horde scale and still reads as a slice.

The mannequin has seven parts: head, chest, pelvis, two arms, two legs.

| Seam | Splits |
|---|---|
| Neck | Head from the rest. |
| Waist | Chest, head and arms from pelvis and legs. |
| Shoulder | One arm off. |
| Hip | One leg off. |

- The height and angle of the cut pick the seam. A flat cut at chest height takes the waist. A high cut takes the neck. A diagonal cut takes the waist and an arm.
- Each side of the seam gets an opposite push and a blood spray from the cut face.
- With real art, each enemy model is authored as the same seven parts with capped cut faces.

True mesh cutting stays possible later for bosses and special kills, where the count is one.

## Blood

- **Bursts:** pooled particle emitters, fired at each hit and death, aimed along the hit direction.
- **Splats:** flat quads on the floor in one batched draw. A ring buffer of 2,048. The oldest is reused. Splats persist for the floor.
- Splats are floor-only in the prototype. Wall blood comes with real art.

## Breakable walls

- Only marked wall sections break. A section is built from a grid of chunks that look like one wall until it breaks.
- A hit breaks a section when its force is above the wall's threshold. In M0 and M1 that means Kinetic Slam, kinetic blasts, thrown Brutes, Judgement Cut, the Knight's charge and the guardian's charge.
- On break: the static collider is removed, each chunk becomes a physics body and is thrown away from the hit, and the nav grid re-samples those cells so the horde flows through the gap.
- A flying chunk damages and launches the enemies it passes through while it is fast.
- Chunks fade after a few seconds. At most 80 live chunks.

## Physics budget

| Thing | Limit |
|---|---|
| Ragdolls | 25 (175 bodies) |
| Wall chunks | 80 |
| Grabbed or thrown enemies (M1) | 12 |
| Summons (M2) | Agents like enemies, not physics bodies |

## Feedback

- Hit flash on damaged enemies, in the shader.
- Knockback on survivors.
- Camera shake scaled by hit weight.
- A short hit-stop for manual skills only (M1).
- Sound is added in M1. M0 is silent.
