module Strike.Snails exposing
    ( Rocker
    , fingerBearing
    , fingerReach
    , hourRocker
    , hourSnailOutline
    , hourStarAngle
    , hourStarAt
    , hourStarOutline
    , level
    , minuteOutline
    , minuteRocker
    , minuteSurprise
    , outlines
    , quarterOutline
    , quarterRocker
    , quarterSurprise
    , read
    , retard
    , slack
    , snailAngle
    , step
    , surpriseAt
    , tip
    )

{-| The three snails and the reading of them.

Each feeler swings about its own pivot, so its tip runs on a circle. The faces
between one step of a snail and the next are cut along that circle, so that the
step a feeler meets is exactly the step for the time, wherever in the step it
falls. The minute and quarter snails turn with the hands; a surprise piece holds
back the first minute of each quarter until the quarter has begun. The hour
snail sits on a star of twelve, jumping on the hour.

Outlines are given with the snails at zero turn.

-}

import Kit exposing (Point, polar)
import Strike.Follow as Follow
import Strike.Plan exposing (Reading)


degrees_ : Float -> Float
degrees_ =
    degrees


{-| A feeler: its pivot, the centre of its snail, the length from pivot to tip,
the radius of the tip at rest, the teeth of the wheel its rack is a sector of,
the rack steps it can fall and the bearing of the arm that carries the rack.
One step turns the pinion of twelve by one leaf.
-}
type alias Rocker =
    { pivot : Point, centre : Point, arm : Float, rest : Float, teeth : Int, steps : Int, rackArm : Float }


{-| The swing for one step.
-}
step : Rocker -> Float
step r =
    2 * pi / toFloat r.teeth


minuteRocker : Rocker
minuteRocker =
    Rocker ( 2.479, -3.653 ) ( 0, 0 ) 3.498 3.5 132 14 (degrees_ 70.2)


{-| Three rack steps to a quarter, one for each blow.
-}
quarterRocker : Rocker
quarterRocker =
    Rocker ( 3.324, -4.305 ) ( 0, 0 ) 4.452 2.7 144 9 (degrees_ 81.5)


hourRocker : Rocker
hourRocker =
    Rocker ( -6.761, -1.396 ) ( -3.295, -3.295 ) 3.602 3.1 120 12 (degrees_ 53.8)


{-| The bearing of the tip from the pivot at rest.
-}
home : Rocker -> Float
home r =
    let
        d =
            Follow.dist r.pivot r.centre
    in
    Follow.angleOf r.pivot r.centre - acos ((r.arm * r.arm + d * d - r.rest * r.rest) / (2 * r.arm * d))


{-| The tip after the rocker has fallen `swing`.
-}
tip : Rocker -> Float -> Point
tip r swing =
    polar r.pivot r.arm (home r + swing)


{-| The radius of the snail step `n` rack steps deep.
-}
level : Rocker -> Int -> Float
level r n =
    Follow.dist r.centre (tip r (step r * toFloat n))


{-| Minutes by which the snails run ahead of the hands, so that a strike let off
on the quarter is read just after the step and not on it.
-}
slack : Float
slack =
    0.03


{-| The minutes by which the surprise piece lags before the quarter.
-}
lag : Float
lag =
    0.9


samples : Int -> Float -> Float -> List Float
samples n a b =
    List.map (\i -> a + (b - a) * toFloat i / toFloat n) (List.range 0 n)


{-| The face between two steps, cut along the tip's path, `turn` from the first
step.
-}
face : Rocker -> Float -> Float -> Float -> List Point
face r turn from to =
    if from == to then
        [ Follow.spin r.centre turn (tip r (step r * from)) ]

    else
        List.map (\n -> Follow.spin r.centre turn (tip r (step r * n))) (samples 14 from to)


{-| A step at `n` rack steps deep from the face turned `from` to the face turned
`to`, without its ends.
-}
arc : Rocker -> Float -> Float -> Float -> List Point
arc r n from to =
    let
        p =
            tip r (step r * n)

        a =
            Follow.angleOf r.centre p

        parts =
            max 2 (round ((to - from) / degrees_ 2))
    in
    samples parts (a + from) (a + to)
        |> List.drop 1
        |> List.take (parts - 1)
        |> List.map (polar r.centre (Follow.dist r.centre p))


{-| A ring of steps: each starts at its angle and has its depth.
-}
ring : Rocker -> List ( Float, Float ) -> List Point
ring r starts =
    let
        next =
            List.drop 1 starts ++ List.map (\( a, n ) -> ( a + 2 * pi, n )) (List.take 1 starts)

        last =
            List.reverse starts |> List.head |> Maybe.map Tuple.second |> Maybe.withDefault 0

        before =
            last :: List.map Tuple.second starts
    in
    List.map3 (\( from, n ) ( to, _ ) previous -> face r from previous n ++ arc r n from to) starts next before
        |> List.concat


minuteAngle : Float -> Float
minuteAngle m =
    degrees_ (6 * (m - slack))


minuteOutline : List Point
minuteOutline =
    ring minuteRocker
        (List.map
            (\m ->
                ( minuteAngle (toFloat m)
                , if modBy 15 m == 0 then
                    14

                  else
                    toFloat (modBy 15 m)
                )
            )
            (List.range 0 59)
        )


{-| The four arms of the surprise piece that make the first minute of each
quarter, reaching in to the hub.
-}
surpriseTip : Rocker -> Float -> Float -> Float -> List Point
surpriseTip r from to depth =
    face r from depth 0 ++ arc r 0 from to ++ face r to 0 depth ++ List.reverse (arc r depth from to)


minuteSurprise : List (List Point)
minuteSurprise =
    List.map (\k -> surpriseTip minuteRocker (minuteAngle (toFloat (15 * k))) (minuteAngle (toFloat (15 * k + 1))) 14.5) (List.range 0 3)


quarterOutline : List Point
quarterOutline =
    ring quarterRocker
        [ ( minuteAngle 0, 9 ), ( minuteAngle 1, 0 ), ( minuteAngle 15, 3 ), ( minuteAngle 30, 6 ), ( minuteAngle 45, 9 ) ]


quarterSurprise : List Point
quarterSurprise =
    surpriseTip quarterRocker (minuteAngle 0) (minuteAngle 1) 9.9


{-| The turn of the quarter and minute snails, which go round with the hands.
-}
snailAngle : Float -> Float
snailAngle seconds =
    -2 * pi * (seconds - 3600 * toFloat (floor (seconds / 3600))) / 3600


{-| How far the surprise piece lags behind the snails.
-}
retard : Float -> Float
retard seconds =
    let
        m =
            seconds / 60 - 15 * toFloat (floor (seconds / 900))
    in
    if m >= 12 then
        degrees_ (6 * lag)

    else
        0


surpriseAt : Float -> Float
surpriseAt seconds =
    snailAngle seconds + retard seconds


hourIndex : Float -> Int
hourIndex seconds =
    modBy 12 (floor ((seconds + 60 * slack) / 3600))


{-| Where the jumper holds the star of the hour snail: a twelfth on at every
hour, counter-clockwise.
-}
hourStarAt : Float -> Float
hourStarAt seconds =
    degrees_ 30 * toFloat (hourIndex seconds)


{-| The finger of the quarter nut that drives the star, as the nut lies at zero
turn: just short of the line of centres on the hour.
-}
fingerBearing : Float
fingerBearing =
    Follow.angleOf ( 0, 0 ) hourRocker.centre + degrees_ (3.5 - 6 * slack)


fingerReach : Float
fingerReach =
    2.3


fingerPin : Point
fingerPin =
    polar ( 0, 0 ) (fingerReach - 0.14) fingerBearing


{-| The star as it stands: on its jumper, or pushed past it by the finger.
-}
hourStarAngle : Float -> Float
hourStarAngle seconds =
    let
        rest =
            hourStarAt seconds

        pin =
            Follow.spin ( 0, 0 ) (snailAngle seconds) fingerPin

        -- Turning the star on is turning the pin back against it.
        push =
            Follow.lift
                { pivot = hourRocker.centre
                , pin = Follow.spin hourRocker.centre -rest pin
                , radius = 0.14
                , limit = degrees_ -30
                }
                [ hourStarOutline ]
    in
    rest - push


hourSnailOutline : List Point
hourSnailOutline =
    ring hourRocker
        (List.map
            (\i ->
                ( degrees_ (30 * toFloat i - 19)
                , case modBy 12 (12 - i) of
                    0 ->
                        12

                    h ->
                        toFloat h
                )
            )
            (List.range 0 11)
        )


{-| Twelve pointed teeth, half a pitch either side of the line of centres.
-}
hourStarOutline : List Point
hourStarOutline =
    List.range 0 11
        |> List.concatMap
            (\i ->
                let
                    a =
                        degrees_ (30 * toFloat i + 15) + Follow.angleOf hourRocker.centre ( 0, 0 )
                in
                [ polar hourRocker.centre 2.5 a, polar hourRocker.centre 1.8 (a + degrees_ 15) ]
            )


{-| What each snail shows its feeler at a moment: the outlines as they lie.
-}
outlines : Float -> { minute : List (List Point), quarter : List (List Point), hour : List (List Point) }
outlines seconds =
    let
        turned centre a =
            List.map (Follow.spin centre a)

        snail =
            turned ( 0, 0 ) (snailAngle seconds)

        surprise =
            turned ( 0, 0 ) (surpriseAt seconds)
    in
    { minute = snail minuteOutline :: List.map surprise minuteSurprise
    , quarter = [ snail quarterOutline, surprise quarterSurprise ]
    , hour = [ turned hourRocker.centre (hourStarAngle seconds) hourSnailOutline ]
    }


{-| Let the three feelers fall at a moment (seconds of the civil time) and count
the rack steps each went down.
-}
read : Float -> Reading
read seconds =
    let
        seen =
            outlines seconds

        fall r shapes =
            Follow.entry
                { pivot = r.pivot, radius = r.arm, start = home r, travel = step r * (toFloat r.steps + 0.5) }
                shapes
                / step r
                |> round
    in
    { hour = fall hourRocker seen.hour
    , quarter = fall quarterRocker seen.quarter // 3
    , minute = fall minuteRocker seen.minute
    }
