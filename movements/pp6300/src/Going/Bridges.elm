module Going.Bridges exposing (parts, seats)

{-| The bridges and cocks of the going side with their screws and jewels, and
the openings they and the arbors need in the main plate.

The barrel bridge, train bridge, escape cock and balance cock lie in z 3.2 to
4.1 as on the pictured bridges of the calibre; each stands on the plate by solid
feet under its screws. Three small cocks are ours: under the balance for the
lever, under the third wheel and on the time face for the intermediate arbor.

-}

import Cad.Solid exposing (Solid(..))
import Going.Balance as Balance
import Going.Gear as Gear
import Keyless.Stem as Stem
import Keyless.Winding as Winding
import Kit exposing (Point, span)
import Kit.Lever
import Layout exposing (Arbor)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)


at : Arbor -> Point
at a =
    ( a.x, a.y )


ours : String -> Part.Evidence
ours =
    Part.inferred


pictured : String -> Part.Evidence
pictured =
    Part.evidence Part.Photo "P363"


level : Layout.Span
level =
    span 3.2 4.1


{-| The plate's calendar-side face.
-}
plate : Float
plate =
    7.3


type alias Bearing =
    { at : Point, radius : Float, pivot : Float }


barrelBearing : Bearing
barrelBearing =
    Bearing (at Layout.goingBarrel) 1.1 0.6


centreBearing : Bearing
centreBearing =
    Bearing (at Layout.centre) 0.6 0.2


thirdBearing : Bearing
thirdBearing =
    Bearing (at Gear.third) 0.65 0.15


fourthBearing : Bearing
fourthBearing =
    Bearing (at Layout.fourth) 0.65 0.15


escapeBearing : Bearing
escapeBearing =
    Bearing (at Layout.escape) 0.6 0.08


balanceBearing : Bearing
balanceBearing =
    Bearing (at Layout.balance) 0.5 0.07


{-| The jewel's setting from the calendar face and the pivot's way to it.
-}
bearing : Layout.Span -> Bearing -> List Solid
bearing z b =
    [ Kit.disc b.at (span (z.low - 0.1) (z.low + 0.35)) b.radius
    , Kit.disc b.at (span (z.low - 0.1) (z.high + 0.1)) (b.pivot + 0.02)
    ]


type alias Foot =
    Point


headHeight : Float
headHeight =
    0.25


barrelFeet : List Foot
barrelFeet =
    [ ( 4.4, -0.95 ), ( 14.9, -6.9 ), ( 2.8, -15 ) ]


trainFeet : List Foot
trainFeet =
    [ ( 4.2, 0.35 ), ( -0.8, -7.65 ) ]


escapeFoot : Foot
escapeFoot =
    ( -12.4, -4.3 )


balanceFeet : List Foot
balanceFeet =
    [ ( -2.8, -14.4 ), ( -11.6, -8.9 ) ]


{-| A foot down to the plate, and the counterbore and tapped hole of its screw.
-}
pillar : Foot -> Solid
pillar p =
    Kit.disc p (span 4 plate) 0.45


screwHole : Float -> Foot -> List Solid
screwHole face p =
    [ Kit.disc p (span (face - 0.1) (face + headHeight)) 0.42
    , Kit.disc p (span (face - 0.1) (face + 1.2)) 0.2
    ]


screw : Solid
screw =
    Kit.screw { head = 0.42, headHeight = headHeight, shank = 0.2, length = 0.95 }


smallScrew : Solid
smallScrew =
    Kit.screw { head = 0.24, headHeight = 0.1, shank = 0.1, length = 0.5 }


barrelBridge : Solid
barrelBridge =
    Cut
        (Kit.union
            (Kit.prism level
                { outline =
                    [ ( 1.35, -1.15 ), ( 3, -0.75 ), ( 8, -1.2 ), ( 12, -1.9 ), ( 14.6, -2 ), ( 15.4, -5 ), ( 14.5, -8.4 ), ( 12.4, -11.2 ), ( 10, -13.4 ), ( 7, -15.1 ), ( 3.5, -16 ), ( 1.4, -14.6 ), ( 1.2, -11 ), ( 1.9, -6 ), ( 1, -3 ) ]
                , windows = []
                , holes = []
                }
                :: Kit.disc ( 4.4, -0.95 ) level 0.5
                :: List.map pillar barrelFeet
            )
        )
        (bearing level barrelBearing
            ++ List.concatMap (screwHole level.low) barrelFeet
            -- Room under the bridge for the ratchet and click, and the click's post.
            ++ [ Kit.disc (at Layout.goingBarrel) (span 3.55 4.4) 5.3
               , Kit.disc (Kit.polar (at Layout.goingBarrel) 4.15 (degrees 128)) (span 3.45 3.6) 0.18
               ]
            ++ Winding.goingRoom
            ++ Stem.room
        )


trainBridge : Solid
trainBridge =
    let
        strip path =
            Kit.Lever.lever level { path = path, bosses = [], holes = [] }

        boss radius p =
            Kit.disc p level radius
    in
    Cut
        (Kit.union
            ([ strip [ ( ( 4.2, 0.35 ), 0.8 ), ( at Layout.centre, 1.0 ), ( at Gear.third, 1.0 ), ( ( -4.1, -4.3 ), 0.8 ), ( at Layout.fourth, 1.05 ) ]
             , strip [ ( at Gear.third, 0.9 ), ( ( -0.9, -5.4 ), 0.7 ), ( ( -0.8, -7.65 ), 0.7 ) ]
             , boss 1.15 (at Layout.centre)
             , boss 1.15 (at Gear.third)
             , boss 1.15 (at Layout.fourth)
             , boss 0.8 ( 4.2, 0.35 )
             ]
                ++ List.map pillar trainFeet
            )
        )
        (List.concatMap (bearing level) [ centreBearing, thirdBearing, fourthBearing ]
            ++ List.concatMap (screwHole level.low) trainFeet
            ++ Winding.barRoom
        )


escapeCock : Solid
escapeCock =
    Cut
        (Kit.union
            [ Kit.Lever.lever level
                { path = [ ( escapeFoot, 0.7 ), ( ( -10.8, -4.55 ), 0.5 ), ( at Layout.escape, 0.75 ) ]
                , bosses = [ ( escapeFoot, 0.85 ), ( at Layout.escape, 0.85 ) ]
                , holes = []
                }
            , pillar escapeFoot
            ]
        )
        (bearing level escapeBearing ++ screwHole level.low escapeFoot)


balanceCock : Solid
balanceCock =
    let
        stud =
            Balance.studAt
    in
    Cut
        (Kit.union
            ([ Kit.Lever.lever level
                { path = [ ( ( -2.8, -14.4 ), 0.8 ), ( ( -4.4, -11.9 ), 0.65 ), ( at Layout.balance, 1.15 ), ( ( -8.8, -9.9 ), 0.65 ), ( ( -11.6, -8.9 ), 0.8 ) ]
                , bosses = [ ( ( -2.8, -14.4 ), 0.9 ), ( at Layout.balance, 1.35 ), ( ( -11.6, -8.9 ), 0.9 ) ]
                , holes = []
                }
             , Kit.Lever.lever level { path = [ ( at Layout.balance, 0.7 ), ( stud, 0.5 ) ], bosses = [], holes = [] }
             ]
                ++ List.map pillar balanceFeet
            )
        )
        (bearing level balanceBearing
            -- The shock spring's seat.
            ++ Kit.disc (at Layout.balance) (span 3.1 3.27) 0.85
            :: List.concatMap (screwHole level.low) balanceFeet
        )


palletLevel : Layout.Span
palletLevel =
    span 4.9 5.07


palletFoot : Foot
palletFoot =
    ( -9.3, -8.69 )


palletCock : Solid
palletCock =
    Cut
        (Kit.union
            [ Kit.Lever.lever palletLevel
                { path = [ ( at Layout.pallet, 0.42 ), ( palletFoot, 0.45 ) ], bosses = [], holes = [] }
            , Kit.disc palletFoot (span 5 plate) 0.4
            ]
        )
        [ Kit.disc (at Layout.pallet) (span 4.8 5.2) 0.36
        , Kit.disc palletFoot (span 4.8 5) 0.25
        , Kit.disc palletFoot (span 4.8 5.6) 0.1
        ]


intermediateLevel : Layout.Span
intermediateLevel =
    span 6.05 6.5


intermediateFoot : Foot
intermediateFoot =
    ( -1.5, -6.4 )


intermediateCock : Solid
intermediateCock =
    Cut
        (Kit.union
            [ Kit.Lever.lever intermediateLevel
                { path = [ ( at Layout.intermediate, 0.5 ), ( intermediateFoot, 0.4 ) ], bosses = [], holes = [] }
            , Kit.disc intermediateFoot (span 6.4 plate) 0.35
            ]
        )
        [ Kit.disc (at Layout.intermediate) (span 5.9 6.6) 0.35
        , Kit.disc intermediateFoot (span 5.9 6.15) 0.25
        , Kit.disc intermediateFoot (span 5.9 6.7) 0.1
        ]


{-| On the time face, over the intermediate wheel's recess.
-}
upperCock : Solid
upperCock =
    let
        z =
            span 8.1 8.35

        foot =
            ( -1.4, -8.0 )
    in
    Cut
        (Kit.Lever.lever z { path = [ ( at Layout.intermediate, 0.45 ), ( foot, 0.45 ) ], bosses = [ ( foot, 0.55 ) ], holes = [] })
        [ Kit.disc (at Layout.intermediate) (span 8 8.5) 0.35
        , Kit.disc foot (span 8.2 8.5) 0.25
        , Kit.disc foot (span 8 8.5) 0.1
        ]


jewel : { radius : Float, hole : Float, z : Float } -> Solid
jewel o =
    Kit.jewel { radius = o.radius, hole = o.hole, z = span 0 o.z }


set : String -> String -> Point -> Float -> Solid -> Part
set id name ( x, y ) z solid =
    Part.new { id = id, name = name, finish = Ruby, evidence = ours "size" } solid
        |> Part.at (Pose.move x y z)


screwAt : String -> Float -> Float -> Solid -> Foot -> Part
screwAt id face head solid ( x, y ) =
    Part.new { id = id, name = "Bridge screw", finish = Steel, evidence = ours "" } solid
        |> Part.at (Kit.facing { up = False, turn = x } ( x, y, face + head ))


bridge : String -> String -> Part.Evidence -> Solid -> Part
bridge id name evidence solid =
    Part.new { id = id, name = name, finish = Nickel, evidence = evidence } solid


{-| The shock spring of the balance jewel: a split ring with two arms on the
endstone.
-}
shockSpring : Solid
shockSpring =
    let
        arm side =
            Kit.prism (span 3.2 3.27)
                { outline =
                    List.map (Kit.add (at Layout.balance))
                        [ ( side * 0.43, -0.1 ), ( side * 0.75, -0.18 ), ( side * 0.75, 0.18 ), ( side * 0.43, 0.1 ) ]
                , windows = []
                , holes = []
                }
    in
    Cut (Kit.union [ Kit.tube (at Layout.balance) (span 3.2 3.27) 0.82 0.68, arm -1, arm 1 ])
        [ Kit.disc (at Layout.balance) (span 3.1 3.4) 0.42 ]


{-| In the order of disassembly.
-}
parts : List Part
parts =
    let
        screws id face solid head =
            List.indexedMap (\i -> screwAt (id ++ "-" ++ String.fromInt (i + 1)) face head solid)

        jewelled id name b =
            set id name b.at 3.2 (jewel { radius = b.radius, hole = b.pivot, z = 0.35 })

        -- Flush with the plate's calendar face, and reaching its pivot.
        plateJewel id name arbor_ radius hole thick =
            set id name (at arbor_) plate (jewel { radius = radius, hole = hole, z = thick })
    in
    screws "screw-barrel-bridge" level.low screw headHeight barrelFeet
        ++ [ jewelled "jewel-barrel-bridge" "Jewel, going barrel arbor" barrelBearing
           , bridge "barrel-bridge" "Going barrel bridge" (pictured "the large striped bridge; its outline and the split from the strike side are ours") barrelBridge
           ]
        ++ screws "screw-balance-cock" level.low screw headHeight balanceFeet
        ++ [ Part.new { id = "shock-spring", name = "Shock spring", finish = Steel, evidence = Part.evidence Part.Photo "SJX" "spring over the balance jewel; shape simplified" } shockSpring
           , set "endstone-balance" "Endstone, balance" (at Layout.balance) 3.2 (Kit.disc ( 0, 0 ) (span 0 0.07) 0.42)
           , set "jewel-balance-cock" "Jewel, balance" (at Layout.balance) 3.27 (jewel { radius = 0.5, hole = 0.07, z = 0.23 })
           , bridge "balance-cock" "Balance cock" (pictured "bridge across the balance on two feet") balanceCock
           ]
        ++ screws "screw-escape-cock" level.low screw headHeight [ escapeFoot ]
        ++ [ jewelled "jewel-escape-cock" "Jewel, escape wheel" escapeBearing
           , bridge "escape-cock" "Escape cock" (pictured "jewelled cock beside the balance") escapeCock
           ]
        ++ screws "screw-train-bridge" level.low screw headHeight trainFeet
        ++ [ jewelled "jewel-centre-bridge" "Jewel, centre arbor" centreBearing
           , jewelled "jewel-third-bridge" "Jewel, third wheel" thirdBearing
           , jewelled "jewel-fourth-bridge" "Jewel, fourth wheel" fourthBearing
           , bridge "train-bridge" "Train bridge" (pictured "chain of train jewels on curved bridges; outline is ours") trainBridge
           ]
        ++ screws "screw-pallet-cock" palletLevel.low smallScrew 0.1 [ palletFoot ]
        ++ [ set "jewel-pallet-cock" "Jewel, pallet staff" (at Layout.pallet) 4.9 (jewel { radius = 0.36, hole = 0.07, z = 0.17 })
           , bridge "pallet-cock" "Pallet cock" (ours "between balance and lever") palletCock
           ]
        ++ screws "screw-intermediate-cock" intermediateLevel.low smallScrew 0.1 [ intermediateFoot ]
        ++ [ set "jewel-intermediate-cock" "Jewel, intermediate arbor" (at Layout.intermediate) 6.05 (jewel { radius = 0.35, hole = 0.12, z = 0.45 })
           , bridge "intermediate-cock" "Intermediate cock" (ours "under the third wheel") intermediateCock
           , Part.new { id = "screw-upper-cock", name = "Cock screw", finish = Steel, evidence = ours "" } smallScrew |> Part.at (Pose.move -1.4 -8.0 8.2)
           , set "jewel-intermediate-plate" "Jewel, intermediate arbor" (at Layout.intermediate) 8.1 (jewel { radius = 0.35, hole = 0.12, z = 0.25 })
           , bridge "intermediate-upper-cock" "Intermediate upper cock" (ours "on the time face of the plate") upperCock
           , plateJewel "jewel-centre" "Jewel, centre sleeve" Layout.centre 1.0 0.55 0.4
           , plateJewel "jewel-third" "Jewel, third wheel" Gear.third 0.6 0.15 0.4
           , plateJewel "jewel-fourth" "Jewel, fourth wheel" Layout.fourth 0.7 0.15 0.4
           , plateJewel "jewel-escape" "Jewel, escape wheel" Layout.escape 0.6 0.08 0.4
           , plateJewel "jewel-pallet" "Jewel, pallet staff" Layout.pallet 0.4 0.08 0.4
           , plateJewel "jewel-balance" "Jewel, balance" Layout.balance 0.55 0.08 0.3
           , set "endstone-balance-plate" "Endstone, balance" (at Layout.balance) 7.6 (Kit.disc ( 0, 0 ) (span 0 0.1) 0.55)
           , plateJewel "jewel-barrel" "Bushing, going barrel arbor" Layout.goingBarrel 0.8 0.5 0.4
           ]


{-| What `Frame` cuts from the plate for this module.
-}
seats : List Solid
seats =
    let
        seat a radius =
            Kit.disc (at a) (span (plate - 0.1) (plate + 0.4)) radius

        through a radius =
            Kit.disc (at a) (span (plate - 0.1) 8.2) radius

        -- Open to the time face, for a wheel that runs in the plate.
        recess a radius =
            Kit.disc (at a) (span 7.75 8.2) radius
    in
    [ recess Layout.intermediate 3.2
    , recess Layout.centre 2.15
    , through Layout.intermediate 1.65
    , through Layout.centre 0.55
    , through Layout.goingBarrel 0.8

    -- The upper cock's screw.
    , Kit.disc ( -1.4, -8.0 ) (span 7.6 8.2) 0.1
    , Kit.disc (at Layout.minute) (span 7.5 8.2) Layout.minute.staff
    , seat Layout.centre 1.0
    , seat Gear.third 0.6
    , seat Layout.fourth 0.7
    , seat Layout.escape 0.6
    , seat Layout.pallet 0.4
    , seat Layout.balance 0.55
    ]
