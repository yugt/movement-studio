module Exterior.Front.Sun exposing (pieces)

{-| What stands on the solar counter, and the rings round the dial that show the sun.

The Earth turns with the declination: its equator lies along the declination needle, and N and S in the press
picture lean by the same 7 degrees.

-}

import Astro.Sun.Motion as Motion
import Cad.Solid exposing (Solid(..))
import Exterior.Front.Shape exposing (..)
import Layout
import Model exposing (Evidence(..), State)


tilt : State -> Float
tilt s =
    Motion.declination s - 90


{-| A low dome on the innermost arbor. Height 0.26 is all that the central hands leave.
-}
earth : Piece
earth =
    moving Layout.sunAxis tilt "earth" "Earth dome" "Dial" 25 0x00CFD0D2 Official "5 mm Earth (maker); height limited by the hands, inferred" <|
        Cut
            (Fuse
                [ Revolve
                    { profile =
                        [ ( 0, 11.36 ), ( 2.46, 11.36 ), ( 2.46, 11.44 ), ( 2.36, 11.53 ), ( 2.12, 11.6 ), ( 0, 11.62 ) ]
                    , x = 0
                    , y = 0
                    , z = 0
                    }
                , rod ( 0, 0 ) Layout.dial.from 0.41 0.1 0
                ]
            )
            []


{-| A gold hemisphere, fixed at 3 o'clock of the counter.
-}
ball : Piece
ball =
    still "sun-ball" "Sun, gold hemisphere" "Dial" 25 0x00C8A050 Photo "position measured; radius about 0.7" <|
        Revolve
            { profile = [ ( 0, 0 ), ( 0.66, 0 ), ( 0.64, 0.24 ), ( 0.54, 0.43 ), ( 0.37, 0.57 ), ( 0.19, 0.63 ), ( 0, 0.65 ) ]
            , x = 5.74
            , y = -10.136
            , z = 11.16
            }


{-| A ring segment between the day-length and sunrise radii, from `from` to `to`.
-}
band : Float -> Float -> List ( Float, Float )
band from to =
    sector ( 0, 0 ) 17.27 18.74 from to


dayRing : Piece
dayRing =
    still "day-length-ring" "Day-length ring" "Sun rings" 21 white Photo "radii measured; extent from the picture" <|
        prism 11.12 0.07 (band 304 442)


{-| The sunrise and sunset rings pass under the day-length ring. Each carries its triangle at one end.
-}
riseRing : Piece
riseRing =
    moving ( 0, 0 ) Motion.sunrise "sunrise-ring" "Sunrise ring" "Sun rings" 20 white Inferred "white below the sunrise triangle in the picture" <|
        prism 11.02 0.06 (band -7 66)


setRing : Piece
setRing =
    moving ( 0, 0 ) Motion.sunset "sunset-ring" "Sunset ring" "Sun rings" 20 0x0045464A Inferred "grey above the sunset triangle in the picture" <|
        prism 11.02 0.06 (band -46 6)


{-| A triangle pointing at the centre, its point at radius `tip`.
-}
triangle : Float -> List ( Float, Float )
triangle tip =
    [ at ( 0, 0 ) tip 0, at ( 0, 0 ) (tip + 0.8) 1.3, at ( 0, 0 ) (tip + 0.8) -1.3 ]


indicator : (State -> Float) -> String -> String -> Int -> Float -> Float -> Piece
indicator angle id name color z tip =
    moving ( 0, 0 ) angle id name "Sun rings" 21 color Photo "position measured" <|
        prism z 0.025 (triangle tip)


sapphire : Piece
sapphire =
    moving ( 0, 0 ) Motion.sunPosition "sun-ring" "Sapphire sun ring" "Sun rings" 22 0x00DDEBFF Official "rotating sapphire ring carrying the sun (maker); radii inferred" <|
        rod ( 0, 0 ) 11.24 0.07 18.75 17.23


pieces : List Piece
pieces =
    [ earth
    , ball
    , dayRing
    , riseRing
    , setRing
    , indicator Motion.sunrise "sunrise-marker" "Sunrise marker" yellow 11.08 17.4
    , indicator Motion.sunset "sunset-marker" "Sunset marker" yellow 11.08 17.4
    , indicator Motion.dayLength "day-length-marker" "Day-length marker" red 11.19 17.98
    , sapphire
    ]
