module Strike.Wheels exposing (parts, pose)

{-| The snails: the quarter nut and the quarter and minute snails with their
surprise piece on the tube of the centre arbor, and the hour snail on its star
with the jumper.
-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Follow as Follow
import Strike.Moment exposing (Moment)
import Strike.Release as Release
import Strike.Shape exposing (arcPoints, part, patent, post, prism, strip, z)
import Strike.Snails as Snails
import Strike.Stop as Stop


inferred : String -> Part.Evidence
inferred =
    Part.inferred


origin : Point
origin =
    ( 0, 0 )


{-| The bore of everything on the centre tube.
-}
bore : Float
bore =
    0.66


minuteSnail : Solid
minuteSnail =
    Kit.union
        [ Kit.tube origin (z 8.12 9.55) bore 0.5
        , prism (z 8.14 8.3) Snails.minuteOutline []
        ]
        |> drilled 0.5 (z 8.12 9.55)


drilled : Float -> Strike.Shape.Span -> Solid -> Solid
drilled radius span solid =
    Cut solid (Kit.drill span [ ( origin, radius ) ])


{-| The middle of the first minute of the quarter snail.
-}
postBearing : Float
postBearing =
    Follow.angleOf origin postTarget


{-| The inner end of the quarter arm, half a minute along.
-}
postTarget : Point
postTarget =
    Follow.spin origin
        (degrees (6 * (0.5 - Snails.slack)))
        (Snails.tip Snails.quarterRocker (9.6 * Snails.step Snails.quarterRocker))


surpriseRadius : Float
surpriseRadius =
    Snails.level Snails.minuteRocker 14


{-| Four arms for the minute feeler, one pin up through the quarter snail to the
arm for the quarter feeler.
-}
surprise : Solid
surprise =
    let
        postAt =
            polar origin 1 postBearing
    in
    Kit.union
        (Kit.tube origin (z 8.3 8.46) (surpriseRadius - 0.01) bore
            :: Kit.disc postAt (z 8.3 8.74) 0.12
            :: strip (z 8.62 8.74) [ ( postAt, 0.12 ), ( postTarget, 0.04 ) ]
            :: prism (z 8.62 8.74) Snails.quarterSurprise []
            :: List.map (\outline -> prism (z 8.3 8.46) outline []) Snails.minuteSurprise
        )


quarterSnail : Solid
quarterSnail =
    let
        -- The slot the surprise pin moves in.
        slot =
            arcPoints origin 1.13 (postBearing - degrees 10) (postBearing + degrees 16) 8
                ++ List.reverse (arcPoints origin 0.87 (postBearing - degrees 10) (postBearing + degrees 16) 8)
    in
    Kit.prism (z 8.48 8.62)
        { outline = Snails.quarterOutline, windows = [ slot ], holes = [ ( origin, bore ) ] }


{-| The quarter nut: four lifts for the release, and below them the finger that
drives the hour star.
-}
nut : Solid
nut =
    Kit.union
        [ -- Button 86, on an arm over everything else on the centre tube.
          strip (z 9.38 9.5) [ ( polar origin 0.78 Stop.buttonBearing, 0.11 ), ( Stop.button, 0.12 ) ]
        , Kit.disc Stop.button (z 9.38 9.5) 0.12
        , prism (z 9.16 9.27) Release.nutOutline [ ( origin, bore ) ]
        , Kit.tube origin (z 9.16 9.39) 0.9 bore
        , strip (z 9.28 9.39)
            [ ( polar origin 0.86 Snails.fingerBearing, 0.18 )
            , ( polar origin (Snails.fingerReach - 0.14) Snails.fingerBearing, 0.14 )
            ]
        ]


hourAxis : Point
hourAxis =
    Snails.hourRocker.centre


hourSnail : Solid
hourSnail =
    Cut
        (Kit.union
            [ prism (z 9.16 9.27) Snails.hourSnailOutline []
            , Kit.disc hourAxis (z 9.25 9.3) 0.45
            , prism (z 9.28 9.39) Snails.hourStarOutline []
            ]
        )
        (Kit.drill (z 9.1 9.4) [ ( hourAxis, 0.25 ) ])


hourStud : Solid
hourStud =
    post hourAxis (z 8.1 9.39) 0.25


{-| The jumper's tip sits between two teeth, square to the line of centres.
-}
jumperTip : Point
jumperTip =
    polar hourAxis 2.06 (Follow.angleOf hourAxis origin + degrees -90)


jumperPivot : Point
jumperPivot =
    polar jumperTip 2.4 (Follow.angleOf hourAxis origin + degrees 180)


jumper : Solid
jumper =
    Cut
        (Kit.union
            [ strip (z 9.28 9.39)
                [ ( jumperPivot, 0.3 )
                , ( polar jumperTip 0.95 (Follow.angleOf hourAxis jumperTip), 0.1 )
                , ( polar jumperTip 0.25 (Follow.angleOf hourAxis jumperTip), 0.09 )
                , ( jumperTip, 0.115 )
                ]
            , Kit.disc jumperPivot (z 9.28 9.39) 0.4
            ]
        )
        (Kit.drill (z 9.28 9.39) [ ( jumperPivot, 0.2 ) ])


{-| The sense of the jumper's turn that carries its tip into the star.
-}
inward : Float
inward =
    if Follow.dist (Follow.spin jumperPivot 0.1 jumperTip) hourAxis < Follow.dist jumperTip hourAxis then
        1

    else
        -1


{-| The jumper rides the star, its spring pressing it inward.
-}
jumperTurn : Float -> Float
jumperTurn starAngle =
    let
        pressed =
            inward * 0.15
    in
    pressed
        + Follow.lift
            { pivot = jumperPivot, pin = Follow.spin jumperPivot pressed jumperTip, radius = 0.12, limit = inward * -0.45 }
            [ List.map (Follow.spin hourAxis starAngle) Snails.hourStarOutline ]


parts : List Part
parts =
    [ part "strike-minute-snail" "Minute snail, four arms of fourteen steps, on the centre tube" Steel (inferred "turns with the hands") minuteSnail
    , part "strike-surprise" "Surprise piece" Steel (inferred "holds back the first minute of each quarter until the quarter begins") surprise
    , part "strike-quarter-snail" "Quarter snail" Steel (patent "quarter snail 85 on the cannon pinion; steps are ours") quarterSnail
    , part "strike-quarter-nut" "Quarter nut with four lifts, button 86 and the hour finger" Steel (patent "nut 3 with four lifts 5") nut
    , part "strike-hour-snail" "Hour snail of twelve steps on its star of twelve" Steel (patent "hour snail 29 on hour star 30") hourSnail
    , part "strike-hour-stud" "Hour star stud" Steel (inferred "") hourStud
    , part "strike-hour-jumper" "Hour star jumper" Steel (patent "jumper 31") jumper
    , part "strike-hour-jumper-post" "Hour jumper post" Steel (inferred "") (post jumperPivot (z 8.1 9.39) 0.2)
    ]


pose : Moment -> List ( String, Pose )
pose m =
    let
        turn a =
            Pose.turn origin a

        snail =
            Snails.snailAngle m.seconds

        star =
            Snails.hourStarAngle m.seconds

        -- The minute feeler rests in the surprise piece while a strike is on,
        -- so it cannot fly on or back under it.
        held =
            m.seconds - Maybe.withDefault 0 (Maybe.map .elapsed m.sounding)
    in
    [ ( "strike-minute-snail", turn snail )
    , ( "strike-quarter-snail", turn snail )
    , ( "strike-quarter-nut", turn snail )
    , ( "strike-surprise", turn (snail + Snails.retard held) )
    , ( "strike-hour-snail", Pose.turn hourAxis star )
    , ( "strike-hour-jumper", Pose.turn jumperPivot (jumperTurn star) )
    ]
