module Going.Barrels exposing (click, hidden, parts, poses, ratchetWheel, springIds)

{-| The two going barrels, stacked on one arbor and working in series: the
spring of the upper barrel is wound from the arbor and drives that barrel, whose
floor carries a sleeve into the lower barrel; there it is the core of the second
spring, whose outer end drives the 80-tooth drum. The springs slip on their
bridles, so there is no stopwork. The arbor is wound by a ratchet wheel under
the barrel bridge and held by a click.

A mainspring is drawn in one of three states, chosen by the reserve; nothing
bends.

-}

import Cad.Solid exposing (Solid(..))
import Going.Follow as Follow
import Going.Gear as Gear
import Kit exposing (Point, polar, span)
import Kit.Lever
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)


centre : Point
centre =
    ( Layout.goingBarrel.x, Layout.goingBarrel.y )


ours : String -> Part.Evidence
ours =
    Part.inferred


series : Part.Evidence
series =
    Part.evidence Part.Report "ES" "two tandem pairs, four springs with slip bridles; their stacking on one arbor is inferred"


{-| Turns of the winding arbor from empty to full, as the drum's over 72 h.
-}
turns : Float
turns =
    toFloat Layout.going.barrelTurnsUsed



-- Arbor, ratchet, click


arbor : Solid
arbor =
    Kit.arbor centre
        [ { radius = 0.6, from = 3.27, to = 4.12 }
        , { radius = 1.2, from = 4.12, to = 5.26 }
        , { radius = 0.7, from = 5.26, to = 7.28 }
        , { radius = 0.5, from = 7.28, to = 7.65 }
        ]


{-| Toothed like any wheel, so that the winding work can mesh with it.
-}
ratchetWheel : Layout.Wheel
ratchetWheel =
    { id = "going-ratchet"
    , arbor = Layout.goingBarrel
    , teeth = 36
    , mod = 0.16
    , z = span 3.6 3.95
    , evidence = ours "teeth and module"
    }


ratchet : Solid
ratchet =
    Kit.prism ratchetWheel.z
        { outline = Gear.outline ratchetWheel
        , windows = []
        , holes = [ ( centre, 0.6 ) ]
        }


clickPivot : Point
clickPivot =
    polar centre 4.15 (degrees 128)


nose : Float -> Point
nose swing =
    polar clickPivot 1.9 (degrees -11 + swing)


noseRadius : Float
noseRadius =
    0.1


click : Solid
click =
    Kit.Lever.lever ratchetWheel.z
        { path = [ ( clickPivot, 0.28 ), ( polar clickPivot 1.0 (degrees 1), 0.15 ), ( polar clickPivot 1.6 (degrees -8), 0.08 ), ( nose 0, noseRadius ) ]
        , bosses = [ ( clickPivot, 0.38 ) ]
        , holes = [ ( clickPivot, 0.18 ) ]
        }


clickPost : Solid
clickPost =
    Kit.arbor clickPivot [ { radius = 0.18, from = 3.45, to = 4.12 } ]


{-| The click rides the ratchet: pressed inwards until its nose is on the teeth.
Positive swings are towards the ratchet's centre.
-}
clickSwing : Float -> Float
clickSwing ratchetTurn =
    let
        outline =
            Gear.outline ratchetWheel |> List.map (about ratchetTurn)

        towards =
            let
                gap s =
                    let
                        ( x, y ) =
                            nose s

                        ( cx, cy ) =
                            centre
                    in
                    (x - cx) ^ 2 + (y - cy) ^ 2
            in
            if gap 0.2 < gap -0.2 then
                1

            else
                -1
    in
    towards
        * Follow.settle { free = -0.45, deep = 0.25 }
            (\s -> Follow.clearance outline (nose (towards * s)) (noseRadius + 0.055))


about : Float -> Point -> Point
about angle p =
    let
        ( x, y ) =
            p

        ( cx, cy ) =
            centre
    in
    Kit.add centre (Kit.rotate angle ( x - cx, y - cy ))


{-| Where the spring bears: on the back of the click, near its pivot.
-}
springTouch : Point
springTouch =
    polar (polar clickPivot 0.7 (degrees 1)) 0.285 (degrees 91)


{-| A wire spring from its stud, resting against the back of the click.
-}
springFoot : Point
springFoot =
    polar clickPivot 2.2 (degrees 30)


clickSpring : Solid
clickSpring =
    Kit.union
        [ Kit.Lever.lever (span 3.65 3.9)
            { path = [ ( springFoot, 0.08 ), ( polar clickPivot 1.4 (degrees 27), 0.06 ), ( springTouch, 0.06 ) ]
            , bosses = [ ( springFoot, 0.2 ) ]
            , holes = []
            }
        , Kit.disc springFoot (span 3.55 3.9) 0.15
        ]



-- Barrels


{-| The upper barrel: floor with the sleeve towards the lower one.
-}
upper : Solid
upper =
    Cut
        (Kit.union
            [ Kit.disc centre (span 5.28 5.43) 5.9
            , Kit.tube centre (span 4.35 5.43) 5.9 5.6
            , Kit.tube centre (span 5.28 6.75) 1.2 0.7
            ]
        )
        [ Kit.disc centre (span 3.9 7.4) 0.7
        ]


upperCover : Solid
upperCover =
    Kit.tube centre (span 4.2 4.35) 5.9 1.2


lower : Solid
lower =
    Cut
        (Kit.union
            [ Kit.prism Layout.goingDrum.z { outline = Gear.outline Layout.goingDrum, windows = [], holes = [] }
            , Kit.tube centre (span 5.62 6.86) 5.9 5.6
            ]
        )
        [ Kit.disc centre (span 5.4 7.4) 0.7 ]


lowerCover : Solid
lowerCover =
    Kit.tube centre (span 5.47 5.62) 5.9 1.22



-- Springs


type Wind
    = Empty
    | Half
    | Full


winds : List ( Wind, String )
winds =
    [ ( Half, "half wound" ), ( Empty, "unwound" ), ( Full, "wound" ) ]


windOf : Float -> Wind
windOf reserve =
    if reserve < 0.25 then
        Empty

    else if reserve < 0.75 then
        Half

    else
        Full


springId : String -> String -> String
springId level name =
    "mainspring-" ++ level ++ "-" ++ String.replace " " "-" name


springIds : List String
springIds =
    List.concatMap (\level -> List.map (\( _, name ) -> springId level name) winds) [ "upper", "lower" ]


{-| Coils packed against the core, a free strand, and coils against the wall.
The strip is one length: what leaves the wall lies on the core.
-}
spiral : { core : Float, wind : Wind } -> List Point
spiral o =
    let
        pitch =
            0.22

        coils =
            9

        inside =
            case o.wind of
                Empty ->
                    1

                Half ->
                    5

                Full ->
                    coils

        outside =
            coils - inside

        core =
            o.core + 0.1

        wall =
            5.48

        start =
            core + pitch * inside

        finish =
            wall - pitch * outside

        strand =
            1

        total =
            toFloat (inside + strand + outside)

        radius t =
            if t <= toFloat inside then
                core + pitch * t

            else if t <= toFloat (inside + strand) then
                let
                    u =
                        t - toFloat inside
                in
                start + (finish - start) * u * u * (3 - 2 * u)

            else
                finish + pitch * (t - toFloat (inside + strand))

        steps =
            round (total * 24)
    in
    List.map
        (\i ->
            let
                t =
                    total * toFloat i / toFloat steps
            in
            polar centre (radius t) (2 * pi * t)
        )
        (List.range 0 steps)


spring : { core : Float, low : Float, high : Float } -> Wind -> Solid
spring o wind =
    let
        path =
            spiral { core = o.core, wind = wind }

        ( cx, cy ) =
            centre

        offset d =
            List.map
                (\( x, y ) ->
                    let
                        r =
                            sqrt ((x - cx) ^ 2 + (y - cy) ^ 2)
                    in
                    ( cx + (x - cx) * (r + d) / r, cy + (y - cy) * (r + d) / r )
                )
                path
    in
    Ribbon { outer = offset 0.04, inner = offset -0.04, zMin = o.low, height = o.high - o.low }


springParts : String -> { core : Float, low : Float, high : Float } -> List Part
springParts level o =
    List.map
        (\( wind, name ) ->
            Part.new
                { id = springId level name
                , name = "Mainspring, " ++ level ++ " barrel, " ++ name
                , finish = Blued
                , evidence = ours "section, coils and states"
                }
                (spring o wind)
                |> Part.on Layout.goingBarrel.id
                |> Part.step ("mainspring-" ++ level)
        )
        winds


{-| The states of the springs that the reserve does not show.
-}
hidden : State -> List String
hidden state =
    let
        shown =
            windOf state.reserve.going
    in
    List.concatMap
        (\level ->
            winds
                |> List.filter (\( wind, _ ) -> wind /= shown)
                |> List.map (\( _, name ) -> springId level name)
        )
        [ "upper", "lower" ]


parts : List Part
parts =
    let
        on =
            Part.on Layout.goingBarrel.id

        part id name finish evidence solid =
            Part.new { id = id, name = name, finish = finish, evidence = evidence } solid |> on
    in
    [ part "going-ratchet" "Ratchet wheel, going barrels" Steel (ours "teeth and module") ratchet
    , part "going-click" "Click" Steel (ours "shape") click |> Part.at (Pose.turn clickPivot (clickSwing 0))
    , part "going-click-spring" "Click spring" Steel (ours "shape") clickSpring |> Part.at (Pose.turn springFoot (springSwing (clickSwing 0)))
    , part "going-click-post" "Click post" Steel (ours "") clickPost
    , part "barrel-upper-cover" "Upper going barrel cover" Gilt (ours "") upperCover
    ]
        ++ springParts "upper" { core = 1.2, low = 4.4, high = 5.24 }
        ++ [ part "barrel-upper" "Upper going barrel" Gilt series upper
           , part "barrel-lower-cover" "Lower going barrel cover" Gilt (ours "") lowerCover
           ]
        ++ springParts "lower" { core = 1.2, low = 5.68, high = 6.8 }
        ++ [ part "going-barrel" "Going barrel drum" Gilt (Part.evidence Part.Photo "P363" "drum of 80 +/- 2 teeth; depths are ours") lower
           , part "going-barrel-arbor" "Going barrel arbor" Steel (ours "") arbor
           ]


{-| The spring turns about its stud to stay on a click swung by `swing`.
-}
springSwing : Float -> Float
springSwing swing =
    let
        ( tx, ty ) =
            springTouch

        -- How fast the touching point moves across the click's back as a part
        -- turns about `at`.
        across ( x, y ) =
            (tx - x) * sin (degrees 91) - (ty - y) * cos (degrees 91)
    in
    swing * across clickPivot / across springFoot


{-| `drum` is how far the train has let the drum turn.
-}
poses : Float -> State -> List ( String, Pose )
poses drum state =
    let
        wound =
            -2 * pi * turns * clamp 0 1 state.reserve.going

        turn angle =
            Pose.turn centre angle

        -- In series, the middle barrel takes the mean of arbor and drum.
        middle =
            (wound + drum) / 2
    in
    [ ( "going-ratchet", turn wound )
    , ( "going-barrel-arbor", turn wound )
    , ( "going-click", Pose.turn clickPivot (clickSwing wound - clickSwing 0) )
    , ( "going-click-spring", Pose.turn springFoot (springSwing (clickSwing wound) - springSwing (clickSwing 0)) )
    , ( "barrel-upper", turn middle )
    , ( "barrel-upper-cover", turn middle )
    , ( "barrel-lower-cover", turn drum )
    , ( "going-barrel", turn drum )
    ]
        ++ List.concatMap (\( _, name ) -> [ ( springId "upper" name, turn middle ), ( springId "lower" name, turn drum ) ]) winds
