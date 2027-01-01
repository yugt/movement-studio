module Calendar.Motion exposing
    ( Motion
    , bigRadius
    , cam2Outline
    , clickDate
    , clickLever
    , date
    , dateStar
    , day
    , dayStar
    , grand
    , hour
    , leverFor
    , month
    , monthCamOutline
    , monthCams
    , monthDays
    , monthLever
    , monthStar
    , moon
    , moonLever
    , moonPin
    , moonStar
    , motion
    , pawl
    , place
    , pushed
    , rocker
    , snail
    , trigger
    , yearCamOutline
    , yearLever
    , yearLeverFor
    )

{-| Where the calendar's parts stand at a moment. The trigger's cam moves the
rocker, the rocker and the link move the grand lever, the grand lever's feeler
stops on the programme cams, and what the stars read follows from the levers.
-}

import Calendar.Mechanism as Mechanism exposing (Cams)
import Calendar.Plan as Plan exposing (Point, add, dir, near, polar, sub)
import Kit
import State exposing (Corrector(..), State)



-- Axes, as seen from the calendar side


month : Point
month =
    ( 10.5, 0 )


date : Point
date =
    ( 0, -9.45 )


day : Point
day =
    ( -10.6, 0.1 )


hour : Point
hour =
    ( 0, 10.65 )


moon : Point
moon =
    ( 0, -8.6 )


{-| The intermediate wheel and the 24-hour trigger wheel.
-}
trigger : { between : Point, wheel : Point }
trigger =
    let
        between =
            polar ( 0, 0 ) 5.4 (degrees 100)
    in
    { between = between, wheel = polar between 6.24 (degrees 153) }



-- Star wheels


dateStar : { teeth : Int, tip : Float, root : Float, phase : Float }
dateStar =
    { teeth = 31, tip = 3, root = 2.55, phase = degrees 310 - pi / 31 }


dayStar : { teeth : Int, tip : Float, root : Float, phase : Float }
dayStar =
    { teeth = 7, tip = 1.72, root = 0.95, phase = degrees 90 }


monthStar : { teeth : Int, tip : Float, root : Float, phase : Float }
monthStar =
    { teeth = 12, tip = 2.5, root = 1.9, phase = degrees 105 }


moonStar : { teeth : Int, tip : Float, root : Float, phase : Float }
moonStar =
    { teeth = 59, tip = 2, root = 1.82, phase = 0 }


{-| The 24-hour display's trigger wheel turns once a day, clockwise in the
model.
-}
bigRadius : Float
bigRadius =
    5.76



-- The trigger: cam 2, loose on the 24-hour wheel, and the rocker


rockerPivot : Point
rockerPivot =
    ( -13.5, 9 )


rollerNominal : Point
rollerNominal =
    polar trigger.wheel 3.03 (degrees 250)


roller : { arm : Float, radius : Float, heading : Float }
roller =
    { arm = near rockerPivot rollerNominal, radius = 0.4, heading = dir rockerPivot rollerNominal }


{-| How far the cam runs ahead of its wheel when the rocker drops off it.
-}
lead : Float
lead =
    40


camRadius : List ( Float, Float )
camRadius =
    [ ( 0, 2.6 ), ( lead - 14, 1 ), ( lead + 16, 1 ), ( 180, 1.5 ), ( 300, 2.35 ), ( 360, 2.6 ) ]


interpolate : List ( Float, Float ) -> Float -> Float
interpolate knots x =
    case knots of
        ( a, va ) :: ((( b, vb ) :: _) as rest) ->
            if x <= b then
                va + (vb - va) * clamp 0 1 ((x - a) / (b - a))

            else
                interpolate rest x

        [ ( _, v ) ] ->
            v

        [] ->
            0


{-| The cam at its turn `phi` (degrees of the day), on the board.
-}
cam2Outline : Float -> List Point
cam2Outline phi =
    List.map
        (\i ->
            let
                a =
                    toFloat i * 4
            in
            polar trigger.wheel (interpolate camRadius a) (degrees (250 - a + phi))
        )
        (List.range 0 89)


cam2Samples : List Point
cam2Samples =
    Plan.samples (cam2Outline 0)


rockerAt : Float -> Float
rockerAt phi =
    Plan.follow
        { pivot = rockerPivot, arm = roller.arm, nose = roller.radius, from = roller.heading - 0.7, sense = 1 }
        (List.map (Plan.rotateAbout trigger.wheel (degrees phi)) cam2Samples)


rockerLow : Float
rockerLow =
    rockerAt lead


rockerHigh : Float
rockerHigh =
    rockerAt 359


{-| 0 when the rocker has fallen, 1 at the top of the cam.
-}
rise : Float -> Float
rise beta =
    clamp 0 1 ((rockerLow - beta) / (rockerLow - rockerHigh))


{-| The rocker's turn from its nominal heading, and the points it carries.
-}
rocker : { pivot : Point, nominal : Point, dayArm : Point, link : Point }
rocker =
    { pivot = rockerPivot
    , nominal = rollerNominal
    , dayArm = ( -13, 2.2 )
    , link = ( -13.5, 3.5 )
    }



-- The grand lever


grandPivot : Point
grandPivot =
    ( 11.1, -5.45 )


feelerArm : Float
feelerArm =
    5


feelerRadius : Float
feelerRadius =
    0.2


camStep : Float
camStep =
    0.38


camLong : Float
camLong =
    2.45


camRadiusFor : Int -> Float
camRadiusFor days =
    camLong - toFloat (31 - days) * camStep


{-| The direction from the month arbor in which the feeler reads the cams.
-}
reading : Float
reading =
    degrees 210


{-| Sectors of a cam, each with its days, with sloped steps between.
-}
sectors : Float -> List ( Float, Int ) -> List Point
sectors width list =
    List.concatMap
        (\( centre, days ) ->
            List.map
                (\i -> polar month (camRadiusFor days) (centre - width / 2 + degrees 3 + (width - degrees 6) * toFloat i / 6))
                (List.range 0 6)
        )
        (List.sortBy Tuple.first list)


monthCamOutline : Cams -> List Point
monthCamOutline c =
    sectors (degrees 30) (List.indexedMap (\i days -> ( reading + degrees 30 * toFloat i, days )) c.months)


{-| The four-year cam has each year's step twice and turns once in eight years.
-}
yearCamOutline : Cams -> List Point
yearCamOutline c =
    sectors (degrees 45)
        (List.indexedMap (\i days -> ( reading - degrees 45 * toFloat i, days )) (c.years ++ c.years))


{-| The two programme cams' outlines, sampled once.
-}
monthCams : Cams -> { month : List Point, year : List Point }
monthCams c =
    { month = Plan.samples (monthCamOutline c), year = Plan.samples (yearCamOutline c) }


programme : { month : List Point, year : List Point }
programme =
    monthCams Mechanism.cams


{-| The feeler's heading when its centre stands `d` from the month arbor.
-}
headingAt : Float -> Float
headingAt d =
    let
        span =
            near grandPivot month
    in
    dir grandPivot month + acos ((feelerArm ^ 2 + span ^ 2 - d ^ 2) / (2 * feelerArm * span))


headingEnd : Float
headingEnd =
    headingAt (camLong + feelerRadius + camStep)


tooth : Float
tooth =
    headingAt (camLong + feelerRadius) - headingAt (camLong + feelerRadius - camStep)


{-| The date the lever's click stands at: 32 at the end of its stroke, and the
month's length where the feeler rests.
-}
clickDate : Float -> Float
clickDate heading =
    32 - (headingEnd - heading) / tooth


{-| Where the feeler stops on the cams, turned to a month (1 is January) and a
year, both free to be between steps.
-}
leverFor : { month : List Point, year : List Point } -> Float -> Float -> Float
leverFor c m y =
    Plan.follow
        { pivot = grandPivot, arm = feelerArm, nose = feelerRadius, from = headingEnd + 0.2, sense = -1 }
        (List.map (Plan.rotateAbout month (degrees (-30 * (m - 1)))) c.month
            ++ List.map (Plan.rotateAbout month (degrees (45 * y))) c.year
        )


tail : { arm : Float, offset : Float }
tail =
    { arm = 3.5, offset = degrees 127 }


tailAt : Float -> Point
tailAt heading =
    polar grandPivot tail.arm (heading + tail.offset)


linkPointAt : Float -> Point
linkPointAt beta =
    Plan.rotateAbout rockerPivot (beta - roller.heading) rocker.link


linkLength : Float
linkLength =
    near (linkPointAt rockerLow) (tailAt headingEnd)


{-| The heading the link pushes the lever to; -10 when it does not touch it.
-}
linkPush : Point -> Float
linkPush k =
    let
        span =
            near grandPivot k

        c =
            (tail.arm ^ 2 + span ^ 2 - linkLength ^ 2) / (2 * tail.arm * span)
    in
    if c > 1 then
        -10

    else
        dir grandPivot k + acos (max -1 c) - tail.offset - 2 * pi * toFloat (round ((dir grandPivot k + acos (max -1 c) - tail.offset - headingEnd) / (2 * pi)))


{-| Where the lever is drawn: just clear of the longest step.
-}
grandNominal : Float
grandNominal =
    headingAt (camLong + feelerRadius + 0.02)


moonPin : Point
moonPin =
    ( 3.2, -8.1 )


grand : { pivot : Point, nominal : Float, feeler : Float -> Point, tail : Float -> Point, arm : Float }
grand =
    { pivot = grandPivot
    , nominal = grandNominal
    , feeler = \h -> polar grandPivot feelerArm h
    , tail = tailAt
    , arm = feelerArm
    }



-- The month lever on the date star's snail


monthLever : { pivot : Point, feeler : Point, click : Point }
monthLever =
    { pivot = ( -0.5, -4.7 )
    , feeler = polar date 1.5 (degrees 25)
    , click = ( 13.6, -1.5 )
    }


snailOutline : List Point
snailOutline =
    List.map
        (\i ->
            let
                x =
                    toFloat i / 4

                r =
                    interpolate [ ( 0, 0.75 ), ( 30, 1.25 ), ( 31, 0.75 ) ] x
            in
            polar date r (degrees 25 + 2 * pi * x / 31)
        )
        (List.range 0 123)


snail : List Point
snail =
    snailOutline


snailSamples : List Point
snailSamples =
    Plan.samples snailOutline


monthLeverFor : Float -> Float
monthLeverFor d =
    let
        o =
            monthLever
    in
    Plan.follow
        { pivot = o.pivot, arm = near o.pivot o.feeler, nose = 0.24, from = dir o.pivot o.feeler + 0.4, sense = -1 }
        (List.map (Plan.rotateAbout date (-2 * pi * (d - 1) / 31)) snailSamples)



-- A pawl on a star, and a boss pushed by a pin


{-| The heading of a pawl of the given length and nose on a lever, sprung onto
an outline from `from` in the sense `sense`.
-}
pawl : { pivot : Point, length : Float, nose : Float, from : Float, sense : Float } -> List Point -> Float
pawl o outline =
    Plan.followAll
        { pivot = o.pivot
        , rounds =
            { arm = o.length, off = 0, radius = o.nose }
                :: List.map
                    (\i ->
                        let
                            -- down the stem, which widens towards the pivot
                            t =
                                1 - 0.03 * toFloat i
                        in
                        { arm = t * o.length, off = 0, radius = 0.058 + 0.09 * (1 - t) }
                    )
                    (List.range 1 20)
        , from = o.from
        , sense = o.sense
        }
        (Plan.samples outline)


{-| A lever resting at heading `rest`, which a pin of radius sum `reach` may
push in the sense `sense`.
-}
pushed : { pivot : Point, arm : Float, rest : Float, sense : Float, reach : Float } -> Point -> Float
pushed o pin =
    if near (polar o.pivot o.arm o.rest) pin >= o.reach then
        o.rest

    else
        let
            d =
                near o.pivot pin

            c =
                (o.arm ^ 2 + d ^ 2 - o.reach ^ 2) / (2 * o.arm * d)

            h =
                dir o.pivot pin + o.sense * acos (clamp -1 1 c)
        in
        h - 2 * pi * toFloat (round ((h - o.rest) / (2 * pi)))


{-| The moon lever, worked by a pin on the grand lever at the end of its stroke.
-}
moonLever : { pivot : Point, boss : Point, end : Point, pin : Float -> Point, turn : Float -> Float }
moonLever =
    let
        pivot =
            ( 4.6, -9.9 )

        pin heading =
            Plan.rotateAbout grandPivot (heading - grandNominal) moonPin

        -- The boss touches the pin a quarter of a tooth before the end.
        touch =
            pin (headingEnd - 0.26 * tooth)

        final =
            pin headingEnd

        way =
            dir touch final

        boss =
            polar touch 0.45 way

        arm =
            near pivot boss

        at heading =
            pushed { pivot = pivot, arm = arm, rest = dir pivot boss, sense = sense, reach = 0.45 } (pin heading)

        sense =
            if sin (dir pivot final - dir pivot touch) > 0 then
                1

            else
                -1
    in
    { pivot = pivot
    , boss = boss
    , end = ( 2.35, -9.1 )
    , pin = pin
    , turn = \heading -> at heading - dir pivot boss
    }


moonTravel : Float
moonTravel =
    moonLever.turn headingEnd



-- The year lever on the December and day-31 cams, and the year click


yearLever : { pivot : Point, december : Point, last : Point, pin : Point }
yearLever =
    { pivot = ( 5, -3.2 )
    , december = polar month 1.58 (degrees 235)
    , last = polar date 1.38 (degrees 58)
    , pin = ( -0.9, -6.3 )
    }


decemberCam : List Point
decemberCam =
    List.map
        (\i ->
            let
                a =
                    toFloat i * 6
            in
            polar month (interpolate [ ( 0, 1.15 ), ( 12, 1.15 ), ( 18, 1.4 ), ( 342, 1.4 ), ( 348, 1.15 ) ] a) (degrees (235 - 30 + a))
        )
        (List.range 0 59)


lastCam : List Point
lastCam =
    List.map
        (\i ->
            let
                a =
                    toFloat i * 3
            in
            polar date (interpolate [ ( 0, 0.9 ), ( 3, 0.9 ), ( 9, 1.2 ), ( 351, 1.2 ), ( 357, 0.9 ) ] a) (degrees (58 + a))
        )
        (List.range 0 119)


{-| The year lever's turn: it drops only when both cams let it.
-}
yearLeverFor : Float -> Float -> Float
yearLeverFor m d =
    let
        o =
            yearLever

        on feeler points =
            Plan.follow
                { pivot = o.pivot, arm = near o.pivot feeler, nose = 0.15, from = dir o.pivot feeler - 0.15, sense = 1 }
                points
                - dir o.pivot feeler
    in
    min
        (on o.december (List.map (Plan.rotateAbout month (degrees (-30 * (m - 12)))) (Plan.samples decemberCam)))
        (on o.last (List.map (Plan.rotateAbout date (-2 * pi * (d - 31) / 31)) (Plan.samples lastCam)))


{-| The click lever that the link works, and its pawl's pivot.
-}
clickLever : { pivot : Point, input : Point, end : Point }
clickLever =
    { pivot = ( -2.6, -3.4 ), input = ( -3.5, -1.8 ), end = ( -2.1, -6.7 ) }


{-| The click lever's turn: its slot follows the pin on the link.
-}
clickTurn : Point -> Point -> Float
clickTurn k t =
    let
        turn =
            dir k t - dir rocker.link (tailAt grandNominal)

        pin =
            add k (Kit.rotate turn (sub clickLever.input rocker.link))
    in
    dir clickLever.pivot pin - dir clickLever.pivot clickLever.input



-- The moment


type alias Motion =
    { weekday : Float
    , date : Float
    , month : Float
    , year : Float
    , moon : Float
    , cam : Float -- cam 2's turn, degrees
    , rocker : Float -- turn from its nominal heading
    , grand : Float -- heading of the feeler arm
    , monthLever : Float
    , yearLever : Float
    , moonLever : Float
    , link : Point -- the link's point on the rocker
    , click : Float -- the click lever's turn
    , held : Float -- 1 while the year click is held off
    , press : Maybe ( Corrector, Float )
    }


{-| Seconds of the fall, and of the whole jump.
-}
fall : Float
fall =
    0.2


over : Float
over =
    0.4


pressTime : Float
pressTime =
    0.8


mix : Float -> Float -> Float -> Float
mix t a b =
    a + (b - a) * t


motion : State -> Motion
motion state =
    let
        today =
            floor (state.seconds / 86400)

        s =
            State.secondsOfDay state

        after =
            Mechanism.settle Mechanism.cams state.calendar today

        before =
            Mechanism.settle Mechanism.cams state.calendar (today - 1)

        jumping =
            s < over && today /= state.calendar.day

        wheel =
            360 * s / 86400

        phi =
            if wheel < lead && today /= state.calendar.day then
                max wheel (lead * clamp 0 1 (s / fall))

            else
                wheel

        beta =
            rockerAt phi

        up =
            rise beta

        -- A press in progress: the displays it touches go from the old
        -- setting to the new as the lever goes in.
        press =
            Maybe.andThen
                (\p ->
                    if p.elapsed < pressTime then
                        Just ( p.corrector, p.elapsed / pressTime, p.before )

                    else
                        Nothing
                )
                state.press

        now =
            if jumping then
                before

            else
                after

        shown pick =
            case press of
                Just ( _, t, old ) ->
                    let
                        u =
                            clamp 0 1 (t / 0.45)

                        from =
                            pick (Mechanism.settle Mechanism.cams old today)

                        to =
                            pick now
                    in
                    ( from, to, u )

                Nothing ->
                    ( pick now, pick now, 1 )

        -- the shorter way round a cycle of n
        cycle n ( from, to, u ) =
            let
                d =
                    modBy n (to - from + n // 2) - n // 2
            in
            toFloat from + u * toFloat d

        decemberLast r =
            r.month == 12 && r.date == 31

        preview =
            if decemberLast now then
                clamp 0 1 ((up - rise (rockerAt 180)) / (rise (rockerAt 300) - rise (rockerAt 180)))

            else
                0

        yearNow =
            if jumping && decemberLast before then
                toFloat after.year

            else
                cycle 10000 (shown .year) + preview

        -- Month and date before the lever has done its work.
        monthBefore =
            cycle 12 (shown (.month >> (\m -> m - 1))) + 1

        dateBefore =
            cycle 31 (shown (.date >> (\d -> d - 1))) + 1

        push =
            linkPush (linkPointAt beta)

        grandHeading =
            max push (leverFor programme monthBefore yearNow)

        dateShown =
            if jumping then
                let
                    q =
                        clickDate (max push (leverFor programme (toFloat before.month) yearNow))

                    d =
                        toFloat before.date

                    teeth =
                        if s >= fall then
                            if after.date == 1 then
                                32 - d

                            else
                                1

                        else if before.date >= Mechanism.length Mechanism.cams before.month before.year then
                            max 0 (q - d)

                        else
                            clamp 0 1 (q - 31)
                in
                d + teeth

            else
                dateBefore

        wrapped =
            jumping && after.date == 1

        monthShown =
            if wrapped then
                toFloat before.month + clamp 0 1 (dateShown - 31)

            else
                monthBefore

        -- the date star's turn within one revolution
        dateTurn =
            if dateShown >= 32 then
                dateShown - 31

            else
                dateShown

        fallen =
            if jumping then
                1 - up

            else
                0

        moonTurn =
            if jumping then
                if s >= fall then
                    toFloat after.moon

                else
                    toFloat before.moon + clamp 0 1 (moonLever.turn (max push grandHeading) / moonTravel)

            else
                cycle 59 (shown .moon)
    in
    { weekday =
        if jumping then
            toFloat before.weekday
                + (if s >= fall then
                    1

                   else
                    fallen
                  )

        else
            cycle 7 (shown .weekday)
    , date = dateTurn
    , month = monthShown
    , year = yearNow
    , moon = moonTurn
    , cam = phi
    , rocker = beta - roller.heading
    , grand = grandHeading
    , monthLever = monthLeverFor dateTurn - dir monthLever.pivot monthLever.feeler
    , yearLever = yearLeverFor monthShown dateTurn
    , moonLever = moonLever.turn grandHeading
    , link = linkPointAt beta
    , click = clickTurn (linkPointAt beta) (tailAt grandHeading)
    , held =
        if decemberLast now then
            0

        else
            1
    , press = Maybe.map (\( c, t, _ ) -> ( c, t )) press
    }


{-| 0 at rest, 1 while the stylus holds a corrector in.
-}
bump : Float -> Float
bump t =
    clamp 0 1 (min (t / 0.4) ((1 - t) / 0.4))


{-| A part drawn at its nominal place, turned about its pivot.
-}
place : Point -> Float -> Point -> Point
place =
    Plan.rotateAbout


{-| The days the lever gives a month with these cams, read back from where its
feeler stops.
-}
monthDays : { month : List Point, year : List Point } -> Int -> Int -> Int
monthDays c m year =
    round (clickDate (leverFor c (toFloat m) (toFloat (modBy 8 year))))
