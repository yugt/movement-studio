module Astro.Sun.Parts exposing (Body, bodies, meshes, parts, pipes, pivots, pose, wheels)

import Array
import Astro.Sun.Cam as Cam exposing (Track)
import Astro.Sun.Motion as Motion
import Astro.Sun.Plan as Plan exposing (BackTrain, Level)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)


{-| One toothed wheel of an arbor. `phase` is the direction of a tooth at `Model.rest`.
-}
type alias Cog =
    { id : String, teeth : Int, module_ : Float, level : Level, phase : Float }


type alias Arbor =
    { id : String
    , name : String
    , at : Point
    , angle : State -> Float
    , cogs : List Cog
    , rod : { from : Float, to : Float, radius : Float, bore : Float }
    , mount : Mount
    , color : Int
    , source : String
    , evidence : Evidence
    }


{-| An arbor runs in two bearings. Where a wheel covers one end, it is a pipe on a fixed stud instead.
-}
type Mount
    = Bearings
    | StudInPlate
    | StudInBridge


studRadius : Float
studRadius =
    0.1


phaseOf : Point -> Int -> Float -> Point -> Int -> Float
phaseOf at teeth phase to into =
    Gear.meshPhase { at = at, teeth = teeth, phase = phase } { at = to, teeth = into }


direction : Point -> Point -> Float
direction ( x, y ) ( u, v ) =
    atan2 (v - y) (u - x)


thickness : Level -> Float
thickness ( from, to ) =
    to - from


rod : Float -> Float -> Float -> { from : Float, to : Float, radius : Float, bore : Float }
rod from to radius =
    { from = from, to = to, radius = radius, bore = 0 }


pipeOnStud : Float -> Float -> Float -> { from : Float, to : Float, radius : Float, bore : Float }
pipeOnStud from to radius =
    { from = from, to = to, radius = radius, bore = studRadius }


fromPlate : Float -> Float -> { from : Float, to : Float, radius : Float, bore : Float }
fromPlate to radius =
    rod Plan.arborBack to radius


trainSource : String
trainSource =
    "tropical train of docs/PATENTS.md; axis ours"


ourTrain : String
ourTrain =
    "arrangement ours"



-- Turns of the fixed train, radians counter-clockwise since rest.


days : State -> Float
days s =
    s.civil - Model.rest.civil


{-| The hour wheel turns twice a day clockwise.
-}
first : State -> Float
first s =
    2 * pi * 6 * days s


daily : State -> Float
daily s =
    -2 * pi * days s


yearTurn : State -> Float
yearTurn s =
    Cam.yearAngle s.civil



-- Phases


a1Phase : Float
a1Phase =
    phaseOf ( 0, 0 ) 60 0 Plan.arbor1 20


day60Phase : Float
day60Phase =
    phaseOf Plan.arbor1 10 0 Plan.day 60


t1Phase : Float
t1Phase =
    phaseOf Plan.day 8 0 Plan.t1 44


t2Phase : Float
t2Phase =
    phaseOf Plan.t1 10 0 Plan.t2 89


yearPhase : Float
yearPhase =
    phaseOf Plan.t2 13 0 Plan.sun 97


zodiacAPhase : Float
zodiacAPhase =
    phaseOf Plan.sun Plan.yearTeeth yearPhase Plan.zodiacA 12


zodiacBPhase : Float
zodiacBPhase =
    phaseOf Plan.zodiacA 12 0 Plan.zodiacB 12


zodiacRimPhase : Float
zodiacRimPhase =
    phaseOf Plan.zodiacB 12 0 Plan.sun Plan.yearTeeth


sunIdler1Phase : Float
sunIdler1Phase =
    phaseOf Plan.arbor1 32 0 Plan.sunIdler1 44


sunIdler2Phase : Float
sunIdler2Phase =
    phaseOf Plan.sunIdler1 44 sunIdler1Phase Plan.sunIdler2 44


sunChainPhase : Float
sunChainPhase =
    phaseOf Plan.sunIdler2 44 sunIdler2Phase Plan.sunShaft Plan.chainPinion


ringPinionPhase : Point -> Float
ringPinionPhase at =
    Gear.insidePhase { at = ( 0, 0 ), teeth = Plan.ringTeeth, phase = 0 } { at = at, teeth = Plan.ringPinion }



-- Arbors of the year train and the sun ring


yearArbors : List Arbor
yearArbors =
    [ Arbor "sun-first"
        "Sun works first arbor: 20 on the hour wheel, 10 and 32"
        Plan.arbor1
        first
        [ Cog "sun-a1-20" 20 0.1 Plan.p1 a1Phase, Cog "sun-a1-10" 10 0.1 Plan.p4 0, Cog "sun-a1-32" 32 Plan.sunModule Plan.l1 0 ]
        (fromPlate Plan.arborFront 0.2)
        Bearings
        Finish.brushedGold
        ourTrain
        Inferred
    , Arbor "sun-day"
        "Wheel of one turn a day, 60 and pinion 8"
        Plan.day
        daily
        [ Cog "sun-day-60" 60 0.1 Plan.p4 day60Phase, Cog "sun-day-8" 8 0.1 Plan.p2 0 ]
        (pipeOnStud 9.37 9.9 0.2)
        StudInBridge
        Finish.brushedGold
        trainSource
        Inferred
    , Arbor "sun-tropical-1"
        "First tropical wheel, 44 and pinion 10"
        Plan.t1
        (\s -> -(daily s) * 8 / 44)
        [ Cog "sun-t1-44" 44 0.1 Plan.p2 t1Phase, Cog "sun-t1-10" 10 0.1 Plan.p3 0 ]
        (pipeOnStud 9.1 9.72 0.2)
        StudInPlate
        Finish.brushedGold
        trainSource
        Inferred
    , Arbor "sun-tropical-2"
        "Second tropical wheel, 89 and pinion 13"
        Plan.t2
        (\s -> daily s * 8 / 44 * 10 / 89)
        [ Cog "sun-t2-89" 89 0.1 Plan.p3 t2Phase, Cog "sun-t2-13" 13 0.12 Plan.p1 0 ]
        (fromPlate Plan.arborFront 0.2)
        Bearings
        Finish.brushedGold
        trainSource
        Inferred
    , Arbor "sun-zodiac-1"
        "First zodiac idler, two pinions of 12"
        Plan.zodiacA
        (\s -> -(yearTurn s) * 97 / 12)
        [ Cog "sun-za-1" 12 0.12 Plan.p1 zodiacAPhase, Cog "sun-za-2" 12 0.12 Plan.p2 0 ]
        (pipeOnStud (Tuple.first Plan.p1) (Tuple.second Plan.p2) 0.2)
        StudInBridge
        Finish.steel
        ourTrain
        Inferred
    , Arbor "sun-zodiac-2"
        "Second zodiac idler, up to the disc"
        Plan.zodiacB
        (\s -> yearTurn s * 97 / 12)
        [ Cog "sun-zb-1" 12 0.12 Plan.p2 zodiacBPhase, Cog "sun-zb-2" 12 0.12 Plan.zodiacRim 0 ]
        (fromPlate (Tuple.second Plan.zodiacRim) 0.2)
        Bearings
        Finish.steel
        ourTrain
        Inferred
    , Arbor "sun-ring-idler-1"
        "First idler of the sun ring"
        Plan.sunIdler1
        (\s -> -(first s) * 32 / 44)
        [ Cog "sun-si1" 44 Plan.sunModule Plan.l1 sunIdler1Phase ]
        (pipeOnStud 8.63 (Tuple.second Plan.l1) 0.2)
        StudInPlate
        Finish.brushedGold
        ourTrain
        Inferred
    , Arbor "sun-ring-idler-2"
        "Second idler of the sun ring"
        Plan.sunIdler2
        (\s -> first s * 32 / 44)
        [ Cog "sun-si2" 44 Plan.sunModule Plan.l1 sunIdler2Phase ]
        (pipeOnStud 8.63 (Tuple.second Plan.l1) 0.2)
        StudInPlate
        Finish.brushedGold
        ourTrain
        Inferred
    , Arbor "sun-ring-shaft"
        "Shaft of the sun ring"
        Plan.sunShaft
        (\s -> -(first s) * 32 / 12)
        [ Cog "sun-ss-12" Plan.chainPinion Plan.sunModule Plan.l1 sunChainPhase
        , Cog "sun-ss-ring" Plan.ringPinion Plan.ringModule Plan.sunLevel (ringPinionPhase Plan.sunShaft)
        ]
        (fromPlate (Tuple.second Plan.sunLevel) 0.22)
        Bearings
        Finish.steel
        ourTrain
        Inferred
    ]



-- Levers


type alias Lever =
    { id : String
    , name : String
    , pivot : Point
    , track : Track
    , teeth : Int
    , module_ : Float
    , toward : Point
    , level : Level
    , upper : Maybe Level
    , fingerTo : Float
    }


equationLever : Lever
equationLever =
    Lever "sun-equation-lever" "Equation lever with sector and finger" Plan.frontPivot Motion.equationTrack 138 0.1 Plan.sun Plan.p3 Nothing 9.24


heightLever : Lever
heightLever =
    Lever "sun-height-lever" "Height lever with two sectors and finger" Plan.frontPivot Motion.heightTrack 126 0.1 Plan.sun Plan.p2 (Just Plan.p4) 9.24


backLever : BackTrain -> Track -> Lever
backLever t track =
    Lever ("sun-" ++ t.name ++ "-lever") (capital t.name ++ " lever with sector and finger") t.pivot track t.sector t.moduleSector t.a Plan.l0 Nothing 9.1


capital : String -> String
capital text =
    String.toUpper (String.left 1 text) ++ String.dropLeft 1 text


backs : List ( BackTrain, Track, ( Level, ( Float, Float ) ) )
backs =
    [ ( Plan.sunrise, Motion.sunriseTrack, ( Plan.riseLevel, ( 28, 150 ) ) )
    , ( Plan.sunset, Motion.sunsetTrack, ( Plan.setLevel, ( 18, 160 ) ) )
    , ( Plan.dayLength, Motion.dayLengthTrack, ( Plan.dayLevel, ( -48, 170 ) ) )
    ]


levers : List Lever
levers =
    equationLever :: heightLever :: List.map (\( t, track, _ ) -> backLever t track) backs


restLever : Track -> Float
restLever track =
    Motion.lever track Model.rest


{-| The lever's turn since rest.
-}
swing : Track -> State -> Float
swing track s =
    Motion.lever track s - restLever track


{-| Where the sector's middle points at rest: at the pinion when the lever is in the middle of its range.
-}
sectorMiddle : Lever -> Float
sectorMiddle l =
    direction l.pivot l.toward + restLever l.track - Cam.home l.track.follower


pitchRadius : Lever -> Float
pitchRadius l =
    toFloat l.teeth * l.module_ / 2


{-| The toothed part of the full wheel within `half` of `middle`, closed by an inner arc.
-}
sector : Lever -> Level -> Solid
sector l ( from, to ) =
    let
        middle =
            sectorMiddle l

        -- half the swing of any of the levers, and three teeth to spare
        half =
            degrees 9 + 3 * 2 * pi / toFloat l.teeth

        inside ( x, y ) =
            let
                a =
                    direction l.pivot ( x, y ) - middle
            in
            abs (atan2 (sin a) (cos a)) <= half

        around =
            Gear.toothOutline { teeth = l.teeth, module_ = l.module_, phase = direction l.pivot l.toward } l.pivot

        teeth =
            (around ++ around)
                |> dropWhile inside
                |> dropWhile (inside >> not)
                |> takeWhile inside

        inner =
            pitchRadius l - 1.35 * l.module_ - 0.3

        arc =
            List.map (\i -> Gear.pointAt l.pivot inner (middle + half * (1 - 2 * toFloat i / 12))) (List.range 0 12)
    in
    Gear.plate { outline = teeth ++ arc, holes = [], bores = [], z = from, height = to - from }


dropWhile : (a -> Bool) -> List a -> List a
dropWhile test list =
    case list of
        x :: xs ->
            if test x then
                dropWhile test xs

            else
                list

        [] ->
            []


takeWhile : (a -> Bool) -> List a -> List a
takeWhile test list =
    case list of
        x :: xs ->
            if test x then
                x :: takeWhile test xs

            else
                []

        [] ->
            []


arm : Level -> Point -> Point -> Solid
arm ( from, to ) a b =
    Gear.lever { path = [ ( a, 0.5 ), ( b, 0.4 ) ], bores = [], z = from, height = to - from }


{-| The point on the sector's inner edge where its arm ends.
-}
sectorRoot : Lever -> Point
sectorRoot l =
    Gear.pointAt l.pivot (pitchRadius l - 1.35 * l.module_ - 0.2) (sectorMiddle l)


{-| Where the post between the height lever's two sectors stands: off to the side of the sector, so that it
stays clear of the equation lever on the same stud as both swing.
-}
postAt : Lever -> Point
postAt l =
    Gear.pointAt l.pivot 4 (sectorMiddle l - degrees 20)


leverSolid : Lever -> Solid
leverSolid l =
    let
        ( from, to ) =
            l.level

        finger =
            Cam.fingerAt l.track.follower (restLever l.track)

        boss z =
            Gear.disc { at = l.pivot, z = Tuple.first z, height = thickness z, radius = 0.5, bore = 0 }

        pin =
            -- into the groove from the lever's face
            if l.fingerTo > to then
                Gear.disc { at = finger, z = to - 0.02, height = l.fingerTo - to + 0.02, radius = Plan.fingerRadius, bore = 0 }

            else
                Gear.disc { at = finger, z = l.fingerTo, height = from - l.fingerTo + 0.02, radius = Plan.fingerRadius, bore = 0 }

        lower =
            [ boss l.level, arm l.level l.pivot finger, arm l.level l.pivot (sectorRoot l), sector l l.level, pin ]

        second =
            case l.upper of
                Just high ->
                    [ arm l.level l.pivot (postAt l)
                    , Gear.disc { at = postAt l, z = from, height = Tuple.second high - from, radius = 0.2, bore = 0 }
                    , arm high (postAt l) (sectorRoot l)
                    , sector l high
                    ]

                Nothing ->
                    []
    in
    Cut (Fuse (lower ++ second))
        [ Gear.disc { at = l.pivot, z = from - 0.05, height = thickness l.level + 0.1, radius = 0.27, bore = 0 } ]



-- The trains behind the back levers


{-| a turns against its lever by sector / a; b against a by wheel / b.
-}
aTurn : BackTrain -> Track -> State -> Float
aTurn t track s =
    -(swing track s) * toFloat t.sector / toFloat t.pinionA


bTurn : BackTrain -> Track -> State -> Float
bTurn t track s =
    -(aTurn t track s) * toFloat t.wheel / toFloat t.pinionB


backArbors : ( BackTrain, Track, ( Level, ( Float, Float ) ) ) -> List Arbor
backArbors ( t, track, ( ringLevel, _ ) ) =
    let
        toward =
            direction t.pivot t.a

        aPhase =
            phaseOf t.pivot t.sector toward t.a t.pinionA

        bPhase =
            phaseOf t.a t.wheel 0 t.b t.pinionB

        idlerPhase =
            phaseOf t.b Plan.chainPinion 0 t.idler Plan.chainIdler

        shaftPhase =
            phaseOf t.idler Plan.chainIdler idlerPhase t.shaft Plan.chainPinion

        id piece =
            "sun-" ++ t.name ++ "-" ++ piece

        named piece =
            capital t.name ++ " " ++ piece
    in
    [ Arbor (id "a")
        (named "first arbor, pinion and wheel")
        t.a
        (aTurn t track)
        [ Cog (id "a-pinion") t.pinionA t.moduleSector Plan.l0 aPhase, Cog (id "a-wheel") t.wheel t.moduleWheel Plan.l1 0 ]
        (fromPlate Plan.arborFront 0.12)
        Bearings
        Finish.brushedGold
        ourTrain
        Inferred
    , Arbor (id "b")
        (named "second arbor, pinion and wheel")
        t.b
        (bTurn t track)
        [ Cog (id "b-pinion") t.pinionB t.moduleWheel Plan.l1 bPhase, Cog (id "b-wheel") Plan.chainPinion Plan.chainModule Plan.p2 0 ]
        (fromPlate Plan.arborFront 0.12)
        Bearings
        Finish.steel
        ourTrain
        Inferred
    , Arbor (id "idler")
        (named "idler")
        t.idler
        (\s -> -(bTurn t track s) * toFloat Plan.chainPinion / toFloat Plan.chainIdler)
        [ Cog (id "i") Plan.chainIdler Plan.chainModule Plan.p2 idlerPhase ]
        (pipeOnStud (Tuple.first Plan.p2) (Tuple.second Plan.p2) 0.2)
        StudInBridge
        Finish.brushedGold
        ourTrain
        Inferred
    , Arbor (id "shaft")
        (named "ring shaft")
        t.shaft
        (bTurn t track)
        [ Cog (id "s-12") Plan.chainPinion Plan.chainModule Plan.p2 shaftPhase
        , Cog (id "s-ring") Plan.ringPinion Plan.ringModule ringLevel (ringPinionPhase t.shaft)
        ]
        (fromPlate (Tuple.second ringLevel) 0.22)
        Bearings
        Finish.steel
        ourTrain
        Inferred
    ]



-- Rings


type alias Ring =
    { name : String, level : Level, turn : State -> Float, shaft : Point, rollers : ( Float, Float ), lug : Maybe ( Plan.Lug, State -> Float ) }


rings : List Ring
rings =
    List.map
        (\( t, track, ( level, rollers ) ) ->
            Ring t.name
                level
                (\s -> bTurn t track s * toFloat Plan.ringPinion / toFloat Plan.ringTeeth)
                t.shaft
                rollers
                (ringLug t.name)
        )
        backs
        ++ [ Ring "sun" Plan.sunLevel (\s -> daily s) Plan.sunShaft ( -142, 8 ) Nothing ]


ringLug : String -> Maybe ( Plan.Lug, State -> Float )
ringLug name =
    case name of
        "sunrise" ->
            Just ( Plan.lugs.sunrise, Motion.sunrise )

        "sunset" ->
            Just ( Plan.lugs.sunset, Motion.sunset )

        "day-length" ->
            Just ( Plan.lugs.dayLength, Motion.dayLength )

        _ ->
            Nothing


{-| The carrier's ear for the lug of its visible ring.
-}
ear : Ring -> Plan.Lug -> (State -> Float) -> Solid
ear r lug shown =
    let
        at radius =
            Gear.pointAt ( 0, 0 ) radius (degrees (90 - shown Model.rest - lug.bearing))
    in
    Gear.lever
        { path = [ ( at (Plan.ringOuter - 0.25), 0.5 ), ( at lug.radius, 0.24 ) ]
        , bores = []
        , z = Tuple.first r.level
        , height = thickness r.level
        }


roller : Float -> Point
roller bearing =
    Gear.pointAt ( 0, 0 ) Plan.ringAxis (degrees bearing)


rollerArbors : Ring -> List Arbor
rollerArbors r =
    List.map
        (\( n, bearing ) ->
            let
                id =
                    "sun-" ++ r.name ++ "-roller-" ++ n
            in
            Arbor id
                (capital r.name ++ " ring roller " ++ n)
                (roller bearing)
                (\s -> r.turn s * toFloat Plan.ringTeeth / toFloat Plan.ringPinion)
                [ Cog (id ++ "-cog") Plan.ringPinion Plan.ringModule r.level (ringPinionPhase (roller bearing)) ]
                (rod Plan.bridgeFront (Tuple.second r.level) 0.22)
                Bearings
                Finish.steel
                "ring guide, ours"
                Inferred
        )
        [ ( "1", Tuple.first r.rollers ), ( "2", Tuple.second r.rollers ) ]


ringPart : Ring -> Part
ringPart r =
    part ("sun-" ++ r.name ++ "-ring")
        (capital r.name ++ " ring, internally toothed")
        Finish.black
        r.level
        Inferred
        "ring shown by Exterior.Front; toothed carrier ours"
        (Gear.union
            (Gear.ring
                { at = ( 0, 0 )
                , z = Tuple.first r.level
                , height = thickness r.level
                , teeth = Plan.ringTeeth
                , module_ = Plan.ringModule
                , phase = 0
                , outer = Plan.ringOuter
                }
                :: (case r.lug of
                        Just ( lug, shown ) ->
                            [ ear r lug shown ]

                        Nothing ->
                            []
                   )
            )
        )


arbors : List Arbor
arbors =
    yearArbors ++ List.concatMap backArbors backs ++ List.concatMap rollerArbors rings



-- Parts


part : String -> String -> Int -> Level -> Evidence -> String -> Solid -> Part
part id name color level evidence source solid =
    Part ("astro." ++ id) name "Sun works" solid color (round (10 * Tuple.first level)) evidence source


wheelStud : Arbor -> List Part
wheelStud a =
    let
        pin ( from, to ) =
            [ part (a.id ++ "-stud")
                (a.name ++ ": stud")
                Finish.steel
                ( from, to )
                Inferred
                ourTrain
                (Gear.disc { at = a.at, z = from, height = to - from, radius = studRadius, bore = 0 })
            ]
    in
    case a.mount of
        Bearings ->
            []

        StudInPlate ->
            pin ( Plan.arborBack, a.rod.to )

        StudInBridge ->
            pin ( a.rod.from, Plan.arborFront )


arborPart : Arbor -> Part
arborPart a =
    let
        wheelOf c =
            if c.teeth >= 20 then
                Gear.wheel
                    { at = a.at
                    , z = Tuple.first c.level
                    , height = thickness c.level
                    , teeth = c.teeth
                    , module_ = c.module_
                    , phase = c.phase
                    , bore = a.rod.bore
                    , arms = 5
                    }

            else
                Gear.pinion
                    { at = a.at
                    , z = Tuple.first c.level
                    , height = thickness c.level
                    , leaves = c.teeth
                    , module_ = c.module_
                    , phase = c.phase
                    , bore = a.rod.bore
                    }

        shaft =
            Gear.disc { at = a.at, z = a.rod.from, height = a.rod.to - a.rod.from, radius = a.rod.radius, bore = a.rod.bore }

        level =
            List.head a.cogs |> Maybe.map .level |> Maybe.withDefault Plan.l0
    in
    part a.id a.name a.color level a.evidence a.source (Gear.union (shaft :: List.map wheelOf a.cogs))



-- The needle pipes: bore over the Earth's pin, equation inside, height outside.


pipes : List { name : String, radius : Float, bore : Float, top : Float }
pipes =
    [ { name = "earth", radius = 0.1, bore = 0, top = 10.96 }
    , { name = "equation-culmination", radius = 0.28, bore = 0.12, top = 10.96 }
    , { name = "height-declination", radius = 0.47, bore = 0.3, top = 10.96 }
    ]


type alias Pipe =
    { id : String, name : String, radius : Float, bore : Float, from : Float, teeth : Int, level : Level, lever : Lever, gain : Float }


pipeList : List Pipe
pipeList =
    [ Pipe "sun-earth-pin" "Earth dome's pin and pinion of 24" 0.1 0 9.22 24 Plan.p2 heightLever Motion.gain.height
    , Pipe "sun-equation-pipe" "Equation and culmination pipe, pinion of 12" 0.28 0.12 9.58 12 Plan.p3 equationLever Motion.gain.equation
    , Pipe "sun-height-pipe" "Height and declination pipe, pinion of 24" 0.47 0.3 9.76 24 Plan.p4 heightLever Motion.gain.height
    ]


pipeTurn : Pipe -> State -> Float
pipeTurn p s =
    -p.gain * swing p.lever.track s


pipePart : Pipe -> Part
pipePart p =
    let
        cog =
            Gear.pinion
                { at = Plan.sun
                , z = Tuple.first p.level
                , height = thickness p.level
                , leaves = p.teeth
                , module_ = 0.1
                , phase = phaseOf p.lever.pivot p.lever.teeth (direction p.lever.pivot Plan.sun) Plan.sun p.teeth
                , bore = p.bore
                }

        tube =
            Gear.disc { at = Plan.sun, z = p.from, height = 10.96 - p.from, radius = p.radius, bore = p.bore }
    in
    part p.id p.name Finish.steel p.level Patent "pinion coaxial with the year wheel, CH719613B1; pipe sizes ours" (Gear.union [ cog, tube ])



-- Year wheel


{-| The groove of one lever, as a ring-shaped prism round its pitch curve.
-}
groove : Track -> Float -> Solid
groove track zMin =
    let
        points =
            List.indexedMap Tuple.pair (Array.toList track.curve)
                |> List.filterMap
                    (\( i, p ) ->
                        if modBy 4 i == 0 then
                            Just p

                        else
                            Nothing
                    )

        before =
            List.drop (List.length points - 1) points ++ points

        after =
            List.drop 1 points ++ List.take 1 points

        ( cx, cy ) =
            Plan.sun

        offset side prev ( x, y ) ( bx, by ) =
            let
                ( ax, ay ) =
                    prev

                ( nx, ny ) =
                    ( by - ay, ax - bx )

                length =
                    sqrt (nx * nx + ny * ny)

                outward =
                    if nx * (x - cx) + ny * (y - cy) < 0 then
                        -1

                    else
                        1

                k =
                    side * outward * Plan.grooveHalf / length
            in
            ( x + k * nx, y + k * ny )

        edge side =
            List.map3 (offset side) before points after
    in
    Prism { outline = edge 1, holes = [ edge -1 ], zMin = zMin, height = Plan.grooveDepth + 0.01 }


yearWheel : Part
yearWheel =
    let
        ( from, to ) =
            Plan.wheelLevel

        front =
            to - Plan.grooveDepth

        back =
            from - 0.01
    in
    part "sun-year-wheel"
        "Year wheel of 97 teeth with five grooves: height and equation in front, sunrise, sunset and day length behind"
        Finish.brushedGold
        Plan.wheelLevel
        Patent
        "CH719613B1; the fifth groove, sizes and Geneva radii ours"
        (Cut
            (Gear.wheel
                { at = Plan.sun
                , z = from
                , height = to - from
                , teeth = Plan.yearTeeth
                , module_ = Plan.yearModule
                , phase = yearPhase
                , bore = Plan.yearBore
                , arms = 0
                }
            )
            [ groove Motion.heightTrack front
            , groove Motion.equationTrack front
            , groove Motion.sunriseTrack back
            , groove Motion.sunsetTrack back
            , groove Motion.dayLengthTrack back
            ]
        )


yearStud : Part
yearStud =
    part "sun-year-stud" "Year wheel stud, bored for the Earth's pin" Finish.steel Plan.l0 Inferred "ours" <|
        Cut (Gear.disc { at = Plan.sun, z = Plan.arborBack, height = 9.39 - Plan.arborBack, radius = Plan.studRadius, bore = 0 })
            [ Gear.disc { at = Plan.sun, z = 9.2, height = 0.3, radius = 0.11, bore = 0 } ]


leverStuds : List ( String, Point, Float )
leverStuds =
    ( "front", Plan.frontPivot, 9.95 )
        :: List.map (\( t, _, _ ) -> ( t.name, t.pivot, 8.98 )) backs


studPart : ( String, Point, Float ) -> Part
studPart ( name, at, top ) =
    part ("sun-" ++ name ++ "-stud") (capital name ++ " lever stud") Finish.steel Plan.l0 Inferred "ours" <|
        Gear.disc { at = at, z = Plan.arborBack, height = top - Plan.arborBack, radius = 0.25, bore = 0 }


zodiacDisc : Part
zodiacDisc =
    let
        ( from, to ) =
            Plan.zodiacRim
    in
    part "disc-zodiac"
        "Zodiac and season disc with its toothed rim"
        Finish.black
        Plan.zodiacRim
        Inferred
        "size of Exterior.Discs; rim ours"
        (Gear.union
            [ Gear.disc { at = Plan.sun, z = Tuple.first Plan.zodiacDisc, height = thickness Plan.zodiacDisc, radius = Plan.zodiacRadii.outer, bore = Plan.zodiacRadii.inner }
            , Gear.plate
                { outline = Gear.toothOutline { teeth = Plan.yearTeeth, module_ = Plan.yearModule, phase = zodiacRimPhase } Plan.sun
                , holes = []
                , bores = [ ( Plan.sun, 5.2 ) ]
                , z = from
                , height = to - from
                }
            ]
        )


parts : List Part
parts =
    [ yearStud, yearWheel ]
        ++ List.map studPart leverStuds
        ++ List.map (\l -> part l.id l.name Finish.steel l.level Patent "sector levers of CH719613B1; shape ours" (leverSolid l)) levers
        ++ List.map arborPart arbors
        ++ List.concatMap wheelStud arbors
        ++ List.map pipePart pipeList
        ++ List.map ringPart rings
        ++ [ zodiacDisc ]



-- Motion


pose : State -> List ( String, Pose )
pose s =
    let
        turned id at f =
            ( "astro." ++ id, Model.turn at (f s - f Model.rest) )
    in
    turned "sun-year-wheel" Plan.sun yearTurn
        :: turned "disc-zodiac" Plan.sun (\t -> -(yearTurn t))
        :: List.map (\l -> turned l.id l.pivot (Motion.lever l.track)) levers
        ++ List.map (\a -> turned a.id a.at a.angle) arbors
        ++ List.map (\p -> turned p.id Plan.sun (pipeTurn p)) pipeList
        ++ List.map (\r -> turned ("sun-" ++ r.name ++ "-ring") ( 0, 0 ) r.turn) rings



-- Wheels and meshes


wheel : String -> String -> Point -> Int -> Float -> Level -> Wheel
wheel id arbor ( x, y ) teeth module_ level =
    { id = id, arbor = "astro." ++ arbor, x = x, y = y, teeth = teeth, module_ = module_, z = Tuple.first level, height = thickness level }


leverWheelId : Lever -> String
leverWheelId l =
    l.id ++ "-sector"


wheels : List Wheel
wheels =
    wheel "sun-year" "sun-year-wheel" Plan.sun Plan.yearTeeth Plan.yearModule Plan.wheelLevel
        :: wheel "sun-zodiac-rim" "disc-zodiac" Plan.sun Plan.yearTeeth Plan.yearModule Plan.zodiacRim
        :: List.concatMap (\a -> List.map (\c -> wheel c.id a.id a.at c.teeth c.module_ c.level) a.cogs) arbors
        ++ List.map (\l -> wheel (leverWheelId l) l.id l.pivot l.teeth l.module_ l.level) levers
        ++ List.map (\p -> wheel (p.id ++ "-cog") p.id Plan.sun p.teeth 0.1 p.level) pipeList
        ++ List.map (\r -> wheel ("sun-" ++ r.name ++ "-ring") ("sun-" ++ r.name ++ "-ring") ( 0, 0 ) Plan.ringTeeth Plan.ringModule r.level) rings


meshes : List Mesh
meshes =
    [ ( "civil-hour-drive", "sun-a1-20" )
    , ( "sun-a1-10", "sun-day-60" )
    , ( "sun-day-8", "sun-t1-44" )
    , ( "sun-t1-10", "sun-t2-89" )
    , ( "sun-t2-13", "sun-year" )
    , ( "sun-year", "sun-za-1" )
    , ( "sun-za-2", "sun-zb-1" )
    , ( "sun-zb-2", "sun-zodiac-rim" )
    , ( "sun-a1-32", "sun-si1" )
    , ( "sun-si1", "sun-si2" )
    , ( "sun-si2", "sun-ss-12" )
    ]
        ++ List.map (\p -> ( leverWheelId p.lever, p.id ++ "-cog" )) pipeList
        ++ List.concatMap
            (\( t, _, _ ) ->
                let
                    id part_ =
                        "sun-" ++ t.name ++ "-" ++ part_
                in
                [ ( "sun-" ++ t.name ++ "-lever-sector", id "a-pinion" )
                , ( id "a-wheel", id "b-pinion" )
                , ( id "b-wheel", id "i" )
                , ( id "i", id "s-12" )
                ]
            )
            backs
        ++ List.concatMap
            (\r ->
                let
                    ring =
                        "sun-" ++ r.name ++ "-ring"
                in
                [ ( ring
                  , if r.name == "sun" then
                        "sun-ss-ring"

                    else
                        "sun-" ++ r.name ++ "-s-ring"
                  )
                , ( ring, "sun-" ++ r.name ++ "-roller-1-cog" )
                , ( ring, "sun-" ++ r.name ++ "-roller-2-cog" )
                ]
            )
            rings


pivots : List Pivot
pivots =
    let
        at id ( x, y ) z side radius jewel =
            { id = "astro." ++ id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }

        ends a =
            case a.mount of
                Bearings ->
                    (if a.rod.from <= Plan.arborBack then
                        [ at (a.id ++ "-back") a.at a.rod.from -1 a.rod.radius True ]

                     else
                        []
                    )
                        ++ [ at (a.id ++ "-front") a.at (min a.rod.to Plan.bridgeFront) 1 a.rod.radius True ]

                StudInPlate ->
                    [ at (a.id ++ "-stud") a.at Plan.arborBack -1 studRadius False ]

                StudInBridge ->
                    [ at (a.id ++ "-stud") a.at Plan.arborFront 1 studRadius False ]
    in
    List.concatMap ends (yearArbors ++ List.concatMap backArbors backs)
        ++ List.concatMap
            (\r ->
                List.map (\( n, b ) -> at ("sun-" ++ r.name ++ "-roller-" ++ n) (roller b) 10.36 1 0.22 False)
                    [ ( "1", Tuple.first r.rollers ), ( "2", Tuple.second r.rollers ) ]
            )
            rings
        ++ List.map (\( name, p, _ ) -> at ("sun-" ++ name ++ "-stud") p Plan.arborBack -1 0.25 False) leverStuds
        ++ [ at "sun-year-stud" Plan.sun Plan.arborBack -1 Plan.studRadius False
           , at "sun-height-pipe-front" Plan.sun 10.36 1 0.47 True
           , at "sun-zodiac-boss" Plan.sun (Tuple.first Plan.zodiacRim) 1 Plan.zodiacRadii.inner False
           ]



-- Clearance


{-| A round-ended bar in plan between two depths: what one moving or fixed piece fills at an instant. Wheels
are taken at their tip radius.
-}
type alias Body =
    { owner : String, from : Float, to : Float, a : Point, b : Point, radius : Float }


{-| The works behind and in front of the year wheel, with the levers where they stand at `s`. The year wheel,
the rings and the disc are left out: they turn on their own axes in their own depths.
-}
bodies : State -> List Body
bodies s =
    let
        round_ owner ( from, to ) at radius =
            Body ("astro." ++ owner) from to at at radius

        cogBody owner at c =
            round_ owner c.level at (c.module_ * (toFloat c.teeth / 2 + 0.95))

        arborBodies a =
            round_ a.id ( a.rod.from, a.rod.to ) a.at a.rod.radius :: List.map (cogBody a.id a.at) a.cogs

        bar l ( from, to ) a b radius =
            Body ("astro." ++ l.id) from to a b radius

        leverBodies l =
            let
                turned =
                    swing l.track s

                move =
                    Model.turn l.pivot turned

                moved ( x, y ) =
                    ( move.x + x * cos turned - y * sin turned, move.y + x * sin turned + y * cos turned )

                finger =
                    Cam.fingerAt l.track.follower (Motion.lever l.track s)

                middle =
                    sectorMiddle l + turned

                half =
                    degrees 9 + 3 * 2 * pi / toFloat l.teeth

                tip =
                    pitchRadius l + 0.95 * l.module_

                rim i =
                    Gear.pointAt l.pivot (tip - 0.2) (middle - half + 2 * half * toFloat i / 6)

                plate level =
                    bar l level l.pivot (moved (sectorRoot l)) 0.25
                        :: List.map (\i -> bar l level (rim i) (rim (i + 1)) 0.2) (List.range 0 5)

                ( from_, to_ ) =
                    l.level
            in
            bar l l.level l.pivot finger 0.25
                :: bar l ( min to_ l.fingerTo, max from_ l.fingerTo ) finger finger Plan.fingerRadius
                :: plate l.level
                ++ (case l.upper of
                        Just high ->
                            bar l l.level l.pivot (moved (postAt l)) 0.25
                                :: bar l ( from_, Tuple.second high ) (moved (postAt l)) (moved (postAt l)) 0.2
                                :: bar l high (moved (postAt l)) (moved (sectorRoot l)) 0.25
                                :: plate high

                        Nothing ->
                            []
                   )

        pipeBodies p =
            [ round_ p.id p.level Plan.sun (0.1 * (toFloat p.teeth / 2 + 0.95)), round_ p.id ( p.from, 10.96 ) Plan.sun p.radius ]
    in
    List.concatMap arborBodies arbors
        ++ List.concatMap leverBodies levers
        ++ List.concatMap pipeBodies pipeList
        ++ List.map (\( name, at, top ) -> round_ ("sun-" ++ name ++ "-stud") ( Plan.arborBack, top ) at 0.25) leverStuds
        ++ [ round_ "sun-year-stud" ( Plan.arborBack, 9.39 ) Plan.sun Plan.studRadius ]
