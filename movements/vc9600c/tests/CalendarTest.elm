module CalendarTest exposing (suite)

import Astro.Calendar as Calendar
import Astro.Calendar.Program as Program exposing (Mech)
import Cad.Solid exposing (Solid(..))
import Dict exposing (Dict)
import Expect
import Exterior.Discs as Discs
import Layout
import Model exposing (Part, State, rest)
import Show
import Sky.Calendar as Gregorian
import Test exposing (Test, describe, test)



-- The mechanism stepped night by night, with the hand corrections it needs


type alias Watch =
    { mech : Mech, year : Int, weekday : Int, week : Int, weekSettings : Int, dateSettings : Int }


first : Int
first =
    Gregorian.serial { year = 1900, month = 1, day = 1 }


{-| 1 January 1900, a Monday in week 1. 1900 is a fourth year without a 29 February: the first correction.
-}
begin : Watch
begin =
    { mech = Mech 1 0, year = 1900, weekday = 0, week = 1, weekSettings = 0, dateSettings = 0 }


count : Bool -> Int
count b =
    if b then
        1

    else
        0


{-| The night before `day`, by the cam `radius`; `corrected` applies the owner's two corrections.
-}
night : (Int -> Float) -> Bool -> Int -> Watch -> Watch
night radius corrected day w =
    let
        moved =
            Program.step radius w.mech

        today =
            Gregorian.date day

        byHand =
            corrected && modBy 100 today.year == 0 && modBy 400 today.year /= 0 && today.month == 3 && today.day == 1 && moved.date == 29

        mech =
            if byHand then
                Program.step radius moved

            else
                moved

        weekday =
            modBy 7 (w.weekday + 1)

        star =
            if weekday == 0 then
                modBy 52 w.week + 1

            else
                w.week

        -- The week corrector: after a 53-week year the star is one ahead.
        due =
            modBy 52 ((Gregorian.isoWeek day).week - 1) + 1

        setWeek =
            corrected && weekday == 0 && star /= due
    in
    { mech = mech
    , year = w.year + count (mech.programme /= w.mech.programme && modBy 12 mech.programme == 0)
    , weekday = weekday
    , week =
        if setWeek then
            due

        else
            star
    , weekSettings = w.weekSettings + count setWeek
    , dateSettings = w.dateSettings + count byHand
    }


{-| Steps to `last`, collecting the first few days that are not `right`.
-}
run : Int -> Watch -> (Int -> Float) -> Bool -> (Int -> Watch -> Bool) -> Int -> ( Watch, List Int )
run from watch radius corrected right last =
    let
        go day w wrong =
            if day > last then
                ( w, List.reverse wrong )

            else
                let
                    next =
                        night radius corrected day w
                in
                go (day + 1)
                    next
                    (if right day next || List.length wrong >= 5 then
                        wrong

                     else
                        day :: wrong
                    )
    in
    go (from + 1) watch []


agrees : Int -> Watch -> Bool
agrees day w =
    let
        d =
            Gregorian.date day
    in
    (w.mech.date == d.day)
        && (modBy 12 w.mech.programme + 1 == d.month)
        && (w.year == d.year)
        && (w.weekday == Gregorian.weekday day - 1)
        && (modBy 52 w.week == modBy 52 (Gregorian.isoWeek day).week)


{-| The closed forms the poses use are the stepped mechanism.
-}
posed : Int -> Watch -> Bool
posed day w =
    (Program.date day == w.mech.date)
        && (Program.month day == modBy 12 w.mech.programme + 1)
        && (Program.year day == w.year)
        && (Program.weekday day == w.weekday)
        && (Program.weekPosition day == modBy 52 w.week)


at : Int -> Int -> Int -> Float -> State
at y m d hour =
    { rest | civil = toFloat (Gregorian.serial { year = y, month = m, day = d }) + hour / 24 }


near : Float -> Float -> Bool
near a b =
    abs (a - b - 360 * toFloat (round ((a - b) / 360))) < 0.01


dates : List State
dates =
    List.map (\k -> { rest | civil = rest.civil + toFloat (k * 97) }) (List.range -400 1600)



-- Sweeps: what every turning solid passes through


type Shape
    = Round ( Float, Float ) Float
    | Polygon (List ( Float, Float ))


type alias Piece =
    { z0 : Float, z1 : Float, shape : Shape }


pieces : Solid -> List Piece
pieces solid =
    case solid of
        Cylinder c ->
            [ Piece c.zMin (c.zMin + c.height) (Round ( c.x, c.y ) c.radius) ]

        Revolve r ->
            List.map2
                (\( ra, ha ) ( rb, hb ) -> Piece (r.z + min ha hb) (r.z + max ha hb) (Round ( r.x, r.y ) (max ra rb)))
                r.profile
                (List.drop 1 r.profile)
                |> List.filter (\p -> p.z1 - p.z0 > 1.0e-6)

        Profile p ->
            [ Piece p.zMin (p.zMin + p.height) (Polygon (List.concat (List.concat (List.take 1 p.loops)))) ]

        Prism p ->
            [ Piece p.zMin (p.zMin + p.height) (Polygon p.outline) ]

        Fuse list ->
            List.concatMap pieces list

        Cut body _ ->
            pieces body

        _ ->
            []


gapTo : ( Float, Float ) -> ( ( Float, Float ), ( Float, Float ) ) -> Float
gapTo ( px, py ) ( ( ax, ay ), ( bx, by ) ) =
    let
        ( dx, dy ) =
            ( bx - ax, by - ay )

        t =
            clamp 0 1 (((px - ax) * dx + (py - ay) * dy) / max 1.0e-12 (dx * dx + dy * dy))
    in
    sqrt ((px - ax - t * dx) ^ 2 + (py - ay - t * dy) ^ 2)


{-| Least and greatest distance of a shape from an axis.
-}
span : ( Float, Float ) -> Shape -> ( Float, Float )
span ( x, y ) shape =
    case shape of
        Round ( a, b ) r ->
            let
                d =
                    sqrt ((a - x) ^ 2 + (b - y) ^ 2)
            in
            ( max 0 (d - r), d + r )

        Polygon points ->
            let
                sides =
                    List.map2 Tuple.pair points (List.drop 1 points ++ List.take 1 points)

                crosses ( ( ax, ay ), ( bx, by ) ) =
                    (ay > y) /= (by > y) && x < ax + (y - ay) / (by - ay) * (bx - ax)
            in
            ( if modBy 2 (List.length (List.filter crosses sides)) == 1 then
                0

              else
                List.foldl (\s d -> min d (gapTo ( x, y ) s)) 1.0e9 sides
            , List.foldl (\( a, b ) d -> max d (sqrt ((a - x) ^ 2 + (b - y) ^ 2))) 0 points
            )


{-| The axis each turning part turns on, read from its pose; levers only rock and count as standing.
-}
turning : Dict String ( Float, Float )
turning =
    let
        rocking id =
            List.any (\w -> String.contains w id) [ "lever", "jumper", "spring", "click", "feeler" ]
    in
    -- several moments, so that no part happens to stand at its rest angle in all
    [ 40.3, 397.7, 4001.4, 40003.1, 400007.2 ]
        |> List.concatMap (\days -> Calendar.pose { rest | civil = rest.civil + days })
        |> List.filterMap
            (\( id, p ) ->
                let
                    ( c, s ) =
                        ( 1 - cos p.angle, sin p.angle )
                in
                if rocking id || c < 1.0e-4 then
                    Nothing

                else
                    Just ( id, ( (c * p.x - s * p.y) / (c * c + s * s), (s * p.x + c * p.y) / (c * c + s * s) ) )
            )
        |> Dict.fromList


{-| Pairs that are meant to engage: gears, fingers and jumpers in their stars, the finger on the lever's tail, the nose
on the cam.
-}
engaging : List ( String, String )
engaging =
    let
        short ( a, b ) =
            ( "astro.cal-" ++ a, "astro.cal-" ++ b )

        years =
            [ "units", "tens", "hundreds", "thousands" ]
    in
    List.map short
        ([ ( "moon-first", "midnight" )
         , ( "moon-second", "moon-first" )
         , ( "moon-wheel", "moon-second" )
         , ( "idler", "transfer" )
         , ( "transfer", "midnight" )
         , ( "cam", "month-arbor" )
         , ( "day-arbor", "weekday-drive" )
         , ( "date-arbor", "month-arbor" )
         , ( "day-arbor", "week-pipe" )
         , ( "month-arbor", "units-drive" )
         , ( "month-arbor", "leap-drive" )
         , ( "date-arbor", "date-jumper" )
         , ( "date-arbor", "date-click" )
         , ( "date-arbor", "date-feeler" )
         , ( "day-arbor", "day-jumper" )
         , ( "day-arbor", "day-click" )
         , ( "month-arbor", "month-jumper" )
         , ( "week-pipe", "week-jumper" )
         , ( "leap-drive", "leap-jumper" )
         , ( "cam", "grand-lever" )
         , ( "midnight", "grand-lever" )
         ]
            ++ List.concatMap (\f -> [ ( f ++ "-drive", "year-" ++ f ), ( f ++ "-drive", f ++ "-drive-jumper" ) ]) years
            ++ List.map2 (\f g -> ( "year-" ++ f, g ++ "-drive" )) years (List.drop 1 years)
        )
        ++ [ ( "astro.cal-weekday-drive", "astro.disc-weekday" )
           , ( "astro.cal-leap-drive", "astro.disc-leap" )

           -- turning on a stud
           , ( "astro.disc-weekday", "astro.cal-weekday-cock" )
           , ( "astro.disc-leap", "astro.cal-leap-cock" )
           , ( "astro.cal-year-units", "astro.cal-year-stud" )
           , ( "astro.cal-year-tens", "astro.cal-year-stud" )
           , ( "astro.cal-year-hundreds", "astro.cal-year-stud" )
           , ( "astro.cal-year-thousands", "astro.cal-year-stud" )
           ]


{-| Pairs where a turning part passes through another, with the depth in plan.
-}
fouls : List Part -> List ( String, String, Float )
fouls parts =
    let
        solids =
            List.map (\p -> ( p.id, pieces p.solid )) parts

        allowed a b =
            List.member ( a, b ) engaging || List.member ( b, a ) engaging

        coaxial ( a, b ) id =
            case Dict.get id turning of
                Just ( c, d ) ->
                    abs (a - c) < 0.01 && abs (b - d) < 0.01

                Nothing ->
                    False

        check id axis turned ( other, standing ) =
            -- a fixed stud carries the wheel that turns on it
            if other == id || other == id ++ "-stud" || coaxial axis other then
                Nothing

            else
                let
                    theirs b =
                        case Dict.get other turning of
                            Just centre ->
                                let
                                    d =
                                        Tuple.second (span axis (Round centre 0))

                                    r =
                                        Tuple.second (span centre b.shape)
                                in
                                ( d - r, d + r )

                            Nothing ->
                                span axis b.shape

                    depth a b =
                        if min a.z1 b.z1 - max a.z0 b.z0 < 1.0e-6 then
                            0

                        else
                            let
                                ( inner, outer ) =
                                    span axis a.shape

                                ( nearest, farthest ) =
                                    theirs b
                            in
                            max 0 (min (outer - nearest) (farthest - inner))

                    worst =
                        List.foldl (\a w -> List.foldl (\b v -> max v (depth a b)) w standing) 0 turned
                in
                if worst > 0.005 && not (allowed id other && worst < 0.9) then
                    Just ( id, other, worst )

                else
                    Nothing
    in
    List.concatMap
        (\( id, turned ) ->
            case Dict.get id turning of
                Just axis ->
                    List.filterMap (check id axis turned) solids

                Nothing ->
                    []
        )
        solids


{-| Through the midnights where most moves: into March of a common and a leap year, 30 days into a month, a new year
and a Monday.
-}
jumps : List State
jumps =
    List.concatMap
        (\( y, m, d ) ->
            List.map (\h -> at y m d h) ([ 12, 21, 22.5, 23.2, 23.6, 23.9 ] ++ List.map (\k -> 23.9835 + toFloat k / 660) (List.range 0 11) ++ [ 24.05, 24.2, 24.4 ])
        )
        [ ( 2027, 2, 28 ), ( 2028, 2, 29 ), ( 2027, 4, 30 ), ( 2029, 12, 31 ), ( 2027, 1, 3 ) ]


worstGaps : Float -> List ( String, Float )
worstGaps lifted =
    jumps
        |> List.concatMap (Calendar.gaps lifted)
        |> List.foldl (\( name, g ) -> Dict.update name (\old -> Just (min g (Maybe.withDefault g old)))) Dict.empty
        |> Dict.toList


suite : Test
suite =
    describe "Astro.Calendar"
        [ test "the cam and stars keep the Gregorian calendar from 1900 to 2300" <|
            \_ ->
                let
                    ( w, wrong ) =
                        run first begin Program.camRadius True (\day x -> agrees day x && posed day x) (Gregorian.serial { year = 2300, month = 12, day = 31 })
                in
                -- one date correction each in 1900, 2100, 2200, 2300; a week setting after every 53-week year
                Expect.equal ( [], 4, 71 ) ( wrong, w.dateSettings, w.weekSettings )
        , test "without the hand correction the cam gives 29 February 2100" <|
            \_ ->
                let
                    -- from Saturday 1 January 2000, set right
                    ( w, _ ) =
                        run 0 { begin | year = 2000, weekday = 5 } Program.camRadius False (\_ _ -> True) (Gregorian.serial { year = 2100, month = 3, day = 1 })
                in
                Expect.equal ( 29, 2 ) ( w.mech.date, modBy 12 w.mech.programme + 1 )
        , test "a cam with one February cut wrong is caught" <|
            \_ ->
                let
                    planted p =
                        Program.camRadius
                            (if p == 13 then
                                1

                             else
                                p
                            )
                in
                run first begin planted True agrees (Gregorian.serial { year = 1910, month = 1, day = 1 })
                    |> Tuple.second
                    |> Expect.notEqual []
        , test "the hands and discs read what Show and Exterior.Discs show" <|
            \_ ->
                let
                    ids =
                        List.map (\name -> "astro.disc-" ++ name) [ "day", "weekday", "month", "leap", "year-1000", "year-100", "year-10", "year-1" ]

                    wrong s =
                        not
                            (near (Calendar.dateAngle s) (Show.date s)
                                && near (Calendar.weekAngle s) (Show.week s)
                                && List.all (\id -> near (Calendar.discAngle id s) (Discs.angle id s)) ids
                            )
                in
                Expect.equal [] (List.filter wrong dates |> List.map .civil |> List.take 3)
        , test "the ten discs of this module have their solids" <|
            \_ ->
                Discs.discs
                    |> List.filter (\d -> List.any (\p -> p.id == d.id) Calendar.parts)
                    |> List.length
                    |> Expect.equal 10
        , test "the moon train follows the disc within the 0.2 degrees that 6.1 a day leaves" <|
            \_ ->
                let
                    off s =
                        let
                            e =
                                Calendar.discAngle "astro.disc-moon" s - Discs.angle "astro.disc-moon" s
                        in
                        -- two moons: half a turn reads the same
                        abs (e - 180 * toFloat (round (e / 180)))
                in
                List.filter (\s -> off s > 0.2) dates |> List.length |> Expect.equal 0
        , test "the moon teeth give 59.0625 days a turn" <|
            \_ ->
                let
                    teeth id =
                        Calendar.wheels
                            |> List.filter (\w -> w.id == "astro.cal-moon-" ++ id)
                            |> List.head
                            |> Maybe.map (.teeth >> toFloat)
                            |> Maybe.withDefault 0
                in
                (teeth "drive" / teeth "a" * teeth "b" / teeth "c" * teeth "d" / teeth "e")
                    |> Expect.within (Expect.Absolute 1.0e-12) (1 / 59.0625)
        , test "nothing turning sweeps through another part, bar the declared engagements" <|
            \_ -> Expect.equal [] (fouls Calendar.parts)
        , test "a post planted in the date finger's path is caught" <|
            \_ ->
                let
                    ( x, y ) =
                        Layout.calendarAxis

                    post =
                        { id = "planted"
                        , name = "planted post"
                        , group = "Astro.Calendar"
                        , solid = Cylinder { x = x + 2.5, y = y, zMin = 9, radius = 0.1, height = 0.5, bore = 0 }
                        , color = 0
                        , level = 0
                        , evidence = Model.Inferred
                        , source = "planted fault"
                        }
                in
                fouls (post :: Calendar.parts) |> Expect.notEqual []
        , test "lever, clicks, jumpers and feeler stay clear through the jumps" <|
            \_ -> Expect.equal [] (List.filter (\( _, g ) -> g < -0.006) (worstGaps 1))
        , test "the same parts held still foul their stars and cam" <|
            \_ ->
                List.filter (\( _, g ) -> g < -0.02) (worstGaps 0)
                    |> List.length
                    |> Expect.atLeast 5
        , test "the hand arbors nest and end behind the dial" <|
            \_ ->
                Expect.all
                    [ \_ -> Calendar.dateArbor.radius |> Expect.lessThan Calendar.weekArbor.bore
                    , \_ -> Calendar.weekArbor.top |> Expect.within (Expect.Absolute 1.0e-9) Layout.dial.from
                    , \_ -> Calendar.dateArbor.top |> Expect.within (Expect.Absolute 1.0e-9) Layout.dial.from
                    ]
                    ()
        ]
