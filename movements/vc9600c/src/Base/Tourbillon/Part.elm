module Base.Tourbillon.Part exposing (inferred, photo)

import Cad.Solid exposing (Solid)
import Model exposing (Evidence(..), Part)


{-| `level` rises from the back of the watch.
-}
make : Evidence -> String -> String -> String -> Int -> Int -> Solid -> Part
make evidence source id name color level solid =
    { id = "tourbillon-" ++ id, name = name, group = "Tourbillon", solid = solid, color = color, level = level, evidence = evidence, source = source }


{-| Seen on the removed tourbillon in the press photographs WW25-11 and -14.
-}
photo : String -> String -> Int -> Int -> Solid -> Part
photo =
    make Photo "press photo of the removed tourbillon"


inferred : String -> String -> Int -> Int -> Solid -> Part
inferred =
    make Inferred "inferred from the train and the room left"
