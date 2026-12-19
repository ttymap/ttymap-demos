# ttymap-demos

Scripted scenes for the 3D view of [ttymap](https://github.com/Kohei-Wada/ttymap):
pick one and watch it play, the camera moving by itself.

![An airliner touching down at Haneda](assets/haneda_approach.png)

## Install

Declare this repository in your `init.lua`:

```lua
require("ttymap.pack").setup({
    { "ttymap/ttymap-demos", plugins = { "demos" } },
})
```

It needs ttymap main: the release after 0.12.0, for the camera's field of
view, roll and look-at. The aircraft is the airliner of ttymap's flight
plugin, `tps`, which ttymap fetches by default, and the scenes fly above
the 3D terrain, so leave `ttymap.opt.render.terrain` on.

## Use

Open the palette with `:` and run **Demos**. It lists the scenes; Enter
plays one, or stops it if it plays. A scene stops by itself at its end,
and `Esc` or any key that moves the map stops it early and hands the
camera back where the scene left it.

## The scenes

| | |
|---|---|
| ![Haneda approach](assets/haneda_approach.png) | **Haneda approach** — an airliner flies a base leg over Tokyo Bay, turns left onto a 12 km final for Haneda's runway 34L, comes down a 3° glide slope at 75 m/s, touches down and rolls out. Four minutes, from five camera places. |

Along the approach:

| | |
|---|---|
| ![On the base leg](assets/haneda_approach_1_base.png) | ![Turning final](assets/haneda_approach_2_turn.png) |
| ![Short final](assets/haneda_approach_3_short_final.png) | ![Touchdown](assets/haneda_approach_4_touchdown.png) |
| ![Roll-out](assets/haneda_approach_5_roll_out.png) | |

## Adding a scene

A scene is a module in `lua/plugin/demos/scenes/` that returns a table,
plus its name in `SCENES` in `lua/plugin/demos/init.lua`:

| Field | Meaning |
| --- | --- |
| `name` | Its row in *Demos* |
| `duration` | Seconds it lasts |
| `start()` | Puts its things on the map and returns its state |
| `step(state, t, frame)` | Moves them to `t` seconds in and returns the camera for that moment, as `ttymap.map.set_camera` takes it |
| `stop(state)` | Takes its things off the map |

## License

Dual-licensed under either of

- Apache License, Version 2.0 ([LICENSE-APACHE](LICENSE-APACHE) or <http://www.apache.org/licenses/LICENSE-2.0>)
- MIT license ([LICENSE-MIT](LICENSE-MIT) or <https://opensource.org/licenses/MIT>)

at your option.
