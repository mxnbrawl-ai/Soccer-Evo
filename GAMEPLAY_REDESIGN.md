# Soccer Evo — Gameplay Redesign Plan

**Purpose:** replace prototype-like button responses with a readable, responsive football match. The reference is the feel and clarity of modern console football games, not a claim of parity with their animation, content, or simulation depth.

## Design principles

1. **Player intent first.** Direction, speed and action buttons express intent. The simulation decides the resulting movement or contact; it should not silently choose unrelated actions for the user.
2. **Context over randomness.** Passes, tackles and shots evaluate geometry and pressure. Small variation may remain, but random values must never be the main decision system.
3. **One shared ball simulation.** The ball has one physical state. Possession is a controlled attachment/touch state, not a second unrelated ball representation.
4. **Readable outcomes.** Failed passes should be interceptable, tackles should have visible causes, and a heavy touch should create an actual loose ball.
5. **Mobile parity.** Every core action available on keyboard must have a touch equivalent, with reliable multi-touch and visible feedback.
6. **Build in dependency order.** Movement and ball behavior are stabilized before advanced animation, tactical AI, career modes or presentation features.

## Target gameplay architecture

### 1. Input and action layer

Separate continuous input from discrete actions. The movement stick supplies a normalized direction and analog strength with a dead zone. Sprint is held, not toggled. Pass, through ball, shoot, cross, tackle and player switch are edge-triggered actions. A later iteration should add action buffering (a short configurable input window), contextual first-touch actions and optional shot/pass power hold. Mouse/keyboard and mobile must call the same gameplay functions.

**Acceptance tests:** diagonal movement must not be faster than straight movement; a released stick must settle the player smoothly; touching two mobile controls at once must not cancel the other pointer; one press must not trigger repeated actions.

### 2. Player locomotion

Use a ground-plane controller with explicit acceleration, deceleration, top speed and turn response. Response should vary by current speed, sprint state and possession. At low speed the player can turn quickly; at sprint speed a reversal takes longer and visibly brakes first. The body should lean into acceleration and lateral turns. Animation must eventually be driven by measured velocity and foot-contact phases rather than an independent sine loop.

**Later movement states:** idle, jog, sprint, brake, pivot, backpedal, strafe, shield, receive, kick, tackle, stumble and recovery. The first pass only improves the shared locomotion controller and procedural lean; it does not add motion-captured animation or a full state machine.

**Acceptance tests:** no instant 180-degree rotation at full sprint; no residual skating after input release; no speed gain from diagonals; the player remains inside the field; the controlled player and AI use the same physical movement model.

### 3. Ball and possession model

The ball should be approximately 0.22 m in diameter and 0.43 kg. When free, it uses rigid-body collision, gravity, modest bounce, rolling resistance, air drag and spin. Ground passes should stay low. Driven shots and aerial deliveries should use distinct launch profiles. The carrier state should keep the ball close to the feet with a speed-dependent touch distance; later work must replace the smooth follow with alternating foot touches and a proper release on turns, collisions and tackles.

**Possession states:** free, controlled, receiving, loose-after-contact and airborne. Transitions must be explicit. A fast ball must not magnetically attach from a distance, and an opponent must not be allowed to claim possession merely by pressing pass or shoot.

**Acceptance tests:** the ball settles instead of sliding forever; low passes do not bounce like a tennis ball; lofted balls remain airborne; free balls can be contested; an invalid or removed carrier cannot leave the ball permanently frozen.

### 4. Passing and crossing

A receiver candidate is scored using:
- alignment with the user's directional intent (or the AI player's own facing);
- usable passing distance;
- receiver movement and predicted arrival point;
- space around the receiver;
- opponent proximity to the segment between passer and receiver;
- forward progress, with sensible backward and lateral options for normal passes.

A through ball must target space in front of a moving teammate. Its lead distance is bounded so that it does not turn into an automatic pass to the goalkeeper. A cross uses a lofted trajectory and targets an attacker in or approaching the penalty area. Launch speed scales with distance. The ball remains interceptable; the target choice is not a guarantee of completion.

**Acceptance tests:** a receiver behind a defender should lose priority to a similarly aligned open receiver; pressing toward the left should make a left-side option more likely; the AI must not read the human's stick when it chooses its own pass; through balls must lead runners instead of aiming at their current feet.

### 5. Shooting

A shot is derived from range, target direction, height and the player's movement state. Later iterations should add shot charge, weak-foot penalty, pressure, body balance, first-time shots, volleys, headers and contextual animation. Goalkeeper position and the chosen target must be considered without making every shot perfectly accurate.

**Acceptance tests:** shots from different ranges produce different speeds; low driven shots remain lower than chips; direction changes the target; the goalkeeper can save a plausible share of shots; the shot cannot be triggered when an opponent owns the ball.

### 6. Defending and duels

The initial standing tackle uses distance, facing alignment, relative closing speed, stamina and cooldown. Next steps: interception volume, shoulder pressure, shielding, sliding tackle with recovery time, foul risk and collision response. Player switching should prioritize the best defender for the current ball trajectory, not simply the nearest player to the ball at every moment.

**Acceptance tests:** approaching from behind is less reliable than a correctly timed front/side tackle; a missed tackle has a recovery window; a loose ball can be recovered by either team; repeated tackle input cannot bypass cooldown.

### 7. Team AI and tactical shape

The team AI is divided into phases: in possession, out of possession, transition and restart. Players should keep width/depth, create passing lanes, offer support, make forward runs, cover the central route and avoid all chasing the ball. The closest appropriate player presses; others protect space and track role zones. The ball carrier should evaluate pass, shot and dribble choices with a pressure model.

The current v3 work only improves role-based support positions, compactness and decision inputs. It is not yet a complete tactical engine, and formations, offside, line control and defensive marking remain later milestones.

**Acceptance tests:** at most one or two defenders aggressively press the ball; the back line does not abandon the centre; a wide attacker maintains width; a striker offers depth; supporting players do not occupy the same point.

### 8. Mobile controls and feedback

The touch layout needs a left movement stick, held sprint, and clear action cluster for pass, through ball, shoot, cross, tackle and player switch. Buttons should have touch-down feedback and support multi-touch. HUD should show score, match time, selected player, stamina and brief action feedback without obstructing play. Future additions: action hints, pass receiver indicator, shot/power feedback and control customization.

**Acceptance tests:** every core action is reachable in landscape; buttons do not overlap; the pass/tackle layout remains usable on narrow Android screens; the pause button works while a touch pointer is active.

## Implementation status

### Implemented in gameplay foundation v3 (awaiting engine validation and device playtest)

- Ball size corrected from 0.64 m to 0.23 m diameter; mass retained at 0.43 kg.
- Ball bounce and damping tuned; rolling resistance and a directional spin impulse added.
- Ball follow offset brought closer to the player's feet and smoothed while carried.
- Pass target scoring now evaluates aim alignment, distance, open space, forward progress and opponent pressure in the pass lane.
- Through balls predict receiver movement and lead the runner into forward space.
- AI pass direction is based on the AI player's orientation, not the human input stick.
- Shot power scales with goal distance; crossing uses a distinct lofted delivery.
- Action functions now reject attempts to play the ball while an opponent controls it; loose-ball pickup requires proximity and low speed.
- Standing tackle probability now considers distance, facing, relative closing speed, stamina and cooldown.
- Android controls include a tackle button; analog movement has a small dead zone.
- Locomotion adjusts acceleration and turning according to direction changes, sprint and possession; body lean follows lateral movement.
- AI support positions preserve width and depth more consistently, and AI movement speed/decision intervals were adjusted.

### Not complete yet

- True foot-to-ball dribble touches, first touch, shielding, collision-driven loose-ball transitions and kick contact points.
- Full pass/shot power charging, manual aim assistance settings, lob pass, one-touch pass, headers, volleys, weak foot and curl.
- Slide tackling, fouls, referee, cards, offside, throw-ins, corners and free kicks.
- Multi-role tactical AI with formation shifts, marking assignments, transition logic and goalkeeper behavior.
- Motion-captured animation, better player models, stadium assets, audio, menus, team/league data and match presentation.
- Performance and input-latency profiling on actual Android devices, including the target Galaxy A36 5G.

## Development and validation gates

1. **Static validation:** patch script applies cleanly and regression checks find every required gameplay function exactly once.
2. **Engine validation:** Godot imports project, parses each GDScript, launches a headless runtime smoke test and exports Android/Windows.
3. **Functional test:** run repeatable scenarios for pass lanes, through balls, ball stopping, ball pickup, tackle cooldown, direction reversal and restart states.
4. **Device playtest:** install the APK on physical Android hardware, inspect touch positions/latency, frame pacing, ball scale and gameplay feel.
5. **Balance pass:** tune numerical parameters from measured observations, not assumptions. Record each change and rerun the same scenarios.

A successful export only proves that the project imports and packages. It does not prove that the match feels good or that a device runs it correctly. No milestone should be marked “finished” until its functional and device tests have passed.
