module Base.Plates exposing (bearings, blocked, carried, declared, mainPlate, meshes, ownPin, parts, pieces, pivots, pose, studded, wheels)

{-| Main plate, bridges, cocks, screws, jewels and case clamps of the base movement, made from the pivots the
base modules declare. From the back: the back bridges on pillars to the train bridges, the train bridges on
pillars to the main plate; the front bridges on pillars to the main plate's other face.
-}

import Base.Chrono
import Base.Going
import Base.Plates.Plan as Plan
import Base.Stars
import Base.Strike
import Base.Tourbillon
import Cad.Solid exposing (Solid(..))
import Finish
import Gear exposing (Point)
import Layout
import Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, State, Wheel)
import Plates.Kit as Kit exposing (Bearing(..), Piece, Screw, Span)


parts : List Part
parts =
    List.concatMap (\p -> Kit.parts p (carried p)) (mainPlate :: pieces)
        ++ studParts
        ++ clampParts
        ++ [ photoJewel ]


pose : State -> List ( String, Pose )
pose _ =
    []


pivots : List Pivot
pivots =
    []


wheels : List Wheel
wheels =
    []


meshes : List Mesh
meshes =
    []



-- Depths, inside the bands of docs/DESIGN.md


backFace : Span
backFace =
    { from = 1.14, to = 1.72 }


{-| The tourbillon's bridge passes under the screw heads of the cage.
-}
tourbillonFace : Span
tourbillonFace =
    { from = 1.14, to = 1.5 }


trainFace : Span
trainFace =
    { from = 3.23, to = 3.72 }


mainFace : Span
mainFace =
    { from = 5.03, to = 5.67 }


frontFace : Span
frontFace =
    { from = 7.58, to = 8.13 }



-- Pieces


backPiece : Int -> String -> String -> List Point -> List Screw -> Piece
backPiece level id name outline screws =
    { id = "plate-" ++ id
    , name = name
    , group = "Base.Plates"
    , level = level
    , color = Finish.brushed
    , evidence = Photo
    , source = "outline after the press pictures of the back (MOVEMENT.md); widened for pivots and pillars"
    , outline = outline
    , bevel = 0.08
    , face = backFace
    , out = -1
    , seat = trainFace.from
    , head = 0.55
    , screws = screws
    , cuts = []
    , holes = []
    }


trainPiece : String -> String -> List Point -> List Screw -> List Solid -> Piece
trainPiece id name outline screws cuts =
    let
        p =
            backPiece 17 id name outline screws
    in
    { p
        | evidence = Inferred
        , source = "hidden train bridge; split and shape chosen"
        , bevel = 0
        , face = trainFace
        , seat = mainFace.from
        , cuts = cuts
    }


frontPiece : String -> String -> List Point -> List Screw -> Piece
frontPiece id name outline screws =
    let
        p =
            backPiece 1 id name outline screws
    in
    { p
        | evidence = Inferred
        , source = "hidden front bridge; shape chosen"
        , bevel = 0
        , face = frontFace
        , out = 1
        , seat = mainFace.to
    }


backPieces : List Piece
backPieces =
    let
        ratchet =
            backPiece 9 "ratchet" "Ratchet bridge, cal. 3655" Plan.backRatchetOutline Plan.backRatchetScrews

        -- the ratchet wheel shows on both sides of the bar that bears the barrel arbor
        window from to =
            let
                arc radius a b =
                    List.map (\i -> Gear.pointAt Layout.barrelAxis radius (degrees (a + (b - a) * toFloat i / 16))) (List.range 0 16)
            in
            prism 1 1.8 (arc 3.3 from to ++ arc 1.2 to from)

        counterbored p =
            { p | holes = [ ( photoJewelAt, photoJewelRadius ) ] }

        tourbillon =
            backPiece 0 "tourbillon" "Tourbillon bridge" Plan.backTourbillonOutline Plan.backTourbillonScrews
    in
    [ backPiece 9 "barrel" "Barrel and sidereal cock" Plan.backBarrelOutline Plan.backBarrelScrews
    , { ratchet | cuts = [ window 20 160, window 200 340 ] }
    , backPiece 9 "cock-s" "Train cock, S-shaped" Plan.backTrainOutline Plan.backTrainScrews
    , backPiece 9 "centre" "Chronograph bridge, tri-arm" Plan.backCentreOutline Plan.backCentreScrews
    , counterbored (backPiece 9 "jewels" "Repeater bridge, \"204 jewels\"" Plan.backJewelsOutline Plan.backJewelsScrews)
    , backPiece 9 "lower" "Lower cock, wavy" Plan.backLowerOutline Plan.backLowerScrews
    , backPiece 9 "chain" "Chronograph lever cock" Plan.backChainOutline Plan.backChainScrews
    , backPiece 9 "counter" "Minute counter cock" Plan.backCounterOutline Plan.backCounterScrews
    , { tourbillon
        | face = tourbillonFace
        , head = 0.36
        , color = Finish.steel
        , evidence = Inferred
        , source = "the maker's tourbillon bridge is only seen removed; shape chosen"
      }
    ]


trainPieces : List Piece
trainPieces =
    let
        cage =
            disc Layout.tourbillonAxis 5.35 0 3 4
    in
    [ trainPiece "train-winding"
        "Winding and setting bridge"
        Plan.trainWindingOutline
        Plan.trainWindingScrews
        [ cage

        -- the setting wheel at the stem and the contrate teeth of the crown wheel turn in sinks
        , disc (at "setting_corner") 1.25 0 3.28 4
        , disc (at "crown_wheel") 1.2 0.8 3 3.66

        -- the stem's pinions
        , AlongX Layout.stemZ (disc ( 0, 0 ) 0.8 0 13.7 18)
        ]
    , trainPiece "train-centre" "Train bridge" Plan.trainTrainOutline Plan.trainTrainScrews [ cage ]
    , trainPiece "train-chrono"
        "Chronograph lever bridge"
        Plan.trainChronoOutline
        Plan.trainChronoScrews
        [ cage

        -- the strike barrel's spring lies in a sink
        , disc Layout.strikeBarrelAxis 2.45 0 mainspringFloor 4
        , hammerSlot1
        , hammerSlot4
        ]
    ]
        |> List.map (\p -> { p | holes = holesFrom backPieces p ++ clearances p [ "barrel_back", "sidereal-arbor-2-back", "sidereal-arbor-3-back" ] })


frontPieces : List Piece
frontPieces =
    let
        centre =
            frontPiece "front-centre" "Repeater rack bridge" Plan.frontCentreOutline Plan.frontCentreScrews
    in
    [ frontPiece "front-barrel" "Barrel bridge" Plan.frontBarrelOutline Plan.frontBarrelScrews

    -- the module's coupling turns in a sink round the centre
    , { centre | cuts = [ disc ( 0, 0 ) 1.05 0 couplingFloor 9 ] }
    , frontPiece "front-strike" "Repeater bridge" Plan.frontStrikeOutline Plan.frontStrikeScrews
    ]
        |> List.map (\p -> { p | holes = studHoles frontFace.from p })


pieces : List Piece
pieces =
    backPieces ++ trainPieces ++ frontPieces


mainPlate : Piece
mainPlate =
    let
        p =
            trainPiece "main" "Main plate" (Gear.circle ( 0, 0 ) 17.95 144) [] []

        -- open round the tourbillon, but for the bar that bears the cage
        ( cx, cy ) =
            Layout.tourbillonAxis

        opening from to =
            prism 4.9
                5.8
                (List.map (\i -> Gear.pointAt Layout.tourbillonAxis 4.4 (degrees (from + (to - from) * toFloat i / 24))) (List.range 0 24))
    in
    { p
        | level = 20
        , color = Finish.perlage
        , face = mainFace
        , source = "main plate; openings for the barrel, the tourbillon, the back hammers and the gong"
        , cuts =
            [ disc Layout.barrelAxis 6.55 0 4.9 5.8
            , opening 8 172
            , opening 188 352
            , disc (at "intermediate_front") 1.05 0 4.9 intermediateFloor
            , hammerSlot1
            , prism 4.9 5.8 Plan.gongNotch
            ]
        , holes =
            holesFrom (trainPieces ++ frontPieces) p
                ++ clearances p [ "centre_front", "strike_shaft_front", "strike_hammer_4_back" ]
                ++ List.map (\c -> ( clampScrew c, 0.22 )) clampAngles
                ++ studHoles mainFace.to p
    }


mainspringFloor : Float
mainspringFloor =
    3.31


intermediateFloor : Float
intermediateFloor =
    5.56


couplingFloor : Float
couplingFloor =
    7.95


hammerSlot1 : Solid
hammerSlot1 =
    prism 3 5.8 Plan.hammerSlot1


hammerSlot4 : Solid
hammerSlot4 =
    prism 3 4 Plan.hammerSlot4


prism : Float -> Float -> List Point -> Solid
prism from to outline =
    Prism { outline = outline, holes = [], zMin = from, height = to - from }


disc : Point -> Float -> Float -> Float -> Float -> Solid
disc centre radius bore from to =
    Gear.disc { at = centre, z = from, height = to - from, radius = radius, bore = bore }


{-| The holes in `p` for the screws of the pieces that stand on it.
-}
holesFrom : List Piece -> Piece -> List ( Point, Float )
holesFrom above p =
    List.concatMap Kit.screwHoles above
        |> List.filter (\( point, _ ) -> Kit.inside point p.outline)


{-| The holes for the studs pressed into the face of `p` at depth `face`.
-}
studHoles : Float -> Piece -> List ( Point, Float )
studHoles face p =
    studs
        |> List.filter (\s -> s.base == face && Kit.inside s.at p.outline)
        |> List.map (\s -> ( s.at, s.radius ))


{-| Holes where an arbor borne elsewhere crosses `p`.
-}
clearances : Piece -> List String -> List ( Point, Float )
clearances p ids =
    declared
        |> List.filter (\q -> List.member q.id ids && Kit.inside ( q.x, q.y ) p.outline)
        |> List.map (\q -> ( ( q.x, q.y ), q.radius + 0.22 ))



-- Pivots


declared : List Pivot
declared =
    counterArborBack :: Base.Chrono.pivots ++ Base.Strike.pivots ++ Base.Stars.pivots ++ Base.Tourbillon.pivots ++ Base.Going.pivots


{-| The minute-counter arbor runs on through its cock to carry a disc, so no module declares this bearing.
-}
counterArborBack : Pivot
counterArborBack =
    { id = "counter_arbor_back"
    , x = Tuple.first Layout.counterAxis
    , y = Tuple.second Layout.counterAxis
    , z = 1.43
    , side = -1
    , radius = 0.5
    , jewel = True
    }


{-| Arbors that reach their bearing in the plate itself or run on past it: jewelled or bored there, not capped.
-}
through : List String
through =
    [ "chrono-split-tube-back", "barrel_back", "barrel_front", "setting_corner", "strike_hammer_3_back", "tourbillon-cock-screw-1", "tourbillon-cock-screw-2" ]


at : String -> Point
at id =
    declared
        |> List.filter (\p -> p.id == id)
        |> List.head
        |> Maybe.map (\p -> ( p.x, p.y ))
        |> Maybe.withDefault ( 0, 0 )


{-| Arbor ends that no plate or boss can reach past the repeater's own levers and springs.
-}
blocked : List String
blocked =
    [ "strike_hammer_1_back"
    , "strike_hammer_1_front"
    , "strike_hammer_2_back"
    , "strike_hammer_2_front"
    , "strike_hammer_3_front"
    , "strike_hammer_4_back"
    , "strike_return_spring_3_back"
    , "strike_return_spring_3_front"
    ]


{-| Fixed studs of the repeater that are one with the spring or pin they hold: held from the back only.
-}
ownPin : Pivot -> Bool
ownPin p =
    String.endsWith "_front" p.id
        && List.any (\start -> String.startsWith start p.id) [ "strike_spring_", "strike_return_spring_", "strike_selector_pin_" ]


{-| A stud of this module through a bored lever or rack, from a face of a plate (`base`) to `end`.
-}
type alias Stud =
    { name : String, at : Point, radius : Float, base : Float, end : Float }


studs : List Stud
studs =
    let
        stud id name base end =
            declared
                |> List.filter (\p -> p.id == "strike_" ++ id ++ "_back")
                |> List.map (\p -> { name = name, at = ( p.x, p.y ), radius = p.radius, base = base, end = end })

        up id name end =
            stud id name mainFace.to end

        down id name end =
            stud id name frontFace.from end
    in
    List.concat
        [ up "isolation" "isolation lever" 6.27
        , up "lever" "release lever" frontFace.from
        , up "quarter_rack" "quarter rack" frontFace.from
        , down "minute_rack" "minute rack" 6.97
        , down "latch" "latch" 7.14
        , down "all_or_nothing" "all-or-nothing piece" 7.14
        , up "cam" "cam" 7.29
        , up "bell_crank" "bell crank" frontFace.from
        , down "flange" "flange" 7.46
        ]


studId : Stud -> String
studId s =
    "plate-stud-" ++ String.replace " " "-" s.name


studParts : List Part
studParts =
    List.map
        (\s ->
            let
                -- pressed into its plate
                ( from, to ) =
                    if s.end > s.base then
                        ( s.base - 0.3, s.end )

                    else
                        ( s.end, s.base + 0.3 )
            in
            { id = studId s
            , name = "Stud of the " ++ s.name
            , group = "Base.Plates"
            , solid = disc s.at s.radius 0 from to
            , color = Finish.steel
            , level =
                if s.base == mainFace.to then
                    19

                else
                    1
            , evidence = Inferred
            , source = "stud for a declared pivot"
            }
        )
        studs


{-| The piece of the layer at a pivot's depth that lies over it.
-}
bearer : Pivot -> Maybe Piece
bearer pivot =
    let
        layer =
            if pivot.z <= 2.5 then
                backPieces

            else if pivot.z < 4.4 then
                trainPieces

            else if pivot.z <= 5.75 || pivot.side < 0 then
                [ mainPlate ]

            else
                frontPieces
    in
    layer
        |> List.filter (\p -> Kit.inside ( pivot.x, pivot.y ) p.outline)
        |> List.head


studded : Pivot -> Bool
studded pivot =
    List.any (\s -> s.at == ( pivot.x, pivot.y ) && String.startsWith "strike_" pivot.id) studs


borne : List Pivot
borne =
    List.filter (\p -> not (List.member p.id blocked || ownPin p || studded p)) declared


{-| Which piece bears each pivot that a plate or boss carries.
-}
bearings : List ( Pivot, String )
bearings =
    List.filterMap (\pivot -> Maybe.map (\p -> ( pivot, p.id )) (bearer pivot)) borne


{-| The pivots of a piece and how it bears them. The main plate's holes need its own pivots, so this works
from the outlines alone.
-}
carried : Piece -> List ( Pivot, Bearing )
carried p =
    borne
        |> List.filter (\pivot -> Maybe.map .id (bearer pivot) == Just p.id)
        |> List.map (\pivot -> ( pivot, bearing p.face pivot ))


bearing : Span -> Pivot -> Bearing
bearing face pivot =
    let
        slack =
            if pivot.jewel then
                0.04

            else
                0.001
    in
    if not (List.member pivot.id through) && (pivot.z < face.from - slack || pivot.z > face.to + slack) then
        Boss

    else if pivot.id == "strike_shaft_back" then
        Inside { face | to = mainspringFloor }

    else if pivot.id == "intermediate_front" then
        Inside { face | from = intermediateFloor }

    else if pivot.id == "centre_front" then
        Inside { face | to = couplingFloor }

    else
        Inside face



-- The case clamps, and the jewel of the pictures


clampAngles : List Float
clampAngles =
    [ 40, 130, 225, 330 ]


clampScrew : Float -> Point
clampScrew angle =
    Gear.pointAt ( 0, 0 ) 16.8 (degrees angle)


{-| From the back of the main plate out to the bore of the case middle, radius 18.1.
-}
clampParts : List Part
clampParts =
    let
        part i id name solid =
            { id = "plate-clamp-" ++ id ++ "-" ++ String.fromInt (i + 1), name = name ++ " " ++ String.fromInt (i + 1), group = "Base.Plates", solid = solid, color = Finish.steel, level = 19, evidence = Inferred, source = "case clamp; the photographs show screw posts on the case middle" }

        one i angle =
            let
                polar radius off =
                    Gear.pointAt ( 0, 0 ) radius (degrees (angle + off))
            in
            [ part i
                "bar"
                "Case clamp"
                (Gear.plate
                    { outline = [ polar 16.2 -2.4, polar 18.1 -2, polar 18.1 2, polar 16.2 2.4 ]
                    , holes = []
                    , bores = [ ( clampScrew angle, 0.22 ) ]
                    , z = 4.7
                    , height = mainFace.from - 4.7
                    }
                )
            , part i "screw" "Case clamp screw" (Gear.screw { at = clampScrew angle, z = 4.7, side = -1, head = 0.45, shank = 0.22, length = 0.72, slot = degrees angle })
            ]
    in
    List.concat (List.indexedMap one clampAngles)


photoJewelAt : Point
photoJewelAt =
    ( -11.8, 0.37 )


photoJewelRadius : Float
photoJewelRadius =
    0.8


{-| The large jewel of the repeater bridge. The strike shaft of this model ends in the train bridge below it.
-}
photoJewel : Part
photoJewel =
    { id = "plate-jewel-204"
    , name = "Large jewel of the \"204 jewels\" bridge"
    , group = "Base.Plates"
    , solid = Gear.jewel { at = photoJewelAt, z = backFace.from, height = backFace.to - backFace.from, radius = photoJewelRadius, bore = 0.25, side = -1 }
    , color = Finish.ruby
    , level = 9
    , evidence = Photo
    , source = "jewel seen in the press pictures (jewel17); no arbor of this model reaches it"
    }
