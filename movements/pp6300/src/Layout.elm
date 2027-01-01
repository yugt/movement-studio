module Layout exposing
    ( Arbor
    , Envelope
    , Layer
    , Rate
    , Span
    , Spot
    , Wheel
    , alarmDial
    , alarmSetting
    , alarmWheel
    , arbors
    , balance
    , balanceRim
    , cannonPinion
    , centre
    , centrePinion
    , centreWheel
    , contacts
    , crownPosition
    , date
    , dateWheel
    , dayNight
    , dayNightGear
    , dayStar
    , deep
    , envelopes
    , escape
    , escapePinion
    , escapeWheel
    , fourth
    , fourthPinion
    , fourthWheel
    , going
    , goingBarrel
    , goingDrum
    , goingReserve
    , goingSprings
    , gongInnerRadius
    , governor
    , governorDrum
    , governorPinion
    , hammers
    , height
    , hourWheel
    , hours24
    , hours24Wheel
    , intermediate
    , intermediatePinion
    , intermediateWheel
    , layers
    , levelEdges
    , lifterPinion
    , lifterWheel
    , liftingStars
    , mate
    , meshes
    , minute
    , minutePinion
    , minuteWheel
    , month
    , monthWheel
    , moon
    , moonDisc
    , motion
    , outside
    , pallet
    , palletFork
    , phase
    , plateRadius
    , rate
    , secondZoneGear
    , strike
    , strike2
    , strike2Pinion
    , strike2Wheel
    , strike3
    , strike3Pinion
    , strike3Wheel
    , strike4
    , strike4Pinion
    , strike4Wheel
    , strikeBarrel
    , strikeDateOutput
    , strikeDrum
    , strikeLifter
    , strikeLifterWaist
    , strikeMode
    , strikeReserve
    , strikeSprings
    , third
    , thirdPinion
    , thirdWheel
    , timeDate
    , tipRadius
    , turned
    , weekday
    , wheels
    , windows
    , yearDiscLeft
    , yearDiscRight
    , yearLeft
    , yearRight
    )

{-| Every number that more than one module needs. Modules read it and never
restate it. It changes only on the orchestrating branch.

z points to the viewer of the time dial: 0 at the calendar face, 10.7 at the
time face. The studies measure depth from the time face, and `deep` takes their
numbers. Transcribed from the working architecture of docs/MOVEMENT.md; all of
it is our design unless marked `seen`.

-}

import Part exposing (Class(..), Evidence)
import State exposing (State)
import Watch.Cycloid as Cycloid


height : Float
height =
    10.7


plateRadius : Float
plateRadius =
    18.5


gongInnerRadius : Float
gongInnerRadius =
    16.95


type alias Span =
    { low : Float, high : Float }


{-| A span given as depths from the time face.
-}
deep : Float -> Float -> Span
deep near far =
    Span (height - far) (height - near)


type alias Layer =
    { id : String, z : Span, holds : String }


{-| From the time face down to the calendar face.
-}
layers : List Layer
layers =
    [ Layer "time-works" (deep 0 1.3) "motion work, second time zone, day/night, moon, alarm setting, sector hands and flags"
    , Layer "strike-reading" (deep 1.3 2.6) "hour, quarter and minute snails and racks, alarm and date-repeater feelers, mode and isolator levers"
    , Layer "main-plate" (deep 2.6 3.4) "plate, with a pocket level at 2.9-3.25 for the two first-stage wheels"
    , Layer "wheels" (deep 3.4 6.6) "two twin barrels, going and strike trains, escapement, balance, gongs"
    , Layer "bridges" (deep 6.6 7.5) "bridges, cocks, governor drum, hammers"
    , Layer "calendar-works" (deep 7.5 9.9) "24-hour wheel, date, day, month and 48-month programme, leap year, year drive, instantaneous jump springs, date-repeater cams"
    , Layer "calendar-face" (deep 9.9 10.7) "four year rings and the calendar-face plate"
    ]


{-| Room outside the movement, taken to sit centred in the 16.07 mm case (the
case depths are in docs/EXTERIOR.md; none of the dial, hand and crystal heights
has been measured).
-}
outside :
    { timeDial : Span
    , timeHands : Span
    , timeCrystal : Span
    , calendarDial : Span
    , calendarHands : Span
    , calendarCrystal : Span
    , caseBody : Span
    }
outside =
    { timeDial = Span height 11.0
    , timeHands = Span 11.05 12.3
    , timeCrystal = Span 12.4 13.47
    , calendarDial = Span -0.3 0
    , calendarHands = Span -1.4 -0.35
    , calendarCrystal = Span -3.28 -1.5
    , caseBody = Span -2.52 13.47
    }


{-| Lower edges of the exploded levels above the lowest, which is -3, one for
each real layer: calendar glass; calendar dial and hands; calendar works;
bridges; wheels; main plate and case; dial-side works; time dial and hands;
time glass.
-}
levelEdges : List Float
levelEdges =
    [ outside.calendarCrystal.high + 0.05, 0.05, 3.15, 4.1, 7.25, 8.15, outside.timeDial.low, outside.timeCrystal.low - 0.05 ]


{-| Where a display or window sits, in the time-side frame.
-}
type alias Spot =
    { x : Float, y : Float, evidence : Evidence }


{-| The small openings. The year window is on the calendar side.
-}
windows : { isolator : Spot, dayNight : Spot, alarmBell : Spot, year : Spot }
windows =
    { isolator = Spot 9.8 9.9 (seen "EXT" "isolator")
    , dayNight = Spot 7.6 2.6 (seen "EXT" "second zone day and night")
    , alarmBell = Spot 3.6 8.6 (seen "EXT" "alarm on and off, in the alarm dial")
    , year = Spot 0 0 (seen "EXT" "four-digit year, calendar side")
    }


type alias Arbor =
    { id : String, x : Float, y : Float, staff : Float, evidence : Evidence }


{-| A toothed wheel or pinion, by module.
-}
type alias Wheel =
    { id : String, arbor : Arbor, teeth : Int, mod : Float, z : Span, evidence : Evidence }


{-| The disc a part without a tooth count stays inside.
-}
type alias Envelope =
    { id : String, arbor : Arbor, radius : Float, z : Span, evidence : Evidence }


seen : String -> String -> Evidence
seen =
    Part.evidence Photo


designed : String -> Evidence
designed =
    Part.inferred



-- Arbors


goingBarrel : Arbor
goingBarrel =
    Arbor "going-barrel" 6.72 -7.73 1.2 (seen "P363" "barrel-lower")


strikeBarrel : Arbor
strikeBarrel =
    Arbor "strike-barrel" 6 7.26 0.6 (seen "P363" "barrel-upper")


intermediate : Arbor
intermediate =
    Arbor "intermediate" -0.2214 -4.6748 0.25 (designed "not seen")


centre : Arbor
centre =
    Arbor "centre" 0 0 0.5 (seen "P363" "centre-jewel")


third : Arbor
third =
    Arbor "third" -2.1762 -3.0355 0.25 (designed "0.3 mm from the photographed train-jewel-a")


fourth : Arbor
fourth =
    Arbor "fourth" -6.1711 -3.0717 0.25 (designed "0.2 mm from the photographed train-jewel-b")


escape : Arbor
escape =
    Arbor "escape" -9.1684 -5.3617 0.2 (designed "1.3 mm from the photographed escape-jewel")


pallet : Arbor
pallet =
    Arbor "pallet" -7.589 -7.2996 0.2 (designed "0.6 mm from the photographed pallet-jewel")


balance : Arbor
balance =
    Arbor "balance" -5.82 -9.47 0.25 (seen "P363" "balance")


strikeLifter : Arbor
strikeLifter =
    Arbor "strike-lifter" -0.9204 6.598 0.5 (designed "not seen")


strike2 : Arbor
strike2 =
    Arbor "strike-2" -6.65 8.62 0.3 (seen "P363" "openwork-wheel")


strike3 : Arbor
strike3 =
    Arbor "strike-3" -8.8732 5.9324 0.25 (designed "not seen")


strike4 : Arbor
strike4 =
    Arbor "strike-4" -8.6132 2.6426 0.25 (designed "not seen")


governor : Arbor
governor =
    Arbor "governor" -10.68 0.07 0.3 (seen "P363" "governor")


minute : Arbor
minute =
    Arbor "minute" -2.6997 3.2174 0.25 (designed "not seen")


dayNight : Arbor
dayNight =
    Arbor "day-night" 5.55 1.09 0.25 (seen "B51" "day-night-disc")


moon : Arbor
moon =
    Arbor "moon" 0 -8.6 0.3 (seen "EXT" "date subdial and moon, time side")


alarmSetting : Arbor
alarmSetting =
    Arbor "alarm-wheel" -4.99 11.95 0.25 (seen "B51" "alarm-wheel")


yearLeft : Arbor
yearLeft =
    Arbor "year-left" 4.6 0 0.6 (seen "EXT" "year discs")


yearRight : Arbor
yearRight =
    Arbor "year-right" -4.6 0 0.6 (seen "EXT" "year discs")


weekday : Arbor
weekday =
    Arbor "day" 10.6 0.1 0.3 (seen "EXT" "day, calendar side")


month : Arbor
month =
    Arbor "month" -10.5 0 0.3 (seen "EXT" "month, calendar side")


date : Arbor
date =
    Arbor "date" 0 -9.45 0.3 (seen "EXT" "date and leap year, calendar side")


hours24 : Arbor
hours24 =
    Arbor "hours24" 0 10.65 0.3 (seen "EXT" "24-hour and minute subdial, calendar side")


alarmDial : Arbor
alarmDial =
    Arbor "alarm-dial" 0 8.6 0.3 (seen "EXT" "24-hour alarm dial")


timeDate : Arbor
timeDate =
    Arbor "time-date" 0 -8.6 0.3 (seen "EXT" "date hand, time side; coaxial with the moon")


goingReserve : Arbor
goingReserve =
    Arbor "going-reserve" -13.75 0 0.3 (seen "EXT" "movement reserve sector")


strikeReserve : Arbor
strikeReserve =
    Arbor "strike-reserve" 13.75 0 0.3 (seen "EXT" "strikework reserve sector")


strikeMode : Arbor
strikeMode =
    Arbor "strike-mode" -6.1 -6.15 0.3 (seen "EXT" "strike mode hand")


crownPosition : Arbor
crownPosition =
    Arbor "crown-position" 6.1 -6.15 0.3 (seen "EXT" "crown position hand")


arbors : List Arbor
arbors =
    [ goingBarrel
    , strikeBarrel
    , intermediate
    , centre
    , third
    , fourth
    , escape
    , pallet
    , balance
    , strikeLifter
    , strike2
    , strike3
    , strike4
    , governor
    , minute
    , dayNight
    , moon
    , alarmSetting
    , yearLeft
    , yearRight
    , weekday
    , month
    , date
    , hours24
    , alarmDial
    , timeDate
    , goingReserve
    , strikeReserve
    , strikeMode
    , crownPosition
    ]



-- Toothed wheels


goingDrum : Wheel
goingDrum =
    Wheel "going-drum" goingBarrel 80 0.158 (deep 3.55 3.85) (seen "P363" "80 +/- 2 teeth counted; the module follows from the tip radius")


intermediatePinion : Wheel
intermediatePinion =
    Wheel "intermediate-pinion" intermediate 16 0.158 (deep 2.65 3.9) (designed "count and module")


intermediateWheel : Wheel
intermediateWheel =
    Wheel "intermediate-wheel" intermediate 48 0.12 (deep 2.65 2.85) (designed "count and module")


centrePinion : Wheel
centrePinion =
    Wheel "centre-pinion" centre 30 0.12 (deep 2.65 2.9) (designed "count and module")


centreWheel : Wheel
centreWheel =
    Wheel "centre-wheel" centre 80 0.083 (deep 4.2 4.4) (designed "count and module")


thirdPinion : Wheel
thirdPinion =
    Wheel "third-pinion" third 10 0.083 (deep 4.15 4.5) (designed "count and module")


thirdWheel : Wheel
thirdWheel =
    Wheel "third-wheel" third 75 0.094 (deep 4.75 4.95) (designed "count and module")


fourthPinion : Wheel
fourthPinion =
    Wheel "fourth-pinion" fourth 10 0.094 (deep 4.7 5.05) (designed "count and module")


fourthWheel : Wheel
fourthWheel =
    Wheel "fourth-wheel" fourth 84 0.082 (deep 3.7 3.9) (designed "count and module")


escapePinion : Wheel
escapePinion =
    Wheel "escape-pinion" escape 8 0.082 (deep 3.65 4) (designed "count and module")


{-| The strike arbor is waisted where the strike barrel drum's teeth pass.
-}
strikeLifterWaist : { radius : Float, z : Span }
strikeLifterWaist =
    { radius = 0.4, z = deep 3.4 3.95 }


{-| The differential's second output: the date repeater's arbor takes its drive
from this wheel, which a detent holds while the sonnerie draws.
-}
strikeDateOutput : Wheel
strikeDateOutput =
    Wheel "strike-date-output" strikeBarrel 24 0.16 (deep 7.32 7.48) (designed "count and module")


strikeDrum : Wheel
strikeDrum =
    Wheel "strike-drum" strikeBarrel 80 0.158 (deep 3.55 3.85) (designed "count and module")


lifterPinion : Wheel
lifterPinion =
    Wheel "lifter-pinion" strikeLifter 8 0.158 (deep 3.4 3.9) (designed "count and module")


lifterWheel : Wheel
lifterWheel =
    Wheel "lifter-wheel" strikeLifter 72 0.1519 (deep 3.22 3.4) (designed "count and module")


strike2Pinion : Wheel
strike2Pinion =
    Wheel "strike2-pinion" strike2 8 0.1519 (deep 3.2 3.45) (designed "count and module")


strike2Wheel : Wheel
strike2Wheel =
    Wheel "strike2-wheel" strike2 56 0.109 (deep 5.6 5.8) (designed "count and module")


strike3Pinion : Wheel
strike3Pinion =
    Wheel "strike3-pinion" strike3 8 0.109 (deep 5.55 5.85) (designed "count and module")


strike3Wheel : Wheel
strike3Wheel =
    Wheel "strike3-wheel" strike3 24 0.20625 (deep 4.9 5.15) (designed "count and module")


strike4Pinion : Wheel
strike4Pinion =
    Wheel "strike4-pinion" strike4 8 0.20625 (deep 4.85 5.2) (designed "count and module")


strike4Wheel : Wheel
strike4Wheel =
    Wheel "strike4-wheel" strike4 24 0.20625 (deep 6 6.25) (designed "count and module")


governorPinion : Wheel
governorPinion =
    Wheel "governor-pinion" governor 8 0.20625 (deep 5.95 6.3) (designed "count and module")


cannonPinion : Wheel
cannonPinion =
    Wheel "cannon-pinion" centre 14 0.15 (deep 0.8 1.15) (designed "the two motion stages swapped in depth so that the hour tube clears the cannon pinion")


minuteWheel : Wheel
minuteWheel =
    Wheel "minute-wheel" minute 42 0.15 (deep 0.9 1.1) (designed "the two motion stages swapped in depth so that the hour tube clears the cannon pinion")


minutePinion : Wheel
minutePinion =
    Wheel "minute-pinion" minute 12 0.14 (deep 0.5 0.85) (designed "the two motion stages swapped in depth so that the hour tube clears the cannon pinion")


hourWheel : Wheel
hourWheel =
    Wheel "hour-wheel" centre 48 0.14 (deep 0.6 0.75) (designed "the two motion stages swapped in depth so that the hour tube clears the cannon pinion")


secondZoneGear : Wheel
secondZoneGear =
    Wheel "second-zone-gear" centre 32 0.11783 (deep 0.25 0.4) (designed "count and module")


dayNightGear : Wheel
dayNightGear =
    Wheel "day-night-gear" dayNight 64 0.11783 (deep 0.2 0.4) (designed "count and module")


alarmWheel : Wheel
alarmWheel =
    Wheel "alarm-wheel" alarmSetting 84 0.09837 (deep 0.2 0.4) (designed "count and module")


wheels : List Wheel
wheels =
    [ goingDrum
    , intermediatePinion
    , intermediateWheel
    , centrePinion
    , centreWheel
    , thirdPinion
    , thirdWheel
    , fourthPinion
    , fourthWheel
    , escapePinion
    , strikeDateOutput
    , strikeDrum
    , lifterPinion
    , lifterWheel
    , strike2Pinion
    , strike2Wheel
    , strike3Pinion
    , strike3Wheel
    , strike4Pinion
    , strike4Wheel
    , governorPinion
    , cannonPinion
    , minuteWheel
    , minutePinion
    , hourWheel
    , secondZoneGear
    , dayNightGear
    , alarmWheel
    ]



-- Envelopes of the rest


goingSprings : Envelope
goingSprings =
    Envelope "going-springs" goingBarrel 5.9 (deep 3.9 6.55) (designed "envelope")


escapeWheel : Envelope
escapeWheel =
    Envelope "escape-wheel" escape 2 (deep 5.4 5.55) (designed "envelope")


palletFork : Envelope
palletFork =
    Envelope "pallet-fork" pallet 0.9 (deep 5.35 5.6) (designed "envelope")


balanceRim : Envelope
balanceRim =
    Envelope "balance-rim" balance 4.77 (deep 5.85 6.55) (seen "P363" "radius; the heights are ours")


liftingStars : Envelope
liftingStars =
    Envelope "lifting-stars" strikeLifter 3 (deep 1.5 2.4) (designed "envelope")


strikeSprings : Envelope
strikeSprings =
    Envelope "strike-springs" strikeBarrel 5.9 (deep 3.9 6.55) (designed "envelope")


governorDrum : Envelope
governorDrum =
    Envelope "governor-drum" governor 3.73 (deep 6.55 7.4) (seen "P363" "radius; the heights are ours")


moonDisc : Envelope
moonDisc =
    Envelope "moon-disc" moon 4.26 (deep 0.15 0.35) (seen "EXT" "radius; the heights are ours")


yearDiscLeft : Envelope
yearDiscLeft =
    Envelope "year-disc-left" yearLeft 4.56 (deep 10 10.2) (seen "P300" "radius; the heights are ours")


yearDiscRight : Envelope
yearDiscRight =
    Envelope "year-disc-right" yearRight 4.56 (deep 10 10.2) (seen "P300" "radius; the heights are ours")


dayStar : Envelope
dayStar =
    Envelope "day-star" weekday 1.72 (deep 9.5 9.75) (seen "P300" "radius; the heights are ours")


monthWheel : Envelope
monthWheel =
    Envelope "month-wheel" month 2.5 (deep 8.3 8.6) (designed "envelope")


dateWheel : Envelope
dateWheel =
    Envelope "date-wheel" date 3 (deep 8.3 8.6) (designed "envelope")


hours24Wheel : Envelope
hours24Wheel =
    Envelope "hours24-wheel" hours24 3 (deep 8.9 9.15) (designed "envelope")


envelopes : List Envelope
envelopes =
    [ goingSprings
    , escapeWheel
    , palletFork
    , balanceRim
    , liftingStars
    , strikeSprings
    , governorDrum
    , moonDisc
    , yearDiscLeft
    , yearDiscRight
    , dayStar
    , monthWheel
    , dateWheel
    , hours24Wheel
    ]


{-| Driver first.
-}
meshes : List ( Wheel, Wheel )
meshes =
    [ ( goingDrum, intermediatePinion )
    , ( intermediateWheel, centrePinion )
    , ( centreWheel, thirdPinion )
    , ( thirdWheel, fourthPinion )
    , ( fourthWheel, escapePinion )
    , ( strikeDrum, lifterPinion )
    , ( lifterWheel, strike2Pinion )
    , ( strike2Wheel, strike3Pinion )
    , ( strike3Wheel, strike4Pinion )
    , ( strike4Wheel, governorPinion )
    , ( cannonPinion, minuteWheel )
    , ( minutePinion, hourWheel )
    , ( secondZoneGear, dayNightGear )
    ]


{-| Envelopes that work against each other by design.
-}
contacts : List ( String, String )
contacts =
    [ ( escapeWheel.id, palletFork.id ) ]


mate : Wheel -> Maybe Wheel
mate wheel =
    List.filterMap
        (\( a, b ) ->
            if a.id == wheel.id then
                Just b

            else if b.id == wheel.id then
                Just a

            else
                Nothing
        )
        meshes
        |> List.head


{-| The outer radius that the clearance arithmetic allows a wheel.
-}
tipRadius : Wheel -> Float
tipRadius w =
    w.mod * toFloat (w.teeth + 2) / 2


{-| The rotation of a wheel's outline at rest, so that a driven wheel's spaces
sit on its driver's teeth. Holds at every time while the rates are kept.
-}
phase : Wheel -> Float
phase wheel =
    case List.filter (\( _, b ) -> b.id == wheel.id) meshes of
        ( driver, _ ) :: _ ->
            Cycloid.meshPhase
                { line = atan2 (wheel.arbor.y - driver.arbor.y) (wheel.arbor.x - driver.arbor.x)
                , phase = phase driver
                , n = driver.teeth
                , m = wheel.teeth
                }

        [] ->
            0


{-| Hands, blows and reserves.
-}
going : { vibrationsPerHour : Int, escapeTeeth : Int, barrelHoursPerTurn : Int, reserveHours : Int, barrelTurnsUsed : Int }
going =
    { vibrationsPerHour = 25200, escapeTeeth = 20, barrelHoursPerTurn = 8, reserveHours = 72, barrelTurnsUsed = 9 }


strike : { liftsPerLifterTurn : Int, blowsPerDay : Int, reserveHours : Int, barrelTurnsUsed : Int }
strike =
    { liftsPerLifterTurn = 12, blowsPerDay = 1056, reserveHours = 30, barrelTurnsUsed = 11 }


{-| The motion work: cannon to minute wheel, minute pinion to hour wheel.
-}
motion : List ( Wheel, Wheel )
motion =
    [ ( cannonPinion, minuteWheel ), ( minutePinion, hourWheel ) ]


hammers : { count : Int, z : Span }
hammers =
    { count = 3, z = deep 6.6 7.4 }



-- Rates of the time train


{-| Turns per hour as an exact fraction; positive is counter-clockwise seen from
the time side.
-}
type alias Rate =
    { turns : Int, hours : Int }


drives : Wheel -> Wheel -> Rate -> Rate
drives driver driven r =
    let
        n =
            -r.turns * driver.teeth

        d =
            r.hours * driven.teeth

        gcd a b =
            if b == 0 then
                abs a

            else
                gcd b (modBy (abs b) a)

        k =
            gcd n d
    in
    Rate (n // k) (d // k)


rate : { barrel : Rate, intermediate : Rate, centre : Rate, third : Rate, fourth : Rate, escape : Rate, minute : Rate, hour : Rate }
rate =
    let
        centre_ =
            Rate -1 1

        intermediate_ =
            drives centrePinion intermediateWheel centre_

        third_ =
            drives centreWheel thirdPinion centre_

        fourth_ =
            drives thirdWheel fourthPinion third_

        minute_ =
            drives cannonPinion minuteWheel centre_
    in
    { barrel = drives intermediatePinion goingDrum intermediate_
    , intermediate = intermediate_
    , centre = centre_
    , third = third_
    , fourth = fourth_
    , escape = drives fourthWheel escapePinion fourth_
    , minute = minute_
    , hour = drives minutePinion hourWheel minute_
    }


{-| How far something at this rate has turned since midnight, less whole turns.
The train moves once a vibration, so the angle steps with the beat.
-}
turned : Rate -> State -> Float
turned r state =
    let
        perHour =
            going.vibrationsPerHour

        beats =
            floor (State.secondsOfDay state * toFloat perHour / 3600 + 1.0e-6)

        whole =
            r.hours * perHour
    in
    2 * pi * toFloat (modBy whole (r.turns * beats)) / toFloat whole
