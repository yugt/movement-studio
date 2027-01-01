module Strike.Mode exposing (handAngle, isolatorPusher, linkSlot, parts, pose, slideTravel)

{-| The mode selection of CH 706 080 and the isolation of CH 704 950: the lever
the case slide moves, the toothed disc with its cams, its jumper, the stop that
holds the hour rocker in petite sonnerie, the isolation rocker, the mode hand's
drive, and the isolator flag of the window at half past one.

The slide is -1 in silence, 0 in grande and 1 in petite sonnerie.

-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Follow as Follow
import Strike.Moment as Moment exposing (Moment)
import Strike.Pieces as Pieces
import Strike.Shape exposing (arcPoints, part, patent, post, prism, strip, z)
import Strike.Snails as Snails
import Watch.Cycloid as Cycloid


inferred : String -> Part.Evidence
inferred =
    Part.inferred


isolation : Part.Evidence
isolation =
    Part.evidence Part.Patent "CH704" "isolation rocker 61 pushed by lift 64"


gearModule : Float
gearModule =
    0.15


{-| A cycloidal gear in place.
-}
gear : Point -> Int -> Int -> Float -> List Point
gear at teeth mate phase =
    Cycloid.cadOutline (Cycloid.full teeth) (Cycloid.full mate) (gearModule * toFloat teeth / 2)
        |> List.map (Kit.rotate phase >> Kit.add at)


discAxis : Point
discAxis =
    ( -9, -6 )


leverAxis : Point
leverAxis =
    polar discAxis 3.47 (degrees 130)


discPhase : Float
discPhase =
    Cycloid.meshPhase { line = Follow.angleOf leverAxis discAxis, phase = 0, n = 30, m = 16 }


{-| The disc turns 45 degrees between detents; the lever 24.
-}
discTurn : Float -> Float
discTurn slide =
    degrees 45 * slide


leverTurn : Float -> Float
leverTurn slide =
    -(discTurn slide) * 16 / 30


{-| A cam about the disc's axis: its radius at each bearing of the disc.
-}
cam : (Float -> Float) -> List Point
cam radius =
    List.map (\i -> polar discAxis (radius (toFloat i * 3)) (degrees (toFloat i * 3))) (List.range 0 119)


{-| Degrees from `a` to `b`, between -180 and 180.
-}
apart : Float -> Float -> Float
apart a b =
    let
        d =
            b - a
    in
    d - 360 * toFloat (floor ((d + 180) / 360))


{-| 1 within `half` degrees, falling to 0 over `ramp` more.
-}
plateau : Float -> Float -> Float -> Float
plateau half ramp off =
    clamp 0 1 ((half + ramp - abs off) / ramp)


{-| Bearings from the disc's axis of the three followers.
-}
stopBearing : Float
stopBearing =
    110


isolationBearing : Float
isolationBearing =
    100


indicatorBearing : Float
indicatorBearing =
    -20


{-| Lift 46: low only before the stop's follower in petite sonnerie.
-}
stopCam : List Point
stopCam =
    cam (\a -> 2.2 - 1.2 * plateau 14 14 (apart (stopBearing - 45) a))


{-| Lift 64: high but for the notch silence turns before the isolation feeler,
whose spring then drives the pusher up.
-}
isolationCam : List Point
isolationCam =
    cam (\a -> 1.05 - 0.3 * plateau 27 15 (apart (isolationBearing + 62) a))


{-| The mode hand's turn at each detent, from the dial: positive is
counter-clockwise from its place in grande sonnerie.
-}
dwellHand : { silent : Float, petite : Float }
dwellHand =
    { silent = degrees -21, petite = degrees 18 }


{-| Where a cam must hold the feeler for a detent: the radius and the bearing on
the disc at which the lever stands so that the hand does.
-}
dwell : Float -> Float -> { radius : Float, bearing : Float }
dwell slide hand =
    let
        p =
            Follow.spin indicatorAxis (-hand * 8 / 22) indicatorRoller
    in
    { radius = Follow.dist discAxis p - 0.12
    , bearing = (Follow.angleOf discAxis p - discTurn slide) * 180 / pi
    }


{-| Three dwells for the mode hand, silence, grande and petite, with ramps
between them.
-}
indicatorCam : List Point
indicatorCam =
    let
        s =
            dwell -1 dwellHand.silent

        g =
            dwell 0 0

        p =
            dwell 1 dwellHand.petite

        -- From one dwell to the next, each flat for 9 degrees about its centre.
        ramp from to t =
            from.radius + (to.radius - from.radius) * clamp 0 1 t

        radius a =
            let
                off =
                    apart g.bearing a
            in
            if off >= 0 then
                ramp g s ((off - 9) / (apart g.bearing s.bearing - 18))

            else
                ramp g p ((-off - 9) / (apart p.bearing g.bearing - 18))
    in
    List.map (\i -> polar discAxis (radius (toFloat i)) (degrees (toFloat i))) (List.range 0 359)


disc : Solid
disc =
    Cut
        (Kit.union
            [ prism (z 8.12 8.3) (gear discAxis 16 30 discPhase) []
            , prism (z 8.3 8.48) stopCam []
            , Kit.disc discAxis (z 8.48 8.66) 0.5
            , prism (z 8.66 8.78) indicatorCam []
            , Kit.disc discAxis (z 8.78 9.18) 0.45
            , prism (z 9.16 9.27) isolationCam []
            ]
        )
        (Kit.drill (z 8.12 9.27) [ ( discAxis, 0.25 ) ])


{-| The part of a gear within `half` degrees of a bearing (degrees), in order.
-}
sectorOf : Point -> Float -> Float -> List Point -> List Point
sectorOf at middle half outline =
    let
        within p =
            abs (apart middle (Follow.angleOf at p * 180 / pi)) <= half

        -- Start outside the sector, so that what is kept is in one run.
        turned list seen =
            case list of
                first :: rest ->
                    if within first then
                        turned rest (first :: seen)

                    else
                        list ++ List.reverse seen

                [] ->
                    List.reverse seen
    in
    List.filter within (turned outline [])


{-| Lever 36: the slot takes the pin of the slide's link, the rack turns the disc.
-}
slideLever : Solid
slideLever =
    let
        toDisc =
            Follow.angleOf leverAxis discAxis

        radius =
            gearModule * 15

        teeth =
            sectorOf leverAxis (toDisc * 180 / pi) 38 (gear leverAxis 30 16 0)

        sector =
            prism (z 8.12 8.3)
                (teeth ++ List.reverse (arcPoints leverAxis (radius - 0.5) (toDisc - degrees 38) (toDisc + degrees 38) 12))
                []

        slot r =
            polar leverAxis r pi
    in
    Cut
        (Kit.union
            [ sector
            , strip (z 8.12 8.3) [ ( polar leverAxis (radius - 0.35) (toDisc - degrees 28), 0.2 ), ( leverAxis, 0.5 ), ( polar leverAxis (radius - 0.35) (toDisc + degrees 28), 0.2 ) ]
            , strip (z 8.12 8.3) [ ( leverAxis, 0.5 ), ( slot 6.05, 0.4 ) ]
            ]
        )
        (Kit.drill (z 8.12 8.3) [ ( leverAxis, 0.25 ) ]
            ++ [ strip (z 8.1 8.32) [ ( slot 4.95, 0.201 ), ( slot 5.85, 0.201 ) ] ]
        )


{-| From the lever's pivot to the line the link's pin travels, so that the
detents 24 degrees each way put the case's slide 2.3 out.
-}
pinReach : Float
pinReach =
    2.3 / tan (degrees 24)


{-| How far the slide stands from the middle, toward twelve.
-}
slideTravel : Float -> Float
slideTravel slide =
    pinReach * tan -(leverTurn slide)


{-| The link from the slide's tongue to the lever. It takes the tongue in a fork,
passes over the gongs and through a slot in the plate, and carries the pin.
-}
slideLink : Solid
slideLink =
    let
        pinAt =
            polar leverAxis pinReach pi

        block x y low high =
            Kit.prism (z low high)
                { outline =
                    [ ( Tuple.first x, Tuple.first y ), ( Tuple.second x, Tuple.first y ), ( Tuple.second x, Tuple.second y ), ( Tuple.first x, Tuple.second y ) ]
                , windows = []
                , holes = []
                }
    in
    Kit.union
        [ block ( -19, -18.3 ) ( -1.38, 0.8 ) 4.35 5.85
        , block ( -19.5, -19 ) ( -1.38, -1.29 ) 4.35 5.85
        , block ( -19.5, -19 ) ( 0.71, 0.8 ) 4.35 5.85
        , block ( -19, -18.3 ) ( -1.38, -1.29 ) 4.35 5.85
        , block ( -19, -18.3 ) ( 0.71, 0.8 ) 4.35 5.85
        , block ( -18.3, -17.95 ) ( -0.79, 0.21 ) 4.35 8.45
        , strip (z 8.3 8.45) [ ( ( -18.1, -0.29 ), 0.25 ), ( pinAt, 0.3 ) ]
        , Kit.disc pinAt (z 8.12 8.45) 0.2
        ]


{-| The way the link takes through the plate, open to its edge.
-}
linkSlot : Solid
linkSlot =
    Kit.prism (z 7.2 8.2)
        { outline = [ ( -19.5, -3.23 ), ( -17.895, -3.23 ), ( -17.895, 2.65 ), ( -19.5, 2.65 ) ]
        , windows = []
        , holes = []
        }


{-| The disc's tooth space below it, where jumper 45 holds it.
-}
detent : Float
detent =
    let
        pitch =
            2 * pi / 16

        k =
            toFloat (round ((-pi / 2 - discPhase) / pitch - 0.5))
    in
    discPhase + (k + 0.5) * pitch


jumperTip : Point
jumperTip =
    polar discAxis 1.22 detent


jumperAxis : Point
jumperAxis =
    ( -7.5, -8.95 )


jumperInward : Float
jumperInward =
    if Follow.dist (Follow.spin jumperAxis 0.1 jumperTip) discAxis < Follow.dist jumperTip discAxis then
        1

    else
        -1


jumper : Solid
jumper =
    Cut
        (Kit.union
            [ strip (z 8.12 8.3) [ ( jumperAxis, 0.3 ), ( polar jumperTip 0.45 detent, 0.095 ), ( jumperTip, 0.095 ) ]
            , Kit.disc jumperAxis (z 8.12 8.3) 0.4
            ]
        )
        (Kit.drill (z 8.12 8.3) [ ( jumperAxis, 0.2 ) ])


{-| A follower pressed from `press` radians toward its cam, then lifted until
its pin is clear.
-}
follow : { pivot : Point, pin : Point, radius : Float, inward : Float, press : Float } -> List Point -> Float
follow o outline =
    let
        pressed =
            o.inward * o.press
    in
    pressed
        + Follow.lift
            { pivot = o.pivot, pin = Follow.spin o.pivot pressed o.pin, radius = o.radius, limit = -o.inward * (o.press + 0.35) }
            [ outline ]


onDisc : Float -> List Point -> List Point
onDisc slide =
    List.map (Follow.spin discAxis (discTurn slide))


jumperAngle : Float -> Float
jumperAngle slide =
    follow { pivot = jumperAxis, pin = jumperTip, radius = 0.11, inward = jumperInward, press = 0.1 }
        (onDisc slide (gear discAxis 16 30 discPhase))



-- Hour stop


{-| The way the hour rocker's pin starts when the rocker falls.
-}
fallWay : Point
fallWay =
    let
        p =
            Pieces.stopPin

        q =
            Follow.spin Snails.hourRocker.pivot 0.1 p

        d =
            Follow.dist p q
    in
    ( (Tuple.first q - Tuple.first p) / d, (Tuple.second q - Tuple.second p) / d )


along : Float -> Point -> Point
along k p =
    Kit.add p ( k * Tuple.first fallWay, k * Tuple.second fallWay )


{-| The stop's end where it stands against the pin, in petite sonnerie.
-}
stopEngaged : Point
stopEngaged =
    along 0.31 Pieces.stopPin


stopAxis : Point
stopAxis =
    along 3.5 stopEngaged


{-| As it stands in grande sonnerie, withdrawn by the cam.
-}
stopEnd : Point
stopEnd =
    Follow.spin stopAxis -(stopInward * 0.18) stopEngaged


stopRoller : Point
stopRoller =
    polar discAxis 2.355 (degrees stopBearing)


stopRocker : Solid
stopRocker =
    Cut
        (Kit.union
            [ strip (z 8.3 8.48) [ ( stopAxis, 0.35 ), ( stopEnd, 0.15 ) ]
            , strip (z 8.3 8.48) [ ( stopAxis, 0.35 ), ( ( -8, -2 ), 0.18 ), ( stopRoller, 0.15 ) ]
            , Kit.disc stopAxis (z 8.3 8.48) 0.45
            ]
        )
        (Kit.drill (z 8.3 8.48) [ ( stopAxis, 0.2 ) ])


{-| The stop as the cam leaves it: in the way of the pin only with its follower
in the notch. At the hour in petite sonnerie it is pushed out again.
-}
stopAngle : Moment -> Float
stopAngle m =
    let
        cammed =
            follow { pivot = stopAxis, pin = stopRoller, radius = 0.15, inward = stopInward, press = 0.18 }
                (onDisc m.slide stopCam)
    in
    if Maybe.map (\s -> s.counts.hours > 0) m.sounding == Just True then
        0

    else
        cammed


stopInward : Float
stopInward =
    if Follow.dist (Follow.spin stopAxis 0.05 stopRoller) discAxis < Follow.dist stopRoller discAxis then
        1

    else
        -1



-- Isolation


isolationAxis : Point
isolationAxis =
    polar isolationRoller 4 (degrees (isolationBearing + 90))


isolationRoller : Point
isolationRoller =
    polar discAxis 1.205 (degrees isolationBearing)


{-| Pusher 65, below the tail of the trigger rocker.
-}
pusherEnd : Point
pusherEnd =
    ( -3.6, 3.2 )


isolationRocker : Solid
isolationRocker =
    Cut
        (Kit.union
            [ strip (z 9.16 9.27) [ ( isolationAxis, 0.35 ), ( isolationRoller, 0.13 ) ]
            , strip (z 9.16 9.27) [ ( isolationAxis, 0.35 ), ( ( -8.4, 0.2 ), 0.16 ), ( pusherEnd, 0.15 ) ]
            , Kit.disc isolationAxis (z 9.16 9.27) 0.45
            ]
        )
        (Kit.drill (z 9.16 9.27) [ ( isolationAxis, 0.2 ) ])


isolationAngle : Float -> Float
isolationAngle slide =
    follow
        { pivot = isolationAxis
        , pin = isolationRoller
        , radius = 0.15
        , inward =
            if Follow.dist (Follow.spin isolationAxis 0.05 isolationRoller) discAxis < Follow.dist isolationRoller discAxis then
                1

            else
                -1
        , press = 0.15
        }
        (onDisc slide isolationCam)


{-| Where the pusher stands.
-}
isolatorPusher : Float -> Point
isolatorPusher slide =
    Follow.spin isolationAxis (isolationAngle slide) pusherEnd



-- Mode hand


handAxis : Point
handAxis =
    -- Layout keeps the arbor in its list but does not name it outside.
    List.filter (\a -> a.id == "strike-mode") Layout.arbors
        |> List.head
        |> Maybe.map (\a -> ( a.x, a.y ))
        |> Maybe.withDefault ( -6.1, -6.15 )


indicatorAxis : Point
indicatorAxis =
    polar handAxis 2.25 (degrees -120)


indicatorRoller : Point
indicatorRoller =
    polar discAxis 1.175 (degrees indicatorBearing)


indicatorInward : Float
indicatorInward =
    if Follow.dist (Follow.spin indicatorAxis 0.05 indicatorRoller) discAxis < Follow.dist indicatorRoller discAxis then
        1

    else
        -1


handPhase : Float
handPhase =
    Cycloid.meshPhase { line = Follow.angleOf indicatorAxis handAxis, phase = 0, n = 22, m = 8 }


indicator : Solid
indicator =
    let
        toHand =
            Follow.angleOf indicatorAxis handAxis * 180 / pi

        teeth =
            sectorOf indicatorAxis toHand 30 (gear indicatorAxis 22 8 0)

        sector =
            prism (z 8.66 8.78)
                (teeth ++ List.reverse (arcPoints indicatorAxis 1.1 (degrees (toHand - 30)) (degrees (toHand + 30)) 10))
                []
    in
    Cut
        (Kit.union
            [ sector
            , strip (z 8.66 8.78) [ ( polar indicatorAxis 1.25 (degrees (toHand - 18)), 0.18 ), ( indicatorAxis, 0.4 ), ( polar indicatorAxis 1.25 (degrees (toHand + 18)), 0.18 ) ]
            , strip (z 8.66 8.78) [ ( indicatorAxis, 0.35 ), ( indicatorRoller, 0.12 ) ]
            ]
        )
        (Kit.drill (z 8.66 8.78) [ ( indicatorAxis, 0.2 ) ])


indicatorAngle : Float -> Float
indicatorAngle slide =
    follow { pivot = indicatorAxis, pin = indicatorRoller, radius = 0.12, inward = indicatorInward, press = 0.18 }
        (onDisc slide indicatorCam)


{-| The turn of the mode hand from its place in grande sonnerie, for the dial:
positive is counter-clockwise, toward P.
-}
handAngle : Float -> Float
handAngle slide =
    -(indicatorAngle slide) * 22 / 8


handArbor : Solid
handArbor =
    Kit.union
        [ Kit.arbor handAxis [ { radius = 0.25, from = 8.1, to = 10.7 }, { radius = 0.2, from = 10.7, to = 11.07 } ]
        , prism (z 8.66 8.78) (gear handAxis 8 22 handPhase) []
        ]



-- Isolator flag


flagAxis : Point
flagAxis =
    ( 11.5, 8.7 )


flagCamAxis : Point
flagCamAxis =
    polar flagAxis 1.5 (degrees -70)


window : Point
window =
    ( Layout.windows.isolator.x, Layout.windows.isolator.y )


{-| The turn from white to red.
-}
flagSwing : Float
flagSwing =
    0.72


{-| The feeler on the reserve cam, its arm square to the cam's radius.
-}
flagNose : Point
flagNose =
    polar flagCamAxis 1.325 (Follow.angleOf flagCamAxis flagAxis - acos (1.32 / 1.5))


flagInward : Float
flagInward =
    if Follow.dist (Follow.spin flagAxis 0.05 flagNose) flagCamAxis < Follow.dist flagNose flagCamAxis then
        1

    else
        -1


reserveOutline : List Point
reserveOutline =
    let
        nose =
            Follow.angleOf flagCamAxis flagNose * 180 / pi
    in
    List.map
        (\i -> polar flagCamAxis (1.2 - 0.5 * plateau 31 14 (apart (nose + 19) (toFloat i * 4))) (degrees (toFloat i * 4)))
        (List.range 0 89)


{-| A cam on the strike reserve: round but for the notch the feeler drops into
as the barrels run down.
-}
reserveCam : Solid
reserveCam =
    Cut (prism (z 8.2 8.4) reserveOutline []) (Kit.drill (z 8.2 8.4) [ ( flagCamAxis, 0.25 ) ])


{-| The reserve turns the cam through 269 degrees from empty to full.
-}
reserveTurn : Float -> Float
reserveTurn reserve =
    -- geared 23 to 14 to the reserve hand's arbor by the keyless work
    degrees (164 * 23 / 14) * reserve


flagLever : Solid
flagLever =
    let
        to side =
            polar flagAxis (Follow.dist flagAxis window) (Follow.angleOf flagAxis window - side * flagInward * flagSwing)
    in
    Kit.union
        [ Kit.arbor flagAxis [ { radius = 0.25, from = 8.1, to = 10.37 } ]
        , strip (z 8.2 8.4) [ ( flagAxis, 0.16 ), ( flagNose, 0.11 ) ]
        , strip (z 10.3 10.37) [ ( to 0, 0.3 ), ( flagAxis, 0.3 ), ( to 1, 0.3 ) ]
        ]


flagPiece : Float -> Solid
flagPiece side =
    Kit.disc
        (polar flagAxis (Follow.dist flagAxis window) (Follow.angleOf flagAxis window - side * flagInward * flagSwing))
        (z 10.37 10.45)
        0.7


parts : List Part
parts =
    [ part "strike-mode-lever" "Mode lever with slot and rack" Steel (patent "control lever 36 with rack 38") slideLever
    , part "strike-mode-slide-link" "Link from the case's slide to the mode lever" Steel (inferred "the way from the slide's tongue past the gongs to the lever") slideLink
    , part "strike-mode-disc" "Mode disc with its cams" Steel (patent "toothed disc 40 with cams 41 and 60; radii are ours") disc
    , part "strike-mode-jumper" "Mode jumper" Steel (patent "jumper 45") jumper
    , part "strike-hour-stop" "Hour stop rocker" Steel (patent "hour stop rocker 48") stopRocker
    , part "strike-isolation-rocker" "Isolation rocker" Steel isolation isolationRocker
    , part "strike-indicator-lever" "Mode hand lever" Steel (patent "lever 57 with sector 56 and feeler 59") indicator
    , part "strike-mode-arbor" "Mode hand arbor and pinion" Steel (patent "indicator pinion 54") handArbor
    , part "strike-mode-disc-post" "Mode disc post" Steel (inferred "") (post discAxis (z 8.1 9.28) 0.25)
    , part "strike-mode-lever-post" "Mode lever post" Steel (inferred "") (post leverAxis (z 8.1 8.32) 0.25)
    , part "strike-mode-jumper-post" "Mode jumper post" Steel (inferred "") (post jumperAxis (z 8.1 8.32) 0.2)
    , part "strike-hour-stop-post" "Hour stop post" Steel (inferred "") (post stopAxis (z 8.1 8.5) 0.2)
    , part "strike-isolation-post" "Isolation rocker post" Steel (inferred "") (post isolationAxis (z 8.1 9.28) 0.2)
    , part "strike-indicator-post" "Mode hand lever post" Steel (inferred "") (post indicatorAxis (z 8.1 8.8) 0.2)
    , part "strike-reserve-cam" "Isolator cam of the strike reserve" Steel (inferred "to be geared to the strike reserve") reserveCam
    , part "strike-reserve-cam-post" "Isolator cam post" Steel (inferred "") (post flagCamAxis (z 8.1 8.42) 0.25)
    , part "strike-isolator-lever" "Isolator lever" Steel (inferred "carries the flag of the window at half past one") flagLever
    , part "strike-isolator-white" "Isolator flag, white" (Lacquer 0x00F2EFE6) (Part.evidence Part.Photo "EXT" "white while strikes are enabled") (flagPiece 0)
    , part "strike-isolator-red" "Isolator flag, red" (Lacquer 0x00C22E2E) (Part.evidence Part.Photo "EXT" "red when striking is blocked") (flagPiece 1)
    ]


pose : Moment -> { isolated : Bool, reserve : Float } -> List ( String, Pose )
pose m o =
    let
        flag =
            if o.isolated then
                -- The feeler drops as it would into the notch.
                flagInward * flagSwing

            else
                follow { pivot = flagAxis, pin = flagNose, radius = 0.12, inward = flagInward, press = flagSwing }
                    (List.map (Follow.spin flagCamAxis (reserveTurn o.reserve)) reserveOutline)

        flagTurn =
            Pose.turn flagAxis flag
    in
    [ ( "strike-mode-lever", Pose.turn leverAxis (leverTurn m.slide) )
    , ( "strike-mode-slide-link", Pose.move 0 (slideTravel m.slide) 0 )
    , ( "strike-mode-disc", Pose.turn discAxis (discTurn m.slide) )
    , ( "strike-mode-jumper", Pose.turn jumperAxis (jumperAngle m.slide) )
    , ( "strike-hour-stop", Pose.turn stopAxis (stopAngle m) )
    , ( "strike-isolation-rocker", Pose.turn isolationAxis (isolationAngle m.slide) )
    , ( "strike-indicator-lever", Pose.turn indicatorAxis (indicatorAngle m.slide) )
    , ( "strike-mode-arbor", Pose.turn handAxis (handAngle m.slide) )
    , ( "strike-reserve-cam", Pose.turn flagCamAxis (reserveTurn o.reserve) )
    , ( "strike-isolator-lever", flagTurn )
    , ( "strike-isolator-white", flagTurn )
    , ( "strike-isolator-red", flagTurn )
    ]
