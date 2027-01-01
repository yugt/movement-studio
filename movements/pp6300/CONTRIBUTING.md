# Adding to the model

A module is one file under `src/` and already listed in `Modules`: fill its `parts`, `pose`, `fits` and `studies`.
Nothing else needs to change. Shared numbers (axes, wheels, layers, rates, dial and hand heights) are in `Layout`,
which changes only on the orchestrating branch.

## A part

```elm
click : Solid
click =
    Kit.Lever.lever (Layout.deep 6.6 7.0)
        { path = [ ( ( 4.0, -6.0 ), 0.5 ), ( ( 2.2, -5.4 ), 0.2 ) ], bosses = [], holes = [ ( ( 4.0, -6.0 ), 0.2 ) ] }


parts : List Part
parts =
    [ Part.new { id = "going-click", name = "Going click", finish = Part.Steel, evidence = Part.inferred "shape" } click
        |> Part.on Layout.goingBarrel.id
    ]
```

- Make each solid a top-level value. The page asks only for poses and never builds it.
- One part is one body. `Kit.union` joins solids; `Fuse` and `Paint` are for pieces of several colours, which must
  touch.
- The order of `parts` is the order of disassembly; give neighbours one `Part.step` to remove them together.
- Equal solids share one mesh: build a screw or jewel at the origin (`Kit.screw`, `Kit.jewel`) and place each with
  `Part.at` (`Kit.facing` turns it face down).
- Toothed wheels come from `Layout`: `Kit.Wheel.wheel` or `spoked` give them their mates' phase.
- Print (`Part.printed`) is drawn on the part's face and adds no solid; lay out the calendar side as seen from it and
  pass it through `Kit.Print.mirrored`.
- The evidence class is `Inferred` unless a source shows the value; then name its key in `CREDITS.md` and say in the
  note what it supports. Run `npm run evidence -w pp6300`.

## A motion

`pose : State -> List ( String, Pose )` gives each part that has left its rest its motion, as a function of `State`
alone. A part left out is at rest. `Pose.turn` turns about a vertical axis, `Pose.turnAbout` about any line, and
`first |> Pose.andThen next` composes. `Layout.turned` gives the angle of a train arbor. Drive a follower from the
same function that turns its cam, so what is shown cannot disagree with what moves.

Nothing bends: a spring that flexes is posed as a whole, or is split where it bends.

## A fit

Parts may touch. To share volume (a pin pressed into a hole) they need, beside the parts:

```elm
fits = [ Part.fit "lever-pin" "lever" 0.002 "pressed in" ]
```

with the most they may share in mm³ and the reason. A fit that nothing uses fails. Give holes the size of their
pins and they need none.

## A check

- `studies` lists states that cover a travel; the solid check poses everything at each. Sample finely enough that a
  collision cannot fall between two states (a tooth in eight steps, a lever at both ends and between).
- Arithmetic and function belong in `tests/*.elm`; a test should fail on a planted fault where it could pass by
  looking at nothing.

```sh
npm test -w pp6300                # arithmetic, functions, Kit solids, planted faults, evidence is current
npm run verify:cad -w pp6300      # every solid, every near pair, at rest and through every study
npm run build -w pp6300 && npm run test:browser
```

`verify:cad` remembers results in `elm-stuff/`: a second run compares only pairs that changed. The first run of a
new pair of toothed wheels costs about 0.15 s a state.
