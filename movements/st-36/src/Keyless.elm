module Keyless exposing (jumper, leverScrew, leverThrow, parts, springStops, yoke)

import Cad.Machining as Machining
import Cad.Solid exposing (Solid(..))
import Click
import Clutch
import Gearing as G
import Watch.Cycloid as Cycloid
import Workshop exposing (..)


jumper =
    ( 8.44, -5.54 )


yoke =
    ( 13.48, -8.39 )


leverScrew =
    ( 17.1, 2.1 )


leverPeg =
    ( 16.78, -0.1 )


leverThrow =
    0.38


springStops =
    [ ( 10.04, -8.1 ), ( 10.96, -8.37 ) ]



-- The pin on the lever rides the scalloped inside edge of the long leaf.


detent =
    ( 15.05, 4.72 )



-- The leaf is thick enough to carry a countersunk head.


jumperFace =
    -0.78


jumperPlate =
    let
        outline =
            [ [ ( 3.42, -5.85 ), ( 3.36, -6.15 ), ( 3.6, -6.45 ) ]
            , [ ( 4.08, -6.67 ), ( 5.7, -7.37 ), ( 8.88, -7.57 ) ]
            , [ ( 9.64, -8.97 ), ( 10.36, -10.08 ), ( 11.18, -10.54 ) ]
            , [ ( 11.92, -10.24 ), ( 12.38, -10.05 ) ]
            , [ ( 12.93, -9.49 ), ( 11.79, -8.82 ), ( 12.58, -7.94 ) ]
            , [ ( 13.26, -7.82 ), ( 13.65, -7.75 ) ]
            , [ ( 13.96, -8.04 ) ]
            , [ ( 14.97, -6.61 ), ( 15.59, -5.7 ), ( 14.97, -5.13 ) ]
            , [ ( 14.28, -5.02 ) ]
            , [ ( 12.72, -4.74 ), ( 12.09, -4.62 ), ( 12.34, -3.99 ) ]
            , [ ( 12.71, -3.31 ), ( 13.63, -1.61 ), ( 13.55, 0.92 ) ]
            , [ ( 13.45, 2 ), ( 13.45, 2.4 ), ( 13.5, 2.58 ) ]
            , [ ( 13.6, 2.66 ) ]
            , [ ( 14.2, 3.1 ), ( 14.36, 3.22 ), ( 14.34, 3.32 ) ]
            , [ ( 14.27, 3.42 ), ( 14.02, 3.55 ), ( 13.91, 3.66 ) ]
            , [ ( 13.91, 3.8 ), ( 13.91, 4.03 ), ( 14.05, 4.18 ) ]
            , [ ( 14.26, 4.23 ), ( 14.42, 4.25 ), ( 14.55, 4.3 ) ]
            , [ ( 14.6, 4.42 ), ( 14.68, 4.6 ), ( 14.74, 4.98 ) ]
            , [ ( 15.06, 5.03 ) ]
            , [ ( 15.41, 5 ), ( 15.67, 5.02 ), ( 15.86, 5.3 ) ]
            , [ ( 15.72, 5.62 ), ( 15.5, 5.77 ), ( 15.2, 5.86 ) ]
            , [ ( 14.83, 5.86 ), ( 13.75, 5.86 ), ( 13.35, 5.55 ) ]
            , [ ( 13.08, 4.9 ), ( 12.86, 4.1 ), ( 12.84, 3.3 ) ]
            , [ ( 12.92, 2.86 ), ( 13.12, 1.3 ), ( 13.22, -0.6 ) ]
            , [ ( 12.74, -2.13 ) ]
            , [ ( 11.55, -3.51 ), ( 11.14, -4.02 ), ( 10.34, -3.74 ) ]
            , [ ( 10.45, -2.91 ) ]
            , [ ( 11.42, -0.35 ), ( 11.97, 1.61 ), ( 9.64, 1.81 ) ]
            , [ ( 9.01, 0.69 ), ( 8.16, -0.79 ), ( 7.33, -1.18 ) ]
            , [ ( 5.38, -1.51 ), ( 4.56, -1.66 ), ( 4.38, -2.09 ) ]
            , [ ( 4.59, -2.76 ) ]
            , [ ( 5.1, -4.06 ), ( 5.32, -4.61 ) ]
            , [ ( 4.75, -4.77 ) ]
            , [ ( 4, -5.25 ), ( 3.6, -5.5 ) ]
            ]

        bores =
            [ ( intermediate, settingPostRadius + 0.056 ), ( setting, settingPostRadius + 0.056 ), ( jumper, 0.52 ) ]

        mouth ( ( x, y ), r ) =
            Revolve { x = x, y = y, z = jumperFace, profile = [ ( r - 0.02, -0.05 ), ( r + 0.145, -0.05 ), ( r - 0.02, 0.115 ) ] }
    in
    Cut (profile jumperFace 0.35 0 outline [] bores)
        (Revolve { x = Tuple.first jumper, y = Tuple.second jumper, z = jumperFace, profile = [ ( 0.4, -0.05 ), ( 0.87, -0.05 ), ( 0.52, 0.3 ), ( 0.4, 0.3 ) ] }
            :: List.map mouth (List.take 2 bores)
        )



-- Countersunk flush, as in the dial-side photographs. From the back its hole
-- looks empty, so it stops well inside the plate.


jumperScrew =
    let
        head =
            Revolve { x = 0, y = 0, z = 0, profile = [ ( 0, -0.36 ), ( 0.48, -0.36 ), ( 0.5, -0.32 ), ( 0.795, -0.03 ), ( 0.795, -0.01 ), ( 0.785, 0 ), ( 0, 0 ) ] }

        thread_ =
            Thread { pitch = 0.17, turns = 6, minor = 0.41, major = 0.5, zMin = -1.38 }
    in
    part "jumperBolt" "Setting jumper screw" (place jumper (jumperFace - 0.005) -(screwAngle jumper) (AlongX 0 (AlongX 0 (Cut (Fuse [ head, thread_, cone 0.42 -1.38 0.24 ]) [ Machining.driverSlot origin 0 { radius = 0.8, width = 0.22, face = 0, floor = -0.24 } ]))))



-- The short leaf bears against the yoke waist, not the winding pinion.


yokeSpring =
    let
        -- Stations along the working leg keep the curve continuous as it flexes.
        leg ( a, b ) ( x, y ) =
            series 10 (\i -> [ ( a + (x - a) * i / 10, b + (y - b) * i / 10 ) ])

        path =
            [ [ ( 11.26, -3.02 ) ]
            , [ ( 9.65, -8.01 ), ( 9.34, -8.98 ), ( 9.92, -9.56 ) ]
            , [ ( 10.67, -9.57 ), ( 11.34, -9.58 ), ( 11.81, -9.11 ) ]
            ]
                ++ leg ( 11.88, -8.41 ) ( 12.295, -4.66 )
                ++ [ [ ( 12.295, -4.66 ), ( 12.303, -4.56 ), ( 12.167, -4.55 ) ] ]
                ++ leg ( 12.158, -4.65 ) ( 11.742, -8.397 )
                ++ [ [ ( 11.742, -8.397 ), ( 11.678, -9.04 ), ( 11.26, -9.44 ) ]
                   , [ ( 10.67, -9.432 ), ( 9.99, -9.42 ), ( 9.51, -8.91 ) ]
                   , [ ( 9.781, -8.052 ) ]
                   , [ ( 11.391, -3.062 ), ( 11.426, -2.956 ), ( 11.295, -2.913 ) ]
                   ]
    in
    profile -0.319 0.192 0 path [] []


yokeArm =
    let
        outline =
            [ [ ( 14.186, 2.276 ), ( 14.258, 2.235 ), ( 14.298, 2.138 ) ]
            , [ ( 14.275, 2.058 ), ( 14.172, 1.707 ), ( 14.151, 1.076 ) ]
            , [ ( 14.231, 0.718 ), ( 14.305, 0.384 ), ( 14.297, -0.216 ) ]
            , [ ( 14.215, -0.549 ), ( 14.178, -0.709 ), ( 14.139, -1.019 ) ]
            , [ ( 14.134, -1.183 ) ]
            , [ ( 13.848, -6.799 ), ( 13.84, -6.9 ), ( 13.91, -7.009 ) ]
            , [ ( 14.007, -7.044 ), ( 14.75, -7.334 ), ( 15.118, -8.172 ) ]
            , [ ( 14.826, -8.916 ), ( 14.536, -9.659 ), ( 13.698, -10.028 ) ]
            , [ ( 12.953, -9.736 ), ( 12.243, -9.464 ), ( 11.864, -8.663 ) ]
            , [ ( 12.105, -7.941 ), ( 12.458, -7.033 ), ( 12.562, -5.419 ) ]
            , [ ( 12.329, -4.473 ), ( 12.301, -4.361 ), ( 12.345, -4.199 ) ]
            , [ ( 12.424, -4.116 ), ( 13.181, -3.323 ), ( 13.622, -1.789 ) ]
            , [ ( 13.401, -0.716 ) ]
            , [ ( 13.393, -0.667 ), ( 13.3, -0.191 ), ( 13.342, 0.647 ) ]
            , [ ( 13.48, 1.109 ), ( 13.486, 1.129 ), ( 13.492, 1.165 ) ]
            , [ ( 13.493, 1.184 ), ( 13.525, 1.485 ), ( 13.306, 1.755 ) ]
            , [ ( 13.006, 1.786 ), ( 12.66, 1.823 ), ( 12.41, 2.132 ) ]
            , [ ( 12.446, 2.478 ), ( 12.465, 2.739 ), ( 12.686, 2.983 ) ]
            , [ ( 12.945, 3.028 ) ]
            ]
    in
    Fuse [ profile -0.32 0.19 0 outline [] [ ( yoke, 0.61 ) ], ring yoke -0.374 0.054 0.91 0.61 ]


settingLever =
    let
        outline =
            [ [ ( 16.45, -0.05 ), ( 16.47, -0.42 ), ( 16.6, -0.44 ) ]
            , [ ( 16.85, -0.42 ), ( 17.08, -0.4 ), ( 17.15, -0.2 ) ]
            , [ ( 17.3, 0.15 ) ]
            , [ ( 17.72, 1.1 ), ( 17.9, 1.5 ), ( 17.96, 1.85 ) ]
            , [ ( 17.96, 2.15 ), ( 17.96, 2.5 ), ( 17.8, 2.75 ) ]
            , [ ( 17.6, 3.05 ) ]
            , [ ( 16, 5.1 ), ( 15.75, 5.45 ), ( 15.45, 5.52 ) ]
            , [ ( 15.1, 5.55 ), ( 14.75, 5.58 ), ( 14.55, 5.4 ) ]
            , [ ( 14.4, 5.15 ) ]
            , [ ( 13.75, 3.75 ), ( 13.6, 3.4 ), ( 13.62, 3.1 ) ]
            , [ ( 13.68, 2.95 ), ( 13.8, 2.78 ), ( 14, 2.7 ) ]
            , [ ( 14.2, 2.64 ), ( 14.5, 2.57 ), ( 14.8, 2.67 ) ]
            , [ ( 15.1, 2.76 ), ( 15.7, 2.9 ), ( 16.35, 2.55 ) ]
            , [ ( 16.5, 1.75 ), ( 16.6, 1.25 ), ( 16.58, 0.9 ) ]
            , [ ( 16.5, 0.5 ) ]
            ]

        post ( x, y ) =
            Revolve { x = x, y = y, z = 0, profile = [ ( 0, -0.84 ), ( 0.18, -0.84 ), ( 0.22, -0.798 ), ( 0.22, -0.337 ), ( 0.27, -0.32 ), ( 0, -0.32 ) ] }
    in
    Fuse [ profile -0.32 0.31 0 outline [] [ ( leverScrew, 0.475 ) ], post detent, disc leverPeg -0.01 0.38 0.215 ]



-- The sliding pinion runs on the square and shifts between two face couplings.
-- Case fittings follow the turned profiles in seiko-7009/StemProfile.
-- The M1.2 fit is an axial section repeated around the shaft, not a helix.


thread clearance =
    let
        flank i =
            let
                start =
                    20.96 + i * 0.25
            in
            [ ( 0.466, start ), ( 0.6, start + 0.078 ), ( 0.6, start + 0.11 ), ( 0.466, start + 0.188 ) ]
    in
    series 6 flank |> List.concat |> List.map (Tuple.mapFirst ((+) clearance))



-- A round bar with four milled flats, from ETA's side view. The corners keep
-- a strip of the bar 0.08 mm wide, so nothing sharp drags in the clutch.


squareFlats =
    0.9


stemSquare =
    let
        ( start, end, corner ) =
            ( stemPilot.square, 15.14, 0.5975 )

        bar =
            Revolve
                { x = 0
                , y = 0
                , z = 0
                , profile =
                    [ ( 0, start )
                    , ( stemPilot.radius, start )
                    , ( corner, start + corner - stemPilot.radius )
                    , ( corner, end - 0.25 )
                    , ( 0.47, end - 0.12 )
                    , ( 0.47, end )
                    , ( 0, end )
                    ]
                }

        flat i =
            place origin 0 (degrees (90 * i)) (plate (start - 0.1) (end - start + 0.2) (box ( squareFlats / 2 + 0.5, 0 ) 1 3) [])
    in
    Cut bar (series 4 flat)



-- The pinion turns on the inner of two equal collars; the setting lever's peg
-- rides in the groove between them.


pinionBore =
    stemJournal + 0.02


stem =
    let
        { tip, radius, square } =
            stemPilot
    in
    Fuse
        [ TurnedX
            { z = stemHeight
            , profile =
                [ ( 0, tip )
                , ( radius - 0.065, tip )
                , ( radius, tip + 0.075 )
                , ( radius, square )
                , ( 0, square )
                ]
            }
        , AlongX stemHeight stemSquare
        , TurnedX { z = stemHeight, profile = [ ( 0, 15.14 ), ( 0.45, 15.14 ), ( 0.47, 15.15 ), ( stemJournal, 15.3 ), ( stemJournal, 16.39 ), ( stemJournal - 0.04, 16.43 ), ( 0.39, 16.45 ), ( 0.39, 17.25 ), ( stemJournal - 0.04, 17.27 ), ( stemJournal, 17.31 ), ( stemJournal, 18 ), ( 0.49, 18.2 ), ( 0.49, 20.52 ), ( 0.65, 20.68 ), ( 0.65, 20.78 ), ( 0.466, 20.78 ) ] ++ thread 0 ++ [ ( 0.466, 22.49 ), ( 0.415, 22.55 ), ( 0, 22.55 ) ] }
        ]



-- The clutch and winding pinion meet on one saw-toothed surface: ten ramps with
-- steep radial walls. The walls drive when winding; turned back, the ramps lift
-- the clutch over. Proportions from ETA's 6497 drawings.


saw =
    { root = 14.83, height = 0.26, radius = 1.22 }


sawTools side =
    let
        half =
            180 / Clutch.teeth

        reach =
            saw.radius * sin (degrees half)

        -- A hair of clearance along the ramps and behind the walls.
        ( lift, turn ) =
            if side > 0 then
                ( 0, 0 )

            else
                ( 0.012, -0.4 )

        ramp t =
            saw.root + lift + saw.height * (1 - t / reach) / 2

        sector =
            plate 14.6 0.64 [ ( 0, 0 ), Workshop.polar origin 1.7 (degrees -half), Workshop.polar origin 1.7 (degrees half) ] []

        stock =
            AlongX 0
                (plate -0.01
                    1.8
                    [ ( -(ramp -1), -1 ), ( -(ramp 1), 1 ), ( -(ramp 1) - side * -2, 1 ), ( -(ramp -1) - side * -2, -1 ) ]
                    []
                )
    in
    series Clutch.teeth (\i -> place origin 0 (degrees (2 * half * i + turn)) (Cut sector [ stock ]))


clutch =
    let
        body =
            Revolve { x = 0, y = 0, z = 0, profile = [ ( 0, 12.85 ), ( 1.18, 12.85 ), ( 1.22, 12.89 ), ( 1.22, 13.28 ), ( 1.18, 13.32 ), ( 0.8, 13.32 ), ( 0.8, 14.36 ), ( 1.18, 14.36 ), ( 1.22, 14.4 ), ( 1.22, 15.09 ), ( 0, 15.09 ) ] }

        broach =
            plate 12 3.5 (box origin (squareFlats + 0.043) (squareFlats + 0.043)) []

        -- Centre each face tooth in a setting-wheel space at zero rotation.
        phase =
            (G.setting.output.angle * toFloat G.setting.output.n - pi) / Clutch.wolfTeeth

        -- The spaces are milled straight across the end, so the teeth between them
        -- narrow toward the stem. Flanks are set at the working radius.
        space i =
            let
                half w =
                    1.19 * sin (pi / Clutch.wolfTeeth) - w

                flank =
                    [ ( -12.84, half 0.27 ), ( -12.8, half 0.19 ), ( -12.77, half 0.124 ), ( -12.7, half 0.107 ), ( -12.62, half 0.084 ), ( -12.54, half 0.047 ), ( -12.49, half 0.013 ), ( -12.4, half 0.013 ) ]
            in
            place origin 0 (phase + degrees (360 * (i + 0.5) / Clutch.wolfTeeth)) (AlongX 0 (plate 0.5 0.9 (( -12.86, 0 ) :: flank ++ List.reverse (List.map (Tuple.mapSecond negate) flank)) []))

        crown =
            Revolve { x = 0, y = 0, z = 0, profile = [ ( 0.78, 12.49 ), ( 1.21, 12.49 ), ( 1.21, 12.87 ), ( 0.78, 12.87 ) ] }
    in
    AlongX stemHeight (Fuse [ Cut body (broach :: sawTools 1), Cut crown (series Clutch.wolfTeeth space) ])


winding =
    let
        neck =
            Revolve { x = 0, y = 0, z = 0, profile = [ ( pinionBore, 14.84 ), ( saw.radius, 14.84 ), ( saw.radius, 15.18 ), ( pinionBore, 15.18 ) ] }

        -- The crown wheel's teeth cross these at a right angle and need more room
        -- than a flat pair would.
        slim ( x, y ) =
            let
                pitch =
                    2 * pi / Click.teethPerTurn

                a =
                    atan2 y x

                middle =
                    pitch * toFloat (round (a / pitch))
            in
            polar origin (sqrt (x * x + y * y)) (middle + 0.8 * (a - middle))

        -- A leaf stands between two crown-wheel teeth at rest.
        rim =
            place origin 0 (0.42 * 2 * pi / Click.teethPerTurn) <| plate 15.18 0.76 (List.map slim (Cycloid.cadOutline (Cycloid.full Click.teethPerTurn) (Cycloid.full G.winding.output.n) 1.511)) [ circle origin pinionBore ]
    in
    AlongX stemHeight (Fuse [ Cut neck (sawTools -1), rim, ring origin 15.94 0.12 0.92 pinionBore ])


crownGrip =
    let
        count =
            36

        pitch =
            2 * pi / toFloat count

        flute i =
            let
                point r t =
                    polar origin r ((i + t) * pitch)
            in
            [ [ point 3.04 0, point 3.041 0.24, point 2.807 0.27 ]
            , [ point 2.805 0.5, point 2.807 0.73, point 3.041 0.76 ]
            ]

        start =
            22.8

        finish =
            24.63

        turned points =
            TurnedX { z = stemHeight, profile = points }

        tube =
            turned
                ([ ( 0.65, 20.78 )
                 , ( 0.84, 20.78 )
                 , ( 0.93, 20.87 )
                 , ( 0.98, 21.25 )
                 , ( 1.14, 21.37 )
                 , ( 1.14, 21.53 )
                 , ( 0.89, 21.53 )
                 , ( 0.89, 22.09 )
                 , ( 1.14, 22.09 )
                 , ( 1.14, 22.37 )
                 , ( 1.21, 22.44 )
                 , ( 1.85, 22.44 )
                 , ( 1.98, 22.51 )
                 , ( 2.53, 22.51 )
                 , ( 2.66, 22.55 )
                 , ( 2.73, 22.64 )
                 , ( 2.75, 22.73 )
                 , ( 2.75, start )
                 , ( 0, start )
                 , ( 0, 22.71 )
                 , ( 0.487, 22.6 )
                 ]
                    ++ List.reverse (thread 0.021)
                    ++ [ ( 0.487, 20.89 ) ]
                )

        seal =
            turned (arc ( 1.15, 21.81 ) 0.26 0 360 24 |> List.take 24)

        band =
            AlongX stemHeight (profile start (finish - start) 0.04 (series count flute |> List.concat) [] [])

        cap =
            turned
                [ ( 0, finish )
                , ( 2.75, finish )
                , ( 2.75, 24.71 )
                , ( 2.72, 24.79 )
                , ( 2.64, 24.87 )
                , ( 2.51, 24.93 )
                , ( 2.36, 24.955 )
                , ( 2.3, 24.955 )
                , ( 2.255, 24.91 )
                , ( 2.2, 24.91 )
                , ( 2.145, 24.965 )
                , ( 1.92, 24.992 )
                , ( 1.61, 25.025 )
                , ( 1.22, 25.057 )
                , ( 0.82, 25.081 )
                , ( 0.41, 25.095 )
                , ( 0, 25.1 )
                ]
    in
    Fuse [ tube, Paint 0x00242526 seal, band, cap ]



-- The shank turns in the plate with the lever threaded onto its end. Backing it
-- off from the bridge side drops the lever and frees the stem.


leverPivot =
    let
        top =
            4.53 + deckLevel

        body =
            Revolve
                { x = 0
                , y = 0
                , z = 0
                , profile =
                    [ ( 0, -0.9 )
                    , ( 0.18, -0.88 )
                    , ( 0.32, -0.81 )
                    , ( 0.37, -0.72 )
                    , ( 0.37, 0 )
                    , ( 0.555, 0 )
                    , ( 0.555, 1.205 )
                    , ( 0.785, 1.205 )
                    , ( 0.8, 1.22 )
                    , ( 0.8, 1.53 )
                    , ( 0.775, 1.555 )
                    , ( 0.56, 1.555 )
                    , ( 0.56, top - 0.04 )
                    , ( 0.52, top )
                    , ( 0, top )
                    ]
                }

        tail =
            Thread { pitch = 0.17, turns = 4, minor = 0.35, major = 0.45, zMin = -0.71 }
    in
    place leverScrew 0 (screwAngle leverScrew) (Cut (Fuse [ body, tail ]) [ Machining.driverSlot origin 0 { radius = 0.6, width = 0.24, face = top, floor = top - 0.6 } ])


parts =
    [ jumperScrew
    , part "jumper" "Setting lever jumper" jumperPlate
    , part "minute" "Minute wheel" (Fuse [ plate -0.29 0.23 (G.outline G.cannon.input) (circle minute 0.36 :: List.map (\a -> circle (polar minute 2.11 (degrees a)) 0.58) [ 11, 131, 251 ]), G.wheel G.hour.output -0.88 0.59 0.36 ])
    , part "intermediate" "Intermediate setting wheel" (G.wheel G.idler.output -0.4 0.44 (settingPostRadius + 0.02))
    , part "setting" "Setting wheel" (G.wheel G.setting.output -0.4 0.44 (settingPostRadius + 0.02))
    , part "yokeSpring" "Yoke spring" yokeSpring
    , part "yoke" "Yoke" yokeArm
    , part "stem" "Winding stem and crown" (Fuse [ stem, crownGrip ])
    , part "winding" "Winding pinion" winding
    , part "clutch" "Sliding pinion" clutch
    , part "settingBolt" "Setting lever screw · stem release" leverPivot
    , part "lever" "Setting lever" settingLever
    ]
