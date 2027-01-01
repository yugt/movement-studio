module Base.Tourbillon exposing (angles, hairspring, meshes, parts, pivots, pose, wheels)

{-| The one-minute tourbillon. The escape pinion rolls on the fixed wheel, so the cage moves only when
the lever releases the escape wheel: one twelfth of what the wheel turns against the cage.
See measurements/architecture.py for the train.
-}

import Base.Tourbillon.Cage as Cage
import Base.Tourbillon.Escapement as Escapement
import Base.Tourbillon.Geometry as G
import Gear
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


{-| Radians from the rest pose, counter-clockwise, at a time in seconds. `balance`, `fork` and `escape` are
against the cage. `deflection` is the balance from the hairspring's equilibrium.
-}
angles : Float -> { cage : Float, balance : Float, fork : Float, escape : Float, deflection : Float }
angles seconds =
    let
        s =
            G.sample seconds
    in
    { cage = -(s.release - G.start.release) * degrees 1
    , balance = s.balance - G.start.balance
    , fork = s.fork - G.start.fork
    , escape = s.escape - G.start.escape
    , deflection = s.balance
    }


carried : List Part
carried =
    Cage.turning ++ Escapement.parts ++ Escapement.bankingPins ++ Escapement.spring


parts : List Part
parts =
    carried ++ Escapement.balance ++ Escapement.lever ++ Escapement.escape ++ Cage.fixed


pose : State -> List ( String, Pose )
pose state =
    let
        a =
            angles state.running

        cage =
            Model.turn G.axis a.cage

        ride list about angle =
            List.map (\p -> ( p.id, Model.compose cage (Model.turn about angle) )) list
    in
    ride carried G.axis 0
        ++ ride Escapement.balance G.axis a.balance
        ++ ride Escapement.lever G.palletAxis a.fork
        ++ ride Escapement.escape G.escapeAxis a.escape


{-| For the renderer: `flex(mesh, origin, angle state, rig)` on the part, before its pose is applied.
-}
hairspring : { part : String, x : Float, y : Float, angle : State -> Float, rig : { inner : Float, outer : Float, start : Float, curb : Float, active : Float, sweep : Float, bend : Float, direction : Float } }
hairspring =
    { part = "tourbillon-hairspring"
    , x = Tuple.first G.axis
    , y = Tuple.second G.axis
    , angle = \state -> (angles state.running).deflection
    , rig = Escapement.springRig
    }


{-| The cage's two ends, and the two screws that hold the fixed wheel's cock to the back of the main plate.
-}
pivots : List Pivot
pivots =
    let
        ( x, y ) =
            G.axis
    in
    [ { id = "tourbillon-cage-back", x = x, y = y, z = 1.5, side = -1, radius = 0.12, jewel = True }
    , { id = "tourbillon-cage-front", x = x, y = y, z = 5.3, side = 1, radius = 0.14, jewel = True }
    ]
        ++ List.indexedMap
            (\i ( u, v ) -> { id = "tourbillon-cock-screw-" ++ String.fromInt (i + 1), x = u, y = v, z = G.plateBack, side = 1, radius = 0.14, jewel = False })
            Cage.cockScrews


wheels : List Wheel
wheels =
    let
        wheel id arbor ( x, y ) teeth module_ z height =
            { id = "tourbillon-" ++ id, arbor = "tourbillon-" ++ arbor, x = x, y = y, teeth = teeth, module_ = module_, z = z, height = height }
    in
    [ wheel "drive-wheel" "cage" G.axis G.driveTeeth 0.078 G.drive.z G.drive.h
    , wheel "cage-pinion" "cage" G.axis G.cagePinionLeaves G.cagePinionModule G.cagePinion.z G.cagePinion.h
    , wheel "fixed-wheel" "fixed" G.axis G.fixedTeeth G.fixedModule G.fixedWheel.z G.fixedWheel.h
    , wheel "escape-pinion" "escape" G.escapeAxis G.escapePinionLeaves G.fixedModule G.fixedWheel.z 0.18
    ]


{-| The third wheel into the cage pinion and the cage wheel into the coupling are listed by their drivers' modules.
-}
meshes : List Mesh
meshes =
    [ ( "tourbillon-fixed-wheel", "tourbillon-escape-pinion" ) ]
