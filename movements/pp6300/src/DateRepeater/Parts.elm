module DateRepeater.Parts exposing (parts, pose)

{-| The snails on their stud, the idler from the date star's gear and the two
feelers with their springs.
-}

import Cad.Solid exposing (Solid(..))
import DateRepeater.Reading as Reading exposing (Feeler)
import Kit exposing (Point, polar)
import Kit.Lever
import Layout
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (State, StrikeKind(..))
import Strike.Follow as Follow
import Strike.Moment as Moment
import Strike.Plan as Plan
import Watch.Cycloid as Cycloid


ours : String -> Part.Evidence
ours =
    Part.inferred


official : String -> Part.Evidence
official =
    Part.evidence Part.Official "M63"


z : Float -> Float -> Layout.Span
z =
    Kit.span


prism : Layout.Span -> List Point -> List ( Point, Float ) -> Solid
prism level shape holes =
    Kit.prism level { outline = shape, windows = [], holes = holes }


dateAxis : Point
dateAxis =
    ( Layout.date.x, Layout.date.y )


snailAt : Point
snailAt =
    Reading.tens.snail


{-| The calendar's gear on the date star: 10 teeth of module 0.085.
-}
gearModule : Float
gearModule =
    0.085


idlerTeeth : Int
idlerTeeth =
    72


gearLevel : Layout.Span
gearLevel =
    z 2.28 2.43


{-| Where the idler stands between the date's gear and the snails'.
-}
idlerAxis : Point
idlerAxis =
    let
        ( ax, ay ) =
            dateAxis

        ( bx, by ) =
            snailAt

        d =
            Follow.dist dateAxis snailAt

        r =
            gearModule * toFloat (10 + idlerTeeth) / 2

        h =
            sqrt (max 0 (r * r - d * d / 4))

        ( ux, uy ) =
            ( (bx - ax) / d, (by - ay) / d )
    in
    ( (ax + bx) / 2 + h * uy, (ay + by) / 2 - h * ux )


line : Point -> Point -> Float
line a b =
    Follow.angleOf a b


phases : { idler : Float, snail : Float }
phases =
    let
        between =
            Cycloid.meshPhase { line = line dateAxis idlerAxis, phase = 0, n = 10, m = idlerTeeth }
    in
    { idler = between
    , snail = Cycloid.meshPhase { line = line idlerAxis snailAt, phase = between, n = idlerTeeth, m = 10 }
    }


gear : Point -> Int -> Int -> Float -> List Point
gear c n mate phase =
    Cycloid.cadOutline (Cycloid.full n) (Cycloid.full mate) (gearModule * toFloat n / 2)
        |> List.map (Kit.rotate phase >> Kit.add c)


idler : Solid
idler =
    prism gearLevel (gear idlerAxis idlerTeeth 10 phases.idler) [ ( idlerAxis, 0.3 ) ]


snails : Solid
snails =
    Cut
        (Kit.union
            [ prism (z 1.72 1.86) (Reading.outline Reading.tens (Reading.digits >> Tuple.first)) []
            , Kit.disc snailAt (z 1.86 1.9) 0.6
            , prism (z 1.9 2.04) (Reading.outline Reading.units (Reading.digits >> Tuple.second)) []
            , Kit.disc snailAt (z 2.04 2.28) 0.45
            , prism gearLevel (gear snailAt 10 idlerTeeth phases.snail) []
            ]
        )
        (Kit.drill (z 1.72 2.43) [ ( snailAt, 0.2 ) ])


{-| The feelers' arms, clear of both snails, with their pins reaching to them.
-}
type alias Arm =
    { feeler : Feeler, level : Layout.Span, pin : Layout.Span }


tensArm : Arm
tensArm =
    Arm Reading.tens (z 1.56 1.68) (z 1.68 1.86)


unitsArm : Arm
unitsArm =
    Arm Reading.units (z 2.08 2.2) (z 1.9 2.08)


{-| The arm dog-legs outside the pin, so that only the pin reaches the snail.
-}
feelerSolid : Arm -> Solid
feelerSolid a =
    let
        f =
            a.feeler

        at =
            Reading.tip f 0

        out =
            polar f.snail 2.75 (Follow.angleOf f.snail at)
    in
    Cut
        (Kit.union
            [ Kit.Lever.lever a.level { path = [ ( f.pivot, 0.25 ), ( out, 0.14 ), ( at, 0.07 ) ], bosses = [ ( f.pivot, 0.45 ) ], holes = [] }
            , Kit.disc at a.pin 0.07
            ]
        )
        (Kit.drill a.level [ ( f.pivot, 0.2 ) ])


stud : Point -> Float -> Float -> Float -> Solid
stud at from to radius =
    Kit.disc at (z from to) radius


springStud : Arm -> Point
springStud a =
    let
        f =
            a.feeler

        ( px, py ) =
            f.pivot

        ( sx, sy ) =
            f.snail
    in
    -- beyond the pivot, away from the snails
    ( px + 0.9 * (px - sx) / Follow.dist f.pivot f.snail + 0.3 * (py - sy) / Follow.dist f.pivot f.snail
    , py + 0.9 * (py - sy) / Follow.dist f.pivot f.snail - 0.3 * (px - sx) / Follow.dist f.pivot f.snail
    )


spring : Arm -> Solid
spring a =
    let
        from =
            springStud a

        f =
            a.feeler

        -- it bears on the boss
        touch =
            polar f.pivot 0.5 (Follow.angleOf f.pivot from - 1.3)
    in
    Cut
        (Kit.union
            [ Kit.Lever.lever a.level { path = [ ( from, 0.08 ), ( touch, 0.05 ) ], bosses = [ ( from, 0.25 ) ], holes = [] } ]
        )
        (Kit.drill a.level [ ( from, 0.12 ) ])


{-| The take-off from the differential's second output: a pinion of 8 leaves on
`Layout.strikeDateOutput`, which turns only while the date sounds.
-}
takeOffAxis : Point
takeOffAxis =
    let
        w =
            Layout.strikeDateOutput
    in
    polar ( w.arbor.x, w.arbor.y ) (w.mod * toFloat (w.teeth + 8) / 2) (degrees 135)


takeOff : Solid
takeOff =
    let
        w =
            Layout.strikeDateOutput

        phase =
            Cycloid.meshPhase { line = degrees 135, phase = Layout.phase w, n = w.teeth, m = 8 }
    in
    prism w.z
        (Cycloid.cadOutline (Cycloid.full 8) (Cycloid.full w.teeth) (w.mod * 4)
            |> List.map (Kit.rotate phase >> Kit.add takeOffAxis)
        )
        [ ( takeOffAxis, 0.2 ) ]


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


armParts : String -> Arm -> List Part
armParts which a =
    [ part ("date-repeater-feeler-" ++ which) ("Date repeater feeler, " ++ which) Steel (ours "") (feelerSolid a)
    , part ("date-repeater-post-" ++ which) ("Feeler stud, " ++ which) Steel (ours "") (stud a.feeler.pivot a.level.low 3.2 0.2)
    , part ("date-repeater-spring-" ++ which) ("Feeler spring, " ++ which) Steel (ours "") (spring a)
    , part ("date-repeater-spring-stud-" ++ which) ("Feeler spring stud, " ++ which) Steel (ours "") (stud (springStud a) a.level.low 3.2 0.12)
    ]


parts : List Part
parts =
    [ part "date-repeater-snails" "Tens and units snails of 31 days, and their pinion" Steel (official "tens sounded as high-low pairs, units as single blows; the snails' form and place are ours") snails
    , part "date-repeater-snail-stud" "Snail stud" Steel (ours "") (stud snailAt 1.72 3.2 0.2)
    , part "date-repeater-idler" "Idler from the date star's gear" Brass (ours "72 teeth") idler
    , part "date-repeater-idler-stud" "Idler stud" Steel (ours "") (stud idlerAxis 2.28 2.85 0.3)
    ]
        ++ [ part "date-repeater-take-off" "Take-off pinion on the differential's second output" Steel (ours "8 teeth; its train to the feelers' racks is not modelled") takeOff
           , part "date-repeater-take-off-stud" "Take-off pinion stud" Steel (ours "") (stud takeOffAxis Layout.strikeDateOutput.z.low 3.4 0.2)
           ]
        ++ armParts "tens" tensArm
        ++ armParts "units" unitsArm


{-| Feelers stand this far clear of the shallowest step until the pusher.
-}
held : Float
held =
    -0.03


{-| The feeler's swing with `steps` still to give back, `fallen` of the way
down from where it is held.
-}
swing : Feeler -> Float -> Float -> Float
swing f fallen steps =
    held + (steps * f.step - held) * fallen


pose : State -> List ( String, Pose )
pose state =
    let
        turn =
            Reading.snailTurn state

        -- How far the differential's second output has run: it gathers the
        -- feelers, the tens first, two lifts to each.
        moment =
            Moment.at state

        ( tensSwing, unitsSwing ) =
            case moment.sounding of
                Just sounding ->
                    if sounding.kind == DateRepeat then
                        let
                            ( t, u ) =
                                Reading.read turn

                            fallen =
                                clamp 0 1 (sounding.elapsed / Plan.fallTime)
                        in
                        ( swing Reading.tens fallen (toFloat t - clamp 0 (toFloat t) (moment.dateLifts / 2))
                        , swing Reading.units fallen (toFloat u - clamp 0 (toFloat u) (moment.dateLifts - toFloat (2 * t)))
                        )

                    else
                        ( held, held )

                Nothing ->
                    ( held, held )

        arm which value =
            let
                a =
                    if which == "tens" then
                        tensArm

                    else
                        unitsArm
            in
            ( "date-repeater-feeler-" ++ which, Pose.turn a.feeler.pivot value )
    in
    [ ( "date-repeater-snails", Pose.turn snailAt turn )
    , ( "date-repeater-idler", Pose.turn idlerAxis (-turn * 10 / toFloat idlerTeeth) )
    , ( "date-repeater-take-off"
      , Pose.turn takeOffAxis (moment.dateLifts * pi / 60 * toFloat Layout.strikeDateOutput.teeth / 8)
      )
    , arm "tens" tensSwing
    , arm "units" unitsSwing
    ]
