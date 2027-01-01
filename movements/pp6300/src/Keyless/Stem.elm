module Keyless.Stem exposing (leverPivot, leverTurn, parts, poses, room, seats)

{-| The stem from the crown with the winding and sliding pinions, the setting
lever that the stem moves, the yoke it drives through a slot, and the push rod
of the minute repeater through the stem.
-}

import Cad.Solid exposing (Solid(..))
import Keyless.Gears as Gears
import Keyless.Plan as Plan
import Keyless.Turn as Turn
import Kit exposing (Point, polar, span)
import Kit.Lever
import Layout exposing (Span)
import Part exposing (Finish(..), Part)
import Pose exposing (Pose)
import State exposing (Crown(..), State)
import Strike.Moment
import Strike.Release


ours : String -> Part.Evidence
ours =
    Part.inferred


manual : String -> Part.Evidence
manual =
    Part.evidence Part.Official "M63"


y : Float
y =
    Plan.stemY


{-| A solid built along z, laid along the stem: z becomes x and (u, v) becomes
(the stem's height less u, y).
-}
along : Solid -> Solid
along =
    AlongX Plan.stemZ


round_ : Float -> Float -> Float -> Solid
round_ from to radius =
    along (Kit.disc ( 0, y ) (span from to) radius)


square : Float -> Span -> List Point
square half _ =
    [ ( -half, y - half ), ( half, y - half ), ( half, y + half ), ( -half, y + half ) ]


squareAlong : Float -> Float -> Float -> Solid
squareAlong from to half =
    along (Kit.prism (span from to) { outline = square half (span from to), windows = [], holes = [] })


{-| Square where the sliding pinion runs, round to the crown, with the groove
for the setting lever's pin and a bore for the repeater's rod.
-}
stem : Solid
stem =
    Cut
        (Kit.union [ squareAlong 8 13.6 0.3, round_ 13.5 24.15 0.5 ])
        [ round_ 7.8 24.3 0.2
        , along (Kit.tube ( 0, y ) (span 15.25 15.55) 0.8 0.3)
        ]


windingPinion : Solid
windingPinion =
    let
        dog v =
            along
                (Kit.prism (span 12.7 12.92)
                    { outline = [ ( -0.1, y + v - 0.1 ), ( 0.1, y + v - 0.1 ), ( 0.1, y + v + 0.1 ), ( -0.1, y + v + 0.1 ) ]
                    , windows = []
                    , holes = []
                    }
                )
    in
    Cut
        (Kit.union
            [ Gears.pinion { from = 12.9, to = 13.4 }
            , dog 0.56
            , dog -0.56

            -- its journal in the stem bearing
            , round_ 13.35 13.75 0.58
            ]
        )
        [ round_ 12.5 13.9 0.52 ]


slidingPinion : Solid
slidingPinion =
    let
        notch v =
            along
                (Kit.prism (span 12.65 13)
                    { outline = [ ( -0.11, y + v - 0.18 ), ( 0.11, y + v - 0.18 ), ( 0.11, y + v + 0.18 ), ( -0.11, y + v + 0.18 ) ]
                    , windows = []
                    , holes = []
                    }
                )
    in
    Cut
        (Kit.union
            [ Gears.pinion { from = 12.15, to = 12.65 }
            , round_ 12.65 12.9 0.7
            , round_ 11.5 12.15 0.8
            ]
        )
        [ squareAlong 11.4 13 0.31
        , along (Kit.tube ( 0, y ) (span 11.58 12.02) 0.95 0.5)
        , notch 0.56
        , notch -0.56
        ]


{-| The stem's inner bearing, hung from the plate beside it.
-}
bearing : Solid
bearing =
    Cut
        (Kit.union
            [ round_ 13.45 13.8 0.76
            , round_ 13.8 14.2 0.75
            , Kit.prism (span 4.6 5.2)
                { outline = [ ( 13.45, y ), ( 13.8, y ), ( 13.8, 2.3 ), ( 13.45, 2.3 ) ], windows = [], holes = [] }
            , Kit.disc ( 13.62, 2.3 ) (span 4.6 7.3) 0.35
            ]
        )
        [ round_ 13.3 13.8 0.58
        , round_ 13.7 14.3 0.5
        , Kit.prism (span 4 4.42)
            { outline = [ ( 13.3, y - 1 ), ( 14.3, y - 1 ), ( 14.3, y + 1 ), ( 13.3, y + 1 ) ], windows = [], holes = [] }
        ]



-- Setting lever and yoke


leverPivot : Point
leverPivot =
    ( 16.1, 1.6 )


pinReach : Float
pinReach =
    0.7 / sin (degrees 20)


{-| The setting lever's turn from its middle detent, A.
-}
leverTurn : Float -> Float
leverTurn pull =
    asin ((pull - 0.7) / pinReach)


leverBuilt : Float
leverBuilt =
    leverTurn 0


swung : Point -> Float -> Point -> Point
swung ( cx, cy ) angle ( x, py ) =
    Kit.add ( cx, cy ) (Kit.rotate angle ( x - cx, py - cy ))


{-| A point of the lever, given in its middle position, as it is built.
-}
onLever : Point -> Point
onLever =
    swung leverPivot leverBuilt


leverPin : Point
leverPin =
    onLever ( 16.1, 1.6 - pinReach )


leverElbow : Point
leverElbow =
    onLever ( 16, -2 )


camPin : Point
camPin =
    onLever ( 13.5, -3.2 )


yokePivot : Point
yokePivot =
    ( 11, -3.1 )


forkReach : Float
forkReach =
    2.2


{-| The yoke's lean that puts its fork in the sliding pinion's groove, positive
towards the crown.
-}
yokeLean : Float -> Float
yokeLean pull =
    asin ((11.8 - pull * 8 / 7 - 11) / forkReach)


fork : Point
fork =
    polar yokePivot forkReach (pi / 2 - yokeLean 0)


{-| Where the lever's pin is in the yoke as built, at a pull of the stem.
-}
slotAt : Float -> Point
slotAt pull =
    swung yokePivot (yokeLean pull - yokeLean 0) (swung leverPivot (leverTurn pull - leverBuilt) camPin)


slot : List ( Point, Float )
slot =
    List.map (\i -> ( slotAt (1.4 * toFloat i / 8), 0.13 )) (List.range 0 8)


yokeZ : Span
yokeZ =
    span 4.8 5


yoke : Solid
yoke =
    Cut
        (Kit.union
            [ Kit.Lever.lever yokeZ { path = [ ( yokePivot, 0.35 ), ( fork, 0.09 ) ], bosses = [ ( yokePivot, 0.39 ) ], holes = [] }
            , Kit.Lever.lever yokeZ { path = ( yokePivot, 0.35 ) :: List.map (Tuple.mapSecond (always 0.32)) slot, bosses = [], holes = [] }
            ]
        )
        (Kit.disc yokePivot (span 4.7 5.1) 0.22
            -- clear of the sliding pinion's teeth with the stem right out
            :: Kit.prism (span 4.7 5.1) { outline = [ ( 11.8, -1.41 ), ( 12.24, -1.82 ), ( 12.6, -1.43 ), ( 12.155, -1.03 ) ], windows = [], holes = [] }
            -- clear of the upper going barrel
            :: Kit.disc ( 6.72, -7.73 ) (span 4.7 5.1) 6.01
            :: List.map2
                (\a b -> Kit.prism (span 4.7 5.1) { outline = Kit.Lever.bar [ a, b ], windows = [], holes = [] })
                slot
                (List.drop 1 slot)
        )


yokePost : Solid
yokePost =
    let
        -- under the going drum's rim the post steps aside to its foot
        foot =
            ( 11.6, -2.3 )
    in
    Kit.union
        [ Kit.arbor yokePivot
            [ { radius = 0.34, from = 4.72, to = 4.8 }
            , { radius = 0.22, from = 4.8, to = 6.7 }
            ]
        , Kit.Lever.lever (span 6.4 6.7) { path = [ ( yokePivot, 0.22 ), ( foot, 0.3 ) ], bosses = [], holes = [] }
        , Kit.disc foot (span 6.4 7.3) 0.3
        ]


leverZ : Span
leverZ =
    span 4.16 4.38


detentNotch : Float -> Point
detentNotch turn =
    onLever (swung leverPivot -turn ( 16.1, 1.6 + 1.28 ))


settingLever : Solid
settingLever =
    Cut
        (Kit.union
            [ Kit.Lever.lever leverZ { path = [ ( leverPin, 0.25 ), ( leverPivot, 0.45 ) ], bosses = [], holes = [] }
            , Kit.Lever.lever leverZ
                -- the cam arm goes round outside the stem's bearing and the winding pinion
                { path = [ ( leverPivot, 0.45 ), ( leverElbow, 0.3 ), ( camPin, 0.22 ) ], bosses = [ ( leverPivot, 0.55 ) ], holes = [] }
            , Kit.disc leverPivot leverZ 1.25
            , Kit.disc leverPin (span 4.3 4.6) 0.12
            , Kit.disc camPin (span 4.3 5) 0.12

            -- the arbor up to the crown position hand's crank
            , Kit.arbor leverPivot [ { radius = 0.28, from = 4.16, to = 9.4 }, { radius = 0.2, from = 9.4, to = 9.85 } ]
            ]
        )
        (List.map (\a -> Kit.disc (detentNotch a) (span 4 4.5) 0.2) [ leverTurn 0, leverTurn 0.7, leverTurn 1.4 ])


jumperFoot : Point
jumperFoot =
    ( 14, 3.5 )


{-| A wire spring whose nose drops into the lever's notches.
-}
jumper : Solid
jumper =
    Kit.union
        [ Kit.Lever.lever leverZ
            { path = [ ( jumperFoot, 0.08 ), ( ( 15.2, 3.5 ), 0.07 ), ( ( 16.1, 3.4 ), 0.1 ), ( ( 16.1, 2.88 ), 0.16 ) ], bosses = [ ( jumperFoot, 0.25 ) ], holes = [] }
        , Kit.disc jumperFoot (span 4.16 7.3) 0.2
        ]


{-| What the setting lever and the yoke sweep through, out of the going barrel
bridge.
-}
room : List Solid
room =
    let
        -- each a hair wider than the last, so that no two cuts share a face
        clear n path =
            Kit.Lever.lever (span 4 (5.15 + 0.001 * toFloat n))
                { path = List.map (\p -> ( p, 0.42 + 0.003 * toFloat n )) path, bosses = [], holes = [] }

        at i =
            1.4 * toFloat i / 4

        lever pull p =
            swung leverPivot (leverTurn pull - leverBuilt) p

        yoked pull p =
            swung yokePivot -(yokeLean pull - yokeLean 0) p

        paths =
            List.concatMap
                (\i ->
                    [ lever (at i) leverPivot, lever (at i) leverElbow, lever (at i) camPin ]
                        :: List.map (\( p, _ ) -> [ yokePivot, yoked (at i) p ])
                            (List.filterMap identity [ List.head slot, List.head (List.drop 4 slot), List.head (List.reverse slot) ])
                )
                (List.range 0 4)
    in
    List.indexedMap clear paths



-- The repeater's rod and finger


rod : Solid
rod =
    along (Kit.disc ( 0, y ) (span 7.8 25.1) 0.2)


{-| The push rod's end works a finger that stands up through the main plate
and bears on the pin of the repeater lever.
-}
finger : Solid
finger =
    Kit.union
        [ Kit.disc ( 7.6, y ) (span 4.7 9.42) 0.2
        , Kit.Lever.lever (span 9.3 9.42) { path = [ ( ( 7.6, y ), 0.2 ), ( ( 9.565, y ), 0.12 ) ], bosses = [], holes = [] }
        , Kit.disc ( 9.565, y ) (span 9.17 9.35) 0.1
        ]


seats : List Solid
seats =
    [ Kit.prism (span 7.2 8.2)
        { outline = [ ( 6.88, y - 0.22 ), ( 7.82, y - 0.22 ), ( 7.82, y + 0.22 ), ( 6.88, y + 0.22 ) ], windows = [], holes = [] }
    , Kit.disc leverPivot (span 7.2 8.2) 0.28
    ]



-- Parts and poses


part : String -> String -> Finish -> Part.Evidence -> Solid -> Part
part id name finish evidence solid =
    Part.new { id = id, name = name, finish = finish, evidence = evidence } solid


parts : List Part
parts =
    [ part "keyless-stem" "Winding stem" Steel (manual "three positions of the crown: R, A, H; the stem's shape is ours") stem
    , part "keyless-winding-pinion" "Winding pinion" Steel (ours "10 teeth and two dogs") windingPinion
    , part "keyless-sliding-pinion" "Sliding pinion" Steel (ours "10 teeth") slidingPinion
    , part "keyless-stem-bearing" "Stem bearing" Brass (ours "") bearing
    , part "keyless-setting-lever" "Setting lever and arbor" Steel (ours "") settingLever
    , part "keyless-setting-jumper" "Setting lever jumper spring" Steel (ours "") jumper
    , part "keyless-yoke" "Yoke with the setting lever's slot" Steel (ours "") yoke
    , part "keyless-yoke-post" "Yoke post" Steel (ours "") yokePost
    , part "keyless-repeater-rod" "Repeater push rod in the stem" Steel (ours "the pusher in the crown is official; the rod is ours") rod
    , part "keyless-repeater-finger" "Repeater finger" Steel (ours "") finger
    ]


poses : State -> List ( String, Pose )
poses state =
    let
        pull =
            Plan.pull state.crown

        turned =
            Pose.turnAbout ( 0, y, Plan.stemZ ) ( 1, 0, 0 )

        press =
            Turn.press (Strike.Release.press (Strike.Moment.at state))
    in
    [ ( "keyless-stem", turned (Plan.stemAngle state) |> Pose.andThen (Pose.move pull 0 0) )
    , ( "keyless-winding-pinion", turned (-(Plan.crownWheelAngle state) * toFloat Plan.faceTeeth / toFloat Plan.pinionTeeth) )
    , ( "keyless-sliding-pinion", turned (Plan.stemAngle state) |> Pose.andThen (Pose.move (Plan.slideX state.crown - 12.4) 0 0) )
    , ( "keyless-setting-lever", Pose.turn leverPivot (leverTurn pull - leverBuilt) )
    , ( "keyless-yoke", Pose.turn yokePivot -(yokeLean pull - yokeLean 0) )
    , ( "keyless-repeater-rod", Pose.move (pull - press) 0 0 )
    , ( "keyless-repeater-finger", Pose.move -press 0 0 )
    ]
