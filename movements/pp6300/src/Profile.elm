module Profile exposing (jewels, modelledJewels, name, rate)


name : String
name =
    "Patek Philippe 6300"


jewels : Int
jewels =
    108


rate : Int
rate =
    25200


{-| The official count is not all modelled: only the bearings, stones and
rollers that the mechanism built here needs.
-}
modelledJewels : Int
modelledJewels =
    34
