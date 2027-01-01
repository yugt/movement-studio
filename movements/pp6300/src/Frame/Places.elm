module Frame.Places exposing (calendarBores, calendarFeet, footRadius, holder, pillarRadius, pillars, screwShank, timeFeet)

{-| Where the dial feet, the calendar plate's pillars and the movement holder's
screws stand: places no other part reaches, found against the whole model at
rest and through its studies. Points are the model's x and y.
-}


type alias Point =
    ( Float, Float )


on : Float -> Float -> Point
on radius bearing =
    ( radius * cos (degrees bearing), radius * sin (degrees bearing) )


timeFeet : List Point
timeFeet =
    List.map (on 16.5) [ 15, 160, 262 ]


calendarFeet : List Point
calendarFeet =
    List.map (on 16.5) [ 18, 130, 262 ]


{-| The pillars that carry the calendar module's plate under the main plate.
-}
pillars : List Point
pillars =
    on 15.5 70 :: List.map (on 15) [ 100, 170, 272 ] ++ [ on 16 225 ]


{-| The screws that clamp the movement holder ring to the plate's edge.
-}
holder : List Point
holder =
    List.map (on 18) [ 44, 136, 315 ]


footRadius : Float
footRadius =
    0.45


pillarRadius : Float
pillarRadius =
    0.55


screwShank : Float
screwShank =
    0.2


{-| What the calendar module's plate is bored with for the feet and the
pillars' screws.
-}
calendarBores : List ( Point, Float )
calendarBores =
    List.map (\p -> ( p, footRadius + 0.005 )) calendarFeet
        ++ List.map (\p -> ( p, screwShank )) pillars
