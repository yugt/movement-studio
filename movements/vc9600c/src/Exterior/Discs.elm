module Exterior.Discs exposing (Disc, angle, discs, encode, pose, poses)

{-| The discs read through the windows of the civil dial. The Astro modules build the solids with these ids,
axes and sizes; their prints (src/prints/front-discs.js) are laid out from the same numbers.

Angles are degrees clockwise from 12. A disc in its zero position shows item 0 at the bearing `window` from its
own axis, item `k` at `window - k * pitch`; `angle` is how far it has turned clockwise. Model the solid at
`Model.rest`; `pose` turns it from there.

Arrangement (inferred: the maker publishes none of it):

  - Four year digits in one window 2.54 mm wide: four rings about one axis 2.7 mm right of the window, so that each
    digit slot lies on its own radius. They are coplanar, never overlap, and can be driven by concentric pipes.
    They lie lowest, under the month disc, which does not reach the year window.
  - Day and month have their own discs, axes left and right of the calendar arbor, words read along a radius.
    The weekday number and leap year discs lie above them.
  - The moon disc turns on the moon axis; the tide ring surrounds it and shows its window 4.5 to 6.3 mm out, which is
    where the measured tide aperture is. Both turn once in 59 days.
  - The city ring's axis is 1 mm below the second zone's arbor: with the cities 15 degrees apart, that is what puts
    the five names read in the press picture where they are.

-}

import Json.Encode as E
import Layout
import Model exposing (Pose, State)
import Show
import Sky.Calendar as Calendar
import Sky.Sun
import Sky.World


type alias Disc =
    { id : String
    , x : Float
    , y : Float
    , inner : Float
    , outer : Float
    , z : Float
    , height : Float
    , window : Float
    , pitch : Float
    , angle : State -> Float
    }


{-| The three planes, all inside `Layout.moduleDiscs`.
-}
low : Float
low =
    10.45


middle : Float
middle =
    10.63


high : Float
high =
    10.8


thickness : Float
thickness =
    0.1


disc : String -> Layout.Axis -> ( Float, Float ) -> Float -> Float -> Float -> (State -> Float) -> Disc
disc name ( x, y ) ( inner, outer ) z window pitch turned =
    Disc ("astro.disc-" ++ name) x y inner outer z thickness window pitch turned


date : State -> Calendar.Date
date s =
    Calendar.date (floor s.civil)


weekdayIndex : State -> Float
weekdayIndex s =
    toFloat (Calendar.weekday (floor s.civil) - 1)


yearDigit : Int -> State -> Float
yearDigit place s =
    36 * toFloat (modBy 10 ((date s).year // place))


discs : List Disc
discs =
    let
        yearAxis =
            ( 2.7, 13.7 )

        -- Digits at 3.48, 2.96, 2.44 and 1.92 mm; the outer and inner rings are wider to close the window.
        year name ( inner, outer ) place =
            disc name yearAxis ( inner, outer ) low 270 36 (yearDigit place)

        calendarY =
            Tuple.second Layout.calendarAxis
    in
    [ year "year-1000" ( 3.24, 3.98 ) 1000
    , year "year-100" ( 2.72, 3.2 ) 100
    , year "year-10" ( 2.2, 2.68 ) 10
    , year "year-1" ( 1.3, 2.16 ) 1
    , disc "day" ( -5.74, calendarY - 0.06 ) ( 0.6, 4.45 ) middle 90 (360 / 7) (\s -> weekdayIndex s * 360 / 7)
    , disc "month" ( 5.79, calendarY - 0.08 ) ( 0.6, 4.45 ) middle 270 30 (\s -> 30 * toFloat ((date s).month - 1))
    , disc "weekday" ( -8.87, 11.5 ) ( 0.3, 1.7 ) high 180 (360 / 7) (\s -> weekdayIndex s * 360 / 7)
    , disc "leap" ( 8.79, 11.5 ) ( 0.3, 1.6 ) high 180 90 (\s -> 90 * toFloat (Calendar.leapPhase (date s).year))
    , disc "moon" Layout.moonAxis ( 0.4, 4.4 ) middle 0 180 Show.moon
    , disc "tide" Layout.moonAxis ( 4.46, 6.3 ) middle 199 90 (\s -> Show.moon s - 270)

    -- The bore clears the second zone's arbor. Item k is the place k hours east of London.
    -- Show.city turns the other way from the order of names in the press picture, hence the minus.
    , disc "city" ( 9.2, -1.0 ) ( 2, 5.7 ) middle 176.5 15 (\s -> -(Show.city s))

    -- Item k is the ecliptic longitude of k degrees; pitch 1 degree.
    , disc "zodiac" Layout.sunAxis ( 1.3, 5.9 ) middle 180 1 Show.zodiac
    ]


{-| Degrees clockwise from the zero position; 0 for an unknown id.
-}
angle : String -> State -> Float
angle id s =
    discs
        |> List.filter (\d -> d.id == id)
        |> List.head
        |> Maybe.map (\d -> d.angle s)
        |> Maybe.withDefault 0


pose : State -> Disc -> ( String, Pose )
pose s d =
    ( d.id, Model.turn ( d.x, d.y ) (Show.front (d.angle s - d.angle Model.rest)) )


poses : State -> List ( String, Pose )
poses s =
    List.map (pose s) discs


{-| For the prints: the numbers above with each disc's angle at `Model.rest`.
-}
encode : E.Value
encode =
    let
        one d =
            ( d.id
            , E.object
                [ ( "x", E.float d.x )
                , ( "y", E.float d.y )
                , ( "inner", E.float d.inner )
                , ( "outer", E.float d.outer )
                , ( "top", E.float (d.z + d.height) )
                , ( "window", E.float d.window )
                , ( "pitch", E.float d.pitch )
                , ( "rest", E.float (d.angle Model.rest) )
                ]
            )
    in
    E.object
        [ ( "discs", E.object (List.map one discs) )
        , ( "cities"
          , E.list (\( name, hours ) -> E.object [ ( "name", E.string name ), ( "hours", E.int hours ) ]) Sky.World.cities
          )
        , ( "constellations"
          , E.list (\( name, from ) -> E.object [ ( "name", E.string name ), ( "from", E.float from ) ]) Sky.Sun.constellations
          )
        ]
