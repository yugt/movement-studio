module Base.Stars.Reserve exposing (arborAngle, barrelAngle, meshes, parts, pivots, pose, ringAngle, slot, stop, wheels)

{-| The power reserve. A wheel on the barrel arbor turns the sun of an epicyclic differential, a wheel on
the barrel turns its ring through an idler; the planet carrier gives their difference, the winding left in
the spring. The carrier's wheel of 52 teeth turns the ring of 234 internal teeth whose skirt carries the
reserve disc: half a turn for six turns of the spring (72 h). A slot in the ring over a fixed pin stops it
at both ends. All inferred.
-}

import Base.Going.Kit exposing (between, tau)
import Base.Stars.Kit as Kit exposing (Gearing)
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)


{-| About z, clockwise from the front: a turn in 12 h of running.
-}
barrelAngle : State -> Float
barrelAngle s =
    -tau * s.running / 43200


{-| The arbor is wound the way the barrel runs: six turns ahead of it when full.
-}
arborAngle : State -> Float
arborAngle s =
    barrelAngle s - 6 * tau * (s.reserve - Model.rest.reserve)


{-| Of the sun and the differential's ring: the arbor drives the sun directly, the barrel the ring through
an idler.
-}
inputs : State -> { sun : Float, ring : Float }
inputs s =
    { sun = -(arborAngle s) * toFloat arborWheel.teeth / toFloat sunWheel.teeth
    , ring = barrelAngle s * toFloat barrelWheel.teeth / toFloat ringWheel.teeth
    }


carrierAngle : State -> Float
carrierAngle s =
    let
        i =
            inputs s

        ( sun, ring ) =
            ( toFloat sunPinion.teeth, toFloat ringTeeth )
    in
    (sun * i.sun + ring * i.ring) / (sun + ring)


{-| Of the toothed ring and its reserve disc, about z from the rest pose.
-}
ringAngle : State -> Float
ringAngle s =
    (carrierAngle s - carrierAngle { s | reserve = Model.rest.reserve }) * toFloat output.teeth / toFloat outerTeeth



-- Places and wheels


{-| Teeth of the differential's internal ring and of the toothed ring round the movement.
-}
ringTeeth : Int
ringTeeth =
    36


outerTeeth : Int
outerTeeth =
    234


outerModule : Float
outerModule =
    2 * 15.4 / toFloat outerTeeth


{-| Degrees; turned towards the barrel until the sun wheel clears the first sidereal arbor.
-}
outputDirection : Float
outputDirection =
    27


{-| On the line where the output wheel reaches the ring.
-}
axis : Point
axis =
    Kit.polar (outerModule * toFloat (outerTeeth - 52) / 2) outputDirection


{-| Module of the arbor's mesh, from the distance to the barrel.
-}
arborModule : Float
arborModule =
    let
        ( ( ax, ay ), ( bx, by ) ) =
            ( Layout.barrelAxis, axis )
    in
    sqrt ((bx - ax) ^ 2 + (by - ay) ^ 2) / ((54 + 36) / 2)


gearing : String -> String -> Point -> Int -> Float -> ( Float, Float ) -> Gearing
gearing id arbor at teeth module_ ( from, to ) =
    { id = "reserve-" ++ id, arbor = arbor, at = at, teeth = teeth, module_ = module_, z = from, height = to - from, phase = 0 }



-- Depths: the arbor's mesh under the stem, between the ratchet and the winding wheels; the barrel's
-- and the differential between the centre wheel of the train and the wheel above it.


arborZ : ( Float, Float )
arborZ =
    ( 2.52, 2.72 )


planetZ : ( Float, Float )
planetZ =
    ( 4.42, 4.68 )


arborWheel : Gearing
arborWheel =
    gearing "arbor-wheel" "barrel-arbor" Layout.barrelAxis 54 arborModule arborZ


sunWheel : Gearing
sunWheel =
    Kit.phased arborWheel (gearing "sun-wheel" "reserve-sun" axis 36 arborModule arborZ)


barrelWheel : Gearing
barrelWheel =
    gearing "barrel-wheel" "barrel" Layout.barrelAxis 28 0.12 planetZ


idler : Gearing
idler =
    Kit.phased barrelWheel
        (gearing "idler" "reserve-idler" (between Layout.barrelAxis (0.12 * 34) axis (0.12 * 48) 1) 40 0.12 planetZ)


ringWheel : Gearing
ringWheel =
    Kit.phased idler (gearing "ring-wheel" "reserve-ring-wheel" axis 56 0.12 planetZ)


planetModule : Float
planetModule =
    0.12


sunPinion : Gearing
sunPinion =
    gearing "sun-pinion" "reserve-sun" axis 12 planetModule planetZ


planetAt : Float -> Point
planetAt a =
    Gear.pointAt axis (planetModule * 12) a


planet : String -> Float -> Gearing
planet id a =
    Kit.phased sunPinion (gearing id ("reserve-" ++ id) (planetAt a) 12 planetModule planetZ)


planet1 : Gearing
planet1 =
    planet "planet-1" 0


planet2 : Gearing
planet2 =
    planet "planet-2" pi


{-| The differential's ring has its teeth round the first planet; the second then fits, as (12 + 36) / 2
is whole. This inverts `Gear.insidePhase` for a planet at angle 0.
-}
inner : Gearing
inner =
    let
        g =
            gearing "inner-ring" "reserve-ring-wheel" axis ringTeeth planetModule planetZ
    in
    { g | phase = (planet1.phase * 12 / tau - 0.5) * tau / toFloat ringTeeth }


output : Gearing
output =
    gearing "output-wheel" "reserve-carrier" axis 52 outerModule ( 0.73, 1 )


outer : Gearing
outer =
    let
        g =
            gearing "ring" "reserve-ring" ( 0, 0 ) outerTeeth outerModule ( 0.73, 1 )

        -- the ring's phase that leaves the output wheel at phase 0
        line =
            degrees outputDirection

        u =
            0.5 + line * toFloat output.teeth / tau
    in
    { g | phase = line - u * tau / toFloat outerTeeth }


wheels : List Wheel
wheels =
    List.map Kit.spur [ arborWheel, ringWheel, barrelWheel, idler, sunWheel, sunPinion, planet1, planet2, inner, output, outer ]


meshes : List Mesh
meshes =
    List.map (\( a, b ) -> ( a.id, b.id ))
        [ ( arborWheel, sunWheel )
        , ( barrelWheel, idler )
        , ( idler, ringWheel )
        , ( sunPinion, planet1 )
        , ( sunPinion, planet2 )
        , ( planet1, inner )
        , ( planet2, inner )
        , ( output, outer )
        ]



-- Stop


stop : { radius : Float, pin : Float, at : Float }
stop =
    { radius = 16.3, pin = 0.18, at = 45 }


{-| The arc the ring needs over the pin: half a turn and the pin itself, with 0.005 mm to spare.
-}
slot : List Point
slot =
    let
        spare =
            (stop.pin + 0.005) / stop.radius * 180 / pi

        ( from, to ) =
            ( stop.at - spare, stop.at + 180 + spare )

        arc r a b =
            List.map (\k -> Kit.polar r (a + (b - a) * toFloat k / 60)) (List.range 0 60)

        half =
            stop.pin + 0.03

        cap a turnFrom =
            let
                ( cx, cy ) =
                    Kit.polar stop.radius a
            in
            List.map (\k -> Gear.pointAt ( cx, cy ) half (degrees (turnFrom + 180 * toFloat k / 8))) (List.range 1 7)
    in
    arc (stop.radius + half) from to
        ++ cap to to
        ++ arc (stop.radius - half) to from
        ++ cap from (from + 180)



-- Solids


{-| A wheel of internal teeth cut from any outline.
-}
internal : Gearing -> List Gear.Point -> List (List Gear.Point) -> Solid
internal g outline holes =
    let
        teeth =
            case Gear.ring { at = g.at, z = g.z, height = g.height, teeth = g.teeth, module_ = g.module_, phase = g.phase, outer = 20 * g.module_ * toFloat g.teeth } of
                Profile p ->
                    List.drop 1 p.loops

                _ ->
                    []

        straight =
            List.map (List.map List.singleton)
    in
    Profile { loops = straight [ outline ] ++ teeth ++ straight holes, bores = [], zMin = g.z, height = g.height, bevel = 0 }


parts : List Part
parts =
    let
        train id name color level solid =
            Kit.part ("reserve-" ++ id) name color level Inferred "inferred differential" solid

        ( px, py ) =
            planet1.at

        ( qx, qy ) =
            planet2.at
    in
    [ train "ring"
        "Power-reserve ring and skirt"
        Finish.brushedGold
        9
        (Gear.union
            [ internal outer (Gear.circle ( 0, 0 ) 17 240) [ slot ]
            , Gear.disc { at = ( 0, 0 ), z = 0.5, height = 0.25, radius = 17, bore = 16.92 }
            ]
        )
    , train "stop-pin" "Power-reserve stop pin" Finish.steel 10 (Kit.arbor (Kit.polar stop.radius stop.at) stop.pin ( 0.7, 1.4 ))
    , train "carrier"
        "Planet carrier, arbor and output wheel"
        Finish.brushedGold
        10
        (Gear.union
            [ Kit.wheel 0.25 5 output
            , Kit.arbor axis 0.3 ( 0.73, 4.86 )
            , Gear.lever { path = [ ( planet2.at, 0.9 ), ( axis, 1.4 ), ( planet1.at, 0.9 ) ], bores = [], z = 4.71, height = 0.15 }
            , Kit.arbor ( px, py ) 0.2 ( 4.42, 4.73 )
            , Kit.arbor ( qx, qy ) 0.2 ( 4.42, 4.73 )
            ]
        )
    , train "planet-1" "Planet pinion, first" Finish.steel 13 (Kit.pinion 0.22 planet1)
    , train "planet-2" "Planet pinion, second" Finish.steel 13 (Kit.pinion 0.22 planet2)
    , train "ring-wheel"
        "Differential ring wheel"
        Finish.brushedGold
        14
        (Gear.union
            [ internal { inner | z = 4.4, height = 0.28 } (Gear.toothOutline { teeth = ringWheel.teeth, module_ = ringWheel.module_, phase = ringWheel.phase } axis) []
            , Gear.disc { at = axis, z = 4.3, height = 0.11, radius = 2.6, bore = 0.55 }
            ]
        )
    , train "arbor-wheel" "Reserve wheel on the barrel arbor" Finish.brushedGold 12 (Kit.wheel 0.55 5 arborWheel)
    , train "sun"
        "Sun wheel, tube and pinion"
        Finish.steel
        12
        (Gear.union
            [ Kit.wheel 0.32 4 sunWheel
            , Gear.disc { at = axis, z = 2.7, height = 1.73, radius = 0.5, bore = 0.32 }
            , Kit.pinion 0.32 sunPinion
            ]
        )
    , train "idler" "Reserve idler and stud" Finish.brushedGold 14 (Gear.union [ Kit.wheel 0.25 4 idler, Kit.arbor idler.at 0.3 ( 3.5, 4.68 ) ])
    , train "barrel-wheel"
        "Reserve wheel and sleeve on the barrel"
        Finish.brushedGold
        15
        (Gear.union
            [ Kit.wheel 1.05 0 barrelWheel
            , Gear.disc { at = Layout.barrelAxis, z = 4.66, height = 0.39, radius = 1.35, bore = 1.05 }
            ]
        )
    ]


pose : State -> List ( String, Pose )
pose s =
    let
        c =
            carrierAngle s - carrierAngle Model.rest

        i =
            inputs s

        sun =
            i.sun - (inputs Model.rest).sun

        ring =
            i.ring - (inputs Model.rest).ring

        -- relative to the carrier a planet turns against the sun, both of 12
        spin g =
            Model.compose (Model.turn axis c) (Model.turn g.at (c - sun))

        turned g angle id =
            ( "reserve-" ++ id, Model.turn g.at angle )
    in
    [ turned arborWheel (arborAngle s - arborAngle Model.rest) "arbor-wheel"
    , turned barrelWheel (barrelAngle s - barrelAngle Model.rest) "barrel-wheel"
    , turned idler (-(barrelAngle s - barrelAngle Model.rest) * toFloat barrelWheel.teeth / toFloat idler.teeth) "idler"
    , turned sunWheel sun "sun"
    , turned ringWheel ring "ring-wheel"
    , turned output c "carrier"
    , ( "reserve-planet-1", spin planet1 )
    , ( "reserve-planet-2", spin planet2 )
    , turned outer (ringAngle s) "ring"
    ]


pivots : List Pivot
pivots =
    let
        end id ( x, y ) z side radius jewel =
            { id = "reserve-" ++ id, x = x, y = y, z = z, side = side, radius = radius, jewel = jewel }
    in
    [ end "carrier-back" axis 1.4 -1 0.3 True
    , end "sun-tube" axis 3.5 1 0.5 True
    , end "idler" idler.at 3.5 -1 0.3 True
    , end "stop-pin" (Kit.polar stop.radius stop.at) 1.4 1 stop.pin False
    ]
