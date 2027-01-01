module Going.Balance exposing (coils, collet, parts, poses, roller, rollerJewel, springPoint, staff, studAt, wheel)

{-| The Gyromax balance, its flat spring and the double roller.

The spring is drawn in rigid pieces: each turns by its share of the balance's
swing, in proportion to the length of strip between it and the stud, so that
the collet end turns with the balance and the stud end stands. A turned piece of
a spiral is the same spiral a little nearer to or farther from the centre,
which is how the coils breathe; the joints slide by at most a hundredth of a
millimetre.

-}

import Cad.Solid exposing (Solid(..))
import Going.Escapement as Escapement
import Kit exposing (Point, polar, span)
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State)


at : Point
at =
    ( Layout.balance.x, Layout.balance.y )


{-| From the balance to the pallet: where the roller jewel points at rest.
-}
toPallet : Float
toPallet =
    atan2 (Layout.pallet.y - Layout.balance.y) (Layout.pallet.x - Layout.balance.x)


ours : String -> Part.Evidence
ours =
    Part.inferred


pictured : String -> Part.Evidence
pictured =
    Part.evidence Part.Photo "SJX"



-- Staff and rollers


staff : Solid
staff =
    Kit.arbor at
        [ { radius = 0.07, from = 3.29, to = 4.12 }
        , { radius = 0.2, from = 4.12, to = 4.2 }
        , { radius = 0.26, from = 4.2, to = 4.55 }
        , { radius = 0.42, from = 4.55, to = 4.75 }
        , { radius = 0.2, from = 4.75, to = 7.28 }
        , { radius = 0.08, from = 7.28, to = 7.58 }
        ]


jewelAt : Point
jewelAt =
    polar at Escapement.rollerRadius toPallet


{-| Impulse table above the fork, safety roller below it, with the crescent that
lets the guard pin cross.
-}
roller : Solid
roller =
    let
        table =
            span 4.92 5.04

        safety =
            span 5.37 5.5
    in
    Cut
        (Kit.union
            [ Kit.disc at table 0.72
            , Kit.disc at (span 4.92 5.5) 0.24
            , Kit.disc at safety 0.38
            ]
        )
        [ Kit.disc at (span 4.8 5.6) 0.2
        , Kit.disc jewelAt table Escapement.pin
        , Kit.disc (polar at 0.46 toPallet) (span 5.34 5.6) 0.17
        ]


rollerJewel : Solid
rollerJewel =
    Kit.disc jewelAt (span 4.92 5.3) Escapement.pin



-- Wheel


weightAngles : List Float
weightAngles =
    List.map (\i -> toPallet + pi / 4 + pi / 2 * toFloat i) [ 0, 1, 2, 3 ]


weightRadius : Float
weightRadius =
    3.78


{-| Rim, four arms and the posts of the weights.
-}
wheel : Solid
wheel =
    let
        arm a =
            Kit.prism (span 4.55 4.75)
                { outline =
                    List.map (Kit.rotate a >> Kit.add at)
                        [ ( 0.5, -0.24 ), ( 4.45, -0.2 ), ( 4.45, 0.2 ), ( 0.5, 0.24 ) ]
                , windows = []
                , holes = []
                }

        post a =
            Kit.disc (polar at weightRadius a) (span 4.35 4.6) 0.12
    in
    Cut
        (Kit.union
            (Kit.tube at (span 4.32 4.82) 4.77 4.36
                :: Kit.tube at (span 4.55 4.75) 0.75 0.42
                :: List.map arm weightAngles
                ++ List.map post weightAngles
            )
        )
        [ Kit.disc at (span 4.4 4.9) 0.42 ]


{-| A split collet, turned on its post to change the inertia.
-}
weight : Solid
weight =
    Cut (Kit.disc ( 0, 0 ) (span 4.22 4.55) 0.36)
        [ Kit.disc ( 0, 0 ) (span 4.1 4.65) 0.12
        , Kit.prism (span 4.15 4.6)
            { outline = [ ( 0.06, -0.05 ), ( 0.45, -0.09 ), ( 0.45, 0.09 ), ( 0.06, 0.05 ) ]
            , windows = []
            , holes = []
            }
        ]



-- Spring


turns : Float
turns =
    11


inner : Float
inner =
    0.5


outer : Float
outer =
    1.95


width : Float
width =
    0.035


{-| The strip from the collet (u = 0) to the stud (u = 1). Its last third of a
turn stands out from the spiral, as the Spiromax's outer end does.
-}
springPoint : Float -> { r : Float, a : Float, width : Float }
springPoint u =
    let
        sweep =
            turns * 2 * pi

        out =
            clamp 0 1 ((u - 0.955) / 0.025)
    in
    { r = inner + (outer - inner) * u + 0.28 * out * out * (3 - 2 * out)
    , a = studAngle - sweep * (1 - u)
    , width =
        if u > 0.965 && u < 0.992 then
            0.09

        else
            width
    }


studAngle : Float
studAngle =
    toPallet + degrees 150


studAt : Point
studAt =
    let
        p =
            springPoint 1
    in
    polar at p.r p.a


pieces : Int
pieces =
    10


piece : Int -> Solid
piece i =
    let
        from =
            toFloat i / toFloat pieces

        steps =
            ceiling (turns / toFloat pieces * 24)

        points =
            List.map (\j -> from + toFloat j / toFloat (steps * pieces)) (List.range 0 steps)
                |> List.map springPoint

        side sign =
            List.map (\p -> polar at (p.r + sign * p.width / 2) p.a) points
    in
    Ribbon { outer = side 1, inner = side -1, zMin = 4.22, height = 0.15 }


coilId : Int -> String
coilId i =
    "hairspring-" ++ String.padLeft 2 '0' (String.fromInt (i + 1))


coils : List String
coils =
    List.map coilId (List.range 0 (pieces - 1))


{-| The angle a piece takes of the balance's, 0 at the stud.
-}
share : Int -> Float
share i =
    if i == pieces - 1 then
        0

    else
        1 - toFloat i / toFloat (pieces - 1)


collet : Solid
collet =
    let
        seat =
            springPoint 0
    in
    Cut (Kit.disc at (span 4.2 4.4) (seat.r - seat.width / 2))
        [ Kit.disc at (span 4.1 4.5) 0.26 ]


studPin : Solid
studPin =
    let
        p =
            springPoint 1

        head =
            polar at (p.r + p.width / 2 + 0.11) p.a
    in
    Kit.disc head (span 4.1 4.42) 0.11


parts : List Part
parts =
    let
        balance =
            Part.on Layout.balance.id

        -- At rest the impulse pin stands a quarter turn clear of the fork.
        aside =
            Part.at (Pose.turn at restSwing) >> balance

        coil i =
            Part.new { id = coilId i, name = "Spiromax spring, coil piece " ++ String.fromInt (i + 1), finish = Blued, evidence = Part.evidence Part.Official "SPX" "flat spring with the Patek terminal curve; the shape of the thickened outer end, turns, section and the pieces are ours" } (piece i)
                |> balance
                |> Part.step "spiromax"

        gyromax i a =
            Part.new { id = "gyromax-" ++ String.fromInt (i + 1), name = "Gyromax weight", finish = Gold, evidence = pictured "slotted collets on the arms; four is inferred from the three seen, sizes are ours" } weight
                |> Part.at
                    (Pose.turn ( 0, 0 ) (a + pi)
                        |> Pose.andThen (Pose.move (Tuple.first (polar at weightRadius a)) (Tuple.second (polar at weightRadius a)) 0)
                        |> Pose.andThen (Pose.turn at restSwing)
                    )
                |> balance
                |> Part.step "gyromax"
    in
    List.map coil (List.range 0 (pieces - 1))
        ++ [ Part.new { id = "balance-collet", name = "Spring collet", finish = Steel, evidence = ours "" } collet |> balance
           , Part.new { id = "balance-stud", name = "Spring stud", finish = Steel, evidence = ours "" } studPin |> balance
           ]
        ++ List.indexedMap gyromax weightAngles
        ++ [ Part.new { id = "balance-wheel", name = "Gyromax balance", finish = Gold, evidence = Part.evidence Part.Photo "P363" "radius 4.77; section and arms are ours" } wheel |> aside
           , Part.new { id = "roller", name = "Double roller", finish = Steel, evidence = ours "impulse table and safety roller with crescent" } roller |> aside
           , Part.new { id = "roller-jewel", name = "Impulse pin", finish = Ruby, evidence = ours "" } rollerJewel |> aside
           , Part.new { id = "balance-staff", name = "Balance staff", finish = Steel, evidence = ours "" } staff |> aside
           ]


restSwing : Float
restSwing =
    -pi / 2


poses : State -> List ( String, Pose )
poses state =
    let
        swing =
            (Escapement.sample state).balance

        turned angle =
            Pose.turn at angle

        -- The weights rest turned at their posts, so they turn about the staff after.
        whole =
            [ "balance-collet", "balance-wheel", "roller", "roller-jewel", "balance-staff", "gyromax-1", "gyromax-2", "gyromax-3", "gyromax-4" ]
    in
    List.map (\id -> ( id, turned (swing - restSwing) )) whole
        ++ List.indexedMap (\i id -> ( id, turned (swing * share i) )) coils
