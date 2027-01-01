module Keyless.Push exposing (bores, correctorTravel, correctors, rodSolid, zoneBores, zoneRod, zoneTravel, zones)

{-| The push rods between the case's controls and the levers they press: the
six correctors' to the calendar's and the year's lever noses, and the two
second-zone pushers' up to the tails of their levers. Each is one piece with
its control, and goes in as far as the lever it rests on gives way.
-}

import Cad.Solid exposing (Solid(..))
import Calendar
import Calendar.Corrector exposing (Corrector)
import Going.Motion
import Kit exposing (Point, polar, span)
import Kit.Lever
import Layout
import State exposing (State)
import Year


{-| A lever nose is on the calendar's board, mirrored into the model.
-}
noseAt : Corrector -> Point
noseAt c =
    ( -(Tuple.first c.nose), Tuple.second c.nose )


noseRadius : Float
noseRadius =
    0.4


correctors : List ( String, Corrector )
correctors =
    List.map2 Tuple.pair
        [ "corrector-day", "corrector-date", "corrector-month", "corrector-moon" ]
        Calendar.correctors
        ++ List.map2 Tuple.pair [ "corrector-year-plus", "corrector-year-minus" ] Year.correctors


along : Float -> Point -> Float
along bearing ( x, y ) =
    x * cos bearing + y * sin bearing


aside : Float -> Point -> Float
aside bearing ( x, y ) =
    y * cos bearing - x * sin bearing


tipHalf : Float
tipHalf =
    0.2


{-| How far out along a bearing a rod's flat end touches a round nose: to one
side of the nose, it is a corner of the end that touches.
-}
contact : Float -> Point -> Float
contact bearing nose =
    along bearing nose + sqrt (max 0 (noseRadius ^ 2 - max 0 (abs (aside bearing nose) - tipHalf) ^ 2))


{-| The rod of a corrector, whose control ends at radius `from`: out of the flank
at its own height, and for the moon's lever up a knee outside the plate.
-}
rodSolid : { bearing : Float, height : Float, from : Float } -> Corrector -> Solid
rodSolid o c =
    let
        level =
            (levelOf c.level).low + 0.075

        end =
            contact o.bearing (noseAt c)
                + (if c.level == 51 then
                    0.2

                   else
                    0.13
                  )

        bar z a b =
            Kit.prism z
                { outline = Kit.Lever.bar [ ( polar ( 0, 0 ) a o.bearing, 0.3 ), ( polar ( 0, 0 ) b o.bearing, 0.3 ) ]
                , windows = []
                , holes = []
                }

        -- A flat end at the nose.
        tip z a b =
            Kit.prism z
                { outline =
                    [ corner a -tipHalf, corner b -tipHalf, corner b tipHalf, corner a tipHalf ]
                , windows = []
                , holes = []
                }

        corner r w =
            polar (polar ( 0, 0 ) r o.bearing) w (o.bearing + pi / 2)

        knee =
            19.9
    in
    if abs (level - o.height) < 1 then
        let
            z =
                span (level - 0.1) (level + 0.1)
        in
        Kit.union [ tip z end (end + 1), bar z (end + 1) (o.from + 0.3) ]

    else
        let
            low =
                min level o.height - 0.2

            high =
                max level o.height + 0.1
        in
        Kit.union
            [ tip (span (level - 0.1) (level + 0.1)) end (knee - 0.5)
            , bar (span (level - 0.1) (level + 0.1)) (knee - 0.9) knee
            , Kit.disc (polar ( 0, 0 ) knee o.bearing) (span low high) 0.3
            , bar (span (o.height - 0.2) (o.height + 0.2)) knee (o.from + 0.3)
            ]


{-| The height of a level of the calendar's board.
-}
levelOf : Int -> { low : Float }
levelOf n =
    { low =
        case n of
            51 ->
                9.48

            _ ->
                0.92 + 0.17 * toFloat (n - 1)
    }


{-| How far a corrector's control stands in: its rod stays on the nose as the
lever swings.
-}
correctorTravel : Float -> Corrector -> State -> Float
correctorTravel bearing c state =
    let
        push =
            case state.press of
                Just p ->
                    if p.corrector == c.which then
                        clamp 0 1 (min (p.elapsed / 0.8 / 0.4) ((1 - p.elapsed / 0.8) / 0.4))

                    else
                        0

                Nothing ->
                    0

        ( px, py ) =
            c.pivot

        ( nx, ny ) =
            c.nose

        length =
            sqrt ((nx - px) ^ 2 + (ny - py) ^ 2)

        turned angle =
            Kit.add c.pivot (Kit.rotate angle ( nx - px, ny - py ))

        -- the sense that takes the nose towards the middle
        sense =
            let
                ( x, y ) =
                    turned 0.01
            in
            if x * x + y * y < nx * nx + ny * ny then
                1

            else
                -1

        ( u, v ) =
            turned (push * sense * 0.5 / length)
    in
    contact bearing (noseAt c) - contact bearing ( -u, v )



-- Second zone


zones : List ( String, Bool )
zones =
    [ ( "pusher-zone-plus", True ), ( "pusher-zone-minus", False ) ]


zoneTravel : Float -> Bool -> State -> Float
zoneTravel bearing ahead state =
    let
        shown =
            state.seconds * toFloat Layout.going.vibrationsPerHour / 3600

        reach s =
            along bearing (Going.Motion.tailEnd ahead shown s)
    in
    reach { state | push = Nothing } - reach state


tailRadius : Float
tailRadius =
    0.3


{-| The rod of a second-zone pusher: out past the main plate, up to the lever's
height and in to a flat end on its tail.
-}
zoneRod : { bearing : Float, height : Float, from : Float } -> Bool -> Solid
zoneRod o ahead =
    let
        end =
            Going.Motion.tailEnd ahead 0 (State.initial 0)

        face =
            along o.bearing end + tailRadius

        side =
            aside o.bearing end

        -- (out along the bearing, across it)
        at r w =
            polar (polar ( 0, 0 ) r o.bearing) w (o.bearing + pi / 2)

        block r0 r1 w0 w1 z =
            Kit.prism z { outline = [ at r0 w0, at r1 w0, at r1 w1, at r0 w1 ], windows = [], holes = [] }
    in
    Kit.union
        [ block face (face + 0.5) (side - 0.45) (side + 0.45) tailZ
        , block (face + 0.3) zoneKnee (side - 0.25) (side + 0.25) tailZ
        , block (zoneKnee - 0.5) zoneKnee (side - 0.25) (side + 0.25) (span (o.height - 0.3) tailZ.high)
        , block (zoneKnee - 0.5) zoneKnee (min (side - 0.25) -0.3) (max (side + 0.25) 0.3) (span (o.height - 0.3) (o.height + 0.3))
        , block (zoneKnee - 0.3) (o.from + 0.4) -0.3 0.3 (span (o.height - 0.3) (o.height + 0.3))
        ]


tailZ : Layout.Span
tailZ =
    span 10.47 10.62


zoneKnee : Float
zoneKnee =
    19.5


zoneBores : { bearing : Float, height : Float } -> Bool -> List Solid
zoneBores o ahead =
    let
        end =
            Going.Motion.tailEnd ahead 0 (State.initial 0)

        side =
            aside o.bearing end

        at r w =
            polar (polar ( 0, 0 ) r o.bearing) w (o.bearing + pi / 2)

        block r0 r1 w0 w1 z =
            Kit.prism z { outline = [ at r0 w0, at r1 w0, at r1 w1, at r0 w1 ], windows = [], holes = [] }
    in
    [ block 17.5 19.75 (side - 0.6) (side + 0.6) (span 10.32 10.72)
    , block 17.9 19.75 (side - 0.45) (side + 0.45) (span (o.height - 0.45) 10.72)
    , block 17.9 20.6 (min (side - 0.45) -0.45) (max (side + 0.45) 0.45) (span (o.height - 0.45) (o.height + 0.45))
    ]


{-| What the mid-case is bored with, around a rod of a corrector.
-}
bores : { bearing : Float, height : Float } -> Corrector -> List Solid
bores o c =
    let
        level =
            (levelOf c.level).low + 0.075

        block r0 r1 z0 z1 w =
            Kit.prism (span z0 z1)
                { outline =
                    [ corner r0 -w, corner r1 -w, corner r1 w, corner r0 w ]
                , windows = []
                , holes = []
                }

        corner r w =
            polar (polar ( 0, 0 ) r o.bearing) w (o.bearing + pi / 2)
    in
    if abs (level - o.height) < 1 then
        [ block 17.5 20.6 (level - 0.25) (level + 0.25) 0.45 ]

    else
        [ block 17.5 20.5 (min level o.height - 0.35) (max level o.height + 0.25) 0.45
        , block 17.5 20.6 (o.height - 0.35) (o.height + 0.35) 0.45
        ]
