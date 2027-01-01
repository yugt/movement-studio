module Keyless.Dial exposing (parts, poses, seats)

{-| What the keyless work has under the time dial: the gears from the crown to
the setting wheel and to the alarm work, and the couplings that drive the crown
position hand, the two reserve hands and the isolator's cam.
-}

import Cad.Solid exposing (Solid(..))
import Display
import Going.Gear as Gear
import Keyless.Gears as Gears
import Keyless.Plan as Plan
import Keyless.Stem as Stem
import Kit exposing (Point, polar, span)
import Kit.Lever
import Layout exposing (Span)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (Crown(..), State)
import Watch.Cycloid as Cycloid


ours : String -> Part.Evidence
ours =
    Part.inferred


manual : String -> Part.Evidence
manual =
    Part.evidence Part.Official "M63"


plate : Float
plate =
    8.1


at : Layout.Arbor -> Point
at a =
    ( a.x, a.y )



-- Under the plate: the wheels the sliding pinion meets


handWheel : Solid
handWheel =
    Kit.union
        [ spur Plan.handAxis ( Plan.handTeeth, Plan.risingTeeth ) 0 (span 3.6 3.9) 0.16 0.2
        , Gears.face { at = Plan.handAxis, contact = 0, from = 3.9, to = 4.12 }
        ]


handStud : Solid
handStud =
    Kit.arbor Plan.handAxis
        [ { radius = 0.2, from = 3.4, to = 4.14 }, { radius = 0.34, from = 4.14, to = 4.2 } ]


spur : Point -> ( Int, Int ) -> Float -> Span -> Float -> Float -> Solid
spur centre ( teeth, mate ) phase z mod bore =
    Gears.spur { at = centre, teeth = teeth, mate = mate, mod = mod, phase = phase, z = z, bore = bore }


risingPhase : Float
risingPhase =
    Cycloid.meshPhase { line = pi, phase = 0, n = Plan.handTeeth, m = Plan.risingTeeth }


{-| The arbor up through the plate, with its pinion below and wheel above.
-}
rising : Solid
rising =
    Kit.union
        [ spur Plan.risingAxis ( Plan.risingTeeth, Plan.handTeeth ) risingPhase (span 3.6 3.9) 0.16 0
        , Kit.disc Plan.risingAxis (span 3.25 9.8) 0.25
        , spur Plan.risingAxis ( 13, 18 ) topPhase (span 9.6 9.8) 0.15 0
        ]



-- The idlers to the setting wheel


settingAt : Point
settingAt =
    ( Gear.settingWheel.arbor.x, Gear.settingWheel.arbor.y )


idlerB : Point
idlerB =
    Plan.between -1 idlerA 2.7 settingAt 2.85


idlerA : Point
idlerA =
    polar Plan.risingAxis 2.325 (degrees 164)


idlerBPhase : Float
idlerBPhase =
    Cycloid.meshPhase { line = Plan.angleTo settingAt idlerB, phase = Gear.phase Gear.settingWheel, n = 20, m = 18 }


idlerAPhase : Float
idlerAPhase =
    Cycloid.meshPhase { line = Plan.angleTo idlerB idlerA, phase = idlerBPhase, n = 18, m = 18 }


topPhase : Float
topPhase =
    Cycloid.meshPhase { line = Plan.angleTo idlerA Plan.risingAxis, phase = idlerAPhase, n = 18, m = 13 }


idler : Point -> Float -> Solid
idler centre phase =
    spur centre ( 18, 18 ) phase (span 9.6 9.8) 0.15 0.2


{-| Carries both setting idlers above the strikework's rockers.
-}
settingCock : Solid
settingCock =
    Cut
        (Kit.union
            [ Kit.Lever.lever (span 9.42 9.56)
                { path = [ ( cockFoot2, 0.35 ), ( idlerB, 0.35 ), ( idlerA, 0.3 ) ], bosses = [], holes = [] }
            , Kit.disc cockFoot2 (span plate 9.56) 0.35
            ]
        )
        []


cockFoot2 : Point
cockFoot2 =
    ( 5.4, 2.3 )


{-| An idler's stud standing on the cock.
-}
stud : Point -> Solid
stud centre =
    Kit.arbor centre [ { radius = 0.2, from = 9.56, to = 9.8 }, { radius = 0.34, from = 9.8, to = 9.88 } ]


post : Point -> Float -> Float -> Solid
post centre radius top =
    Kit.arbor centre [ { radius = radius, from = plate, to = top } ]


capped : Point -> Float -> Solid
capped centre top =
    Kit.arbor centre [ { radius = 0.2, from = plate, to = top }, { radius = 0.34, from = top, to = top + 0.08 } ]



-- The alarm setting's output


alarmArbor : Solid
alarmArbor =
    Kit.union
        [ Kit.disc Plan.alarmAxis (span 5.9 6.15) 1.9
        , Gears.face { at = Plan.alarmAxis, contact = pi, from = 5.68, to = 5.9 }
        , Kit.disc Plan.alarmAxis (span 6.1 8.4) 0.25
        , spur Plan.alarmAxis ( 24, 24 ) 0 (span 8.15 8.35) 0.15 0
        ]



-- Couplings: two equal cranks and a rod


type alias Coupling =
    { id : String
    , name : String
    , from : Point
    , to : Point
    , via : List Point
    , radius : Float
    , crank : Float -- the direction of both cranks as built
    , z : Float -- the cranks' lower face
    , turn :
        Display.Values
        -> Float -- both arbors' turn from as built
    , evidence : Part.Evidence
    }


{-| What the hands read in the state the couplings are built in.
-}
built : Display.Values
built =
    Display.fromState (State.initial 0)


{-| How far a hand's arbor has turned from as built.
-}
swing : Display.Hand -> Display.Values -> Float
swing which values =
    degrees (Display.angle which built - Display.angle which values)


{-| A hand's arbor, turned as `Exterior.TimeDial` turns the hand.
-}
handTurn : Point -> Float -> Display.Hand -> Display.Values -> Pose
handTurn centre rest which values =
    Pose.turn centre (degrees (rest - Display.angle which values))


{-| A rod bowed out to the cranks' side, so that it passes over neither arbor.
-}
around : Point -> Point -> List Point
around from to =
    let
        along =
            Plan.angleTo from to

        out r bow centre direction =
            polar (polar centre r direction) bow (along + pi / 2)
    in
    [ out 0.5 1.5 from along, out 2.3 0.55 from along, out 2.3 0.55 to (along + pi), out 0.5 1.5 to (along + pi) ]


{-| A crank direction that keeps a swing either way clear of the dead points.
-}
square : Point -> Point -> Float
square a b =
    Plan.angleTo a b + pi / 2


going : Coupling
going =
    let
        from =
            ( 6.5, -3.5 )

        to =
            at Layout.goingReserve
    in
    { id = "keyless-reserve-going"
    , name = "movement reserve"
    , from = from
    , to = to
    , via = around from to
    , radius = 0.9

    -- a quarter turn off the line with the reserve at half
    , crank = square from to + degrees 41
    , z = 9.3
    , turn = swing Display.GoingReserve
    , evidence = ours "driven by the difference of arbor and drum, which is not modelled"
    }


strike : Coupling
strike =
    let
        from =
            ( 8, 4.2 )

        to =
            at Layout.strikeReserve
    in
    { id = "keyless-reserve-strike"
    , name = "strikework reserve"
    , from = from
    , to = to
    , via = around from to
    , radius = 0.9
    , crank = square from to - degrees 41
    , z = 9.3
    , turn = swing Display.StrikeReserve
    , evidence = ours "driven by the difference of arbor and drum, which is not modelled"
    }


position : Coupling
position =
    let
        from =
            Stem.leverPivot

        to =
            at Layout.crownPosition
    in
    { id = "keyless-position"
    , name = "crown position"
    , from = from
    , to = to
    , via = [ ( 13, -4.4 ) ]
    , radius = 0.8
    , crank = square from to + degrees 20
    , z = 9.55
    , turn = \values -> Stem.leverTurn (Plan.pull values.crown) - Stem.leverTurn 0
    , evidence = manual "the indicator follows the crown; the coupling is ours"
    }


pin : Coupling -> Point -> Point
pin c centre =
    polar centre c.radius c.crank


crank : Coupling -> Point -> Solid
crank c centre =
    Cut
        (Kit.union
            [ Kit.Lever.lever (span c.z (c.z + 0.15))
                { path = [ ( centre, 0.35 ), ( pin c centre, 0.25 ) ], bosses = [], holes = [] }
            , Kit.disc (pin c centre) (span c.z (c.z + 0.35)) 0.15
            ]
        )
        [ Kit.disc centre (span (c.z - 0.1) (c.z + 0.5)) 0.2 ]


rodOf : Coupling -> Solid
rodOf c =
    let
        path =
            pin c c.from :: c.via ++ [ pin c c.to ]
    in
    Cut
        (Kit.Lever.lever (span (c.z + 0.22) (c.z + 0.3))
            { path = List.map (\p -> ( p, 0.14 )) path
            , bosses = [ ( pin c c.from, 0.3 ), ( pin c c.to, 0.3 ) ]
            , holes = []
            }
        )
        [ Kit.disc (pin c c.from) (span c.z (c.z + 1)) 0.17, Kit.disc (pin c c.to) (span c.z (c.z + 1)) 0.17 ]


{-| Turns of the crank from as built, at this state.
-}
couplingPoses : Display.Values -> Coupling -> List ( String, Pose )
couplingPoses values c =
    let
        turn =
            c.turn values

        ( dx, dy ) =
            polar ( 0, 0 ) c.radius (c.crank + turn)

        ( rx, ry ) =
            polar ( 0, 0 ) c.radius c.crank
    in
    [ ( c.id ++ "-crank-a", Pose.turn c.from turn )
    , ( c.id ++ "-crank-b", Pose.turn c.to turn )
    , ( c.id ++ "-rod", Pose.move (dx - rx) (dy - ry) 0 )
    ]


couplingParts : Coupling -> List Part
couplingParts c =
    let
        named what =
            what ++ ", " ++ c.name

        new id name solid =
            Part.new { id = c.id ++ id, name = named name, finish = Steel, evidence = c.evidence } solid
    in
    [ new "-crank-a" "Driving crank" (crank c c.from)
    , new "-rod" "Coupling rod" (rodOf c)
    , new "-crank-b" "Hand crank" (crank c c.to)
    ]



-- The arbors of the hands


goingSource : Solid
goingSource =
    reserveStud going.from


strikeSource : Solid
strikeSource =
    reserveStud strike.from


{-| A crank's stud; its cap ends under the coupling rod.
-}
reserveStud : Point -> Solid
reserveStud centre =
    Kit.arbor centre [ { radius = 0.2, from = plate, to = 9.45 }, { radius = 0.34, from = 9.45, to = 9.515 } ]


{-| An arbor standing on the plate up into a hand's pipe, turned with the hand.
-}
handArbor : Point -> Float -> Solid
handArbor centre from =
    Kit.arbor centre [ { radius = 0.2, from = from, to = 10.95 } ]



-- The strike arbor's cock, over the alarm output


cockFoot : Point
cockFoot =
    ( 16.2, -2.4 )


strikeCock : Solid
strikeCock =
    Kit.union
        [ Kit.Lever.lever (span 8.5 8.7)
            { path = [ ( cockFoot, 0.4 ), ( at Layout.strikeReserve, 0.45 ) ], bosses = [], holes = [] }
        , post cockFoot 0.4 8.7
        ]



-- The isolator's cam, geared to the strikework's reserve hand


camAxis : Point
camAxis =
    polar ( 11.5, 8.7 ) 1.5 (degrees -70)


isoA : Point
isoA =
    polar (at Layout.strikeReserve) 2.925 (Plan.angleTo (at Layout.strikeReserve) camAxis + degrees 9)


isoB : Point
isoB =
    Plan.between 1 isoA 2.4 camAxis 2.25


isoZ : Span
isoZ =
    span 8.9 9.05


isoAPhase : Float
isoAPhase =
    Cycloid.meshPhase { line = Plan.angleTo (at Layout.strikeReserve) isoA, phase = 0, n = 23, m = 16 }


isoBPhase : Float
isoBPhase =
    Cycloid.meshPhase { line = Plan.angleTo isoA isoB, phase = isoAPhase, n = 16, m = 16 }


isoCamPhase : Float
isoCamPhase =
    Cycloid.meshPhase { line = Plan.angleTo isoB camAxis, phase = isoBPhase, n = 16, m = 14 }


isoIdler : Point -> Float -> Solid
isoIdler centre phase =
    spur centre ( 16, 16 ) phase isoZ 0.15 0.2


isoPinion : Solid
isoPinion =
    Kit.union
        [ spur camAxis ( 14, 16 ) isoCamPhase isoZ 0.15 0
        , Kit.disc camAxis (span 8.42 8.95) 0.25
        ]


strikeWheel : Solid
strikeWheel =
    spur (at Layout.strikeReserve) ( 23, 16 ) 0 isoZ 0.15 0.2



-- Parts and poses


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


parts : List Part
parts =
    [ part "keyless-hand-wheel" "Hand-setting wheel" Steel (ours "face teeth for the sliding pinion") handWheel
    , part "keyless-hand-stud" "Hand-setting wheel stud" Steel (ours "") handStud
    , part "keyless-rising-arbor" "Hand-setting arbor" Steel (ours "up through the plate") rising
    , part "keyless-setting-idler-1" "Setting idler" Steel (ours "") (idler idlerA idlerAPhase)
    , part "keyless-setting-idler-1-post" "Setting idler post" Steel (ours "") (stud idlerA)
    , part "keyless-setting-cock" "Setting idler cock" Nickel (ours "over the strikework's rockers, on its own foot") settingCock
    , part "keyless-setting-idler-2" "Setting idler" Steel (ours "") (idler idlerB idlerBPhase)
    , part "keyless-setting-idler-2-post" "Setting idler post" Steel (ours "") (stud idlerB)
    , part "keyless-alarm-wheel" "Alarm setting output wheel and arbor" Steel (manual "the crown in A sets the alarm; the train is ours") alarmArbor
    ]
        ++ couplingParts going
        ++ [ part "keyless-reserve-going-stud" "Reserve crank stud" Steel (ours "") goingSource
           , part "keyless-reserve-going-arbor" "Movement reserve hand arbor" Steel (ours "") (handArbor going.to plate)
           ]
        ++ couplingParts strike
        ++ [ part "keyless-reserve-strike-stud" "Reserve crank stud" Steel (ours "") strikeSource
           , part "keyless-reserve-strike-arbor" "Strikework reserve hand arbor" Steel (ours "") (handArbor strike.to 8.7)
           , part "keyless-reserve-strike-cock" "Strikework reserve arbor cock" Nickel (ours "") strikeCock
           , part "keyless-isolator-wheel" "Isolator drive wheel" Steel (ours "23 teeth on the reserve hand's arbor") strikeWheel
           , part "keyless-isolator-idler-1" "Isolator drive idler" Steel (ours "") (isoIdler isoA isoAPhase)
           , part "keyless-isolator-idler-1-post" "Isolator idler post" Steel (ours "") (capped isoA 9.05)
           , part "keyless-isolator-idler-2" "Isolator drive idler" Steel (ours "") (isoIdler isoB isoBPhase)
           , part "keyless-isolator-idler-2-post" "Isolator idler post" Steel (ours "") (capped isoB 9.05)
           , part "keyless-isolator-pinion" "Isolator cam pinion" Steel (ours "14 teeth, on the reserve cam") isoPinion
           ]
        ++ couplingParts position
        ++ [ part "keyless-position-arbor" "Crown position hand arbor" Steel (ours "") (handArbor position.to plate) ]


seats : List Solid
seats =
    [ Kit.disc Plan.risingAxis (span 7.2 8.2) 0.25
    , Kit.disc Plan.alarmAxis (span 7.2 8.2) 0.25
    ]
        ++ Stem.seats


poses : State -> List ( String, Pose )
poses state =
    let
        rising_ =
            Plan.risingAngle state

        values =
            Display.fromState state

        reserve =
            strike.turn values

        spin centre angle =
            Pose.turn centre angle

        iso =
            reserve
    in
    [ ( "keyless-hand-wheel", spin Plan.handAxis (Plan.handWheelAngle state) )
    , ( "keyless-rising-arbor", spin Plan.risingAxis rising_ )
    , ( "keyless-setting-idler-1", spin idlerA (-rising_ * 13 / 18) )
    , ( "keyless-setting-idler-2", spin idlerB (rising_ * 13 / 18) )
    , ( "keyless-alarm-wheel", spin Plan.alarmAxis (Plan.alarmWheelAngle state) )
    , ( "keyless-isolator-wheel", spin strike.to iso )
    , ( "keyless-isolator-idler-1", spin isoA (-iso * 23 / 16) )
    , ( "keyless-isolator-idler-2", spin isoB (iso * 23 / 16) )
    , ( "keyless-isolator-pinion", spin camAxis (-iso * 23 / 14) )
    , ( "keyless-reserve-strike-arbor", handTurn strike.to 0 Display.StrikeReserve values )
    , ( "keyless-reserve-going-arbor", handTurn going.to 0 Display.GoingReserve values )
    , ( "keyless-position-arbor", handTurn position.to 157 Display.CrownPositionHand values )
    ]
        ++ List.concatMap (couplingPoses values) [ going, strike, position ]
