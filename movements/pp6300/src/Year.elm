module Year exposing (correctors, digits, fits, parts, pose, studies, studs, wheelCount)

{-| The four-digit year of CH 708 001: a click on the trigger rocker steps the
year star on 31 December, and a train of wheels turns two pairs of concentric
figure discs. The units wheel's thick tooth, a pin, steps the tens, and so on
to the thousands, so that 2099 runs to 2100. The leap cycle is the four-year
cam on the units wheel; the leap-year hand is on the year star.
-}

import Cad.Solid exposing (Solid(..))
import Calendar.Corrector as Corrector exposing (Corrector)
import Calendar.Mechanism as Mechanism
import Calendar.Motion as Motion
import Calendar.Parts as Parts exposing (Jumper)
import Calendar.Plan as Plan exposing (Point, add, dir, level, near, polar, sub)
import Kit exposing (span)
import Kit.Print exposing (Mark(..))
import Layout
import Part exposing (Finish(..), Fit, Part, Study)
import Pose exposing (Pose)
import State exposing (State)


ours : String -> Part.Evidence
ours =
    Part.inferred


patent : String -> Part.Evidence
patent =
    Part.evidence Part.Patent "CH708001"


picture : String -> Part.Evidence
picture =
    Part.evidence Part.Photo "P300"


new : String -> String -> Finish -> Part.Evidence -> Solid -> Part
new id name finish evidence solid =
    Part.new { id = "year-" ++ id, name = name, finish = finish, evidence = evidence } solid


staff : Point -> Float -> Float -> Float -> Solid
staff c r from to =
    Plan.disc c (span from to) r


bored : Point -> Float -> Float -> Float -> Solid -> Solid
bored c r from to solid =
    Cut solid (Kit.drill (span from to) [ ( Plan.at c, r ) ])



-- Places


{-| The two arbors of the figure discs, as seen from the calendar side.
-}
units : Point
units =
    ( 4.6, 0 )


hundreds : Point
hundreds =
    ( -4.6, 0 )


gearModule : Float
gearModule =
    0.34


{-| Centres of two ten-tooth wheels.
-}
reach : Float
reach =
    10 * gearModule


idler2 : Point
idler2 =
    ( 1.7, -(sqrt (reach ^ 2 - 2.9 ^ 2)) )


idler3 : Point
idler3 =
    ( -1.7, Tuple.second idler2 )


bigModule : Float
bigModule =
    0.45


idler5 : Point
idler5 =
    polar hundreds (10 * bigModule) (degrees 200)


{-| The year wheel between the units pinion and the four-year pinion.
-}
yearWheel : Point
yearWheel =
    Plan.meshingCircle -1 units reach Motion.month (9 * gearModule)


middle : Point
middle =
    polar yearWheel (12.5 * gearModule) (degrees -80.4)


compound : Point
compound =
    polar middle (11 * gearModule) (degrees 214)


starMate : Point
starMate =
    Plan.meshingCircle 1 compound (13 * gearModule) Motion.date (10 * gearModule)


correction : Point
correction =
    polar middle (12.5 * gearModule) (degrees -39)


{-| Where the year wheel's cock is screwed to the plate.
-}
cockFoot : Point
cockFoot =
    ( 8.8, 2.6 )


yearCock : Solid
yearCock =
    bored yearWheel 0.2 (level 5).low (level 5).high <|
        bored cockFoot 0.22 (level 5).low (level 5).high <|
            Plan.bar (level 5) { path = [ ( yearWheel, 0.3 ), ( cockFoot, 0.3 ) ], bosses = [ ( yearWheel, 0.42 ), ( cockFoot, 0.45 ) ], holes = [] }



-- Resting turns of the wheels, in the model. Each wheel that carries has a
-- tooth under its pin: the thick tooth.


{-| The pin's heading from its wheel in the model, at count 0.
-}
pinTurn : Carry -> Float
pinTurn o =
    pi - (dir o.from o.to + o.sense * degrees 18)


phase24 : Float
phase24 =
    pinTurn tensDrive


phase301 : Float
phase301 =
    pinTurn hundredsDrive - 2 * dir (Plan.at idler2) (Plan.at idler3) + 2 * dir (Plan.at units) (Plan.at idler2)


phase304 : Float
phase304 =
    2 * dir (Plan.at hundreds) (Plan.at idler5) + pi - pi / 10 - pinTurn thousandsDrive


phase30 : Float
phase30 =
    Plan.mesh { from = yearWheel, to = units, phase = phase24, driver = 10, driven = 10 }


phase13 : Float
phase13 =
    Plan.mesh { from = yearWheel, to = Motion.month, phase = phase24, driver = 10, driven = 8 }


phase23 : Float
phase23 =
    Plan.mesh { from = yearWheel, to = middle, phase = phase24, driver = 10, driven = 15 }


phase39 : Float
phase39 =
    Plan.mesh { from = middle, to = correction, phase = phase23, driver = 15, driven = 10 }


phase22 : Float
phase22 =
    Plan.mesh { from = middle, to = compound, phase = phase23, driver = 15, driven = 7 }


phase21 : Float
phase21 =
    Plan.mesh { from = compound, to = starMate, phase = 0, driver = 14, driven = 12 }


phase20 : Float
phase20 =
    Plan.mesh { from = starMate, to = Motion.date, phase = phase21, driver = 12, driven = 8 }


phase302 : Float
phase302 =
    Plan.mesh { from = units, to = idler2, phase = phase301, driver = 10, driven = 10 }


phase303 : Float
phase303 =
    Plan.mesh { from = idler2, to = idler3, phase = phase302, driver = 10, driven = 10 }


phase305 : Float
phase305 =
    Plan.mesh { from = hundreds, to = idler5, phase = phase304, driver = 10, driven = 10 }


ten : Point -> Float -> Float -> Int -> Solid
ten c turn mod lvl =
    Plan.gear { at = c, teeth = 10, mate = 10, mod = mod, phase = turn, z = level lvl, holes = [] }



-- The pin that carries to the next disc


pinRadius : Float
pinRadius =
    0.12


{-| From the driver's centre to its pin, and the tip radius of the driven star.
-}
pinReach : Float -> Float
pinReach centres =
    centres / (2 * cos (degrees 18))


{-| How far (radians) the driven star has turned with the pin `a` past the line
of centres.
-}
driven : Float -> Float -> Float
driven centres a =
    clamp (degrees -18) (degrees 18) (atan2 (pinReach centres * sin a) (centres - pinReach centres * cos a))


{-| The part of a step the driven disc has made when the driver has made `f` of
the step that carries.
-}
carried : Float -> Float -> Float
carried centres f =
    (driven centres (degrees 36 * (f - 0.5)) + degrees 18) / degrees 36


type alias Carry =
    { from : Point, to : Point, sense : Float }


tensDrive : Carry
tensDrive =
    { from = yearWheel, to = units, sense = -1 }


hundredsDrive : Carry
hundredsDrive =
    { from = idler3, to = hundreds, sense = 1 }


thousandsDrive : Carry
thousandsDrive =
    { from = idler5, to = hundreds, sense = 1 }


{-| A ten-slot star. In the star's own frame the pin goes in and out along
one radius while it is inside the tips, so the slots are straight with flared
mouths; `sense` is the driver's turn, 1 counter-clockwise on the board.
-}
carryStar : Carry -> Int -> Solid
carryStar o lvl =
    let
        centres =
            near o.from o.to

        tip =
            pinReach centres

        bottom =
            centres - tip - pinRadius - 0.025

        z =
            level lvl

        w =
            pinRadius + 0.025

        slot k =
            let
                a =
                    dir o.to o.from + o.sense * degrees 18 + degrees (36 * toFloat k)

                corner r side =
                    add (polar o.to r a) (Kit.rotate a ( 0, side ))
            in
            Plan.prism (span (z.low - 0.1) (z.high + 0.1))
                [ corner bottom -w, corner (tip - 0.22) -w, corner (tip + 0.15) -0.36, corner (tip + 0.15) 0.36, corner (tip - 0.22) w, corner bottom w ]
                []
    in
    Cut (Plan.disc o.to z tip) (List.map slot (List.range 0 9))


{-| The star's outline for its jumper: the rim, less the slots.
-}
starRim : Carry -> List Point
starRim o =
    let
        tip =
            pinReach (near o.from o.to)

        slot =
            dir o.to o.from + o.sense * degrees 18

        half =
            asin ((pinRadius + 0.025) / tip)
    in
    List.concatMap
        (\k ->
            let
                a =
                    slot + degrees (36 * toFloat k)
            in
            [ polar o.to tip (a - half)
            , polar o.to (tip * 0.9) (a - half * 0.8)
            , polar o.to (tip * 0.87) a
            , polar o.to (tip * 0.9) (a + half * 0.8)
            , polar o.to tip (a + half)
            ]
                ++ List.map (\i -> polar o.to tip (a + half + (degrees 36 - 2 * half) * toFloat i / 8)) (List.range 1 7)
        )
        (List.range 0 9)


{-| Where a driver's pin stands at the driver's count 0: the middle of its
carrying step is between 9 and 10.
-}
pinAt : Carry -> Point
pinAt o =
    polar o.from (pinReach (near o.from o.to)) (dir o.from o.to - o.sense * degrees (36 * 9.5))


pin : Carry -> Layout.Span -> Solid
pin o z =
    staff (pinAt o) pinRadius z.low z.high



-- The discs


capZ : Layout.Span
capZ =
    span 0.28 0.48


discZ : Layout.Span
discZ =
    span 0.5 0.7


{-| The figures 0 to 9 of one ring, as seen from the calendar side: the window
is at the middle of the watch, and `sense` is the way the figures run round.
-}
figures : Point -> { radius : Float, window : Float, sense : Float } -> List Mark
figures c o =
    List.map
        (\k ->
            let
                a =
                    o.sense * degrees (36 * toFloat k)
            in
            Text { at = polar c o.radius (o.window + a), size = 1.35, turn = a, ink = 0x004A2410, text = String.fromInt k }
        )
        (List.range 0 9)


innerDisc : Point -> Solid
innerDisc c =
    Plan.ring c discZ 3.27 0.5


{-| An outer ring with its web and tube, and what turns with the tube.
-}
outerRing : Point -> Float -> List Solid -> Solid
outerRing c top wheels =
    let
        web =
            span 0.72 0.89

        arm i =
            Plan.bar web { path = [ ( polar c 0.6 (degrees (toFloat i * 72 + 20)), 0.22 ), ( polar c 3.9 (degrees (toFloat i * 72 + 20)), 0.22 ) ], bosses = [], holes = [] }
    in
    bored c 0.5 web.low top <|
        Kit.union
            ([ Plan.ring c (span discZ.low web.high) 4.56 3.33
             , Plan.ring c web 0.9 0.5
             , Plan.ring c (span web.low top) 0.75 0.5
             ]
                ++ List.map arm (List.range 0 4)
                ++ wheels
            )


{-| The inner arbor of a pair: its gold star cap, and what sits above.
-}
innerArbor : Point -> Float -> List Solid -> Solid
innerArbor c top wheels =
    bored c 0.3 capZ.low top <|
        Kit.union
            ([ Plan.prism capZ (Plan.star c { teeth = 10, tip = 1.25, root = 0.85, phase = 0 }) []
             , staff c 0.5 capZ.low top
             ]
                ++ wheels
            )


tensRing : Solid
tensRing =
    outerRing units (level 2).high [ ten units phase301 gearModule 1, carryStar tensDrive 2 ]


hundredsRing : Solid
hundredsRing =
    outerRing hundreds (level 3).high [ carryStar hundredsDrive 2, ten hundreds phase304 bigModule 3 ]


unitsArbor : Solid
unitsArbor =
    innerArbor units (level 4).high [ ten units phase30 gearModule 4 ]


thousandsArbor : Solid
thousandsArbor =
    innerArbor hundreds (level 4).high [ carryStar thousandsDrive 4 ]



-- The train


gearPart : Point -> Float -> List Solid -> Int -> Int -> Solid
gearPart c bore solids from to =
    bored c bore (level from).low (level to).high (Kit.union (staff c (bore + 0.2) (level from).low (level to).high :: solids))


wheel : Point -> Float -> Int -> Int -> Int -> Solid
wheel c turn teeth mate lvl =
    Plan.gear { at = c, teeth = teeth, mate = mate, mod = gearModule, phase = turn, z = level lvl, holes = [] }


idlerTwo : Solid
idlerTwo =
    gearPart idler2 0.2 [ ten idler2 phase302 gearModule 1 ] 1 1


idlerThree : Solid
idlerThree =
    gearPart idler3 0.2 [ ten idler3 phase303 gearModule 1, pin hundredsDrive (span (level 1).low (level 2).high) ] 1 1


idlerFive : Solid
idlerFive =
    gearPart idler5 0.2 [ ten idler5 phase305 bigModule 3, pin thousandsDrive (span (level 3).low (level 4).high) ] 3 3


yearWheelSolid : Solid
yearWheelSolid =
    gearPart yearWheel 0.2 [ wheel yearWheel phase24 10 10 4, pin tensDrive (span (level 2).low (level 4).high) ] 4 4


{-| The four-year pinion and cam, a sleeve round the month arbor.
-}
fourYear : Solid
fourYear =
    bored Motion.month 0.3 (level 4).low (level 6).high <|
        Kit.union
            [ wheel Motion.month phase13 8 10 4
            , staff Motion.month 0.6 (level 4).low (level 6).high
            , Plan.prism (level 6) (Motion.yearCamOutline Mechanism.cams) []
            ]


middleWheel : Solid
middleWheel =
    gearPart middle 0.25 [ wheel middle phase23 15 10 4 ] 4 4


compoundWheel : Solid
compoundWheel =
    gearPart compound 0.2 [ wheel compound phase22 7 15 4, wheel compound 0 14 12 5 ] 4 5


starMateWheel : Solid
starMateWheel =
    gearPart starMate 0.2 [ wheel starMate phase21 12 14 5 ] 5 5


{-| The year star on the leap-year hand's tube, which runs round the date
arbor out to the dial. Its eight teeth mesh with the wheel before it and take
the click.
-}
leapArbor : Solid
leapArbor =
    Cut
        (Kit.union
            [ wheel Motion.date phase20 8 12 5
            , Kit.revolve (Plan.at Motion.date)
                [ ( 0.35, -0.55 )
                , ( 0.4, -0.55 )
                , ( 0.4, 0.1 )
                , ( 0.34, 0.1 )
                , ( 0.34, (level 5).high )
                , ( 0, (level 5).high )
                , ( 0, 0 )
                , ( 0.35, 0 )
                ]
            ]
        )
        (Kit.drill (span 0 (level 5).high) [ ( Plan.at Motion.date, 0.2 ) ])


{-| The year star's teeth as its followers meet them.
-}
starRimPoints : Float -> List Point
starRimPoints turn =
    List.map (Plan.rotateAbout Motion.date turn) starTeeth


starTeeth : List Point
starTeeth =
    Plan.gearPoints { at = Motion.date, teeth = 8, mate = 12, mod = gearModule, phase = phase20 }


ratchetPoints : Float -> List Point
ratchetPoints turn =
    Plan.star correction { teeth = 10, tip = 1.9, root = 1.4, phase = degrees 10 + turn }


correctionArbor : Solid
correctionArbor =
    let
        ratchet lvl =
            Plan.prism (level lvl) (ratchetPoints 0) []
    in
    gearPart correction 0.2 [ ratchet 3, wheel correction phase39 10 15 4, ratchet 5 ] 3 5



-- The year lever and the click


yearLeverSpring : Parts.Spring
yearLeverSpring =
    { pivot = Motion.yearLever.pivot
    , pin = polar Motion.yearLever.pivot 2 (dir Motion.yearLever.pivot Motion.yearLever.december)
    , pinRadius = 0.3
    , flank = 1
    , level = 9
    }


yearLever : Solid
yearLever =
    let
        o =
            Motion.yearLever

        z =
            level 9

        arm to =
            Plan.bar z { path = [ ( o.pivot, 0.3 ), ( to, 0.18 ) ], bosses = [], holes = [] }
    in
    bored o.pivot 0.22 z.low z.high <|
        Kit.union
            [ Plan.bar z { path = [ ( o.pivot, 0.25 ), ( ( 1, -5.9 ), 0.18 ), ( o.last, 0.18 ) ], bosses = [], holes = [] }
            , arm o.december
            , Plan.bar z { path = [ ( ( 1, -5.9 ), 0.18 ), ( o.pin, 0.18 ) ], bosses = [], holes = [] }
            , Plan.disc o.pivot z 0.55
            , Plan.disc yearLeverSpring.pin z 0.3
            , Plan.disc o.december z 0.15
            , Plan.disc o.last z 0.22
            , staff o.last 0.15 (level 8).low z.low
            , Plan.disc o.pin z 0.22
            , staff o.pin 0.12 (level 5).low z.low
            ]


linkPinAt : Point
linkPinAt =
    Motion.clickLever.input


clickLever : Solid
clickLever =
    let
        o =
            Motion.clickLever

        z =
            level 8

        along =
            dir o.pivot linkPinAt

        slot =
            [ ( polar o.pivot 1.1 along, 0.17 ), ( polar o.pivot 2.6 along, 0.17 ) ]
    in
    Cut
        (Kit.union
            [ Plan.bar z { path = [ ( polar o.pivot 2.7 along, 0.34 ), ( o.pivot, 0.34 ), ( o.end, 0.2 ) ], bosses = [ ( o.pivot, 0.45 ) ], holes = [] }
            , Plan.disc o.end z 0.24
            , staff o.end 0.12 (level 5).low z.low
            ]
        )
        (Plan.bar (span (z.low - 0.1) (z.high + 0.1)) { path = slot, bosses = [], holes = [] }
            :: Kit.drill z [ ( Plan.at o.pivot, 0.2 ) ]
        )


yearClick : Parts.Click
yearClick =
    { pivot = Motion.clickLever.end, tip = polar Motion.date 1.86 (degrees 130), star = Motion.date, level = 5 }



-- Jumpers


jumpers : { units : Jumper, tens : Jumper, hundreds : Jumper, thousands : Jumper, star : Jumper }
jumpers =
    let
        -- a slot's direction from the star's centre, at rest
        slot o k =
            dir o.to o.from + o.sense * degrees 18 + degrees (36 * k)
    in
    { units = Jumper "year-units-jumper" "Units" units 2.3 (degrees 108) 2 -1 4
    , tens = Jumper "year-tens-jumper" "Tens" units (pinReach reach + 0.24) (slot tensDrive 4) 2.2 -1 2
    , hundreds = Jumper "year-hundreds-jumper" "Hundreds" hundreds (pinReach reach + 0.24) (slot hundredsDrive 7) 2.2 1 2
    , thousands = Jumper "year-thousands-jumper" "Thousands" hundreds (pinReach (10 * bigModule) + 0.24) (degrees 118) 2 1 4
    , star = Jumper "year-star-jumper" "Year star" Motion.date 1.94 (degrees 206) 3 1 5
    }


allJumpers : List Jumper
allJumpers =
    [ jumpers.units, jumpers.tens, jumpers.hundreds, jumpers.thousands, jumpers.star ]



-- Correctors


correctors : List Corrector
correctors =
    [ { id = "year-forward-corrector", name = "Year + corrector", which = State.YearForward, nose = ( 16.01, -8.45 ), pivot = ( 15.6, -5.8 ), bend = [], end = ( 9.65, -6.5 ), tip = polar correction 2.07 (degrees 180), star = correction, level = 2, pawlLevel = 3, flank = 1, post = Nothing, sprung = Nothing }
    , { id = "year-back-corrector", name = "Year − corrector", which = State.YearBack, nose = ( 14.66, -10.62 ), pivot = ( 12.8, -12.6 ), bend = [], end = ( 15.6, -7.3 ), tip = polar correction 2.07 (degrees 70), star = correction, level = 4, pawlLevel = 5, flank = -1, post = Nothing, sprung = Just ( 10.6, -12.4 ) }
    ]



-- Studs


{-| Where the module's plate is bored for the year's studs.
-}
studs : List ( Point, Float )
studs =
    [ ( units, 0.3 )
    , ( hundreds, 0.3 )
    , ( idler2, 0.2 )
    , ( idler3, 0.2 )
    , ( idler5, 0.2 )
    , ( cockFoot, 0.22 )
    , ( middle, 0.25 )
    , ( compound, 0.2 )
    , ( starMate, 0.2 )
    , ( correction, 0.2 )
    , ( Motion.yearLever.pivot, 0.22 )
    , ( Parts.springAt yearLeverSpring, 0.18 )
    , ( Motion.clickLever.pivot, 0.2 )
    ]
        ++ List.concatMap Parts.jumperStuds allJumpers
        ++ List.concatMap Corrector.studs correctors


yearWheelStud : Solid
yearWheelStud =
    Kit.revolve (Plan.at yearWheel)
        [ ( 0, (level 4).low - 0.018 )
        , ( 0.35, (level 4).low - 0.018 )
        , ( 0.35, (level 4).low )
        , ( 0.2, (level 4).low )
        , ( 0.2, (level 5).high )
        , ( 0, (level 5).high )
        ]


discStud : Point -> Solid
discStud c =
    Parts.stud c { radius = 0.3, head = 0.46, from = capZ.low }


studPart : String -> String -> Point -> Float -> Int -> Part
studPart id name c r lvl =
    new id name Steel (ours "") (Parts.stud c { radius = r, head = r + 0.15, from = (level lvl).low })


disc : String -> String -> Point -> Solid -> { radius : Float, window : Float, sense : Float } -> Part
disc id name c solid ring =
    new id name (Lacquer 0x00F2F0EA) (picture "two pairs of concentric figure discs, radius and figures") solid
        |> Part.printed (Kit.Print.mirrored (figures c ring))


parts : List Part
parts =
    [ disc "units-disc" "Units disc" units (innerDisc units) { radius = 2.71, window = pi, sense = -1 }
    , disc "tens-disc" "Tens disc" units tensRing { radius = 3.97, window = pi, sense = -1 }
    , disc "thousands-disc" "Thousands disc" hundreds (innerDisc hundreds) { radius = 2.71, window = 0, sense = 1 }
    , disc "hundreds-disc" "Hundreds disc" hundreds hundredsRing { radius = 3.97, window = 0, sense = 1 }
    , new "units-arbor" "Units arbor, pinion and gold star" Gilt (patent "units pinion of 10; the gold star is on the movement's calendar face") unitsArbor
    , new "thousands-arbor" "Thousands arbor and gold star" Gilt (patent "thousands pinion; form of the carry is ours") thousandsArbor
    , new "units-stud" "Right disc stud" Steel (ours "") (discStud units)
    , new "hundreds-stud" "Left disc stud" Steel (ours "") (discStud hundreds)
    , new "idler-tens" "Tens idler" Brass (patent "30.2, ten teeth") idlerTwo
    , studPart "idler-tens-stud" "Tens idler stud" idler2 0.2 1
    , new "idler-hundreds" "Hundreds idler with carry pin" Brass (patent "30.3, ten teeth and a thick tooth") idlerThree
    , studPart "idler-hundreds-stud" "Hundreds idler stud" idler3 0.2 1
    , new "idler-thousands" "Thousands idler with carry pin" Brass (patent "30.5, ten teeth and a thick tooth") idlerFive
    , studPart "idler-thousands-stud" "Thousands idler stud" idler5 0.2 3
    , new "year-wheel" "Year wheel with carry pin" Brass (patent "24, ten teeth, one thicker") yearWheelSolid
    , new "year-wheel-stud" "Year wheel stud" Steel (ours "") yearWheelStud
    , new "year-wheel-cock" "Year wheel cock" Nickel (ours "") yearCock
    , studPart "year-wheel-cock-stud" "Year wheel cock screw" cockFoot 0.22 5
    , new "four-year" "Four-year pinion and cam" Steel (patent "13, eight teeth; cam 12, two long and two short lands") fourYear
    , new "middle-wheel" "Year intermediate wheel" Brass (patent "23, fifteen teeth") middleWheel
    , studPart "middle-stud" "Year intermediate stud" middle 0.25 4
    , new "compound-wheel" "Year compound wheel" Brass (patent "22, fourteen teeth and a pinion of seven") compoundWheel
    , studPart "compound-stud" "Year compound stud" compound 0.2 4
    , new "star-mate" "Year star's mate" Brass (patent "21, twelve teeth") starMateWheel
    , studPart "star-mate-stud" "Year star's mate stud" starMate 0.2 5
    , new "star" "Year star and leap-year hand tube" Steel (patent "20, eight teeth") leapArbor
    , new "correction" "Year correction stars and pinion" Steel (patent "37, 38 and pinion 39 of ten") correctionArbor
    , studPart "correction-stud" "Year correction stud" correction 0.2 3
    , new "lever" "December and 31st lever" Steel (patent "levers 16 and 17, here one rigid lever") yearLever
    , studPart "lever-stud" "Year lever stud" Motion.yearLever.pivot 0.22 9
    , new "lever-spring" "Year lever spring" Steel (patent "spring 16.4") (Parts.spring yearLeverSpring)
    , new "lever-spring-stud" "Year lever spring stud" Steel (ours "") (Parts.springStud yearLeverSpring)
    , new "click-lever" "Year click lever" Steel (patent "the rocker's extension 3.2, here a lever of its own") clickLever
    , studPart "click-lever-stud" "Year click lever stud" Motion.clickLever.pivot 0.2 8
    , new "click" "Year click" Steel (patent "driving click 19") (Parts.click yearClick)
    ]
        ++ List.concatMap (Parts.jumperParts (patent "jumpers 20.1 and 30.7 to 30.10; shape is ours")) allJumpers
        ++ List.concatMap (Corrector.parts (patent "correctors 33 and 34; the case position is measured, the levers are ours")) correctors



-- Motion


{-| The counts of the disc wheels for a year that may be between two.
-}
counts : Float -> { units : Float, tens : Float, hundreds : Float, thousands : Float }
counts y =
    let
        -- the next wheel, from a driver's count
        carry count centres =
            let
                n =
                    floor (count + 1.0e-9)
            in
            toFloat (n // 10)
                + (if modBy 10 n == 9 then
                    carried centres (clamp 0 1 (count - toFloat n))

                   else
                    0
                  )

        tens =
            carry y reach

        hundreds_ =
            carry tens reach
    in
    { units = y, tens = tens, hundreds = hundreds_, thousands = carry hundreds_ (10 * bigModule) }


{-| The year wheels' count at a moment.
-}
wheelCount : State -> Float
wheelCount state =
    (Motion.motion state).year


{-| The four figures in the window for a year of the mechanism: each disc's
count, which is whole between the steps.
-}
digits : Float -> List Float
digits y =
    let
        n =
            counts y
    in
    List.map (frac 10) [ n.thousands, n.hundreds, n.tens, n.units ]


frac : Float -> Float -> Float
frac period x =
    x - period * toFloat (floor (x / period))


turnBy : Point -> Float -> Float -> Pose
turnBy c period count =
    Plan.turn c (2 * pi * frac period count / period)


dropFull : Float
dropFull =
    Motion.yearLeverFor 12 31


gearOutline : Point -> Float -> List Point
gearOutline c turn =
    -- a ten-leaf pinion as its jumper meets it
    List.map (Plan.rotateAbout c turn) (Plan.gearPoints { at = c, teeth = 10, mate = 10, mod = gearModule, phase = phase30 })


rimAt : Carry -> Float -> List Point
rimAt o turn =
    List.map (Plan.rotateAbout o.to turn) (starRim o)


pose : State -> List ( String, Pose )
pose state =
    let
        m =
            Motion.motion state

        y =
            m.year

        n =
            counts y

        -- turns counter-clockwise on the board: the right pair's figures run
        -- one way round, the left pair's the other
        right =
            turnBy units 10 n.units

        tens =
            turnBy units 10 n.tens

        hundreds_ =
            turnBy hundreds 10 -n.hundreds

        thousands =
            turnBy hundreds 10 -n.thousands

        starAngle =
            -2 * pi * frac 4 y / 4

        dropped =
            clamp 0 1 (m.yearLever / dropFull)

        clickEnd =
            Plan.rotateAbout Motion.clickLever.pivot m.click Motion.clickLever.end

        correctorPose c =
            Corrector.poses c
                (case m.press of
                    Just ( which, t ) ->
                        if which == c.which then
                            clamp 0 1 (min (t / 0.4) ((1 - t) / 0.4))

                        else
                            0

                    Nothing ->
                        0
                )
                (ratchetPoints (-2 * pi * frac 10 y / 10))
    in
    [ ( "year-units-disc", right )
    , ( "year-units-arbor", right )
    , ( "year-tens-disc", tens )
    , ( "year-thousands-disc", thousands )
    , ( "year-thousands-arbor", thousands )
    , ( "year-hundreds-disc", hundreds_ )
    , ( "year-idler-tens", turnBy idler2 10 -n.tens )
    , ( "year-idler-hundreds", turnBy idler3 10 n.tens )
    , ( "year-idler-thousands", turnBy idler5 10 n.hundreds )
    , ( "year-year-wheel", turnBy yearWheel 10 -y )
    , ( "year-four-year", turnBy Motion.month 8 y )
    , ( "year-middle-wheel", turnBy middle 15 y )
    , ( "year-compound-wheel", turnBy compound 7 -y )
    , ( "year-star-mate", turnBy starMate 6 y )
    , ( "year-star", Plan.turn Motion.date starAngle )
    , ( "year-correction", turnBy correction 10 -y )
    , ( "year-lever", Plan.turn Motion.yearLever.pivot m.yearLever )
    , ( "year-lever-spring", Parts.springPose yearLeverSpring (Plan.rotateAbout Motion.yearLever.pivot m.yearLever yearLeverSpring.pin) )
    , ( "year-click-lever", Plan.turn Motion.clickLever.pivot m.click )
    , ( "year-click"
      , if dropped > 0.5 then
            Parts.clickPose yearClick clickEnd (starRimPoints starAngle)

        else
            -- held clear of the teeth by the year lever's pin
            Plan.pose { from = yearClick.pivot, to = clickEnd, angle = 0.9 }
      )
    ]
        ++ Parts.jumperPoses jumpers.units (gearOutline units (2 * pi * frac 10 n.units / 10))
        ++ Parts.jumperPoses jumpers.tens (rimAt tensDrive (2 * pi * frac 10 n.tens / 10))
        ++ Parts.jumperPoses jumpers.hundreds (rimAt hundredsDrive (-2 * pi * frac 10 n.hundreds / 10))
        ++ Parts.jumperPoses jumpers.thousands (rimAt thousandsDrive (-2 * pi * frac 10 n.thousands / 10))
        ++ Parts.jumperPoses jumpers.star (starRimPoints starAngle)
        ++ List.concatMap correctorPose correctors


fits : List Fit
fits =
    []


studies : List Study
studies =
    []
