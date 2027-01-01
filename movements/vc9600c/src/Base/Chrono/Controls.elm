module Base.Chrono.Controls exposing (beaks, brakePad, faces, followers, parts, pivots, pose)

{-| The two column wheels and what they command: clutch lever, brake, hammers, and the levers from the two
pushers. No patent of this watch covers them: a usual column-wheel chronograph, inferred.
-}

import Base.Chrono.Drive as Drive
import Base.Chrono.Logic as Logic exposing (Main(..))
import Base.Chrono.Plan as Plan exposing (chronoColumn, coupling, part, polar, splitColumn, strip)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Part, Pivot, Pose, State)


beakAt : Point -> Float -> Float -> { z : Float, height : Float } -> Solid
beakAt column distance angle b =
    Gear.disc { at = polar column distance angle, z = b.z, height = b.height, radius = Plan.beak.radius, bore = 0 }



-- Clutch: rest is open (reset). Its beak at 320 degrees drops into a gap when running.


clutchLever : Solid
clutchLever =
    let
        z =
            2.74

        h =
            0.2

        beak =
            Plan.clutchOpen Plan.beak.dropped
    in
    Plan.body { z = z, height = h, pivot = coupling.first, bore = 0.2, boss = 0.55 }
        [ strip z h 0.5 [ coupling.first, Drive.openSecond ]
        , Plan.root z h 1.3 ( 0.9, coupling.first ) Drive.openSecond
        , strip z h 0.4 [ Drive.openSecond, ( -5, -6.6 ), Plan.clutchOpen 2.8 ]
        , strip z h 0.3 [ Plan.clutchOpen 2.8, beak ]
        , Gear.disc { at = beak, z = z, height = h, radius = Plan.beak.radius, bore = 0 }

        -- the stud of the second coupling wheel
        , Gear.disc { at = Drive.openSecond, z = Plan.lowest, height = z - Plan.lowest + h, radius = 0.22, bore = 0 }
        ]



-- Brake: rest is off. Beak at 280 degrees; applied when stopped.


brakePivot : Point
brakePivot =
    ( -3, -3.75 )


brakeTravel : Float
brakeTravel =
    0.05


brakeAngle : State -> Float
brakeAngle s =
    Plan.followerAngle brakeFollower
        (Logic.sprung ((==) Stopped) s (\() -> Plan.drop brakeFollower (Logic.columnStep s)))


brakeFollower : Plan.Follower
brakeFollower =
    { column = chronoColumn
    , columns = 6
    , gap = 20
    , pivot = brakePivot
    , out = 0
    , in_ = -brakeTravel
    , probes = Plan.alongBeak brakeOpen
    }


brakePad : Point
brakePad =
    Plan.turned brakePivot brakeTravel (polar Plan.centre 4.125 200)


brakeOpen : Float -> Point
brakeOpen distance =
    Plan.turned brakePivot brakeTravel (polar chronoColumn distance 280)


brake : Solid
brake =
    let
        z =
            2.45

        h =
            0.25

        pad =
            brakePad

        beak =
            brakeOpen Plan.beak.dropped
    in
    Plan.body { z = z, height = h, pivot = brakePivot, bore = 0.16, boss = 0.4 }
        [ strip z h 0.3 [ brakePivot, pad ]
        , Plan.root z h 0.9 ( 0.7, brakePivot ) pad
        , Plan.root z h 0.9 ( 0.3, brakePivot ) ( -8.4, -10.1 )
        , Gear.disc { at = pad, z = z, height = h, radius = 0.15, bore = 0 }
        , strip z h 0.3 [ brakePivot, ( -8.4, -10.1 ), brakeOpen 2.5, beak ]
        , Gear.disc { at = beak, z = z, height = h, radius = Plan.beak.radius, bore = 0 }
        ]



-- Hammers: rest is down on the hearts (reset). The operating lever's beak at 60 degrees is then in a gap.


hammerPivot : Point
hammerPivot =
    ( -5, 1.5 )


counterHammerPivot : Point
counterHammerPivot =
    ( -4.5, 10.5 )


operatingPivot : Point
operatingPivot =
    ( -9, -2 )


{-| The levers that follow the chronograph column wheel.
-}
followers : List ( String, Plan.Follower )
followers =
    [ ( "chrono-clutch-lever", Drive.clutch ), ( "chrono-brake", brakeFollower ), ( "chrono-hammer-lever", operating ) ]


operating : Plan.Follower
operating =
    { column = chronoColumn
    , columns = 6
    , gap = 20
    , pivot = operatingPivot
    , out = operatingTravel
    , in_ = 0
    , probes = Plan.alongBeak (\d -> polar chronoColumn d 60)
    }


{-| How far the hammers are held up: the operating lever lets them fall when it drops in, at reset.
-}
hammersUp : State -> Float
hammersUp s =
    1 - Logic.sprung ((==) Reset) s (\() -> Plan.drop operating (Logic.columnStep s))


hammerZ : { z : Float, height : Float }
hammerZ =
    { z = 2.74, height = 0.2 }


{-| A flat face resting on a heart: its plane is tangent to the circle the resting heart reaches.
-}
face : Point -> Float -> Solid
face axis towards =
    let
        d =
            Plan.heartRest 0 + 0.005

        at along out =
            polar (polar axis (d + out) towards) along (towards + 90)
    in
    Prism { outline = [ at -0.7 0, at 0.7 0, at 0.6 0.45, at -0.6 0.45 ], holes = [], zMin = hammerZ.z, height = hammerZ.height }


{-| The two hammer faces: their part, heart axis, direction from it and the notch they meet.
-}
faces : List { part : String, axis : Point, towards : Float }
faces =
    [ { part = "chrono-hammer", axis = Plan.centre, towards = 246.7 }
    , { part = "chrono-counter-hammer", axis = Layout.counterAxis, towards = 116.7 }
    ]


hammer : Solid
hammer =
    let
        { z, height } =
            hammerZ

        head =
            polar Plan.centre (Plan.heartRest 0 + 0.3) 246.7
    in
    Plan.body { z = z, height = height, pivot = hammerPivot, bore = 0.16, boss = 0.5 }
        [ strip z height 0.5 [ hammerPivot, head ]
        , Plan.root z height 1.2 ( 0.7, hammerPivot ) head
        , face Plan.centre 246.7

        -- tail for the operating lever, and the arm that lifts the counter hammer
        , strip z height 0.36 [ hammerPivot, ( -6.5, -0.2 ) ]
        , strip z height 0.36 [ hammerPivot, ( -6.34, 6.74 ) ]
        ]


counterHammer : Solid
counterHammer =
    let
        { z, height } =
            hammerZ

        axis =
            Layout.counterAxis

        head =
            polar axis (Plan.heartRest 0 + 0.3) 116.7
    in
    Plan.body { z = z, height = height, pivot = counterHammerPivot, bore = 0.16, boss = 0.45 }
        [ strip z height 0.45 [ counterHammerPivot, ( -2.4, 12.6 ), head ]
        , Plan.root z height 1 ( 0.9, counterHammerPivot ) ( -2.4, 12.6 )
        , face axis 116.7
        , strip z height 0.36 [ counterHammerPivot, ( -5.73, 7.05 ) ]
        ]


operatingTravel : Float
operatingTravel =
    0.22


operatingLever : Solid
operatingLever =
    let
        { z, height } =
            hammerZ

        beak =
            polar chronoColumn Plan.beak.dropped 60
    in
    Plan.body { z = z, height = height, pivot = operatingPivot, bore = 0.16, boss = 0.45 }
        [ strip z height 0.3 [ operatingPivot, polar chronoColumn 2.7 60, beak ]
        , Plan.root z height 0.9 ( 0.6, operatingPivot ) (polar chronoColumn 2.7 60)
        , beakAt chronoColumn Plan.beak.dropped 60 hammerZ
        , strip z height 0.36 [ operatingPivot, ( -6.14, -0.71 ) ]
        ]



-- Column wheels


beaks : List Plan.Beak
beaks =
    let
        on part at =
            Plan.Beak part chronoColumn 6 20 at
    in
    [ on "chrono-clutch-lever" (Plan.clutchOpen Plan.beak.dropped)
    , on "chrono-brake" (brakeOpen Plan.beak.dropped)
    , on "chrono-hammer-lever" (polar chronoColumn Plan.beak.dropped 60)
    ]


{-| The cap and the stud the column wheel turns on, in one piece.
-}
cap : Point -> Solid
cap at =
    let
        arm a =
            [ polar at 0.25 (a - 45), polar at 1 (a - 16), polar at 0.65 a, polar at 1 (a + 16) ]
    in
    Gear.union
        [ Prism { outline = List.concatMap arm [ 0, 90, 180, 270 ], holes = [], zMin = Plan.lowest, height = 0.16 }
        , Gear.disc { at = at, z = Plan.lowest, height = Plan.highest - Plan.lowest, radius = 0.3, bore = 0 }
        ]


columnParts : List Part
columnParts =
    [ part "chrono-column-wheel"
        "Chronograph column wheel"
        Finish.steel
        12
        Photo
        "position and cross cap in press pictures; six columns follow from three states"
        (Plan.columnWheel { at = chronoColumn, columns = 6, gap = 20, teeth = 18, pillars = 1.98, ratchet = 2.96, top = 3.12, bore = 0.3 })
    , part "chrono-column-cap" "Column-wheel cap with Maltese cross" Finish.steel 10 Photo "press pictures" (cap chronoColumn)
    , part "chrono-split-column-wheel"
        "Split column wheel"
        Finish.steel
        12
        Patent
        "CH720106B1 (about eight columns); its place is inferred"
        (Plan.columnWheel { at = splitColumn, columns = 8, gap = 22.5, teeth = 16, pillars = 1.82, ratchet = 2.96, top = 3.12, bore = 0.3 })
    , part "chrono-split-column-cap" "Split column-wheel cap" Finish.steel 10 Inferred Plan.inferred (cap splitColumn)
    ]



-- Pushers, jumpers and springs


pusherZ : { z : Float, height : Float }
pusherZ =
    { z = 2.96, height = 0.16 }


{-| A lever from a case pusher (inner end at radius 18.2) to the ratchet of a column wheel.
-}
pusher : { angle : Float, pivot : Point, elbow : Point, column : Point, hook : Float, nose : Float } -> Solid
pusher p =
    let
        { z, height } =
            pusherZ
    in
    Plan.body { z = z, height = height, pivot = p.pivot, bore = 0.16, boss = 0.5 }
        [ strip z height 0.4 [ polar Plan.centre 17.75 p.angle, p.elbow, p.pivot ]
        , Plan.root z height 1 ( 1, p.pivot ) p.elbow
        , strip z height 0.34 [ p.pivot, polar p.column 2.9 p.hook, polar p.column p.nose (p.hook - 5) ]
        ]


chronoPusherPivot : Point
chronoPusherPivot =
    ( -15.4, -6.6 )


splitPusherPivot : Point
splitPusherPivot =
    ( -12.6, 6.4 )


{-| A flat spring from its screwed foot; `bend` then `tip` lead to what it presses.
-}
spring : { z : Float, height : Float } -> Point -> List Point -> Solid
spring s foot path =
    Plan.body { z = s.z, height = s.height, pivot = foot, bore = 0.16, boss = 0.38 }
        [ strip s.z s.height 0.12 (foot :: path) ]


type alias Flat =
    { id : String, name : String, level : Int, z : Float, foot : Point, solid : Solid }


springs : List Flat
springs =
    let
        flat id name level layer foot path =
            Flat id name level layer.z foot (spring layer foot path)

        -- a jumper ends in a nose just clear of the ratchet's valley at `angle`
        jumper id name column angle foot =
            flat id name 14 pusherZ foot [ polar column 2.9 (angle + 14), polar column 1.97 (angle + 4) ]
    in
    [ jumper "chrono-column-jumper" "Column-wheel jumper" chronoColumn 120 ( -13.6, -3.6 )
    , jumper "chrono-split-column-jumper" "Split column-wheel jumper" splitColumn 67.5 ( -7.2, 9.9 )
    , flat "chrono-clutch-spring" "Clutch spring" 14 { z = 2.74, height = 0.2 } ( -6, -10.2 ) [ ( -5, -8.4 ), ( -3.6, -6.8 ) ]
    , flat "chrono-hammer-spring" "Hammer spring" 14 hammerZ ( -8.6, 2.4 ) [ ( -6.6, 3.6 ), ( -5.9, 3.4 ) ]
    , flat "chrono-brake-spring" "Brake spring" 13 { z = 2.45, height = 0.25 } ( -3.7, -8.2 ) [ ( -3.8, -6.6 ), ( -4.1, -5.6 ) ]
    , flat "chrono-pusher-spring" "Start-stop lever spring" 14 pusherZ ( -13.2, -10.4 ) [ ( -15.6, -9 ), ( -16.3, -6.5 ) ]
    , flat "chrono-split-pusher-spring" "Split lever return spring" 14 pusherZ ( -10.4, 10.6 ) [ ( -12.4, 9.7 ), ( -13.4, 8.2 ) ]
    ]


springParts : List Part
springParts =
    springs
        |> List.concatMap
            (\s ->
                [ part s.id s.name Finish.steel s.level Inferred Plan.inferred s.solid
                , Plan.screw (s.id ++ "-screw") (s.name ++ " screw") (s.level - 1) s.foot s.z
                ]
            )


type alias Held =
    { id : String, name : String, level : Int, pivot : Point, z : Float, solid : Solid }


levers : List Held
levers =
    [ Held "chrono-brake" "Brake" 13 brakePivot 2.45 brake
    , Held "chrono-hammer" "Reset hammer" 14 hammerPivot 2.74 hammer
    , Held "chrono-counter-hammer" "Minute-counter hammer" 14 counterHammerPivot 2.74 counterHammer
    , Held "chrono-hammer-lever" "Hammer operating lever" 14 operatingPivot 2.74 operatingLever
    , Held "chrono-pusher-lever"
        "Start, stop and reset lever"
        15
        chronoPusherPivot
        2.96
        (pusher { angle = 194.8, pivot = chronoPusherPivot, elbow = ( -16.6, -5.2 ), column = chronoColumn, hook = 170, nose = 2.22 })
    , Held "chrono-split-pusher-lever"
        "Split-seconds lever"
        15
        splitPusherPivot
        2.96
        (pusher { angle = 149.7, pivot = splitPusherPivot, elbow = ( -14.2, 8.2 ), column = splitColumn, hook = 150, nose = 2.36 })
    ]


parts : List Part
parts =
    columnParts
        ++ part "chrono-clutch-lever" "Clutch lever" Finish.steel 14 Inferred "a lateral clutch is assumed; none is published" clutchLever
        :: List.concatMap
            (\l ->
                [ part l.id l.name Finish.steel l.level Inferred Plan.inferred l.solid
                , Plan.screw (l.id ++ "-screw") (l.name ++ " screw") (l.level - 1) l.pivot l.z
                ]
            )
            levers
        ++ springParts


pose : State -> List ( String, Pose )
pose s =
    let
        up =
            hammersUp s
    in
    [ ( "chrono-column-wheel", Model.turn chronoColumn (Logic.columnStep s) )
    , ( "chrono-split-column-wheel", Model.turn splitColumn (Logic.splitStep s) )
    , ( "chrono-clutch-lever", Model.turn coupling.first (Drive.clutchAngle s) )
    , ( "chrono-brake", Model.turn brakePivot (brakeAngle s) )
    , ( "chrono-hammer", Model.turn hammerPivot (degrees -11 * up) )
    , ( "chrono-counter-hammer", Model.turn counterHammerPivot (0.22 * up) )
    , ( "chrono-hammer-lever", Model.turn operatingPivot (Plan.followerAngle operating (1 - up)) )

    -- the case's upper push-piece works the split, the lower one start, stop and reset
    , ( "chrono-pusher-lever", Model.turn chronoPusherPivot (-pusherTravel * Logic.push "start" s) )
    , ( "chrono-split-pusher-lever", Model.turn splitPusherPivot (-pusherTravel * Logic.push "split" s) )
    ]


pusherTravel : Float
pusherTravel =
    0.07


pivots : List Pivot
pivots =
    [ Plan.stud "chrono-column-stud" chronoColumn Plan.highest 1 0.3
    , Plan.stud "chrono-split-column-stud" splitColumn Plan.highest 1 0.3
    ]
        ++ List.map (\l -> Plan.stud (l.id ++ "-screw") l.pivot Plan.highest 1 0.16) levers
        ++ List.map (\s -> Plan.stud (s.id ++ "-screw") s.foot Plan.highest 1 0.16) springs
