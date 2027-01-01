module FrontTest exposing (suite)

import Expect exposing (FloatingPointTolerance(..))
import Exterior.Discs as Discs exposing (Disc)
import Exterior.Front as Front
import Json.Decode as D
import Layout
import Model exposing (State)
import Set
import Sky.Calendar as Calendar
import Sky.World
import Test exposing (Test, describe, test)


disc : String -> Disc
disc name =
    Discs.discs
        |> List.filter (\d -> d.id == "astro.disc-" ++ name)
        |> List.head
        |> Maybe.withDefault (Disc name 0 0 0 0 0 0 0 1 (\_ -> 0))


{-| The item that stands in a disc's window.
-}
shown : State -> String -> Int
shown s name =
    let
        d =
            disc name
    in
    modBy (round (360 / d.pitch)) (round (d.angle s / d.pitch))


on : Int -> Int -> Int -> State
on year month day =
    let
        rest =
            Model.rest
    in
    { rest | civil = toFloat (Calendar.serial { year = year, month = month, day = day }) + 0.5 }


calendarWindows : State -> List Int
calendarWindows s =
    List.map (shown s) [ "year-1000", "year-100", "year-10", "year-1", "month", "day", "weekday", "leap" ]


window : String -> List ( Float, Float )
window name =
    let
        point =
            D.map2 Tuple.pair (D.index 0 D.float) (D.index 1 D.float)
    in
    D.decodeValue (D.at [ "dial", "windows", name ] (D.list point)) Front.layout
        |> Result.withDefault []


inside : ( Float, Float ) -> List ( Float, Float ) -> Bool
inside ( x, y ) outline =
    let
        crosses ( ax, ay ) ( bx, by ) =
            (ay > y) /= (by > y) && x < ax + (y - ay) / (by - ay) * (bx - ax)
    in
    List.map2 crosses outline (List.drop 1 outline ++ List.take 1 outline)
        |> List.filter identity
        |> List.length
        |> modBy 2
        |> (==) 1


{-| Where the word of a disc stands when it is in the window.
-}
word : String -> Float -> ( Float, Float )
word name radius =
    let
        d =
            disc name
    in
    ( d.x + radius * sin (degrees d.window), d.y + radius * cos (degrees d.window) )


{-| Pairs of discs that occupy the same space: rings must either nest on one axis or lie side by side.
-}
collisions : List Disc -> List ( String, String )
collisions list =
    let
        clash a b =
            let
                apart =
                    sqrt ((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2)

                sameLevel =
                    a.z < b.z + b.height && b.z < a.z + a.height
            in
            sameLevel
                && not (apart >= a.outer + b.outer || apart + a.outer <= b.inner || apart + b.outer <= a.inner)

        pairs remaining =
            case remaining of
                first :: others ->
                    List.map (Tuple.pair first) others ++ pairs others

                [] ->
                    []
    in
    pairs list
        |> List.filter (\( a, b ) -> clash a b)
        |> List.map (\( a, b ) -> ( a.id, b.id ))


suite : Test
suite =
    describe "civil face"
        [ test "calendar windows read 2025 AUG FRI 5, the year after a leap year" <|
            \_ -> calendarWindows Model.rest |> Expect.equal [ 2, 0, 2, 5, 7, 4, 4, 1 ]
        , test "calendar windows on 29 February 2028, a Tuesday in a leap year" <|
            \_ -> calendarWindows (on 2028 2 29) |> Expect.equal [ 2, 0, 2, 8, 1, 1, 1, 0 ]
        , test "calendar windows on 1 January 2100, a Friday three years after a leap year" <|
            \_ -> calendarWindows (on 2100 1 1) |> Expect.equal [ 2, 1, 0, 0, 0, 4, 4, 0 ]
        , test "every window shows the place its disc prints on" <|
            \_ ->
                [ ( "year", word "year-1000" 3.48 )
                , ( "year", word "year-100" 2.96 )
                , ( "year", word "year-10" 2.44 )
                , ( "year", word "year-1" 1.92 )
                , ( "day", word "day" 3.05 )
                , ( "month", word "month" 3.05 )
                , ( "weekday", word "weekday" 1.24 )
                , ( "leap", word "leap" 1.21 )
                , ( "moon", word "moon" 2.45 )
                , ( "tide", word "tide" 5.4 )
                , ( "city", word "city" 4.74 )
                , ( "zodiac", word "zodiac" 4.9 )
                ]
                    |> List.filter (\( name, point ) -> not (inside point (window name)))
                    |> Expect.equal []
        , test "the year reads from left to right" <|
            \_ ->
                List.map (\( name, r ) -> Tuple.first (word name r))
                    [ ( "year-1000", 3.48 ), ( "year-100", 2.96 ), ( "year-10", 2.44 ), ( "year-1", 1.92 ) ]
                    |> (\xs -> Expect.equal (List.sort xs) xs)
        , test "the city at the index is the one whose time the second zone shows" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    d =
                        disc "city"

                    -- The red index stands one city clockwise short of the middle of the window.
                    atIndex zone =
                        Sky.World.cities
                            |> List.filter
                                (\( _, hours ) ->
                                    let
                                        bearing =
                                            d.window - d.pitch * toFloat hours + d.angle { rest | zone = zone }
                                    in
                                    abs (sin (degrees (bearing - d.window + 15) / 2)) < 0.01
                                )
                            |> List.map Tuple.first
                in
                Expect.equal [ [ "LOND" ], [ "GENEVA" ], [ "TOKYO" ] ] (List.map atIndex [ -1, 0, 8 ])
        , test "disc ids are unique and the discs stay in their depth band" <|
            \_ ->
                let
                    ( from, to ) =
                        ( Layout.moduleDiscs.from, Layout.moduleDiscs.to )
                in
                Expect.all
                    [ \list -> Expect.equal (List.length list) (Set.size (Set.fromList (List.map .id list)))
                    , \list -> Expect.equal [] (List.filter (\d -> d.z < from || d.z + d.height > to) list)
                    ]
                    Discs.discs
        , test "no two discs occupy the same space" <|
            \_ -> collisions Discs.discs |> Expect.equal []
        , test "a month disc on the level of the year rings is found to collide with them" <|
            \_ ->
                let
                    month =
                        disc "month"
                in
                collisions [ disc "year-1", { month | z = (disc "year-1").z } ]
                    |> List.length
                    |> Expect.equal 1
        , test "hands and rings stand as modelled at rest and move with the time" <|
            \_ ->
                let
                    rest =
                        Model.rest

                    turned id s =
                        Front.pose s
                            |> List.filter (\( name, _ ) -> name == id)
                            |> List.map (\( _, p ) -> p.angle)

                    still =
                        Front.pose rest |> List.filter (\( _, p ) -> abs p.angle + abs p.x + abs p.y > 1.0e-6)
                in
                Expect.all
                    [ \_ -> Expect.equal [] still

                    -- Five minutes: the minute hand goes 30 degrees clockwise.
                    , \_ ->
                        case turned "minute-hand" { rest | civil = rest.civil + 5 / 1440 } of
                            [ a ] ->
                                a |> Expect.within (Absolute 1.0e-4) (degrees -30)

                            _ ->
                                Expect.fail "no minute hand"
                    ]
                    ()
        , test "counters are concentric with the movement's axes" <|
            \_ ->
                let
                    centre name =
                        D.decodeValue
                            (D.at [ "dial", "counters", name ] (D.map2 Tuple.pair (D.index 0 D.float) (D.index 1 D.float)))
                            Front.layout
                in
                Expect.equal
                    (List.map Ok [ Layout.calendarAxis, Layout.zoneAxis, Layout.moonAxis, Layout.sunAxis ])
                    (List.map centre [ "calendar", "zone", "moon", "sun" ])
        ]
