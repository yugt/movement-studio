module Model exposing (Evidence(..), Mesh, Part, Pivot, Pose, Press, State, Strike, Wheel, compose, lift, rest, shift, still, turn)

{-| The types every module shares. See docs/DESIGN.md.
-}

import Cad.Solid exposing (Solid)


type Evidence
    = Official
    | Photo
    | Patent
    | Inferred


{-| `group` is the owning module, `source` a key of CREDITS.md or a short reason, `level` the exploded level
(0 at the back of the watch, rising to the front).
-}
type alias Part =
    { id : String
    , name : String
    , group : String
    , solid : Solid
    , color : Int
    , level : Int
    , evidence : Evidence
    , source : String
    }


{-| A planar rigid motion: turn about the origin, then move. Composition is associative.
-}
type alias Pose =
    { angle : Float, x : Float, y : Float, z : Float }


{-| An arbor end that a plate or bridge must carry. `side` is -1 for the back end, 1 for the front end.
-}
type alias Pivot =
    { id : String, x : Float, y : Float, z : Float, side : Int, radius : Float, jewel : Bool }


type alias Wheel =
    { id : String, arbor : String, x : Float, y : Float, teeth : Int, module_ : Float, z : Float, height : Float }


{-| Two wheel ids that turn each other.
-}
type alias Mesh =
    ( String, String )


{-| `seconds` counts from the start of the strike.
-}
type alias Strike =
    { seconds : Float, hours : Int, quarters : Int, minutes : Int, full : Bool }


{-| A control being worked: `button` is "start", "split" or "wind" (the crown), `seconds` since it was pushed.
`released` is the time the split hand was held at when this push let it go, from which it flies back.
-}
type alias Press =
    { button : String, seconds : Float, released : Maybe Float }


{-| `running` is seconds the balance has run. `civil` is civil time of the reference city in days since
2000-01-01 00:00 (winter time all year). `chrono` and `split` are elapsed seconds; `split` is held when `Just`.
`zone` is the second time zone in hours from the reference. `reserve` runs from 0 to 1. `crown` is 0 in, 1 out.
-}
type alias State =
    { running : Float
    , civil : Float
    , chrono : Float
    , chronoOn : Bool
    , split : Maybe Float
    , zone : Float
    , reserve : Float
    , crown : Int
    , strike : Maybe Strike
    , hoursOnly : Bool
    , press : Maybe Press
    }


{-| The pose in which the parts are modelled: 2025-08-29 10:10 with the second zone on London, as in the press
pictures.
-}
rest : State
rest =
    { running = 0
    , civil = 9372 + 10 / 24 + 10 / 1440
    , chrono = 0
    , chronoOn = False
    , split = Nothing
    , zone = -1
    , reserve = 1
    , crown = 0
    , strike = Nothing
    , hoursOnly = False
    , press = Nothing
    }


still : Pose
still =
    Pose 0 0 0 0


{-| Turn by an angle in radians about an axis parallel to z through (x, y).
-}
turn : ( Float, Float ) -> Float -> Pose
turn ( x, y ) a =
    { angle = a, x = x - x * cos a + y * sin a, y = y - x * sin a - y * cos a, z = 0 }


shift : Float -> Float -> Pose
shift x y =
    Pose 0 x y 0


lift : Float -> Pose
lift z =
    Pose 0 0 0 z


{-| `compose outer inner` does `inner` first.
-}
compose : Pose -> Pose -> Pose
compose b a =
    { angle = a.angle + b.angle
    , x = b.x + a.x * cos b.angle - a.y * sin b.angle
    , y = b.y + a.x * sin b.angle + a.y * cos b.angle
    , z = a.z + b.z
    }
