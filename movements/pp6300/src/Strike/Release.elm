module Strike.Release exposing (nutOutline, parts, pose, press)

{-| The release: the trigger rocker 8 with its pawl on the arbor's ratchet,
lifted and dropped by the quarter nut and held clear of it in silence; and the
repeater's train of levers from the pusher in the crown.
-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Kit.Lever
import Kit.Wheel
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (StrikeKind(..))
import Strike.Follow as Follow
import Strike.Moment exposing (Moment)
import Strike.Shape exposing (arcPoints, centre, part, patent, post, prism, strip, z)
import Strike.Snails as Snails
import Strike.Stop as Stop


inferred : String -> Part.Evidence
inferred =
    Part.inferred


origin : Point
origin =
    ( 0, 0 )


noseBearing : Float
noseBearing =
    degrees 170


{-| Four lifts from 1.3 to 1.7, each rising through a quarter hour to the drop
that the nose falls off on the quarter.
-}
nutOutline : List Point
nutOutline =
    let
        -- The round nose clears the corner this far ahead of it.
        lead =
            asin (0.16 / 1.45)
    in
    List.range 0 3
        |> List.concatMap
            (\k ->
                let
                    from =
                        noseBearing - lead + pi / 2 * toFloat k
                in
                List.map (\i -> polar origin (1.3 + 0.4 * toFloat i / 16) (from + pi / 2 * toFloat i / 16)) (List.range 0 16)
            )


triggerAxis : Point
triggerAxis =
    ( -1.23, 3.67 )


nose : Point
nose =
    polar origin 1.49 noseBearing


{-| Where the pawl takes the ratchet: on the line from the arbor to the
rocker's pivot, so that it moves along the teeth.
-}
pawlTip : Point
pawlTip =
    polar centre 1.38 (Follow.angleOf centre triggerAxis)


pawlAxis : Point
pawlAxis =
    Follow.spin triggerAxis -0.35 (polar centre 2.3 (Follow.angleOf centre triggerAxis))


{-| The tail the isolation rocker pushes up in silence.
-}
tail : Point
tail =
    ( -3.6, 3.7 )


senseOut : Point -> Point -> Point -> Float
senseOut pivot pin from =
    if Follow.dist (Follow.spin pivot 0.05 pin) from > Follow.dist pin from then
        1

    else
        -1


liftSense : Float
liftSense =
    senseOut triggerAxis nose origin


triggerRocker : Solid
triggerRocker =
    Cut
        (Kit.union
            [ strip (z 9.16 9.27) [ ( triggerAxis, 0.35 ), ( ( -2.35, 0.35 ), 0.16 ), ( nose, 0.14 ) ]
            , strip (z 9.16 9.27) [ ( triggerAxis, 0.35 ), ( pawlAxis, 0.18 ) ]
            , strip (z 9.16 9.27) [ ( triggerAxis, 0.35 ), ( ( -2.4, 4.35 ), 0.18 ), ( tail, 0.16 ) ]
            , Kit.disc pawlAxis (z 9.25 9.39) 0.1
            , Kit.disc triggerAxis (z 9.16 9.27) 0.4
            ]
        )
        (Kit.drill (z 9.16 9.27) [ ( triggerAxis, 0.2 ) ])


pawlOn : Point -> Point -> Strike.Shape.Span -> Solid
pawlOn pivot tip level =
    Cut
        (Kit.union
            [ strip level [ ( pivot, 0.2 ), ( tip, 0.07 ) ]
            , Kit.disc pivot level 0.22
            ]
        )
        (Kit.drill level [ ( pivot, 0.1 ) ])


pawl : Solid
pawl =
    pawlOn pawlAxis pawlTip (z 9.28 9.39)


{-| A pawl carried by its rocker's motion, then lifted off the ratchet's teeth.
-}
pawlPose : { axis : Point, angle : Float, pivot : Point, tip : Point, ratchet : Float } -> Pose
pawlPose o =
    let
        pivot =
            Follow.spin o.axis o.angle o.pivot

        tip =
            Follow.spin o.axis o.angle o.tip

        -- The spring presses the pawl in among the teeth; they lift it.
        spring =
            -(senseOut pivot tip centre) * 0.2

        lift =
            spring
                + Follow.lift
                    { pivot = pivot, pin = Follow.spin pivot spring tip, radius = 0.07, limit = -spring * 2.5 }
                    [ List.map (Follow.spin centre o.ratchet)
                        (Kit.Wheel.ratchet centre { teeth = 12, tip = 1.3, root = 1.05, turn = 0 })
                    ]
    in
    Pose.turn o.axis o.angle |> Pose.andThen (Pose.turn pivot lift)


{-| The rocker rides the nut; in silence the isolation rocker's pusher holds its
nose out of the nut's reach.
-}
triggerAngle : Moment -> Point -> Float
triggerAngle m pusher =
    let
        nut =
            Follow.lift
                { pivot = triggerAxis, pin = nose, radius = 0.15, limit = liftSense * 0.4 }
                [ List.map (Follow.spin origin (Snails.snailAngle m.seconds)) nutOutline ]

        held =
            Follow.lift
                { pivot = triggerAxis, pin = tail, radius = 0.15, limit = liftSense * 0.4 }
                [ Kit.circle pusher 0.15 24 ]
    in
    liftSense * max (abs nut) (abs held)



-- Repeater


manualTip : Point
manualTip =
    polar centre 1.38 (Follow.angleOf centre Stop.manual.axis)


manualPawlAxis : Point
manualPawlAxis =
    polar centre 2.3 (Follow.angleOf centre Stop.manual.axis + 0.2)


repeaterLever : Solid
repeaterLever =
    Cut
        (Kit.union
            [ strip (z 9.16 9.27) [ ( Stop.lever.axis, 0.4 ), ( Stop.lever.input, 0.25 ) ]
            , strip (z 9.16 9.27) [ ( Stop.lever.axis, 0.4 ), ( Stop.lever.end, 0.16 ) ]
            , Kit.disc Stop.lever.axis (z 9.16 9.27) 0.45
            ]
        )
        (Kit.drill (z 9.16 9.27) [ ( Stop.lever.axis, 0.2 ) ])


manualRocker : Solid
manualRocker =
    Cut
        (Kit.union
            [ strip (z 9.16 9.27) [ ( Stop.manual.axis, 0.35 ), ( Stop.manual.tail, 0.16 ) ]
            , strip (z 8.77 8.9) [ ( Stop.manual.axis, 0.15 ), ( Stop.manual.armEnd, 0.15 ) ]
            , Kit.disc Stop.manual.axis (z 8.77 9.16) 0.4
            , strip (z 9.16 9.27) [ ( Stop.manual.axis, 0.3 ), ( manualPawlAxis, 0.18 ) ]
            , Kit.disc manualPawlAxis (z 9.25 9.39) 0.1
            , Kit.disc Stop.manual.axis (z 9.16 9.27) 0.4
            ]
        )
        (Kit.drill (z 8.77 9.27) [ ( Stop.manual.axis, 0.2 ) ])


manualPawl : Solid
manualPawl =
    pawlOn manualPawlAxis manualTip (z 9.28 9.39)


{-| How far the pusher is in: pressed and let go as a repeater starts.
-}
press : Moment -> Float
press m =
    case m.sounding of
        Just s ->
            -- In before the racks are let fall, and out again once they have.
            if s.kind == Repeater then
                clamp 0 1 (min (s.elapsed / 0.1) ((0.5 - s.elapsed) / 0.08))

            else
                0

        Nothing ->
            0


parts : List Part
parts =
    [ part "strike-trigger-rocker" "Trigger rocker" Steel (patent "trigger rocker 8 with lift 22, in one piece here") triggerRocker
    , part "strike-trigger-pawl" "Trigger pawl" Steel (patent "pawl 13 with beak 17") pawl
    , part "strike-trigger-post" "Trigger rocker post" Steel (inferred "") (post triggerAxis (z 8.1 9.27) 0.2)
    , part "strike-repeater-lever" "Repeater lever from the pusher in the crown" Steel (patent "lever 70; its shape is ours") repeaterLever
    , part "strike-manual-rocker" "Manual trigger rocker" Steel (patent "manual rocker 73") manualRocker
    , part "strike-manual-pawl" "Manual pawl" Steel (patent "pawl 78") manualPawl
    , part "strike-repeater-post" "Repeater lever post" Steel (inferred "") (post Stop.lever.axis (z 8.1 9.27) 0.2)
    , part "strike-manual-post" "Manual rocker post" Steel (inferred "") (post Stop.manual.axis (z 8.1 9.27) 0.2)
    ]


pose : Moment -> { pusher : Point, ratchet : Float } -> List ( String, Pose )
pose m o =
    let
        trigger =
            triggerAngle m o.pusher

        manual =
            Stop.manual.turn (press m)
    in
    [ ( "strike-trigger-rocker", Pose.turn triggerAxis trigger )
    , ( "strike-trigger-pawl", pawlPose { axis = triggerAxis, angle = trigger, pivot = pawlAxis, tip = pawlTip, ratchet = o.ratchet } )
    , ( "strike-repeater-lever", Pose.turn Stop.lever.axis (Stop.manual.leverTurn (press m)) )
    , ( "strike-manual-rocker", Pose.turn Stop.manual.axis manual )
    , ( "strike-manual-pawl", pawlPose { axis = Stop.manual.axis, angle = manual, pivot = manualPawlAxis, tip = manualTip, ratchet = o.ratchet } )
    ]
