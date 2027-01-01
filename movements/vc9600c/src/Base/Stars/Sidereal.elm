module Base.Stars.Sidereal exposing (chartAngle, chartBore, meshes, parts, pivots, pose, ratio, wheels)

{-| From the centre arbor (one turn an hour) to the pipe of the sky chart (one turn a sidereal day):
23/38 × 14/53 × 30/41 × 15/42, with an idler at each end so that the chart turns the way the centre
arbor does. The chart loses 0.084 s a day, a minute in 718 days. Tooth numbers and places are inferred,
except the wheel of 53 teeth, which is in the photographs without a known use.

The third wheel rides on its arbor under a friction spring, so a case corrector can turn that arbor, and
with it the chart, by a star of 24 points while the train stands.

-}

import Base.Stars.Kit as Kit exposing (Gearing, tau)
import Finish
import Gear exposing (Point)
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)


{-| Centre turns for one turn of the chart.
-}
ratio : Float
ratio =
    (38 * 53 * 41 * 42) / (23 * 14 * 30 * 15)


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
    let
        ( x, y ) =
            arbor2

        ( dx, dy ) =
            Kit.polar (0.12 * (53 + 14) / 2) -63.03
    in
    ( x + dx, y + dy )


arbor3 : Point
arbor3 =
    Kit.polar 6.43 60.94


idler1At : Point
idler1At =
    Kit.between centre (0.12 * (23 + 40) / 2) arbor1 (0.12 * (40 + 38) / 2) -1


idler2At : Point
idler2At =
    Kit.between centre (0.11 * (42 + 30) / 2) arbor3 (0.11 * (30 + 15) / 2) -1


{-| Module of the second pinion and third wheel, which takes up their measured and chosen places.
-}
thirdModule : Float
thirdModule =
    let
        ( ( ax, ay ), ( bx, by ) ) =
            ( arbor2, arbor3 )
    in
    sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2) / ((30 + 41) / 2)



-- Wheels


gearing : String -> String -> Point -> Int -> Float -> ( Float, Float ) -> Gearing
gearing id arbor at teeth module_ ( from, to ) =
    { id = "sidereal-" ++ id, arbor = "sidereal-" ++ arbor, at = at, teeth = teeth, module_ = module_, z = from, height = to - from, phase = 0 }


drive : Gearing
drive =
    gearing "drive-pinion" "centre" centre 23 0.12 ( 3.82, 4.08 )


idler1 : Gearing
idler1 =
    Kit.phased drive (gearing "idler-1" "idler-1" idler1At 40 0.12 ( 3.82, 4.08 ))


wheel1 : Gearing
wheel1 =
    Kit.phased idler1 (gearing "wheel-1" "arbor-1" arbor1 38 0.12 ( 3.82, 4.08 ))


pinion1 : Gearing
pinion1 =
    gearing "pinion-1" "arbor-1" arbor1 14 0.12 ( 1.82, 2.12 )


wheel2 : Gearing
wheel2 =
    Kit.phased pinion1 (gearing "wheel-2" "arbor-2" arbor2 53 0.12 ( 1.82, 2.12 ))


pinion2 : Gearing
pinion2 =
    gearing "pinion-2" "arbor-2" arbor2 30 thirdModule ( 4.55, 4.88 )


wheel3 : Gearing
wheel3 =
    Kit.phased pinion2 (gearing "wheel-3" "arbor-3" arbor3 41 thirdModule ( 4.55, 4.84 ))


pinion3 : Gearing
pinion3 =
    gearing "pinion-3" "arbor-3" arbor3 15 0.11 ( 0.73, 1 )


idler2 : Gearing
idler2 =
    Kit.phased pinion3 (gearing "idler-2" "idler-2" idler2At 30 0.11 ( 0.73, 1 ))


skyWheel : Gearing
skyWheel =
    Kit.phased idler2 (gearing "sky-wheel" "sky" centre 42 0.11 ( 0.73, 1 ))


wheels : List Wheel
wheels =
    List.map Kit.spur [ drive, idler1, wheel1, pinion1, wheel2, pinion2, wheel3, pinion3, idler2, skyWheel ]


meshes : List Mesh
meshes =
    List.map (\( a, b ) -> ( a.id, b.id ))
        [ ( drive, idler1 )
        , ( idler1, wheel1 )
        , ( pinion1, wheel2 )
        , ( pinion2, wheel3 )
        , ( pinion3, idler2 )
        , ( idler2, skyWheel )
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
                [ ( ( 3.9, 6.86 ), 0.22 )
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
    , train "idler-2"
        "Sky wheel idler and arbor"
        Finish.brushedGold
        9
        (Gear.union [ Kit.wheel 0.25 0 idler2, Kit.arbor idler2.at 0.3 ( 0.75, 1.4 ) ])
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
    , train "arbor-1" "First sidereal arbor and pinion" Finish.steel 11 (Gear.union [ Kit.pinion 0 pinion1, Kit.arbor arbor1 0.3 ( 1.4, 5.25 ) ])
    , lever
    , spring
    , screw "sidereal-corrector-screw" "Corrector lever screw" leverPivot 0.45 0.25
    , screw "sidereal-spring-screw" "Corrector spring screw" ( 13, 9.6 ) 0.4 0.2
    , train "wheel-1" "First sidereal wheel" Finish.brushedGold 13 (Kit.wheel 0.3 4 wheel1)
    , train "idler-1" "Drive idler and arbor" Finish.brushedGold 13 (Gear.union [ Kit.wheel 0.25 4 idler1, Kit.arbor idler1.at 0.3 ( 3.5, 5.25 ) ])
    , train "drive-pinion" "Sidereal drive pinion on the centre arbor" Finish.steel 13 (Kit.pinion 0.8 drive)
    , train "wheel-3" "Third sidereal wheel, friction fit" Finish.brushedGold 14 (Kit.wheel 0.32 4 wheel3)
    , train "friction-spring" "Friction spring of the third wheel" Finish.steel 14 (Gear.disc { at = arbor3, z = 4.84, height = 0.1, radius = 0.6, bore = 0.3 })
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        c =
            centreAngle s

        -- each mesh turns the other way round
        after from driver driven =
            -from * toFloat driver.teeth / toFloat driven.teeth

        a1 =
            after (after c drive idler1) idler1 wheel1

        a2 =
            after a1 pinion1 wheel2

        a3 =
            after a2 pinion2 wheel3

        i2 =
            after a3 pinion3 idler2

        turned g angle id =
            ( "sidereal-" ++ id, Model.turn g.at angle )
    in
    [ turned drive c "drive-pinion"
    , turned idler1 (after c drive idler1) "idler-1"
    , turned wheel1 a1 "wheel-1"
    , turned pinion1 a1 "arbor-1"
    , turned wheel2 a2 "wheel-2"
    , turned pinion2 a2 "arbor-2"
    , turned wheel3 a3 "wheel-3"
    , turned pinion3 a3 "arbor-3"
    , turned pinion3 a3 "setting-star"
    , turned pinion3 a3 "friction-spring"
    , turned idler2 i2 "idler-2"
    , turned skyWheel (after i2 idler2 skyWheel) "sky-wheel"
    ]


pivots : List Pivot
pivots =
    let
        end id ( x, y ) z side radius jewel =
            { id = "sidereal-" ++ id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }
    in
    [ end "arbor-1-back" arbor1 1.4 -1 0.3 True
    , end "arbor-1-front" arbor1 5.25 1 0.3 True
    , end "arbor-2-back" arbor2 1.4 -1 0.3 True
    , end "arbor-2-front" arbor2 5.25 1 0.3 True
    , end "arbor-3-back" arbor3 1.4 -1 0.3 True
    , end "arbor-3-front" arbor3 5.25 1 0.3 True
    , end "idler-1-back" idler1.at 3.5 -1 0.3 True
    , end "idler-1-front" idler1.at 5.25 1 0.3 True
    , end "idler-2" idler2.at 1.4 1 0.3 True
    , end "corrector-screw" leverPivot 3.4 1 0.25 False
    , end "spring-screw" ( 13, 9.6 ) 3.4 1 0.2 False
    ]
