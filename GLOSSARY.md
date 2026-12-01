# infra

Declarative configuration for valou's machines and the games run on them.

## Language

### Displays

**Display**:
The physical monitor a host's games are shown on, identified by its connector.
_Avoid_: Screen, monitor (in config)

**Display mode**:
A resolution and refresh rate the Display's panel itself switches into, natively and without scaling.
_Avoid_: Resolution, profile

**Native mode**:
The Display mode every Display has: the panel's full resolution. Games use it unless they ask for another.
_Avoid_: Default mode, standard mode

**Esports mode**:
An optional Display mode that trades resolution for a higher refresh rate, for competitive games.
_Avoid_: Fast mode, dual mode, low-res mode

### Games

**Render size**:
The resolution a game draws at before gamescope scales it to the Display mode's size. Changing it never changes the Display mode.
_Avoid_: Internal resolution, game resolution

**Render scale**:
A Render size given as a factor of a Display mode, so the same game config fits any host's Display.
_Avoid_: Resolution scale, supersampling factor
