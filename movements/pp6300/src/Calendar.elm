module Calendar exposing (Hands, correctors, fits, hands, parts, pose, seats, studies)

{-| The perpetual calendar's module: the drive of the 24-hour subdial, the
trigger, the grand lever on its programme cams, the day, date and month stars,
the date hand of the time side, the moon and their correctors.
-}

import Cad.Solid exposing (Solid(..))
import Calendar.Corrector as Corrector exposing (Corrector)
import Calendar.Mechanism as Mechanism
import Calendar.Motion as Motion exposing (Motion)
import Calendar.Parts as Parts exposing (Jumper, plateLow)
import Calendar.Plan as Plan exposing (Point, add, dir, level, near, plane, polar, sub)
import Civil
import Frame.Places as Places
import Going
import Kit exposing (span)
import Kit.Lever
import Kit.Print exposing (Face(..), Mark(..))
import Layout
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)
import Year


ours : String -> Part.Evidence
ours =
    Part.inferred


seenDial : String -> Part.Evidence
seenDial =
    Part.evidence Part.Photo "P300"


patent : String -> Part.Evidence
patent =
    Part.evidence Part.Patent "CH708001"


new : String -> String -> Finish -> Part.Evidence -> Solid -> Part
new id name finish evidence solid =
    Part.new { id = "calendar-" ++ id, name = name, finish = finish, evidence = evidence } solid


{-| A round staff about a point of the board.
-}
staff : Point -> Float -> Float -> Float -> Solid
staff c r from to =
    Plan.disc c (span from to) r


pipe : Point -> Float -> Float -> Float -> Float -> Solid
pipe c outer bore from to =
    Plan.ring c (span from to) outer bore


studPart : String -> String -> Point -> Float -> Float -> Part
studPart id name c r from =
    new id name Steel (ours "") (Parts.stud c { radius = r, head = r + 0.15, from = from })


{-| An arbor that ends in the bore of its hand's pipe, below the dial.
-}
post : Point -> Float -> Solid
post c to =
    Kit.union [ staff c 0.2 -0.55 0, staff c 0.3 0 to ]


{-| The outer of two arbors: a thin end in its hand's pipe, round the inner
hand's pipe, and solid from the dial's face on.
-}
sleeve : Point -> Float -> Float -> Solid
sleeve c radius to =
    Kit.revolve (Plan.at c)
        [ ( 0.35, -0.55 )
        , ( 0.4, -0.55 )
        , ( 0.4, 0 )
        , ( radius, 0 )
        , ( radius, to )
        , ( 0, to )
        , ( 0, 0 )
        , ( 0.35, 0 )
        ]



-- The 24-hour and minute subdial: three equal wheels from the centre arbor


idler1 : Point
idler1 =
    ( 0.731, 3.525 )


idler2 : Point
idler2 =
    ( 0.731, 7.125 )


phaseCentre : Float
phaseCentre =
    0


phaseIdler1 : Float
phaseIdler1 =
    Plan.mesh { from = ( 0, 0 ), to = idler1, phase = phaseCentre, driver = 36, driven = 36 }


phaseIdler2 : Float
phaseIdler2 =
    Plan.mesh { from = idler1, to = idler2, phase = phaseIdler1, driver = 36, driven = 36 }


phaseMinute : Float
phaseMinute =
    Plan.mesh { from = idler2, to = Motion.hour, phase = phaseIdler2, driver = 36, driven = 36 }


wheel36 : Point -> Float -> List Float -> Solid
wheel36 c turn holes =
    Plan.gear { at = c, teeth = 36, mate = 36, mod = 0.1, phase = turn, z = level 10, holes = holes }


{-| The centre's two driving wheels, fixed on the lower end of the centre
arbor, which ends at z 2.9.
-}
centreDrive : Solid
centreDrive =
    Kit.union
        [ wheel36 ( 0, 0 ) phaseCentre []
        , Plan.gear { at = ( 0, 0 ), teeth = 12, mate = 24, mod = 0.3, phase = 0, z = level 9, holes = [] }
        , staff ( 0, 0 ) 0.5 (level 9).low 2.9
        ]


minutePhasePinion : Float
minutePhasePinion =
    0


between : Point
between =
    polar Motion.hour 2.8 (degrees 20)


phaseBetween : Float
phaseBetween =
    Plan.mesh { from = Motion.hour, to = between, phase = minutePhasePinion, driver = 10, driven = 40 }


phaseHour : Float
phaseHour =
    Plan.mesh { from = between, to = Motion.hour, phase = phaseBetween, driver = 10, driven = 60 }


minuteArbor : Solid
minuteArbor =
    Kit.union
        [ staff Motion.hour 0.2 -0.75 3.05
        , Plan.gear { at = Motion.hour, teeth = 10, mate = 40, mod = 0.112, phase = minutePhasePinion, z = level 7, holes = [] }
        , wheel36 Motion.hour phaseMinute []
        ]


hourTube : Solid
hourTube =
    Cut
        (Kit.union
            [ sleeve Motion.hour 0.5 (level 6).high
            , Plan.gear { at = Motion.hour, teeth = 60, mate = 10, mod = 0.08, phase = phaseHour, z = level 6, holes = [] }
            ]
        )
        (Kit.drill (span 0 (level 6).high) [ ( Plan.at Motion.hour, 0.2 ) ])


minuteBetween : Solid
minuteBetween =
    Cut
        (Kit.union
            [ Plan.gear { at = between, teeth = 40, mate = 10, mod = 0.112, phase = phaseBetween, z = level 7, holes = [] }
            , Plan.gear { at = between, teeth = 10, mate = 60, mod = 0.08, phase = phaseBetween, z = plane 6 6, holes = [] }
            , staff between 0.3 (level 6).low (level 7).high
            ]
        )
        (Kit.drill (plane 6 7) [ ( Plan.at between, 0.2 ) ])



-- The trigger: a wheel once a day, cam 2 loose on it, the rocker on the cam


phaseTrigger : Float
phaseTrigger =
    Plan.mesh { from = ( 0, 0 ), to = Motion.trigger.between, phase = 0, driver = 12, driven = 24 }


phaseBig : Float
phaseBig =
    Plan.mesh { from = Motion.trigger.between, to = Motion.trigger.wheel, phase = phaseTrigger, driver = 10, driven = 120 }


triggerBetween : Solid
triggerBetween =
    let
        c =
            Motion.trigger.between
    in
    Cut
        (Kit.union
            [ Plan.gear { at = c, teeth = 24, mate = 12, mod = 0.3, phase = phaseTrigger, z = level 9, holes = [] }
            , Plan.gear { at = c, teeth = 10, mate = 120, mod = 0.096, phase = phaseTrigger, z = level 7, holes = [] }
            , staff c 0.35 (level 7).low (level 9).high
            ]
        )
        (Kit.drill (plane 7 9) [ ( Plan.at c, 0.25 ) ])


{-| Where the wheel's pin stands at midnight.
-}
pinHome : Float
pinHome =
    degrees 60


triggerPin : Point
triggerPin =
    polar Motion.trigger.wheel 0.7 pinHome


triggerWheel : Solid
triggerWheel =
    let
        c =
            Motion.trigger.wheel

        z =
            level 7

        spokes =
            List.map
                (\i ->
                    let
                        a =
                            degrees (30 + 72 * toFloat i)
                    in
                    List.map (\j -> polar c 4.9 (a + degrees (8 + 7 * toFloat j))) (List.range 0 8)
                        ++ List.map (\j -> polar c 1.4 (a + degrees (64 - 12 * toFloat j))) (List.range 0 4)
                )
                (List.range 0 4)
    in
    Kit.union
        [ Cut
            (Plan.gear { at = c, teeth = 120, mate = 10, mod = 0.096, phase = phaseBig, z = z, holes = [ 0.35 ] })
            (List.map (\outline -> Plan.prism (span (z.low - 0.1) (z.high + 0.1)) outline []) spokes)
        , Kit.Lever.lever z { path = [ ( Plan.at c, 0.2 ), ( Plan.at triggerPin, 0.2 ) ], bosses = [ ( Plan.at c, 0.7 ) ], holes = [ ( Plan.at c, 0.35 ) ] }
        , staff triggerPin 0.1 (level 6).low z.low
        ]


{-| Cam 2, with the arc slot that lets it run ahead of its pin.
-}
cam2 : Solid
cam2 =
    let
        c =
            Motion.trigger.wheel

        z =
            level 6

        slot =
            List.map (\i -> ( polar c 0.7 (pinHome - degrees (2.5 * toFloat i)), 0.115 )) (List.range 0 16)
    in
    Cut (Plan.prism z (Motion.cam2Outline 0) [ ( c, 0.35 ) ])
        [ Plan.bar (span (z.low - 0.1) (z.high + 0.1)) { path = slot, bosses = [], holes = [] } ]


rockerDayPivot : Point
rockerDayPivot =
    ( -13, 2.2 )


rockerRoller : Point
rockerRoller =
    Motion.rocker.nominal


rockerSpring : Parts.Spring
rockerSpring =
    { pivot = Motion.rocker.pivot
    , pin = polar Motion.rocker.pivot 1.6 (dir Motion.rocker.pivot rockerBend)
    , pinRadius = 0.4
    , flank = -1
    , level = 6
    }


rockerBend : Point
rockerBend =
    ( -10.2, 5 )


rocker : Solid
rocker =
    let
        p =
            Motion.rocker.pivot

        arm z path =
            Plan.bar z { path = path, bosses = [], holes = [] }
    in
    Cut
        (Kit.union
            [ staff p 0.6 (level 1).low (level 10).high
            , arm (level 6) [ ( p, 0.34 ), ( rockerBend, 0.24 ), ( rockerRoller, 0.24 ) ]
            , Plan.disc rockerRoller (level 6) 0.4
            , Plan.disc rockerSpring.pin (level 6) 0.4
            , arm (level 1) [ ( p, 0.32 ), ( rockerDayPivot, 0.22 ) ]
            , Plan.disc rockerDayPivot (level 1) 0.26
            , staff rockerDayPivot 0.12 (level 1).low (level 2).high
            , arm (level 10) [ ( p, 0.32 ), ( Motion.rocker.link, 0.24 ) ]
            , Plan.disc Motion.rocker.link (level 10) 0.35
            , staff Motion.rocker.link 0.18 (level 10).low (level 11).high
            ]
        )
        (Kit.drill (plane 1 10) [ ( Plan.at p, 0.3 ) ])


dayClick : Parts.Click
dayClick =
    { pivot = rockerDayPivot, tip = polar Motion.day 1.9 (degrees 85), star = Motion.day, level = 2 }



-- The link from the rocker to the grand lever's tail


tailHome : Point
tailHome =
    Motion.grand.tail Motion.grand.nominal


link : Solid
link =
    let
        k =
            Motion.rocker.link

        along =
            dir k tailHome

        z =
            level 11

        slot =
            [ ( polar tailHome -1.6 along, 0.22 ), ( polar tailHome 1.9 along, 0.22 ) ]
    in
    Cut
        (Kit.union
            [ Plan.bar z
                { path =
                    List.map (\q -> ( q, 0.22 ))
                        [ k, ( -12.4, 0.4 ), ( -6, -0.8 ), ( -3.5, -0.7 ), ( -1.2, -1 ), ( 1.7, -0.9 ), ( 6.2, -2.8 ), ( 7.2, -8.8 ), polar tailHome -0.7 along ]
                , bosses = [ ( k, 0.4 ), ( ( -3.5, -1.8 ), 0.3 ) ]
                , holes = [ ( k, 0.18 ) ]
                }
            , Plan.bar z { path = List.map (\( q, _ ) -> ( q, 0.45 )) slot, bosses = [], holes = [] }
            , Plan.bar z { path = [ ( ( -3.5, -0.7 ), 0.2 ), ( ( -3.5, -1.8 ), 0.2 ) ], bosses = [ ( ( -3.5, -1.8 ), 0.3 ) ], holes = [] }
            , Plan.disc ( -3.5, -1.8 ) (span (level 8).low z.low) 0.16
            ]
        )
        [ Plan.bar (span (z.low - 0.1) (z.high + 0.1)) { path = slot, bosses = [], holes = [] } ]


{-| The washer that keeps the link on the rocker's pin.
-}
linkPin : Solid
linkPin =
    staff Motion.rocker.link 0.32 (level 11).high ((level 11).high + 0.05)


linkPose : Motion -> Pose
linkPose m =
    let
        k0 =
            Motion.rocker.link

        t =
            Motion.grand.tail m.grand
    in
    Plan.pose { from = k0, to = m.link, angle = dir m.link t - dir k0 tailHome }



-- The grand lever


grandHome : Float
grandHome =
    Motion.grand.nominal


feelerHome : Point
feelerHome =
    Motion.grand.feeler grandHome


dateClickPivot : Point
dateClickPivot =
    ( 3.77, -6.8 )


moonPin : Point
moonPin =
    Motion.moonPin


grandSpring : Parts.Spring
grandSpring =
    { pivot = Motion.grand.pivot
    , pin = polar Motion.grand.pivot 2.6 (dir Motion.grand.pivot feelerHome)
    , pinRadius = 0.45
    , flank = 1
    , level = 8
    }


grandLever : Solid
grandLever =
    let
        p =
            Motion.grand.pivot

        z =
            level 8

        arm path =
            Plan.bar z { path = path, bosses = [], holes = [] }
    in
    Cut
        (Kit.union
            [ arm [ ( p, 0.55 ), ( feelerHome, 0.24 ) ]
            , arm [ ( p, 0.55 ), ( ( 9.2, -9.3 ), 0.4 ), ( ( 6, -10.2 ), 0.34 ), ( ( 3.8, -9.4 ), 0.28 ), ( moonPin, 0.24 ), ( dateClickPivot, 0.22 ) ]
            , arm [ ( p, 0.55 ), ( tailHome, 0.24 ) ]
            , Plan.disc p z 0.75
            , Plan.disc grandSpring.pin z 0.45
            , Plan.disc feelerHome z 0.3
            , staff feelerHome 0.2 (level 6).low z.low
            , Plan.disc dateClickPivot z 0.28
            , staff dateClickPivot 0.12 (level 7).low z.low
            , Plan.disc moonPin z 0.25
            , staff moonPin 0.2 z.high (level 10).high
            , Plan.disc tailHome z 0.3
            , staff tailHome 0.22 z.high (level 11).high
            ]
        )
        (Kit.drill z [ ( Plan.at p, 0.3 ) ])


dateClick : Parts.Click
dateClick =
    { pivot = dateClickPivot, tip = polar Motion.date 3.17 (degrees 20), star = Motion.date, level = 7 }



-- Stars and their arbors


starOutline : { teeth : Int, tip : Float, root : Float, phase : Float } -> Point -> Float -> List Point
starOutline o c angle =
    Plan.star c { o | phase = o.phase + angle }


dayArbor : Solid
dayArbor =
    Kit.union
        [ Plan.prism (plane 1 2) (starOutline Motion.dayStar Motion.day 0) []
        , post Motion.day (level 2).high

        -- the gold star seen over the day bridge
        , Plan.prism (Layout.Span 0.1 0.28) (starOutline Motion.dayStar Motion.day 0) []
        ]


monthArbor : Solid
monthArbor =
    Kit.union
        [ Plan.prism (plane 1 2) (starOutline Motion.monthStar Motion.month 0) []
        , post Motion.month 3.05
        , Plan.prism (level 7) (Motion.monthCamOutline Mechanism.cams) []
        , Plan.prism (level 9) decemberOutline []
        ]


decemberOutline : List Point
decemberOutline =
    List.map
        (\i ->
            let
                a =
                    toFloat i * 6

                r =
                    if a <= 12 || a >= 348 then
                        1.15

                    else if a < 18 || a > 342 then
                        1.28

                    else
                        1.4
            in
            polar Motion.month r (degrees (205 + a))
        )
        (List.range 0 59)


lastOutline : List Point
lastOutline =
    List.map
        (\i ->
            let
                a =
                    toFloat i * 3

                r =
                    if a <= 3 || a >= 357 then
                        0.9

                    else if a < 9 || a > 351 then
                        1.05

                    else
                        1.2
            in
            polar Motion.date r (degrees (58 + a))
        )
        (List.range 0 119)


dateGear : Point -> Float -> Solid
dateGear c turn =
    Plan.gear { at = c, teeth = 10, mate = 10, mod = 0.085, phase = turn, z = level 9, holes = [] }


phaseDate : Float
phaseDate =
    Plan.mesh { from = Motion.date, to = Motion.moon, phase = 0, driver = 10, driven = 10 }


dateArbor : Solid
dateArbor =
    Kit.union
        [ staff Motion.date 0.2 -0.75 (level 9).high
        , Plan.prism (level 6) Motion.snail []
        , Plan.prism (level 7) (starOutline Motion.dateStar Motion.date 0) []
        , Plan.prism (level 8) lastOutline []
        , dateGear Motion.date 0
        ]


dateShaft : Solid
dateShaft =
    Kit.union [ dateGear Motion.moon phaseDate, staff Motion.moon 0.2 (level 9).low 11.05 ]



-- Moon


moonDiscRadius : Float
moonDiscRadius =
    4.26


{-| The disc, its tube round the date shaft, and the 59-tooth star below, one
body.
-}
moonArbor : Solid
moonArbor =
    let
        disc =
            level 50
    in
    Cut
        (Kit.union
            [ Plan.prism disc (Plan.star Motion.moon { teeth = 59, tip = moonDiscRadius, root = moonDiscRadius - 0.22, phase = 0 }) []
            , staff Motion.moon 0.245 (level 10).low disc.high
            , Plan.prism (plane 10 11) (starOutline Motion.moonStar Motion.moon 0) []
            ]
        )
        (Kit.drill (span (level 10).low disc.high) [ ( Plan.at Motion.moon, 0.208 ) ])


{-| Two moons and stars, as the time dial's window shows them; the disc at age
14.75 days has a full moon at 12.
-}
moonPrint : Kit.Print.Print
moonPrint =
    let
        circle c r =
            List.map (\i -> polar c r (2 * pi * toFloat i / 32)) (List.range 0 31)

        spot r a =
            polar (Plan.at Motion.moon) r (degrees a)

        gold =
            0x00E4B765

        star ( r, a, size ) =
            Fill
                { points =
                    List.map (\i -> polar (spot r a) (size * toFloat (1 + modBy 2 (i + 1)) / 2) (2 * pi * toFloat i / 10 + pi / 2)) (List.range 0 9)
                , ink = gold
                }

        stars =
            [ ( 3.4, 0, 0.3 ), ( 2.2, 25, 0.22 ), ( 3.2, 35, 0.2 ), ( 1.4, -20, 0.2 ), ( 2.9, -32, 0.24 ), ( 1.9, 55, 0.18 ) ]
    in
    { face = TimeFace
    , marks =
        [ Fill { points = circle (spot 2.13 90) 1.37, ink = gold }
        , Fill { points = circle (spot 2.13 270) 1.37, ink = gold }
        ]
            ++ List.map star stars
            ++ List.map (\( r, a, s ) -> star ( r, a + 180, s )) stars
    }


moonClick : Parts.Click
moonClick =
    { pivot = Motion.moonLever.end, tip = polar Motion.moon 2.15 (degrees -30), star = Motion.moon, level = 11 }


moonSpring : Parts.Spring
moonSpring =
    { pivot = Motion.moonLever.pivot
    , pin = polar Motion.moonLever.pivot 0.8 (dir Motion.moonLever.pivot Motion.moonLever.end)
    , pinRadius = 0.22
    , flank = 1
    , level = 10
    }


moonLever : Solid
moonLever =
    let
        o =
            Motion.moonLever

        z =
            level 10
    in
    Plan.bar z
        { path = [ ( o.boss, 0.16 ), ( o.pivot, 0.25 ), ( o.end, 0.14 ) ]
        , bosses = [ ( o.boss, 0.25 ), ( o.pivot, 0.42 ), ( o.end, 0.24 ), ( moonSpring.pin, 0.22 ) ]
        , holes = [ ( o.pivot, 0.2 ) ]
        }
        |> (\lever -> Kit.union [ lever, staff o.end 0.12 z.low (level 11).high ])


jumpers : { day : Jumper, date : Jumper, month : Jumper, moonStar : Jumper }
jumpers =
    { day = Jumper "calendar-day-jumper" "Day" Motion.day 1.96 (degrees 270) 2.5 -1 1
    , date = Jumper "calendar-date-jumper" "Date" Motion.date 3.24 (degrees 310) 2.5 -1 7
    , month = Jumper "calendar-month-jumper" "Month" Motion.month 2.74 (degrees 150) 2.4 -1 1
    , moonStar = Jumper "calendar-moon-jumper" "Moon" Motion.moon 2.24 (degrees 200) 2.4 1 10
    }


monthClick : Parts.Click
monthClick =
    { pivot = Motion.monthLever.click, tip = polar Motion.month 2.7 (degrees 0), star = Motion.month, level = 2 }


monthSpring : Parts.Spring
monthSpring =
    { pivot = Motion.monthLever.pivot
    , pin = polar Motion.monthLever.pivot 2.2 (dir Motion.monthLever.pivot ( 3, -3.6 ))
    , pinRadius = 0.22
    , flank = 1
    , level = 6
    }


monthLever : Solid
monthLever =
    let
        o =
            Motion.monthLever

        z =
            level 6
    in
    Cut
        (Kit.union
            [ Plan.bar z
                { path =
                    List.map (\q -> ( q, 0.2 ))
                        [ o.feeler, ( 0.7, -6.6 ), o.pivot, ( 3, -3.6 ), ( 9, -3.6 ), ( 12.6, -3.1 ), o.click ]
                , bosses = [ ( o.feeler, 0.24 ), ( o.pivot, 0.5 ), ( monthSpring.pin, 0.22 ), ( o.click, 0.3 ) ]
                , holes = []
                }
            , staff o.click 0.12 (level 2).low z.low
            ]
        )
        (Kit.drill z [ ( Plan.at o.pivot, 0.25 ) ])



-- Correctors


correctors : List Corrector
correctors =
    [ { id = "calendar-day-corrector", name = "Day corrector", which = State.DayCorrector, nose = ( -17.37, 5.1 ), pivot = ( -17, 1.2 ), bend = [], end = ( -13.2, -0.1 ), tip = polar Motion.day 1.9 (degrees 200), star = Motion.day, level = 4, pawlLevel = 2, flank = -1, post = Nothing, sprung = Nothing }
    , { id = "calendar-date-corrector", name = "Date corrector", which = State.DateCorrector, nose = ( -12.68, -12.92 ), pivot = ( -3.4, -13.4 ), bend = [], end = ( -3.6, -10.5 ), tip = polar Motion.date 3.17 (degrees 200), star = Motion.date, level = 3, pawlLevel = 7, flank = -1, post = Nothing, sprung = Nothing }
    , { id = "calendar-month-corrector", name = "Month corrector", which = State.MonthCorrector, nose = ( 18.04, -1.48 ), pivot = ( 15.6, 1.6 ), bend = [ ( 17.4, 0.6 ) ], end = ( 13.6, 2.2 ), tip = polar Motion.month 2.67 (degrees 40), star = Motion.month, level = 3, pawlLevel = 2, flank = -1, post = Nothing, sprung = Nothing }
    , { id = "calendar-moon-corrector", name = "Moon corrector", which = State.MoonCorrector, nose = ( -11.62, -13.88 ), pivot = ( -6.2, -13.3 ), bend = [], end = ( -3.5, -12.8 ), tip = polar Motion.moon 4.45 (degrees 232), star = Motion.moon, level = 51, pawlLevel = 50, flank = -1, post = Just 8.1, sprung = Nothing }
    ]


moonJumper : Jumper
moonJumper =
    Jumper "calendar-moon-disc-jumper" "Moon disc" Motion.moon (moonDiscRadius + 0.24) (degrees 292) 2.2 1 50


correctorStar : State.Corrector -> Motion -> List Point
correctorStar which m =
    case which of
        State.DayCorrector ->
            starOutline Motion.dayStar Motion.day (dayTurn m)

        State.DateCorrector ->
            starOutline Motion.dateStar Motion.date (dateTurn m)

        State.MonthCorrector ->
            starOutline Motion.monthStar Motion.month (monthTurn m)

        _ ->
            Plan.star Motion.moon { teeth = 59, tip = moonDiscRadius, root = moonDiscRadius - 0.22, phase = moonTurn m }



-- Turns, counter-clockwise on the board


dayTurn : Motion -> Float
dayTurn m =
    -2 * pi * m.weekday / 7


dateTurn : Motion -> Float
dateTurn m =
    -2 * pi * (m.date - 1) / 31


monthTurn : Motion -> Float
monthTurn m =
    -2 * pi * (m.month - 1) / 12


moonTurn : Motion -> Float
moonTurn m =
    -2 * pi * (m.moon - 14.75) / 59



-- The plate and the bridges


{-| Studs of this module and the year's: where the plate is bored.
-}
bored : List ( Point, Float )
bored =
    [ ( idler1, 0.25 )
    , ( idler2, 0.25 )
    , ( between, 0.2 )
    , ( Motion.trigger.between, 0.25 )
    , ( Motion.trigger.wheel, 0.35 )
    , ( Motion.rocker.pivot, 0.3 )
    , ( Parts.springAt rockerSpring, 0.18 )
    , ( Motion.grand.pivot, 0.3 )
    , ( Parts.springAt grandSpring, 0.18 )
    , ( Motion.moonLever.pivot, 0.2 )
    , ( Parts.springAt moonSpring, 0.18 )
    , ( Motion.monthLever.pivot, 0.25 )
    , ( Parts.springAt monthSpring, 0.18 )
    , ( Motion.hour, 0.25 )
    , ( Motion.month, 0.3 )

    -- the strike's fourth wheel runs its lower pivot in this plate
    , ( ( -Layout.strike4.x, Layout.strike4.y ), 0.25 )
    ]
        ++ List.concatMap Parts.jumperStuds [ jumpers.day, jumpers.date, jumpers.month, jumpers.moonStar ]
        ++ List.concatMap Corrector.studs correctors
        ++ Year.studs
        ++ List.map (\p -> ( p, 0.35 )) pillars


plateBody : Layout.Span -> List Point -> Solid
plateBody z window =
    Cut (Kit.disc ( 0, 0 ) z 18.3)
        (Plan.prism (span (z.low - 0.1) (z.high + 0.1)) window []
            :: Kit.drill z
                (( ( 0, 0 ), 0.5 )
                    :: ( Plan.at Motion.moon, 0.5 )
                    :: List.map (\( p, r ) -> ( Plan.at p, r )) bored
                    ++ Places.calendarBores
                )
        )


plate : Solid
plate =
    let
        z =
            span plateLow 3.2

        -- left to the date repeater, which owns x 4 to 12 below y -2
        window =
            [ ( -12, -2 ), ( -4, -2 ), ( -4, -17 ), ( -12, -13.5 ) ]
    in
    Kit.union
        [ plateBody z window

        -- a tongue into the window for the date corrector's spring stud
        , Plan.bar z
            { path = [ ( dateSpringAt, 0.4 ), ( ( -3.6, Tuple.second dateSpringAt ), 0.4 ) ]
            , bosses = []
            , holes = []
            }
        ]


dateSpringAt : Point
dateSpringAt =
    List.filter (\c -> c.which == State.DateCorrector) correctors
        |> List.head
        |> Maybe.map (Corrector.springOf >> Parts.springAt)
        |> Maybe.withDefault ( 0, 0 )


{-| The main plate's openings for the module: the date shaft with the moon's
tube, and the moon's posts.
-}
seats : List Solid
seats =
    [ Plan.disc Motion.moon (span 7.2 8.2) 0.45 ]


pillars : List Point
pillars =
    [ ( -16.7, -4 ), ( -11.5, 13.2 ), ( -4.5, 16.8 ), ( 6.5, 15.8 ), ( 15.4, 7.8 ), ( 16.6, -5 ), ( 6.6, -15.8 ), ( -2.6, -17 ) ]


{-| The bridges seen from the calendar side: flat steel on pillars, between the
dial and the levers.
-}
bridgeZ : Layout.Span
bridgeZ =
    span 0.3 0.47


bridge : { path : List ( Point, Float ), bosses : List ( Point, Float ), holes : List ( Point, Float ) } -> Solid
bridge o =
    Plan.bar bridgeZ o


bridges : List { id : String, name : String, path : List ( Point, Float ), holes : List ( Point, Float ), jewels : List ( Point, Float ), ends : List Point }
bridges =
    [ { id = "bridge-day", name = "Day bridge", path = [ ( ( -16.7, -4 ), 0.9 ), ( ( -13.2, -1.6 ), 0.7 ), ( Motion.day, 1.2 ), ( ( -10.6, 3.2 ), 0.9 ), ( ( -11.5, 13.2 ), 0.9 ) ], holes = [ ( Motion.day, 0.3 ) ], jewels = [ ( Motion.day, 0.3 ) ], ends = [ ( -16.7, -4 ), ( -11.5, 13.2 ) ] }
    , { id = "bridge-hours", name = "24-hour bridge", path = [ ( ( -4.5, 16.8 ), 0.9 ), ( ( -2.6, 12.6 ), 0.7 ), ( Motion.hour, 1.5 ), ( ( 3.4, 12.8 ), 1 ), ( ( 6.5, 15.8 ), 0.9 ) ], holes = [ ( Motion.hour, 0.5 ) ], jewels = [ ( Motion.hour, 0.5 ) ], ends = [ ( -4.5, 16.8 ), ( 6.5, 15.8 ) ] }
    , { id = "bridge-month", name = "Month bridge", path = [ ( ( 15.4, 7.8 ), 0.9 ), ( ( 12.6, 4.4 ), 0.8 ), ( Motion.month, 1.2 ), ( ( 12.4, -3.4 ), 0.8 ), ( ( 16.6, -5 ), 0.9 ) ], holes = [ ( Motion.month, 0.3 ) ], jewels = [ ( Motion.month, 0.3 ) ], ends = [ ( 15.4, 7.8 ), ( 16.6, -5 ) ] }
    , { id = "bridge-date", name = "Date bridge", path = [ ( ( 6.6, -15.8 ), 0.9 ), ( ( 3.2, -11.8 ), 0.8 ), ( Motion.date, 1.2 ), ( ( -1.6, -13.4 ), 0.9 ), ( ( -2.6, -17 ), 0.9 ) ], holes = [ ( Motion.date, 0.34 ) ], jewels = [ ( Motion.date, 0.34 ) ], ends = [ ( 6.6, -15.8 ), ( -2.6, -17 ) ] }
    ]


screwHead : Solid
screwHead =
    Kit.screw { head = 0.55, headHeight = 0.22, shank = 0.2, length = 0.17 }


bridgeParts : List Part
bridgeParts =
    List.concatMap
        (\b ->
            new b.id
                b.name
                Nickel
                (seenDial "flat bridges and jewels show on the movement's calendar face; these outlines are ours")
                (Cut
                    (bridge { path = b.path, bosses = List.map (\( p, r ) -> ( p, r + 0.6 )) b.jewels, holes = [] })
                    (Kit.drill bridgeZ
                        (List.map (\( p, r ) -> ( Plan.at p, r + 0.4 )) b.jewels ++ List.map (\p -> ( Plan.at p, 0.2 )) b.ends)
                    )
                )
                :: List.map
                    (\( p, r ) ->
                        new (b.id ++ "-jewel")
                            (b.name ++ " jewel")
                            Ruby
                            (seenDial "size is ours")
                            (Kit.jewel { radius = r + 0.4, hole = r, z = span 0 (bridgeZ.high - bridgeZ.low) })
                            |> Part.at (Pose.move (Tuple.first (Plan.at p)) (Tuple.second p) bridgeZ.low)
                    )
                    b.jewels
                ++ List.indexedMap
                    (\i p ->
                        new (b.id ++ "-screw-" ++ String.fromInt i) (b.name ++ " screw") Steel (ours "") screwHead
                            |> Part.at (Kit.facing { up = False, turn = toFloat i * 1.9 } ( Tuple.first (Plan.at p), Tuple.second p, bridgeZ.low ))
                    )
                    b.ends
        )
        bridges


pillarPart : Int -> Point -> Part
pillarPart i p =
    new ("pillar-" ++ String.fromInt i)
        "Bridge pillar"
        Steel
        (ours "")
        (Cut (staff p 0.35 bridgeZ.high 3.2) [])



-- Assembly


parts : List Part
parts =
    bridgeParts
        ++ List.indexedMap pillarPart pillars
        ++ [ new "date-arbor" "Date star, snail and date gear" Steel (ours "31 teeth is the date; shape is ours") dateArbor
           , new "day-star" "Day star" Gilt (seenDial "seven points at 9 o'clock, radius") dayArbor
           , new "month-star" "Month star and programme cam" Steel (patent "12-tooth star with the month cam and the December cam; radii are ours") monthArbor
           ]
        ++ List.concatMap (Parts.jumperParts (ours "")) [ jumpers.day, jumpers.date, jumpers.month, jumpers.moonStar ]
        ++ [ new "hour-tube" "24-hour wheel and tube" Brass (ours "60 teeth") hourTube
           , new "minute-arbor" "24-hour subdial minute arbor" Steel (ours "") minuteArbor
           , new "minute-between" "24-hour motion wheel" Brass (ours "40 and 10 teeth") minuteBetween
           , new "minute-between-stud" "24-hour motion stud" Steel (ours "") (Parts.stud between { radius = 0.2, head = 0.35, from = (level 6).low })
           , new "idler-1" "First subdial idler" Brass (ours "36 teeth") (wheel36 idler1 phaseIdler1 [ 0.25 ])
           , studPart "idler-1-stud" "First subdial idler stud" idler1 0.25 (level 10).low
           , new "idler-2" "Second subdial idler" Brass (ours "36 teeth") (wheel36 idler2 phaseIdler2 [ 0.25 ])
           , studPart "idler-2-stud" "Second subdial idler stud" idler2 0.25 (level 10).low
           , new "centre-drive" "Driving wheels on the centre arbor" Brass (ours "36 and 12 teeth") centreDrive
           , new "trigger-between" "Trigger intermediate wheel" Brass (ours "24 and 10 teeth") triggerBetween
           , studPart "trigger-between-stud" "Trigger intermediate stud" Motion.trigger.between 0.25 (level 7).low
           , new "trigger-wheel" "24-hour trigger wheel" Brass (patent "wheel 1, fine toothed; 120 teeth are ours") triggerWheel
           , new "trigger-cam" "Trigger cam, loose on the 24-hour wheel" Steel (patent "cam 2 with its pin in an arc slot; profile is ours") cam2
           , studPart "trigger-stud" "24-hour wheel stud" Motion.trigger.wheel 0.35 (level 6).low
           , new "rocker" "Trigger rocker with day arm" Steel (patent "rocker 3 and its extension; shape is ours") rocker
           , new "rocker-stud" "Rocker stud" Steel (ours "") (Parts.stud Motion.rocker.pivot { radius = 0.3, head = 0.65, from = (level 1).low })
           , new "rocker-spring" "Trigger spring" Steel (patent "spring 4") (Parts.spring rockerSpring)
           , new "rocker-spring-stud" "Trigger spring stud" Steel (ours "") (Parts.springStud rockerSpring)
           , new "day-pawl" "Day pawl" Steel (ours "") (Parts.click dayClick)
           , new "link" "Grand lever control" Steel (patent "control 6; shape is ours") link
           , new "link-pin" "Grand lever control pin" Steel (ours "") linkPin
           , new "grand-lever" "Grand lever" Steel (patent "grand lever 7 with feeler 7.2 and click 7.3; shape is ours") grandLever
           , studPart "grand-lever-stud" "Grand lever stud" Motion.grand.pivot 0.3 (level 8).low
           , new "grand-spring" "Grand lever spring" Steel (ours "") (Parts.spring grandSpring)
           , new "grand-spring-stud" "Grand lever spring stud" Steel (ours "") (Parts.springStud grandSpring)
           , new "date-pawl" "Date pawl" Steel (ours "") (Parts.click dateClick)
           , new "month-lever" "Month lever" Steel (patent "month lever 10; shape is ours") monthLever
           , studPart "month-lever-stud" "Month lever stud" Motion.monthLever.pivot 0.25 (level 6).low
           , new "month-spring" "Month lever spring" Steel (ours "") (Parts.spring monthSpring)
           , new "month-spring-stud" "Month lever spring stud" Steel (ours "") (Parts.springStud monthSpring)
           , new "month-pawl" "Month pawl" Steel (ours "") (Parts.click monthClick)
           , new "date-shaft" "Date hand shaft" Steel (ours "geared 1:1 from the date star") dateShaft
           , new "moon-disc" "Moon disc, 59 teeth" (Lacquer 0x001C2E55) (Part.evidence Part.Photo "B51" "two moons and stars, disc radius; 59 teeth are ours") moonArbor
                |> Part.printed moonPrint
           , new "moon-lever" "Moon lever" Steel (ours "") moonLever
           , studPart "moon-lever-stud" "Moon lever stud" Motion.moonLever.pivot 0.2 (level 10).low
           , new "moon-spring" "Moon lever spring" Steel (ours "") (Parts.spring moonSpring)
           , new "moon-spring-stud" "Moon lever spring stud" Steel (ours "") (Parts.springStud moonSpring)
           , new "moon-pawl" "Moon pawl" Steel (ours "") (Parts.click moonClick)
           ]
        ++ Parts.jumperParts (ours "") moonJumper
        ++ List.concatMap (Corrector.parts (ours "the case position is measured; the lever is ours")) correctors
        ++ [ new "plate" "Calendar module plate" Nickel (ours "") plate ]


pose : State -> List ( String, Pose )
pose state =
    let
        m =
            Motion.motion state

        -- fixed to the centre arbor, which steps with the beat and turns in hand setting
        centre =
            -2 * pi * (Going.hands state).seconds / 3600

        spin p a =
            Pose.turn (Plan.at p) a

        jumpers_ =
            Parts.jumperPoses jumpers.day (starOutline Motion.dayStar Motion.day (dayTurn m))
                ++ Parts.jumperPoses jumpers.date (starOutline Motion.dateStar Motion.date (dateTurn m))
                ++ Parts.jumperPoses jumpers.month (starOutline Motion.monthStar Motion.month (monthTurn m))
                ++ Parts.jumperPoses jumpers.moonStar (starOutline Motion.moonStar Motion.moon (moonTurn m))
                ++ Parts.jumperPoses moonJumper (correctorStar State.MoonCorrector m)

        rockerTurn =
            Plan.turn Motion.rocker.pivot m.rocker

        onRocker =
            Plan.rotateAbout Motion.rocker.pivot m.rocker

        onGrand =
            Plan.rotateAbout Motion.grand.pivot (m.grand - grandHome)

        onMonth =
            Plan.rotateAbout Motion.monthLever.pivot m.monthLever

        onMoon =
            Plan.rotateAbout Motion.moonLever.pivot m.moonLever

        correctorPose c =
            let
                push =
                    case m.press of
                        Just ( which, t ) ->
                            if which == c.which then
                                clamp 0 1 (min (t / 0.4) ((1 - t) / 0.4))

                            else
                                0

                        Nothing ->
                            0
            in
            Corrector.poses c push (correctorStar c.which m)
    in
    [ ( "calendar-centre-drive", spin ( 0, 0 ) centre )
    , ( "calendar-idler-1", spin idler1 -centre )
    , ( "calendar-idler-2", spin idler2 centre )
    , ( "calendar-minute-arbor", spin Motion.hour -centre )
    , ( "calendar-minute-between", spin between (centre / 4) )
    , ( "calendar-hour-tube", spin Motion.hour (-centre / 24) )
    , ( "calendar-trigger-between", spin Motion.trigger.between (-centre / 2) )
    , ( "calendar-trigger-wheel", spin Motion.trigger.wheel (-2 * pi * State.secondsOfDay state / 86400) )
    , ( "calendar-trigger-cam", Plan.turn Motion.trigger.wheel (degrees m.cam) )
    , ( "calendar-rocker", rockerTurn )
    , ( "calendar-rocker-spring", Parts.springPose rockerSpring (onRocker rockerSpring.pin) )
    , ( "calendar-day-pawl", Parts.clickPose dayClick (onRocker dayClick.pivot) (starOutline Motion.dayStar Motion.day (dayTurn m)) )
    , ( "calendar-link", linkPose m )
    , ( "calendar-link-pin", Pose.move (Tuple.first (Plan.at m.link) - Tuple.first (Plan.at Motion.rocker.link)) (Tuple.second m.link - Tuple.second Motion.rocker.link) 0 )
    , ( "calendar-grand-lever", Plan.turn Motion.grand.pivot (m.grand - grandHome) )
    , ( "calendar-grand-spring", Parts.springPose grandSpring (onGrand grandSpring.pin) )
    , ( "calendar-date-pawl", Parts.clickPose dateClick (onGrand dateClick.pivot) (starOutline Motion.dateStar Motion.date (dateTurn m)) )
    , ( "calendar-month-lever", Plan.turn Motion.monthLever.pivot m.monthLever )
    , ( "calendar-month-spring", Parts.springPose monthSpring (onMonth monthSpring.pin) )
    , ( "calendar-month-pawl", Parts.clickPose monthClick (onMonth monthClick.pivot) (starOutline Motion.monthStar Motion.month (monthTurn m)) )
    , ( "calendar-day-star", Plan.turn Motion.day (dayTurn m) )
    , ( "calendar-month-star", Plan.turn Motion.month (monthTurn m) )
    , ( "calendar-date-arbor", Plan.turn Motion.date (dateTurn m) )
    , ( "calendar-date-shaft", Plan.turn Motion.moon -(dateTurn m) )
    , ( "calendar-moon-disc", Plan.turn Motion.moon (moonTurn m) )
    , ( "calendar-moon-lever", Plan.turn Motion.moonLever.pivot m.moonLever )
    , ( "calendar-moon-spring", Parts.springPose moonSpring (onMoon moonSpring.pin) )
    , ( "calendar-moon-pawl", Parts.clickPose moonClick (onMoon moonClick.pivot) (starOutline Motion.moonStar Motion.moon (moonTurn m)) )
    ]
        ++ jumpers_
        ++ List.concatMap correctorPose correctors


fits : List Fit
fits =
    []



-- What the hands show


{-| Each hand's angle, clockwise from 12 o'clock as seen on its own face, as
the mechanism under it stands. `date` also drives the time side's date hand;
`moon` is the disc's turn, clockwise on the time side, 0 at full moon.
-}
type alias Hands =
    { hour24 : Float
    , minute : Float
    , day : Float
    , month : Float
    , date : Float
    , leapYear : Float
    , moon : Float
    }


hands : State -> Hands
hands state =
    let
        m =
            Motion.motion state

        s =
            State.secondsOfDay state

        frac period x =
            x - period * toFloat (floor (x / period))
    in
    { hour24 = frac (2 * pi) (pi + 2 * pi * s / 86400)
    , minute = 2 * pi * frac 1 (toFloat (floor (s * 7 + 1.0e-6)) / (7 * 3600))
    , day = frac (2 * pi) -(dayTurn m)
    , month = frac (2 * pi) -(monthTurn m)
    , date = frac (2 * pi) (2 * pi / 31 - dateTurn m)
    , leapYear = frac (2 * pi) (pi / 2 * m.year - pi / 4)
    , moon = -(moonTurn m)
    }



-- Studies


{-| A watch set right the day before, at a civil time.
-}
watch : String -> State
watch text =
    let
        t =
            Maybe.withDefault 0 (Civil.parse text)
    in
    State.initial (t - 86400) |> (\s -> { s | seconds = t })


midnight : String -> List State
midnight day =
    let
        base =
            watch (day ++ "T00:00")
    in
    List.map (\d -> { base | seconds = base.seconds + d })
        [ -3600, -1, 0, 0.04, 0.08, 0.1, 0.12, 0.16, 0.2, 0.25, 0.3, 0.35, 0.4, 900, 2400, 4800, 7200, 9700 ]


daylong : String -> List State
daylong day =
    let
        base =
            watch (day ++ "T00:00")
    in
    List.map (\i -> { base | seconds = base.seconds + 3600 * toFloat i + 17 }) (List.range 3 23)


pressed : State.Corrector -> String -> List State
pressed which text =
    let
        s =
            watch text

        before =
            s.calendar

        today =
            floor (s.seconds / 86400)

        after =
            Mechanism.rest today (Mechanism.correct which (Mechanism.settle Mechanism.cams before today))
    in
    List.map (\t -> { s | calendar = after, press = Just { corrector = which, elapsed = 0.8 * t, before = before } })
        [ 0, 0.1, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9 ]


{-| Eight moments across a tooth of each mesh: its period in seconds.
-}
meshing : List State
meshing =
    let
        base =
            watch "2027-06-10T10:00"

        across period =
            List.map (\i -> { base | seconds = base.seconds + period * toFloat i / 8 }) (List.range 1 8)
    in
    List.concatMap across [ 100, 300, 900 ]


studies : List Study
studies =
    [ { name = "calendar trains", states = meshing }
    , { name = "ordinary day", states = midnight "2027-06-10" ++ daylong "2027-06-10" }
    , { name = "end of a short February", states = midnight "2027-03-01" }
    , { name = "end of a leap February", states = midnight "2028-03-01" }
    , { name = "29 February, leap year", states = midnight "2028-02-29" }
    , { name = "end of April", states = midnight "2027-05-01" }
    , { name = "end of January", states = midnight "2027-02-01" }
    , { name = "31 December", states = midnight "2027-12-31" ++ daylong "2027-12-31" }
    , { name = "new year", states = midnight "2028-01-01" }
    , { name = "new century", states = daylong "2099-12-31" ++ midnight "2100-01-01" }
    , { name = "correctors"
      , states =
            pressed State.DayCorrector "2027-06-10T10:00"
                ++ pressed State.DateCorrector "2027-06-10T10:00"
                ++ pressed State.DateCorrector "2027-01-31T10:00"
                ++ pressed State.MonthCorrector "2027-01-31T10:00"
                ++ pressed State.MonthCorrector "2027-02-10T10:00"
                ++ pressed State.MoonCorrector "2027-06-10T10:00"
                ++ pressed State.YearForward "2029-06-10T10:00"
                ++ pressed State.YearBack "2030-01-10T10:00"
      }
    ]
