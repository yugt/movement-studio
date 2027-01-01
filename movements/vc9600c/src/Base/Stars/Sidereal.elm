module Base.Stars.Sidereal exposing (chartAngle, chartBore, meshes, parts, pivots, pose, ratio, wheels)

{-| From the setting wheels of the going work, which turn with the centre arbor (one turn an hour, and with
the hands when they are set), to the pipe of the sky chart (one turn a sidereal day):
32/35 × 29/53 × 19/65 × 12/42, with an idler at the end so that the chart turns the way the centre arbor
does. The chart gains 0.014 s a day, a minute in about 4,300 days. The first wheel meshes with the second
setting wheel, because no height on the centre arbor itself is free. Tooth numbers and places are inferred,
except the wheel of 53 teeth, which is in the photographs without a known use.

The third wheel rides on its arbor under a friction spring, so a case corrector can turn that arbor, and
with it the chart, by a star of 24 points while the train stands.

-}

import Base.Going
import Base.Going.Kit exposing (between, tau)
import Base.Stars.Kit as Kit exposing (Gearing)
import Finish
import Gear exposing (Point)
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)


{-| Centre turns for one turn of the chart.
-}
ratio : Float
ratio =
    (35 * 53 * 65 * 42) / (32 * 29 * 19 * 12)


{-| Radius of the pipe, and so the bore of the chart disc pressed on it.
-}
chartBore : Float
chartBore =
    0.85


{-| Of the centre arbor: clockwise seen from the front, as the hands.
-}
centreAngle : State -> Float
centreAngle s =
    -tau * 24 * (s.civil - Model.rest.civil)


{-| Of the sky wheel, its pipe and the chart, about z from the rest pose.
-}
chartAngle : State -> Float
chartAngle s =
    centreAngle s / ratio



-- Places


centre : Point
centre =
    ( 0, 0 )


arbor2 : Point
arbor2 =
    ( 4.12, 9.48 )


arbor1 : Point
arbor1 =
    between setting2.at (0.11 * (32 + 35) / 2) arbor2 (0.12 * (53 + 29) / 2) -1


arbor3 : Point
arbor3 =
    Kit.polar 6.52 60


idlerAt : Point
idlerAt =
    between centre (0.11 * (42 + 34) / 2) arbor3 (0.11 * (34 + 12) / 2) -1


{-| Module of the second pinion and third wheel, which takes up their measured and chosen places.
-}
thirdModule : Float
thirdModule =
    let
        ( ( ax, ay ), ( bx, by ) ) =
            ( arbor2, arbor3 )
    in
    sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2) / ((19 + 65) / 2)



-- Wheels


gearing : String -> String -> Point -> Int -> Float -> ( Float, Float ) -> Gearing
gearing id arbor at teeth module_ ( from, to ) =
    { id = "sidereal-" ++ id, arbor = "sidereal-" ++ arbor, at = at, teeth = teeth, module_ = module_, z = from, height = to - from, phase = 0 }


{-| A setting wheel of the going work, phased from the centre arbor's wheel (phase 0) through the two
before it.
-}
setting2 : Gearing
setting2 =
    let
        found id =
            List.filter (\w -> w.id == id) Base.Going.wheels
                |> List.head
                |> Maybe.map (\w -> gearing id w.arbor ( w.x, w.y ) w.teeth w.module_ ( w.z, w.z + w.height ))
                |> Maybe.withDefault (gearing id id centre 32 0.11 ( 0, 0 ))

        next id driver =
            Kit.phased driver (found id)

        g =
            next "setting_4" (found "staff_wheel") |> next "setting_3" |> next "setting_2"
    in
    { g | id = "setting_2" }


wheel1 : Gearing
wheel1 =
    Kit.phased setting2 (gearing "wheel-1" "arbor-1" arbor1 35 0.11 ( 3.8, 4.07 ))


pinion1 : Gearing
pinion1 =
    gearing "pinion-1" "arbor-1" arbor1 29 0.12 ( 1.82, 2.12 )


wheel2 : Gearing
wheel2 =
    Kit.phased pinion1 (gearing "wheel-2" "arbor-2" arbor2 53 0.12 ( 1.82, 2.12 ))


pinion2 : Gearing
pinion2 =
    gearing "pinion-2" "arbor-2" arbor2 19 thirdModule ( 4.55, 4.88 )


wheel3 : Gearing
wheel3 =
    Kit.phased pinion2 (gearing "wheel-3" "arbor-3" arbor3 65 thirdModule ( 4.55, 4.84 ))


pinion3 : Gearing
pinion3 =
    gearing "pinion-3" "arbor-3" arbor3 12 0.11 ( 0.73, 1 )


idler : Gearing
idler =
    Kit.phased pinion3 (gearing "idler" "idler" idlerAt 34 0.11 ( 0.73, 1 ))


skyWheel : Gearing
skyWheel =
    Kit.phased idler (gearing "sky-wheel" "sky" centre 42 0.11 ( 0.73, 1 ))


wheels : List Wheel
wheels =
    List.map Kit.spur [ wheel1, pinion1, wheel2, pinion2, wheel3, pinion3, idler, skyWheel ]


meshes : List Mesh
meshes =
    List.map (\( a, b ) -> ( a.id, b.id ))
        [ ( setting2, wheel1 )
        , ( pinion1, wheel2 )
        , ( pinion2, wheel3 )
        , ( pinion3, idler )
        , ( idler, skyWheel )
        ]



-- Correction: the star on the third arbor and the lever a case corrector pushes


starZ : { from : Float, to : Float }
starZ =
    { from = 2.3, to = 2.6 }


leverPivot : Point
leverPivot =
    ( 8.05, 9.05 )


lever : Part
lever =
    Kit.part "sidereal-corrector-lever"
        "Sky chart corrector lever"
        Finish.steel
        12
        Inferred
        "the maker states eight case correctors; which of them sets the chart is not known"
        (Gear.lever
            { path =
                [ ( ( 4, 6.9 ), 0.22 )
                , ( ( 5, 7.25 ), 0.5 )
                , ( leverPivot, 1.2 )
                , ( ( 10.6, 10.6 ), 0.6 )
                , ( ( 12.3, 12 ), 0.9 )
                ]
            , bores = [ ( leverPivot, 0.25 ) ]
            , z = starZ.from
            , height = starZ.to - starZ.from
            }
        )


spring : Part
spring =
    Kit.part "sidereal-corrector-spring"
        "Corrector lever return spring"
        Finish.steel
        12
        Inferred
        "return spring of the corrector lever"
        (Gear.union
            [ Gear.lever { path = [ ( ( 13, 9.6 ), 0.7 ), ( ( 11.9, 10.3 ), 0.16 ), ( ( 11.05, 10.38 ), 0.16 ) ], bores = [ ( ( 13, 9.6 ), 0.2 ) ], z = starZ.from, height = 0.2 }
            , Gear.disc { at = ( 11.05, 10.38 ), z = starZ.from, height = 0.2, radius = 0.12, bore = 0 }
            ]
        )


screw : String -> String -> Point -> Float -> Float -> Part
screw id name at head shank =
    Kit.part id
        name
        Finish.steel
        11
        Inferred
        "holds the part it passes through"
        (Gear.screw { at = at, z = starZ.from, side = -1, head = head, shank = shank, length = 1.1, slot = 0.6 })



-- Parts


parts : List Part
parts =
    let
        train id name color level solid =
            Kit.part ("sidereal-" ++ id) name color level Inferred "inferred train" solid
    in
    [ train "sky-wheel"
        "Sky wheel and chart pipe"
        Finish.brushedGold
        9
        (Gear.union
            [ Kit.wheel 0.7 4 skyWheel
            , Gear.disc { at = centre, z = 0.1, height = 0.93, radius = chartBore, bore = 0.62 }
            ]
        )
    , train "idler"
        "Sky wheel idler and arbor"
        Finish.brushedGold
        9
        (Gear.union [ Kit.wheel 0.25 0 idler, Kit.arbor idler.at 0.3 ( 0.75, 1.4 ) ])
    , train "arbor-3"
        "Sky pinion, friction arbor"
        Finish.steel
        10
        (Gear.union
            [ Kit.pinion 0 pinion3
            , Kit.arbor arbor3 0.3 ( 0.75, 5.25 )
            , Gear.disc { at = arbor3, z = 4.47, height = 0.08, radius = 0.6, bore = 0 }
            ]
        )
    , train "setting-star"
        "Sky chart setting star, 24 points"
        Finish.steel
        11
        (Gear.star { at = arbor3, z = starZ.from, height = starZ.to - starZ.from, points = 24, tip = 1.3, root = 1.05, phase = 0, bore = 0.3 })
    , Kit.part "sidereal-wheel-2"
        "Gold wheel of 53 teeth"
        Finish.brushedGold
        11
        Photo
        "position, size and teeth from press pictures (wheel_upper); its use here is inferred"
        (Kit.wheel 0.3 5 wheel2)
    , train "arbor-2" "Second sidereal arbor and pinion" Finish.steel 11 (Gear.union [ Kit.pinion 0 pinion2, Kit.arbor arbor2 0.3 ( 1.4, 5.25 ) ])
    , train "arbor-1" "First sidereal arbor and pinion" Finish.steel 11 (Gear.union [ Kit.pinion 0 pinion1, Kit.arbor arbor1 0.3 ( 1.4, 4.07 ) ])
    , lever
    , spring
    , screw "sidereal-corrector-screw" "Corrector lever screw" leverPivot 0.45 0.25
    , screw "sidereal-spring-screw" "Corrector spring screw" ( 13, 9.6 ) 0.4 0.2
    , train "wheel-1" "First sidereal wheel" Finish.brushedGold 13 (Kit.wheel 0.3 4 wheel1)
    , train "wheel-3" "Third sidereal wheel, friction fit" Finish.brushedGold 14 (Kit.wheel 0.32 4 wheel3)
    , train "friction-spring" "Friction spring of the third wheel" Finish.steel 14 (Gear.disc { at = arbor3, z = 4.84, height = 0.1, radius = 0.6, bore = 0.3 })
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        -- each mesh turns the other way round
        after from driver driven =
            -from * toFloat driver.teeth / toFloat driven.teeth

        -- the second setting wheel turns against the centre arbor
        a1 =
            after -(centreAngle s) setting2 wheel1

        a2 =
            after a1 pinion1 wheel2

        a3 =
            after a2 pinion2 wheel3

        i =
            after a3 pinion3 idler

        turned g angle id =
            ( "sidereal-" ++ id, Model.turn g.at angle )
    in
    [ turned wheel1 a1 "wheel-1"
    , turned pinion1 a1 "arbor-1"
    , turned wheel2 a2 "wheel-2"
    , turned pinion2 a2 "arbor-2"
    , turned wheel3 a3 "wheel-3"
    , turned pinion3 a3 "arbor-3"
    , turned pinion3 a3 "setting-star"
    , turned pinion3 a3 "friction-spring"
    , turned idler i "idler"
    , turned skyWheel (after i idler skyWheel) "sky-wheel"
    ]


pivots : List Pivot
pivots =
    let
        end id ( x, y ) z side radius jewel =
            { id = "sidereal-" ++ id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }
    in
    [ end "arbor-1-back" arbor1 1.4 -1 0.3 True
    , end "arbor-1-front" arbor1 3.5 1 0.3 True
    , end "arbor-2-back" arbor2 1.4 -1 0.3 True
    , end "arbor-2-front" arbor2 5.25 1 0.3 True
    , end "arbor-3-back" arbor3 1.4 -1 0.3 True
    , end "arbor-3-front" arbor3 5.25 1 0.3 True
    , end "idler" idler.at 1.4 1 0.3 True
    , end "corrector-screw" leverPivot 3.4 1 0.25 False
    , end "spring-screw" ( 13, 9.6 ) 3.4 1 0.2 False
    ]
