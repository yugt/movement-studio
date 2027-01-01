module Exterior.Case.Links exposing
    ( correctorPose
    , pusherPoses
    , pusherSprings
    , pusherTip
    , repeaterLink
    , repeaterTravel
    , repeaterTurn
    , selectorPeg
    , siderealReach
    , zoneFoot
    , zoneTravel
    )

{-| What joins the controls to the mechanisms inside the case. The shapes are inferred; the numbers they
must meet are those of Base.Chrono, Base.Strike, Base.Stars and Astro.Civil, and tests/CaseTest.elm holds
the contact against their parts.
-}

import Astro.Civil.Plan as Civil
import Base.Chrono.Logic as Chrono
import Base.Strike.Kinematics as Strike
import Cad.Solid exposing (Solid(..))
import Exterior.Case.Shape as Shape exposing (polar, radial)
import Model exposing (Pose, State)


type alias Point =
    ( Float, Float )


add : Point -> Point -> Point
add ( a, b ) ( c, d ) =
    ( a + c, b + d )


sub : Point -> Point -> Point
sub ( a, b ) ( c, d ) =
    ( a - c, b - d )


scale : Float -> Point -> Point
scale k ( a, b ) =
    ( a * k, b * k )


dot : Point -> Point -> Float
dot ( a, b ) ( c, d ) =
    a * c + b * d


turned : Point -> Float -> Point -> Point
turned centre angle p =
    let
        ( x, y ) =
            sub p centre
    in
    add centre ( x * cos angle - y * sin angle, x * sin angle + y * cos angle )


prism : Float -> Float -> List Point -> Solid
prism z0 z1 outline =
    Prism { outline = outline, holes = [], zMin = z0, height = z1 - z0 }



-- Push-pieces


{-| Radial travel of a push-piece.
-}
stroke : Float
stroke =
    0.1


{-| Pivot of the operating lever and the turn of it, as Base.Chrono.Controls has them.
-}
lever : String -> { pivot : Point, turn : Float }
lever button =
    { pivot =
        if button == "split" then
            ( -12.6, 6.4 )

        else
            ( -15.4, -6.6 )
    , turn = -0.07
    }


{-| The end of the stem that works the lever. Its face is slanted so that it stays on the lever's round tip
through the whole stroke: the tip moves 0.17 mm inward (lower) or 0.06 mm (upper) for the 0.10 mm of the
push-piece.
-}
pusherTip : Float -> String -> Solid
pusherTip angle button =
    let
        u =
            polar 1 angle

        tip =
            polar 17.75 angle

        l =
            lever button

        -- what the lever tip does, and what the push-piece does, over the stroke
        slip =
            sub (sub (turned l.pivot l.turn tip) tip) (scale -stroke u)

        normal =
            let
                ( x, y ) =
                    scale (1 / sqrt (dot slip slip)) slip

                n =
                    ( -y, x )
            in
            if dot n u < 0 then
                n

            else
                scale -1 n

        -- the face: on the outer side of the tip's rounded end (radius 0.2)
        face =
            add tip (scale -0.201 normal)

        along =
            ( -(Tuple.second normal), Tuple.first normal )

        side =
            ( -(Tuple.second u), Tuple.first u )
    in
    prism 2.8
        3.3
        [ sub face (scale 0.35 along)
        , add face (scale 0.35 along)
        , add (polar 18.2 angle) (scale -0.4 side)
        , add (polar 18.2 angle) (scale 0.4 side)
        ]


{-| (id, position along the stroke, solid) of the turns of a return spring, coiled in the counterbore of the
tube between its floor and the head. Each turn takes its share of the stroke.
-}
pusherSprings : Float -> Float -> List ( Int, Solid )
pusherSprings angle z =
    List.indexedMap
        (\i r -> ( i, radial angle z [ ( 0.7, r ), ( 0.95, r ), ( 0.95, r + 0.1 ), ( 0.7, r + 0.1 ) ] ))
        [ 22.4, 22.68, 22.96, 23.25 ]


{-| Poses of a push-piece with its tip, gasket and spring.
-}
pusherPoses : State -> String -> Float -> String -> List ( String, Pose )
pusherPoses state id angle button =
    let
        depressed share =
            let
                ( x, y ) =
                    polar (-stroke * share * Chrono.push button state) angle
            in
            Model.shift x y
    in
    List.map (\name -> ( name ++ id, depressed 1 )) [ "case_pusher_", "case_nose_", "case_push_gasket_" ]
        ++ List.map (\i -> ( "case_push_spring_" ++ id ++ "_" ++ String.fromInt i, depressed (toFloat i / 3) )) (List.range 0 3)



-- Repeater slide


{-| Bell crank of Base.Strike.Racks: its arbor, and the end under the slide.
-}
bellAxis : Point
bellAxis =
    ( 9.7, -8.8 )


slideEnd : Point
slideEnd =
    ( 17.4 * cos (degrees -49), 17.4 * sin (degrees -49) )


{-| Degrees clockwise from 12 of the radial face that bears on the round end (radius 0.3) of the bell crank,
for a shaft angle of the strike.
-}
faceAngle : Float -> Float
faceAngle shaft =
    let
        ( x, y ) =
            turned bellAxis (degrees (shaft * Strike.leverRatio)) slideEnd

        r =
            sqrt (x * x + y * y)
    in
    90 - atan2 y x * 180 / pi + asin (0.302 / r) * 180 / pi


{-| Degrees the slide has moved towards 12: it stays on the bell crank, which follows the strike shaft.
-}
repeaterTurn : State -> Float
repeaterTurn state =
    faceAngle 0 - faceAngle (Strike.motion state.strike).shaft


{-| The longest travel, at 12 o'clock.
-}
repeaterTravel : Float
repeaterTravel =
    let
        twelve =
            Strike.motion (Just { seconds = 0.8, hours = 12, quarters = 0, minutes = 0, full = True })
    in
    faceAngle 0 - faceAngle twelve.shaft


{-| The slide's nib: a post up from the slide behind the gongs and a finger over them to the bell crank.
-}
repeaterLink : List Solid
repeaterLink =
    let
        a =
            faceAngle 0

        -- a point `side` mm clockwise of the face's radius
        at r side =
            add (polar r a) (polar side (a + 90))

        finger r0 r1 z0 z1 =
            prism z0 z1 [ at r0 0, at r1 0, at r1 0.4, at r0 0.4 ]
    in
    [ finger 21.5 22.0 6.7 7.46, finger 17.2 22.0 7.28 7.46 ]



-- H / M selector


{-| A peg from the selector through the wall, its end in the notch of Base.Strike's selector carriage. It
passes under the gongs of hammers 3 and 1 and over that of hammer 2.
-}
selectorPeg : List Solid
selectorPeg =
    [ radialBar 228 18.0 21.6 5.45 5.75, radialBar 228 18.0 18.35 5.45 5.95, radialBar 228 17.82 18.05 5.75 5.95 ]


radialBar : Float -> Float -> Float -> Float -> Float -> Solid
radialBar angle r0 r1 z0 z1 =
    let
        side =
            polar 0.2 (angle + 90)
    in
    prism z0 z1 [ sub (polar r0 angle) side, sub (polar r1 angle) side, add (polar r1 angle) side, add (polar r0 angle) side ]



-- Correctors


{-| Inner end of the corrector that meets the sky chart lever (Base.Stars.Sidereal), whose end of radius
0.45 stands at (12.3, 12).
-}
siderealReach : { angle : Float, radius : Float }
siderealReach =
    let
        ( x, y ) =
            ( 12.3, 12 )
    in
    { angle = 90 - atan2 y x * 180 / pi, radius = sqrt (x * x + y * y) + 0.452 }


{-| The second-zone rocker's button (Astro.Civil), a pin of radius 0.35, and how far it moves inward over
one step of the zone star.
-}
zoneTravel : Float -> Float
zoneTravel hours =
    let
        ride =
            1 - abs (2 * (hours - toFloat (floor hours)) - 1)

        u =
            scale (1 / 17.5) Civil.rockerButton
    in
    dot u (sub Civil.rockerButton (turned Civil.rockerStud (Civil.rockerSwing * ride) Civil.rockerButton))


{-| The corrector's foot, wide enough for the button's sideways swing.
-}
zoneFoot : Float -> Solid
zoneFoot angle =
    let
        u =
            polar 1 angle

        -- anticlockwise on the front
        v =
            polar 1 (angle - 90)

        at r side =
            add (scale r u) (scale side v)
    in
    prism 8.65 9.15 [ at 17.851 -0.3, at 18.05 -0.3, at 18.05 1.1, at 17.851 1.1 ]


correctorPose : State -> Float -> Pose
correctorPose state angle =
    let
        ( x, y ) =
            polar -(zoneTravel (state.zone - Model.rest.zone)) angle
    in
    Model.shift x y
