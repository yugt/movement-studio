module Exterior.Hands exposing (Blade(..), blade, cap, hand, skeleton)

{-| Hand outlines from the measured widths along each hand (EXT), pointing to
twelve with the pivot at the origin.
-}

import Cad.Solid exposing (Solid(..))
import Exterior.Outline as Outline exposing (Point)
import Kit exposing (span)
import Layout exposing (Span)


{-| Radius and full width along the hand, from the pivot to the tip.
-}
type Blade
    = Blade (List ( Float, Float ))


blade : Blade -> List Point
blade (Blade widths) =
    let
        side sign =
            Outline.smooth 4 [ List.map (\( r, w ) -> ( sign * w / 2, r )) widths ]

        tip sign =
            List.reverse widths
                |> List.head
                |> Maybe.map (\( r, w ) -> [ ( sign * w / 2, r ) ])
                |> Maybe.withDefault []
    in
    side 1 ++ tip 1 ++ tip -1 ++ List.reverse (side -1)


{-| A hand: its blade and boss in `z`, a pipe reaching to `foot`, bored through.
`foot` may lie on either side of the blade.
-}
hand : { z : Span, foot : Float, boss : Float, pipe : Float, bore : Float } -> List Point -> Solid
hand o outline =
    let
        whole =
            span (min o.z.low o.foot) (max o.z.high o.foot)
    in
    Cut
        (Kit.union
            ([ Kit.prism o.z { outline = outline, windows = [], holes = [] }
             , Kit.disc ( 0, 0 ) o.z o.boss
             ]
                ++ (if whole.high - whole.low > o.z.high - o.z.low + 0.001 then
                        [ Kit.disc ( 0, 0 ) whole o.pipe ]

                    else
                        []
                   )
            )
        )
        (Kit.drill whole [ ( ( 0, 0 ), o.bore ) ])


{-| The second time zone's hand: a thin stem and an open pear.
-}
skeleton : { z : Span, boss : Float, bore : Float } -> Solid
skeleton o =
    let
        outline =
            blade (Blade [ ( 0, 0.5 ), ( 3.8, 0.32 ), ( 7.4, 0.34 ), ( 8.1, 1.2 ), ( 8.8, 1.76 ), ( 9.5, 1.62 ), ( 10.3, 0.92 ), ( 11.1, 0.44 ), ( 12.04, 0.12 ) ])

        window =
            blade (Blade [ ( 7.95, 0.04 ), ( 8.4, 0.72 ), ( 8.9, 1.04 ), ( 9.4, 0.9 ), ( 9.9, 0.5 ), ( 10.45, 0.04 ) ])
    in
    Cut (Kit.union [ Kit.prism o.z { outline = outline, windows = [], holes = [] }, Kit.disc ( 0, 0 ) o.z o.boss ])
        (Kit.prism (span (o.z.low - 0.1) (o.z.high + 0.1)) { outline = window, windows = [], holes = [] }
            :: Kit.drill o.z [ ( ( 0, 0 ), o.bore ) ]
        )


{-| The domed cap over a stack of hands, bored to sit on the arbor.
-}
cap : { radius : Float, bore : Float, from : Float, to : Float } -> Solid
cap o =
    let
        d =
            o.to - o.from
    in
    Kit.revolve ( 0, 0 )
        [ ( o.bore, o.from )
        , ( o.radius, o.from )
        , ( o.radius, o.from + 0.4 * d )
        , ( 0.8 * o.radius, o.from + 0.8 * d )
        , ( 0.45 * o.radius, o.to )
        , ( o.bore, o.to )
        ]
