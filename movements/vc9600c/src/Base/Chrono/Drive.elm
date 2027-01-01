module Base.Chrono.Drive exposing (clutch, clutchAngle, meshes, openSecond, parts, pivots, pose, wheels)

{-| The train: two coupling wheels from the cage drive to the chronograph wheel, the centre arbor with what
rides on it, and the minute counter stepped by a finger.
-}

import Base.Chrono.Logic as Logic exposing (Main(..))
import Base.Chrono.Plan as Plan exposing (centre, coupling, part, polar)
import Base.Tourbillon as Tourbillon
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)
import Show


{-| The cage drive wheel is taken to stand with a tooth along +x.
-}
firstPhase : Float
firstPhase =
    Gear.meshPhase { at = Layout.tourbillonAxis, teeth = 100, phase = 0 } { at = coupling.first, teeth = 38 }


secondPhase : Float
secondPhase =
    Gear.meshPhase { at = coupling.first, teeth = 38, phase = firstPhase } { at = coupling.second, teeth = 38 }


chronoPhase : Float
chronoPhase =
    Gear.meshPhase { at = coupling.second, teeth = 38, phase = secondPhase } { at = centre, teeth = 100 }


{-| Where the second coupling wheel stands with the clutch open.
-}
openSecond : Point
openSecond =
    Plan.turned coupling.first Plan.clutchOpening coupling.second


clutchAngle : State -> Float
clutchAngle s =
    Plan.followerAngle clutch
        (Logic.sprung ((==) Running) s (\() -> Plan.drop clutch (Logic.columnStep s)))


clutch : Plan.Follower
clutch =
    { column = Plan.chronoColumn
    , columns = 6
    , gap = 20
    , pivot = coupling.first
    , out = 0
    , in_ = -Plan.clutchOpening
    , probes = Plan.alongBeak Plan.clutchOpen
    }


gearZ : { from : Float, height : Float }
gearZ =
    { from = Layout.cageDriveZ.from, height = Layout.cageDriveZ.to - Layout.cageDriveZ.from }


{-| The second coupling wheel is tall: it takes the drive at the cage's level and passes it to the chronograph
wheel above the split-seconds wheel.
-}
secondHeight : Float
secondHeight =
    0.85


wheelZ : { from : Float, height : Float }
wheelZ =
    { from = 2.45, height = 0.25 }


counterZ : { from : Float, height : Float }
counterZ =
    { from = 2.96, height = 0.16 }


fingerAngle : Float
fingerAngle =
    atan2 (Tuple.second Plan.counterTrain.first) (Tuple.first Plan.counterTrain.first) + degrees 3


{-| A gap of the finger wheel sits where the finger rests after a step.
-}
counterFirstPhase : Float
counterFirstPhase =
    let
        ( x, y ) =
            Gear.pointAt centre 2.7 fingerAngle

        ( u, v ) =
            Plan.counterTrain.first
    in
    atan2 (y - v) (x - u) - pi / 36


counterSecondPhase : Float
counterSecondPhase =
    Gear.meshPhase { at = Plan.counterTrain.first, teeth = 36, phase = counterFirstPhase } { at = Plan.counterTrain.second, teeth = 36 }


counterPhase : Float
counterPhase =
    Gear.meshPhase { at = Plan.counterTrain.second, teeth = 36, phase = counterSecondPhase } { at = Layout.counterAxis, teeth = 60 }


{-| Counter heart notch, facing its hammer.
-}
counterNotch : Float
counterNotch =
    degrees 116.7


resetNotch : Float
resetNotch =
    degrees 246.7


gear : Point -> Int -> Float -> Float -> Float -> Float -> Float -> Int -> Solid
gear at teeth module_ phase z height bore arms =
    Gear.wheel { at = at, z = z, height = height, teeth = teeth, module_ = module_, phase = phase, bore = bore, arms = arms }


parts : List Part
parts =
    [ part "chrono-coupling-1"
        "First coupling wheel and arbor"
        Finish.brushedGold
        12
        Inferred
        "proposed train, measurements/architecture.py"
        (Gear.union
            [ gear coupling.first 38 Layout.chronoModule firstPhase gearZ.from gearZ.height 0 5
            , Gear.arbor coupling.first Layout.base.from [ ( 3.2 - Layout.base.from, 0.2 ) ]
            ]
        )
    , part "chrono-coupling-2"
        "Second coupling wheel, on the clutch"
        Finish.brushedGold
        12
        Inferred
        "proposed train; a lateral clutch is assumed, none is published"
        (gear openSecond 38 Layout.chronoModule (secondPhase + 2 * Plan.clutchOpening) gearZ.from secondHeight 0.22 0)
    , part "chrono-wheel"
        "Chronograph wheel, 100 teeth"
        Finish.brushedGold
        14
        Photo
        "a centre wheel under the split-seconds wheel in press pictures; teeth proposed"
        (gear centre 100 Layout.chronoModule chronoPhase wheelZ.from wheelZ.height 0.3 6)
    , part "chrono-arbor"
        "Chronograph arbor"
        Finish.steel
        13
        Inferred
        "inside the split-seconds tube (docs/DESIGN.md)"
        (Gear.arbor centre 1.05 [ ( 2.1, 0.3 ) ])
    , part "chrono-reset-heart"
        "Chronograph reset heart"
        Finish.steel
        15
        Inferred
        Plan.inferred
        (Plan.heart centre resetNotch { z = 2.74, height = 0.2, bore = 0.3 })
    , part "chrono-finger"
        "Minute-counter finger"
        Finish.steel
        16
        Inferred
        Plan.inferred
        (Plan.body { z = counterZ.from, height = counterZ.height, pivot = centre, bore = 0.3, boss = 0.5 }
            [ Gear.lever { path = [ ( centre, 0.6 ), ( Gear.pointAt centre 2.66 fingerAngle, 0.08 ) ], bores = [], z = counterZ.from, height = counterZ.height } ]
        )
    , part "chrono-counter-arbor"
        "Minute-counter arbor"
        Finish.steel
        11
        Inferred
        "carries the 60-minute disc"
        (Gear.arbor Layout.counterAxis 0.5 [ ( 0.16, 0.49 ), ( 2.49, 0.4 ) ])
    , part "chrono-counter-heart"
        "Minute-counter reset heart"
        Finish.steel
        15
        Inferred
        Plan.inferred
        (Plan.heart Layout.counterAxis counterNotch { z = 2.74, height = 0.2, bore = 0.4 })
    , part "chrono-counter-wheel"
        "Minute-counter wheel, 60 teeth"
        Finish.brushedGold
        16
        Photo
        "toothed disc under the counter in a press picture; teeth follow from one a minute"
        (gear Layout.counterAxis 60 Plan.counterModule counterPhase counterZ.from counterZ.height 0.4 5)
    , part "chrono-counter-finger-wheel"
        "Finger wheel"
        Finish.brushedGold
        16
        Inferred
        "carries the finger's step towards the counter"
        (Gear.union
            [ gear Plan.counterTrain.first 36 Plan.counterModule counterFirstPhase counterZ.from counterZ.height 0 0
            , Gear.arbor Plan.counterTrain.first Layout.base.from [ ( 3.2 - Layout.base.from, 0.18 ) ]
            ]
        )
    , part "chrono-counter-idler"
        "Minute-counter intermediate wheel"
        Finish.brushedGold
        16
        Inferred
        "sets the counter's direction"
        (Gear.union
            [ gear Plan.counterTrain.second 36 Plan.counterModule counterSecondPhase counterZ.from counterZ.height 0 0
            , Gear.arbor Plan.counterTrain.second Layout.base.from [ ( 3.2 - Layout.base.from, 0.18 ) ]
            ]
        )
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        drive =
            -100 / 38 * (Tourbillon.angles s.running).cage

        arm =
            clutchAngle s

        ( x, y ) =
            Plan.turned coupling.first arm openSecond

        ( x0, y0 ) =
            openSecond

        second =
            Model.compose (Model.turn ( x, y ) (2 * arm - drive)) (Model.shift (x - x0) (y - y0))

        chrono =
            Model.turn centre (Show.back (Show.chrono s))

        counted =
            degrees (Logic.counterDegrees s.chrono)

        counter =
            Model.turn Layout.counterAxis -counted
    in
    [ ( "chrono-coupling-1", Model.turn coupling.first drive )
    , ( "chrono-coupling-2", second )
    , ( "chrono-wheel", chrono )
    , ( "chrono-arbor", chrono )
    , ( "chrono-reset-heart", chrono )
    , ( "chrono-finger", chrono )
    , ( "chrono-counter-arbor", counter )
    , ( "chrono-counter-heart", counter )
    , ( "chrono-counter-wheel", counter )
    , ( "chrono-counter-finger-wheel", Model.turn Plan.counterTrain.first (-counted * 60 / 36) )
    , ( "chrono-counter-idler", Model.turn Plan.counterTrain.second (counted * 60 / 36) )
    ]


pivots : List Pivot
pivots =
    [ Plan.jewel "chrono-coupling-1-back" coupling.first Layout.base.from -1 0.2
    , Plan.jewel "chrono-coupling-1-front" coupling.first 3.2 1 0.2
    , Plan.jewel "chrono-arbor-front" centre Plan.highest 1 0.3
    , Plan.jewel "chrono-counter-back" Layout.counterAxis 1.43 -1 0.4
    , Plan.jewel "chrono-counter-front" Layout.counterAxis Plan.highest 1 0.4
    , Plan.jewel "chrono-counter-finger-back" Plan.counterTrain.first Layout.base.from -1 0.18
    , Plan.jewel "chrono-counter-finger-front" Plan.counterTrain.first 3.2 1 0.18
    , Plan.jewel "chrono-counter-idler-back" Plan.counterTrain.second Layout.base.from -1 0.18
    , Plan.jewel "chrono-counter-idler-front" Plan.counterTrain.second 3.2 1 0.18
    ]


wheels : List Wheel
wheels =
    let
        wheel id arbor ( x, y ) teeth module_ z height =
            { id = id, arbor = arbor, x = x, y = y, teeth = teeth, module_ = module_, z = z, height = height }
    in
    [ wheel "chrono-coupling-1" "chrono-coupling-1" coupling.first 38 Layout.chronoModule gearZ.from gearZ.height
    , wheel "chrono-coupling-2" "chrono-coupling-2" coupling.second 38 Layout.chronoModule gearZ.from secondHeight
    , wheel "chrono-wheel" "chrono-arbor" centre 100 Layout.chronoModule wheelZ.from wheelZ.height
    , wheel "chrono-counter-finger-wheel" "chrono-counter-finger-wheel" Plan.counterTrain.first 36 Plan.counterModule counterZ.from counterZ.height
    , wheel "chrono-counter-idler" "chrono-counter-idler" Plan.counterTrain.second 36 Plan.counterModule counterZ.from counterZ.height
    , wheel "chrono-counter-wheel" "chrono-counter-arbor" Layout.counterAxis 60 Plan.counterModule counterZ.from counterZ.height
    ]


meshes : List Mesh
meshes =
    [ ( "chrono-coupling-1", "chrono-coupling-2" )
    , ( "chrono-coupling-2", "chrono-wheel" )
    , ( "tourbillon-drive-wheel", "chrono-coupling-1" )
    , ( "chrono-counter-finger-wheel", "chrono-counter-idler" )
    , ( "chrono-counter-idler", "chrono-counter-wheel" )
    ]
