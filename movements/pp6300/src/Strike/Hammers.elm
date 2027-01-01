module Strike.Hammers exposing (parts, pose, travel)

{-| Three hammers, their lifting pins at the strike arbor, their springs and
counter-springs, and the three gongs on their common foot.

A hammer is one piece from the head beside the governor, down its staff through
the plate, to the pin the pieces' teeth lift. The hours sound on the low gong
and the minutes on the high one.

-}

import Cad.Solid exposing (Solid(..))
import Kit exposing (Point, polar)
import Kit.Lever
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import Strike.Follow as Follow
import Strike.Moment exposing (Moment)
import Strike.Pieces as Pieces
import Strike.Plan exposing (Hammer(..))
import Strike.Shape exposing (Span, centre, part, post, prism, strip, z)


inferred : String -> Part.Evidence
inferred =
    Part.inferred


seen : String -> Part.Evidence
seen =
    Part.evidence Part.Photo "SJX"


gongRadius : Float
gongRadius =
    17.38


wireRadius : Float
wireRadius =
    0.26


type alias Spec =
    { hammer : Hammer
    , name : String
    , staff : Point
    , head : Float -- bearing of the head from the movement's centre
    , arm : Span
    , gong : Float
    , pinLevel : Span
    , bearing : Float -- of the pin from the strike arbor
    , elbow : Float -- from the strike arbor, where the arm turns in to the pin
    , end : Float -- the bearing at which its gong ends, degrees
    , spring : { stud : Point, along : Float } -- the hammer spring's
    , counter : { stud : Point, along : Float }
    }


low : Spec
low =
    { hammer = Low
    , name = "low"
    , staff = ( -10.2, 9.2 )
    , head = 151.8
    , arm = z 3.25 3.5
    , gong = 4.45
    , pinLevel = z 8.12 8.38
    , bearing = Pieces.pinBearing.low
    , elbow = 2.9
    , end = 340
    , spring = { stud = ( -12.12, 5.98 ), along = 2 }
    , counter = { stud = ( -10.28, 10.11 ), along = 2 }
    }


middle : Spec
middle =
    { hammer = Middle
    , name = "middle"
    , staff = ( -11.6, 7.9 )
    , head = 161.2
    , arm = z 3.55 3.8
    , gong = 5.1
    , pinLevel = z 8.38 8.51
    , bearing = Pieces.pinBearing.middle
    , elbow = 2.9
    , end = 312
    , spring = { stud = ( -14.33, 4.36 ), along = 2 }
    , counter = { stud = ( -11.91, 8.76 ), along = 2 }
    }


high : Spec
high =
    { hammer = High
    , name = "high"
    , staff = ( -13, 5.1 )
    , head = 143.3
    , arm = z 3.85 4.1
    , gong = 5.75
    , pinLevel = z 8.51 8.77
    , bearing = Pieces.pinBearing.high
    , elbow = 2.7
    , end = 284
    , spring = { stud = ( -11.05, 9.28 ), along = 2.2 }
    , counter = { stud = ( -13.88, 4.85 ), along = 2 }
    }


specs : List Spec
specs =
    [ low, middle, high ]


pinRadius : Float
pinRadius =
    0.16


restHead : Float
restHead =
    16.55


headAt : Spec -> Point
headAt s =
    polar ( 0, 0 ) restHead (degrees s.head)


pin : Spec -> Point
pin s =
    polar centre 2.32 s.bearing


{-| The sense of the turn that carries the pin away from the arbor.
-}
sense : Spec -> Float
sense s =
    if Follow.dist (Follow.spin s.staff 0.01 (pin s)) centre > Follow.dist (pin s) centre then
        1

    else
        -1


{-| The turn from rest, away from the arbor, at which the head's disc meets the
gong: the flick past rest.
-}
strikeAngle : Spec -> Float
strikeAngle s =
    let
        reach a =
            Follow.dist ( 0, 0 ) (Follow.spin s.staff (-(sense s) * a) (headAt s))

        want =
            gongRadius - wireRadius - 0.45

        search lowest highest n =
            let
                mid =
                    (lowest + highest) / 2
            in
            if n == 0 then
                lowest

            else if reach mid > want then
                search lowest mid (n - 1)

            else
                search mid highest (n - 1)
    in
    search 0 0.1 30


hammer : Spec -> Solid
hammer s =
    let
        head =
            headAt s

        elbow =
            polar centre s.elbow s.bearing

        halfway =
            ( (Tuple.first s.staff + Tuple.first head) / 2, (Tuple.second s.staff + Tuple.second head) / 2 )

        top =
            s.gong + 0.22
    in
    Kit.union
        [ strip s.arm [ ( s.staff, 0.45 ), ( halfway, 0.42 ), ( head, 0.6 ) ]
        , Kit.disc head s.arm 0.85
        , Kit.disc head (z s.arm.low (s.gong + 0.1)) 0.18
        , Kit.disc head (z (s.gong - 0.22) top) 0.45
        , Kit.arbor s.staff [ { radius = 0.25, from = s.arm.low, to = s.pinLevel.high } ]
        , strip s.pinLevel [ ( s.staff, 0.45 ), ( elbow, 0.12 ) ]
        , strip s.pinLevel [ ( elbow, 0.11 ), ( pin s, 0.11 ) ]
        , Kit.disc (pin s) s.pinLevel pinRadius
        ]


stars : Spec -> Moment -> List (List Point)
stars s =
    case s.hammer of
        Low ->
            Pieces.lowStars

        Middle ->
            Pieces.middleStars

        High ->
            Pieces.highStars


{-| The seconds a blow takes from the drop to the hammer's return.
-}
flick : Float
flick =
    0.12


{-| The turn of a hammer from rest: lifted by a tooth under its pin, or flung
past rest onto its gong just after the tooth has let it go.
-}
turnOf : Spec -> Moment -> Float
turnOf s m =
    let
        lift =
            Follow.lift
                { pivot = s.staff, pin = pin s, radius = pinRadius, limit = sense s * 0.2 }
                (stars s m)

        struck =
            case m.sounding of
                Just sounding ->
                    sounding.blows
                        |> List.filter (\b -> b.hammer == s.hammer && sounding.elapsed >= b.at && sounding.elapsed < b.at + flick)
                        |> List.head
                        |> Maybe.map (\b -> sin (pi * (sounding.elapsed - b.at) / flick))

                Nothing ->
                    Nothing
    in
    case struck of
        Just f ->
            let
                flung =
                    -(sense s) * strikeAngle s * f
            in
            -- A tooth still passing holds the pin off.
            flung
                + Follow.lift
                    { pivot = s.staff, pin = Follow.spin s.staff flung (pin s), radius = pinRadius, limit = sense s * 0.2 }
                    (stars s m)

        Nothing ->
            lift


{-| The turn of each hammer and the turn that sounds its gong.
-}
travel : Moment -> List ( Hammer, { turn : Float, strike : Float } )
travel m =
    List.map (\s -> ( s.hammer, { turn = turnOf s m, strike = -(sense s) * strikeAngle s } )) specs



-- Springs


{-| Where a spring takes the hammer's arm, `along` it from the staff: behind the
blow for side 1, the hammer spring, and ahead of it for -1, the counter-spring.
-}
spring : Spec -> Float -> { anchor : Point, tip : Point }
spring s side =
    let
        o =
            if side > 0 then
                s.spring

            else
                s.counter

        head =
            headAt s

        d =
            Follow.dist s.staff head

        on =
            ( Tuple.first s.staff + o.along * (Tuple.first head - Tuple.first s.staff) / d
            , Tuple.second s.staff + o.along * (Tuple.second head - Tuple.second s.staff) / d
            )

        -- The way the arm moves there when the hammer strikes.
        ( mx, my ) =
            Follow.sub (Follow.spin s.staff (-(sense s) * 0.01) on) on

        off =
            side * (armHalf + 0.14) / sqrt (mx * mx + my * my)
    in
    { anchor = o.stud, tip = ( Tuple.first on - off * mx, Tuple.second on - off * my ) }


armHalf : Float
armHalf =
    0.43


springSolid : Spec -> Float -> Solid
springSolid s side =
    let
        o =
            spring s side
    in
    Cut
        (Kit.union
            [ strip s.arm [ ( o.anchor, 0.14 ), ( o.tip, 0.06 ) ]
            , Kit.disc o.anchor s.arm 0.34
            ]
        )
        (Kit.drill s.arm [ ( o.anchor, 0.2 ) ])


{-| The hammer spring follows the arm; the counter-spring only yields to it on
the blow.
-}
springPose : Spec -> Float -> Float -> Pose
springPose s side turn =
    let
        o =
            spring s side

        struck =
            -(sense s) * turn > 0

        at =
            Follow.spin s.staff turn o.tip
    in
    if side > 0 || struck then
        Pose.turn o.anchor (Follow.angleOf o.anchor at - Follow.angleOf o.anchor o.tip)

    else
        Pose.still


studSolid : Spec -> Float -> Solid
studSolid s side =
    post (spring s side).anchor (z s.arm.low 7.3) 0.2


gong : Spec -> Solid
gong s =
    Kit.Lever.wire { z = s.gong, radius = wireRadius }
        (List.map (\a -> polar ( 0, 0 ) gongRadius (degrees a))
            (List.map (\i -> 34 + (s.end - 34) * toFloat i / 40) (List.range 0 40))
        )


foot : Solid
foot =
    let
        arc r =
            List.map (\i -> polar ( 0, 0 ) r (degrees (28 + toFloat i))) (List.range 0 7)
    in
    Kit.prism (z 4.19 7.3)
        { outline = arc 17.95 ++ List.reverse (arc 16.98), windows = [], holes = [] }


gongs : Solid
gongs =
    Fuse (foot :: List.map gong specs)


partsOf : Spec -> List Part
partsOf s =
    let
        id =
            "strike-hammer-" ++ s.name
    in
    [ part id ("Hammer, " ++ s.name) Steel (seen "a polished sickle beside the governor; pivot and pin are ours") (hammer s)
        |> Part.on id
    , part ("strike-spring-" ++ s.name) ("Hammer spring, " ++ s.name) Steel (inferred "") (springSolid s 1)
    , part ("strike-counter-spring-" ++ s.name) ("Counter-spring, " ++ s.name) Steel (inferred "") (springSolid s -1)
    , part ("strike-spring-stud-" ++ s.name) ("Hammer spring stud, " ++ s.name) Steel (inferred "") (studSolid s 1)
    , part ("strike-counter-stud-" ++ s.name) ("Counter-spring stud, " ++ s.name) Steel (inferred "") (studSolid s -1)
    ]


parts : List Part
parts =
    List.concatMap partsOf specs
        ++ [ part "strike-gongs" "Three gongs on their common foot" Steel (Part.evidence Part.Official "M63" "three gongs; lengths, section and foot are ours") gongs ]


pose : Moment -> List ( String, Pose )
pose m =
    List.concatMap
        (\s ->
            let
                turn =
                    turnOf s m
            in
            [ ( "strike-hammer-" ++ s.name, Pose.turn s.staff turn )
            , ( "strike-spring-" ++ s.name, springPose s 1 turn )
            , ( "strike-counter-spring-" ++ s.name, springPose s -1 turn )
            ]
        )
        specs
