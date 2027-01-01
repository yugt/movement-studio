module Base.Chrono.Split exposing (beaks, followers, pads, parts, pivots, pose, rollerAt, rollerRadius, splitRadius)

{-| The split-seconds work of CH720106B1: split wheel with its tube, split lever with a roller on the heart,
clamp of two crossed arms, isolator wheel with a pin, and the lever that drives it. The patent puts the tube on
the chronograph wheel; here the split wheel has it, as docs/DESIGN.md nests the hands.
-}

import Base.Chrono.Logic as Logic
import Base.Chrono.Plan as Plan exposing (centre, part, polar, splitColumn, strip)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Evidence(..), Part, Pivot, Pose, State)
import Show


patent : String
patent =
    "CH720106B1"



-- In the split wheel's own frame


notch : Float
notch =
    200


rollerRadius : Float
rollerRadius =
    0.2


{-| Arm from the lever's pivot to its roller.
-}
armLength : Float
armLength =
    2.2


rollerRest : Point
rollerRest =
    polar centre (Plan.heartRest rollerRadius) notch


leverPivot : Point
leverPivot =
    polar rollerRest armLength (notch + 90)


lift : Float
lift =
    0.42


{-| Centre of the roller on the split wheel, lifted or resting.
-}
rollerAt : Bool -> Point
rollerAt lifted =
    Plan.turned leverPivot
        (if lifted then
            lift

         else
            0
        )
        rollerRest


pinRadius : Float
pinRadius =
    0.12


pinCircle : Float
pinCircle =
    1.6


{-| The isolator's pin: resting clear of the lever, and where it holds it lifted. Degrees round the centre.
-}
pins : { free : Float, holding : Float }
pins =
    { free = notch + 71.8, holding = notch + 57 }


banking : Point
banking =
    polar (Plan.turned leverPivot lift (polar leverPivot 0.6 (notch + 90))) 0.25 (notch + 180)


splitZ : { from : Float, height : Float }
splitZ =
    { from = 1.82, height = 0.25 }


splitRadius : Float
splitRadius =
    3.7


leverZ : { from : Float, height : Float }
leverZ =
    { from = 2.11, height = 0.18 }


isolatorZ : { from : Float, height : Float }
isolatorZ =
    { from = 2.33, height = 0.1 }


splitWheel : Solid
splitWheel =
    let
        spoke i =
            let
                a =
                    notch + 71 + 72 * toFloat i
            in
            strip splitZ.from splitZ.height 0.32 [ polar centre 0.9 a, polar centre (splitRadius - 0.3) a ]

        pin at radius height =
            Gear.disc { at = at, z = splitZ.from, height = height, radius = radius, bore = 0 }
    in
    Cut
        (Fuse
            ([ Gear.disc { at = centre, z = splitZ.from, height = splitZ.height, radius = splitRadius, bore = splitRadius - 0.45 }
             , Gear.disc { at = centre, z = splitZ.from, height = splitZ.height, radius = 1.1, bore = 0 }

             -- the lever's pivot stud, the banking pin its short arm meets, and the spring's foot
             , pin leverPivot 0.16 (leverZ.from + leverZ.height - splitZ.from)
             , pin banking 0.1 (leverZ.from + leverZ.height - splitZ.from)
             , pin springFoot 0.16 (leverZ.from + leverZ.height - splitZ.from)
             , strip splitZ.from splitZ.height 0.4 [ springFoot, polar centre (splitRadius - 0.3) (notch + 10) ]
             , strip splitZ.from splitZ.height 0.25 [ banking, polar banking 1 (notch + 71) ]
             ]
                ++ List.map spoke (List.range 0 4)
            )
        )
        [ Gear.disc { at = centre, z = 1.7, height = 0.6, radius = 0.55, bore = 0 } ]


springFoot : Point
springFoot =
    polar centre 2.2 (notch + 10)


splitLever : Solid
splitLever =
    let
        z =
            leverZ.from

        h =
            leverZ.height
    in
    Cut
        (Fuse
            [ strip z h 0.24 [ rollerRest, leverPivot ]
            , strip z h 0.24 [ leverPivot, polar leverPivot 0.6 (notch + 90) ]
            , Gear.disc { at = leverPivot, z = z, height = h, radius = 0.32, bore = 0 }
            , Gear.disc { at = rollerRest, z = z, height = h, radius = rollerRadius, bore = 0 }
            ]
        )
        [ Gear.disc { at = leverPivot, z = z - 0.1, height = h + 0.2, radius = 0.16, bore = 0 } ]


{-| Where the spring bears on the long arm, from outside.
-}
springContact : Point
springContact =
    let
        ( x, y ) =
            rollerRest

        ( u, v ) =
            leverPivot
    in
    ( x + 0.8 * (u - x), y + 0.8 * (v - y) )


splitSpring : Solid
splitSpring =
    let
        ( x, y ) =
            springContact

        ( u, v ) =
            leverPivot

        ( a, b ) =
            rollerRest

        -- normal of the arm, on the side of the spring's foot
        along =
            atan2 (v - b) (u - a)

        tip =
            Gear.pointAt springContact 0.2 (along - pi / 2)
    in
    Plan.body { z = leverZ.from, height = leverZ.height, pivot = springFoot, bore = 0.16, boss = 0.3 }
        [ strip leverZ.from leverZ.height 0.1 [ springFoot, tip ] ]


{-| The spring gives about its foot as the lever is lifted.
-}
springGive : Float
springGive =
    let
        ( x, y ) =
            springContact

        ( u, v ) =
            Plan.turned leverPivot lift springContact

        ( fx, fy ) =
            springFoot
    in
    1.25 * ((x - fx) * (v - y) - (y - fy) * (u - x)) / Plan.distance springFoot springContact ^ 2


{-| A loose wheel with saw teeth round it and the pin that lifts the lever.
-}
isolator : Solid
isolator =
    Gear.union
        [ Gear.ratchet { at = centre, z = isolatorZ.from, height = isolatorZ.height, teeth = 30, tip = 1.8, root = 1.66, phase = 0, bore = 0.31 }
        , Gear.disc { at = polar centre pinCircle pins.free, z = leverZ.from, height = isolatorZ.from - leverZ.from + 0.02, radius = pinRadius, bore = 0 }
        ]



-- Clamp and isolator lever, on the split column wheel


clampPivot : Point
clampPivot =
    polar splitColumn 4.5 -22.5


{-| Pads touch the rim when the arms have turned by this much, which also drops the beaks into the columns.
-}
clampTravel : Float
clampTravel =
    0.126


{-| A lever on the split column wheel that turns by `travel` when it drops.
-}
follower : Point -> Float -> (Float -> Point) -> Plan.Follower
follower pivot travel at =
    { column = splitColumn, columns = 8, gap = 22.5, pivot = pivot, out = 0, in_ = travel, probes = Plan.alongBeak at }


dropped : Plan.Follower -> State -> Float
dropped f s =
    Logic.sprungSplit s (\() -> Plan.drop f (Logic.splitStep s))


armFollower : { pad : Float, tail : Float, sense : Float, via : Point } -> Plan.Follower
armFollower a =
    follower clampPivot (a.sense * clampTravel) (\d -> openClamp a.sense (polar splitColumn d a.tail))


padRadius : Float
padRadius =
    0.12


openClamp : Float -> Point -> Point
openClamp sense =
    Plan.turned clampPivot (-sense * clampTravel)


upperArm : { pad : Float, tail : Float, sense : Float, via : Point }
upperArm =
    { pad = 100, tail = -67.5, sense = -1, via = ( -2.4, 4.45 ) }


lowerArm : { pad : Float, tail : Float, sense : Float, via : Point }
lowerArm =
    { pad = 178, tail = 22.5, sense = 1, via = ( -4.35, 2 ) }


pads : List ( String, Point )
pads =
    List.map (\( id, a ) -> ( id, openClamp a.sense (polar centre (splitRadius + padRadius) a.pad) ))
        [ ( "chrono-clamp-upper", upperArm ), ( "chrono-clamp-lower", lowerArm ) ]


isolatorHeld : Float -> Point
isolatorHeld distance =
    Plan.turned isolatorPivot isolatorTravel (polar splitColumn distance isolatorBeak)


beaks : List Plan.Beak
beaks =
    let
        on part at =
            Plan.Beak part splitColumn 8 22.5 at

        arm id a =
            on id (openClamp a.sense (polar splitColumn Plan.beak.dropped a.tail))
    in
    [ arm "chrono-clamp-upper" upperArm
    , arm "chrono-clamp-lower" lowerArm
    , on "chrono-isolator-lever" (isolatorHeld Plan.beak.dropped)
    ]


{-| One arm: the pad's angle round the split wheel when closed, its beak's angle round the column wheel, the
turning sense in which it closes, and the bend of the arm.
-}
clampArm : Float -> { pad : Float, tail : Float, sense : Float, via : Point } -> Solid
clampArm z a =
    let
        pad =
            openClamp a.sense (polar centre (splitRadius + padRadius) a.pad)

        tail distance =
            openClamp a.sense (polar splitColumn distance a.tail)
    in
    Plan.body { z = z, height = 0.12, pivot = clampPivot, bore = 0.18, boss = 0.4 }
        [ strip z 0.12 0.22 [ clampPivot, a.via, pad ]
        , Gear.disc { at = pad, z = z, height = 0.12, radius = padRadius - 0.002, bore = 0 }
        , strip z 0.12 0.2 [ clampPivot, tail 2.6, tail Plan.beak.dropped ]
        , Gear.disc { at = tail Plan.beak.dropped, z = z, height = 0.12, radius = Plan.beak.radius, bore = 0 }
        ]


isolatorPivot : Point
isolatorPivot =
    ( -4.9, 0.4 )


isolatorBeak : Float
isolatorBeak =
    -112.5


isolatorTravel : Float
isolatorTravel =
    0.077


{-| The levers that follow the split column wheel.
-}
followers : List ( String, Plan.Follower )
followers =
    [ ( "chrono-clamp-upper", armFollower upperArm )
    , ( "chrono-clamp-lower", armFollower lowerArm )
    , ( "chrono-isolator-lever", isolatorFollower )
    ]


isolatorFollower : Plan.Follower
isolatorFollower =
    follower isolatorPivot -isolatorTravel isolatorHeld


isolatorLever : Solid
isolatorLever =
    let
        z =
            isolatorZ.from

        h =
            isolatorZ.height

        nose =
            Plan.turned isolatorPivot isolatorTravel (polar centre 1.9 135)

        tip =
            isolatorHeld Plan.beak.dropped
    in
    Plan.body { z = z, height = h, pivot = isolatorPivot, bore = 0.16, boss = 0.38 }
        [ strip z h 0.22 [ isolatorPivot, ( -2.9, 1.6 ), nose ]
        , Gear.disc { at = nose, z = z, height = h, radius = 0.1, bore = 0 }
        , strip z h 0.22 [ isolatorPivot, ( -7.4, 2.4 ), isolatorHeld 2.6, tip ]
        , Gear.disc { at = tip, z = z, height = h, radius = Plan.beak.radius, bore = 0 }
        ]


parts : List Part
parts =
    [ part "chrono-split-wheel" "Split-seconds wheel" Finish.steel 11 Patent "CH720106B1; five spokes and radius as in press pictures" splitWheel
    , part "chrono-split-tube"
        "Split-seconds tube"
        Finish.steel
        10
        Inferred
        "carries the split hand round the chronograph arbor (docs/DESIGN.md)"
        (Gear.disc { at = centre, z = 1.05, height = splitZ.from + splitZ.height - 1.05, radius = 0.55, bore = 0.38 })
    , part "chrono-split-heart"
        "Split-seconds heart"
        Finish.steel
        12
        Patent
        patent
        (Plan.heart centre (degrees notch) { z = leverZ.from, height = leverZ.height, bore = 0.3 })
    , part "chrono-split-lever" "Split lever and roller" Finish.steel 12 Patent patent splitLever
    , part "chrono-split-spring" "Split lever spring" Finish.steel 12 Patent patent splitSpring
    , part "chrono-isolator-wheel" "Isolator wheel and pin" Finish.steel 13 Patent patent isolator
    , part "chrono-clamp-upper"
        "Split clamp, first arm"
        Finish.steel
        11
        Patent
        patent
        (clampArm 1.82 upperArm)
    , part "chrono-clamp-lower"
        "Split clamp, second arm"
        Finish.steel
        11
        Patent
        patent
        (clampArm 1.95 lowerArm)
    , part "chrono-clamp-stud"
        "Split clamp stud"
        Finish.steel
        10
        Inferred
        Plan.inferred
        (Gear.arbor clampPivot Plan.lowest [ ( Plan.highest - Plan.lowest, 0.18 ) ])
    , part "chrono-isolator-lever" "Isolator lever" Finish.steel 13 Patent patent isolatorLever
    , Plan.screw "chrono-isolator-screw" "Isolator lever screw" 12 isolatorPivot isolatorZ.from
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        wheel =
            Model.turn centre (Show.back (Show.split s))

        -- the isolator lever turns the isolator wheel, whose pin lifts the split lever against its spring
        isolated =
            dropped isolatorFollower s

        -- released, the lever comes down only as its roller brings the hand home over the heart
        lifted =
            case Maybe.andThen .released s.press of
                Just _ ->
                    max isolated (1 - Maybe.withDefault 0 (Maybe.map .seconds s.press) / Show.flyBackSeconds)

                Nothing ->
                    isolated

        onWheel about angle =
            Model.compose wheel (Model.turn about (angle * lifted))

        arm a =
            Model.turn clampPivot (Plan.followerAngle (armFollower a) (dropped (armFollower a) s))
    in
    [ ( "chrono-split-wheel", wheel )
    , ( "chrono-split-tube", wheel )
    , ( "chrono-split-heart", Model.turn centre (Show.back (Show.chrono s)) )
    , ( "chrono-split-lever", onWheel leverPivot lift )
    , ( "chrono-split-spring", onWheel springFoot springGive )
    , ( "chrono-isolator-wheel", onWheel centre (degrees (pins.holding - pins.free)) )
    , ( "chrono-clamp-upper", arm upperArm )
    , ( "chrono-clamp-lower", arm lowerArm )
    , ( "chrono-isolator-lever", Model.turn isolatorPivot (Plan.followerAngle isolatorFollower isolated) )
    ]


pivots : List Pivot
pivots =
    [ Plan.jewel "chrono-split-tube-back" centre Plan.lowest -1 0.55
    , Plan.stud "chrono-clamp-stud-back" clampPivot Plan.lowest -1 0.18
    , Plan.stud "chrono-isolator-screw" isolatorPivot Plan.highest 1 0.16
    ]
