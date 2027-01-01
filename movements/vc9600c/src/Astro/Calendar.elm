module Astro.Calendar exposing (dateAngle, dateArbor, discAngle, gaps, meshes, parts, pivots, pose, weekAngle, weekArbor, wheels)

{-| Perpetual calendar, four-digit year, week, moon and tide: works z 8.63 to 9.95 above the module plate, discs 10.40
to 10.93. The mechanism is inferred (`Calendar.Program`, `Calendar.Lever`, `Calendar.Year`, `Calendar.Moon`).

The date star (31) and week star (52) share the axis of the calendar dial, as nested arbors for the two hands.
The day star (7) carries the day disc, drives the weekday-number disc and steps the week star on Mondays. The date star
moves the month star when it passes 31, and the month arbor turns the programme cam, the year and the leap-year disc.

-}

import Astro.Calendar.Follower as Follower
import Astro.Calendar.Kit as Kit exposing (..)
import Astro.Calendar.Lever as Lever
import Astro.Calendar.Moon as Moon
import Astro.Calendar.Program as Program
import Astro.Calendar.Year as Year
import Cad.Solid
import Finish
import Gear exposing (Point)
import Model exposing (Mesh, Part, Pivot, Pose, State, Wheel)


{-| The hand arbors at `Layout.calendarAxis`, nested as the pipes of the hands above `z` 10.96 are: the date arbor
inside, the week pipe round it.
-}
dateArbor : { radius : Float, top : Float }
dateArbor =
    { radius = 0.24, top = 10.96 }


weekArbor : { radius : Float, bore : Float, top : Float }
weekArbor =
    { radius = 0.4, bore = 0.26, top = 10.96 }



-- Readings, degrees clockwise, as the mechanism stands


dateIndex : Int -> Int
dateIndex n =
    Program.date n - 1


monthIndex : Int -> Int
monthIndex n =
    Program.month n - 1


leapIndex : Int -> Int
leapIndex n =
    modBy 4 (Program.programme n // 12)


dateAngle : State -> Float
dateAngle s =
    360 / 31 * (stepped 31 dateIndex s + 1)


weekAngle : State -> Float
weekAngle s =
    360 / 52 * stepped 52 Program.weekPosition s


dayAngle : State -> Float
dayAngle s =
    360 / 7 * stepped 7 Program.weekday s


{-| For the ids of Exterior.Discs, on its scales.
-}
discAngle : String -> State -> Float
discAngle id s =
    case id of
        "astro.disc-day" ->
            dayAngle s

        "astro.disc-weekday" ->
            dayAngle s

        "astro.disc-month" ->
            30 * stepped 12 monthIndex s

        "astro.disc-leap" ->
            90 * stepped 4 leapIndex s

        "astro.disc-year-1000" ->
            Year.digitDegrees 1000 s

        "astro.disc-year-100" ->
            Year.digitDegrees 100 s

        "astro.disc-year-10" ->
            Year.digitDegrees 10 s

        "astro.disc-year-1" ->
            Year.digitDegrees 1 s

        "astro.disc-moon" ->
            Moon.discAngle s

        "astro.disc-tide" ->
            Moon.discAngle s - 270

        _ ->
            0


{-| Turn of a disc or arbor since rest, from its reading.
-}
since : (State -> Float) -> State -> Float
since reading s =
    -(degrees (reading s - reading Model.rest))



-- Stars


{-| The week star works above the grand lever, on the only stretch of its pipe that is free.
-}
weekZ : Float
weekZ =
    9.52


dateStar : Star
dateStar =
    { axis = calendar
    , outline = starOutline calendar 31 3 2.55 (degrees 160 - pi / 31)
    , turn = starTurn -1 31 dateIndex
    }


dayStar : Star
dayStar =
    { axis = day
    , outline = starOutline day 7 1.5 0.9 (degrees 90 - pi / 7)
    , turn = starTurn -1 7 Program.weekday
    }


monthStar : Star
monthStar =
    { axis = month
    , outline = starOutline month 12 2.9 2.3 (degrees 20 - pi / 12)
    , turn = starTurn -1 12 monthIndex
    }


weekStar : Star
weekStar =
    { axis = calendar
    , outline = starOutline calendar 52 2.2 1.95 (degrees 82 - pi / 52)
    , turn = starTurn -1 52 Program.weekPosition
    }


leapStar : Star
leapStar =
    { axis = leapDrive
    , outline = starOutline leapDrive 4 1.5 0.6 (degrees 90 - pi / 4)
    , turn = starTurn 1 4 leapIndex
    }



-- Fingers: the bearing in the modelled pose, so that each passes its star's axis as it pushes it


fingerAt : Point -> Point -> Int -> Float -> Float -> Float
fingerAt from to now passing pitch =
    bearing from to + (passing - toFloat now) * pitch



-- Grand lever clicks


type alias Click =
    { name : String, label : String, star : Star, pivot : Point, nose : Point }


clicks : List Click
clicks =
    [ Click "date" "date" dateStar Lever.dateClick (seat dateStar (degrees 160 + 8 * 2 * pi / 31) 0.12)
    , Click "day" "day" dayStar Lever.dayClick (seat dayStar (degrees 90 + 5 * 2 * pi / 7) 0.12)
    ]


{-| Where a click's pivot and nose stand: carried by the lever, then the nose rides out of the teeth.
-}
clickState : Click -> State -> { carried : Float, pivot : Point, nose : Point, lift : Float }
clickState c s =
    let
        atRest =
            Lever.leverAngle Model.rest

        carried =
            Lever.leverAngle s - atRest

        move =
            Follower.rotate leverPivot carried

        q =
            move (Follower.rotate leverPivot atRest c.pivot)

        n =
            move c.nose
    in
    { carried = carried
    , pivot = q
    , nose = n
    , lift = Follower.lift { pivot = q, sign = outward q n c.star.axis, noses = [ ( n, 0.12 ) ] } (turned c.star s)
    }


clickUnit : Click -> Unit
clickUnit c =
    let
        q =
            Follower.rotate leverPivot (Lever.leverAngle Model.rest) c.pivot

        id =
            c.name ++ "-click"
    in
    { empty
        | parts =
            [ part id (c.label ++ " click of the grand lever") Finish.steel 9.0 <|
                Gear.lever { path = [ ( q, 0.4 ), ( beakElbow c.star c.nose, 0.2 ), ( c.nose, 0.24 ) ], bores = [ ( q, 0.14 ) ], z = 9.0, height = thick }
            ]
        , poses =
            \s ->
                let
                    now =
                        clickState c s
                in
                [ ( "astro.cal-" ++ id
                  , Model.compose (Model.turn leverPivot now.carried) (Model.turn q now.lift)
                  )
                ]
    }



-- Date snail and its feeler


snailBearing : Float
snailBearing =
    degrees 32


snailRadius : Int -> Float
snailRadius date =
    0.6 + 0.02 * toFloat date


snailOutline : List Point
snailOutline =
    let
        now =
            dateIndex restDay

        pitch =
            2 * pi / 31

        sector i =
            let
                middle =
                    snailBearing + toFloat i * pitch
            in
            List.map (\k -> Gear.pointAt calendar (snailRadius (modBy 31 (now + i))) (middle + pitch * (toFloat k / 3 - 0.5)))
                (List.range 0 3)
    in
    List.concatMap sector (List.range 0 30)


snail : Star
snail =
    { axis = calendar, outline = snailOutline, turn = dateStar.turn }


feeler : { pivot : Point, nose : Point, rho : Float }
feeler =
    let
        nose =
            Gear.pointAt calendar (snailRadius 0 + 0.08) snailBearing
    in
    { pivot = Gear.pointAt nose 3.3 (snailBearing + pi / 2), nose = nose, rho = 0.08 }


feelerSwing : State -> Float
feelerSwing s =
    Follower.lift { pivot = feeler.pivot, sign = outward feeler.pivot feeler.nose calendar, noses = [ ( feeler.nose, feeler.rho ) ] } (turned snail s)


snailUnit : Unit
snailUnit =
    let
        rested =
            feelerSwing Model.rest

        tip =
            Follower.rotate feeler.pivot rested feeler.nose
    in
    { empty
        | parts =
            [ part "date-feeler" "month-end feeler on the date snail" Finish.steel 9.36 <|
                Gear.lever { path = [ ( feeler.pivot, 0.34 ), ( beakElbow snail tip, 0.18 ), ( tip, 2 * feeler.rho ) ], bores = [ ( feeler.pivot, 0.08 ) ], z = 9.36, height = 0.08 }
            , part "date-feeler-screw" "month-end feeler screw" Finish.blued 9.5 <|
                Gear.screw { at = feeler.pivot, z = 9.44, side = 1, head = 0.18, shank = 0.08, length = 9.44 - foot, slot = 1 }
            ]
        , poses = \s -> [ turning "date-feeler" feeler.pivot (feelerSwing s - rested) ]
        , pivots = [ pivot "date-feeler" feeler.pivot foot -1 0.08 False ]
    }



-- Arbors with their stars and discs


starSolid : Point -> Float -> Int -> Float -> Float -> Float -> Float -> Cad.Solid.Solid
starSolid at z points tip root phase bore =
    Gear.star { at = at, z = z, height = thick, points = points, tip = tip, root = root, phase = phase, bore = bore }


arbors : Unit
arbors =
    let
        now =
            restDay

        dateShaft =
            union
                [ shaft calendar [ ( foot, dateArbor.radius ), ( dateArbor.top, 0 ) ]
                , starSolid calendar 9.0 31 3 2.55 (degrees 160 - pi / 31) 0.18
                , finger calendar 9.12 3 (fingerAt calendar month (dateIndex now) 30.5 (2 * pi / 31)) 0.18
                , Gear.plate { outline = snailOutline, holes = [], bores = [ ( calendar, 0.18 ) ], z = 9.36, height = 0.08 }
                ]

        weekPipe =
            union
                [ tube calendar weekZ 10.4 weekArbor.radius weekArbor.bore

                -- a neck, where the outer year ring passes
                , tube calendar 10.4 10.6 0.29 weekArbor.bore
                , tube calendar 10.6 weekArbor.top weekArbor.radius weekArbor.bore
                , starSolid calendar weekZ 52 2.2 1.95 (degrees 82 - pi / 52) 0.3
                ]

        dayDrive =
            distance day weekdayDrive / 30

        dayPhase =
            Gear.meshPhase { at = weekdayDrive, teeth = 30, phase = 0 } { at = day, teeth = 30 }

        dayArbor =
            union
                [ shaft day [ ( foot, 0.25 ), ( (discSpec "day").z, (discSpec "day").inner ), ( top "day", 0 ) ]
                , finger day 9.54 3.65 (fingerAt day calendar (Program.weekday now) 6.5 (2 * pi / 7)) 0.23
                , starSolid day 9.0 7 1.5 0.9 (degrees 90 - pi / 7) 0.23
                , wheelSolid day 9.24 30 dayDrive dayPhase 0.23
                ]

        monthArbor =
            union
                [ shaft month [ ( foot, 0.25 ), ( (discSpec "month").z, (discSpec "month").inner ), ( top "month", 0 ) ]
                , finger month 8.76 1.57 (fingerAt month Year.idlerAxis (monthIndex now) 11.5 (degrees 30)) 0.23
                , Gear.pinion { at = month, z = 8.88, height = thick, leaves = 12, module_ = 0.15, phase = Lever.monthPhase, bore = 0.23 }
                , starSolid month 9.12 12 2.9 2.3 (degrees 20 - pi / 12) 0.23
                , finger month 9.24 3.3 (fingerAt month leapDrive (monthIndex now) 11.5 (degrees 30)) 0.23
                ]

        -- A drive arbor ends in a thin wheel that turns a disc by the teeth on its rim, over a cock that reaches in
        -- under the disc from outside the large disc below, and carries the disc's stud.
        rimDrive o =
            let
                module_ =
                    (discSpec o.name).outer / (toFloat o.teeth / 2 + 0.95)

                discPhase =
                    Gear.meshPhase { at = o.drive, teeth = o.teeth, phase = o.phase } { at = o.disc, teeth = o.teeth }

                cockFoot =
                    Gear.pointAt o.disc 2.1 o.cock
            in
            { empty
                | parts =
                    [ part (o.name ++ "-cock") (o.label ++ " disc cock and stud") Finish.brushed 10.76 <|
                        union
                            [ shaft cockFoot [ ( foot, 0.2 ), ( 10.795, 0 ) ]
                            , Gear.lever { path = [ ( cockFoot, 0.5 ), ( o.disc, 0.6 ) ], bores = [], z = 10.735, height = 0.06 }
                            , shaft o.disc [ ( 10.75, 0.25 ), ( 10.93, 0 ) ]
                            ]
                    , discPart o.name (o.label ++ " disc with toothed rim") Finish.white <|
                        Gear.wheel { at = o.disc, z = (discSpec o.name).z, height = (discSpec o.name).height, teeth = o.teeth, module_ = module_, phase = discPhase, bore = 0.25, arms = 0 }
                    ]
                , pivots = [ pivot (o.name ++ "-cock") cockFoot foot -1 0.2 False ]
                , wheels =
                    [ gear (o.name ++ "-drive") o.arbor o.drive o.teeth module_ 10.8
                    , gear (o.name ++ "-rim") o.name o.disc o.teeth module_ 10.8
                    ]
                , meshes = [ mesh (o.name ++ "-drive") (o.name ++ "-rim") ]
            }

        thinWheel at teeth tip phase =
            Gear.wheel { at = at, z = 10.8, height = 0.1, teeth = teeth, module_ = tip / (toFloat teeth / 2 + 0.95), phase = phase, bore = 0.12, arms = 0 }

        weekdayArbor =
            union
                [ shaft weekdayDrive [ ( foot, 0.15 ), ( 10.9, 0 ) ]
                , wheelSolid weekdayDrive 9.24 30 dayDrive 0 0.13
                , thinWheel weekdayDrive 35 (discSpec "weekday").outer 0
                ]

        leapArbor =
            union
                [ shaft leapDrive [ ( foot, 0.15 ), ( 10.9, 0 ) ]
                , starSolid leapDrive 9.24 4 1.5 0.6 (degrees 90 - pi / 4) 0.13
                , thinWheel leapDrive 32 (discSpec "leap").outer 0
                ]

        discs =
            [ discPart "day" "day disc" Finish.white (discRing "day")
            , discPart "month" "month disc" Finish.white (discRing "month")
            ]

        top name =
            (discSpec name).z + (discSpec name).height
    in
    join
        [ { parts =
                part "date-arbor" "date star of 31 with its finger and snail, on the date hand's arbor" Finish.steel 9.0 dateShaft
                    :: part "week-pipe" "week star of 52 on the week hand's pipe" Finish.steel weekZ weekPipe
                    :: part "day-arbor" "day star of 7, week finger and weekday wheel" Finish.steel 9.0 dayArbor
                    :: part "month-arbor" "month star of 12, year fingers and cam pinion" Finish.steel 9.12 monthArbor
                    :: part "weekday-drive" "weekday disc drive" Finish.steel 9.24 weekdayArbor
                    :: part "leap-drive" "leap-year star and drive wheel" Finish.steel 9.24 leapArbor
                    :: discs
          , poses =
                \s ->
                    let
                        dayTurn =
                            since dayAngle s

                        monthTurn =
                            since (discAngle "astro.disc-month") s

                        leapTurn =
                            since (discAngle "astro.disc-leap") s
                    in
                    [ turning "date-arbor" calendar (since dateAngle s)
                    , turning "week-pipe" calendar (since weekAngle s)
                    , turning "day-arbor" day dayTurn
                    , ( "astro.disc-day", Model.turn day dayTurn )
                    , turning "month-arbor" month monthTurn
                    , ( "astro.disc-month", Model.turn month monthTurn )
                    , turning "weekday-drive" weekdayDrive -dayTurn
                    , ( "astro.disc-weekday", Model.turn weekdayAxis dayTurn )
                    , turning "leap-drive" leapDrive -leapTurn
                    , ( "astro.disc-leap", Model.turn leapAxis leapTurn )
                    ]
          , pivots =
                [ pivot "date-back" calendar foot -1 dateArbor.radius True
                , pivot "week-front" calendar head 1 weekArbor.radius True
                , pivot "weekday-drive-back" weekdayDrive foot -1 0.15 True
                , pivot "leap-drive-back" leapDrive foot -1 0.15 True
                ]
                    ++ pivotPair "day" day 0.25
                    ++ pivotPair "month" month 0.25
          , wheels =
                [ gear "day-wheel" "day-arbor" day 30 dayDrive 9.24
                , gear "weekday-wheel" "weekday-drive" weekdayDrive 30 dayDrive 9.24
                ]
          , meshes = [ mesh "day-wheel" "weekday-wheel" ]
          }
        , rimDrive { name = "weekday", label = "weekday-number", arbor = "weekday-drive", disc = weekdayAxis, drive = weekdayDrive, teeth = 35, phase = 0, cock = degrees 110 }
        , rimDrive { name = "leap", label = "leap-year", arbor = "leap-drive", disc = leapAxis, drive = leapDrive, teeth = 32, phase = 0, cock = degrees 70 }
        ]


jumpers : List { name : String, label : String, star : Star, angle : Float, rho : Float, arm : Float, z : Float, spring : Bool }
jumpers =
    [ { name = "date", label = "date", star = dateStar, angle = degrees 160, rho = 0.12, arm = -1.8, z = 9.0, spring = True }
    , { name = "day", label = "day", star = dayStar, angle = degrees 90, rho = 0.12, arm = 1.4, z = 9.0, spring = True }
    , { name = "month", label = "month", star = monthStar, angle = degrees 20, rho = 0.14, arm = 1.7, z = 9.12, spring = True }
    , { name = "week", label = "week", star = weekStar, angle = degrees 82, rho = 0.065, arm = 2.2, z = weekZ, spring = False }
    , { name = "leap", label = "leap-year", star = leapStar, angle = degrees 0, rho = 0.14, arm = 1.4, z = 9.24, spring = True }
    ]


jumperUnits : Unit
jumperUnits =
    join (List.map jumper jumpers)


{-| Gaps that must stay positive while the calendar works: every click and jumper nose against its star, the date
feeler against the snail, the grand lever against the cam and the midnight finger. `lifted` 0 is a planted fault.
-}
gaps : Float -> State -> List ( String, Float )
gaps lifted s =
    let
        lever =
            if lifted == 0 then
                Lever.leverAngle Model.rest

            else
                Lever.leverAngle s

        jumperGap j =
            let
                nose =
                    seat j.star j.angle j.rho

                q =
                    Gear.pointAt (beakElbow j.star nose) j.arm (j.angle + pi / 2)

                outline =
                    turned j.star s

                swing =
                    lifted * Follower.lift { pivot = q, sign = outward q nose j.star.axis, noses = [ ( nose, j.rho ) ] } outline
            in
            ( j.name ++ " jumper", Follower.clearance outline ( Follower.rotate q swing nose, j.rho ) )

        clickGap c =
            let
                now =
                    clickState c s
            in
            ( c.name ++ " click", Follower.clearance (turned c.star s) ( Follower.rotate now.pivot (lifted * now.lift) now.nose, 0.12 ) )
    in
    [ ( "grand lever and cam", Lever.feelerGap lever s )
    , ( "grand lever and midnight finger", Lever.pinGap lever s )
    , ( "date feeler"
      , Follower.clearance (turned snail s) ( Follower.rotate feeler.pivot (lifted * feelerSwing s) feeler.nose, feeler.rho )
      )
    ]
        ++ List.map jumperGap jumpers
        ++ List.map clickGap clicks



-- Module


whole : Unit
whole =
    join
        [ arbors
        , jumperUnits
        , join (List.map clickUnit clicks)
        , snailUnit
        , Lever.unit
        , Year.unit
        , Moon.unit
        ]


parts : List Part
parts =
    whole.parts


pose : State -> List ( String, Pose )
pose s =
    whole.poses s


pivots : List Pivot
pivots =
    whole.pivots


wheels : List Wheel
wheels =
    whole.wheels


meshes : List Mesh
meshes =
    whole.meshes
