-- Kind 1 arithmetic engine: reads "a op b" from stdin, prints the result or ERR.
module Main (main) where

import Data.Char (isDigit)

finite :: Double -> Bool
finite x = not (isNaN x) && not (isInfinite x)

-- Validate, pad ".5" and "5.", then let the standard reader do the conversion.
parseNumber :: String -> Maybe Double
parseNumber text =
  let (neg, body) = if take 1 text `elem` ["+", "-"] then (take 1 text == "-", drop 1 text) else (False, text)
      digits = length (filter isDigit body)
      dots = length (filter (== '.') body)
  in if digits == 0 || dots > 1 || digits + dots /= length body then Nothing
     else
       let left = if head body == '.' then "0" else ""
           right = if last body == '.' then "0" else ""
           parsed = reads (left ++ body ++ right) :: [(Double, String)]
           value = case parsed of
                     [(v, "")] -> if neg then negate v else v
                     _ -> 0 / 0
       in if finite value then Just value else Nothing

applyOp :: Double -> String -> Double -> Maybe Double
applyOp a op b = case op of
  "+" -> Just (a + b)
  "-" -> Just (a - b)
  "*" -> Just (a * b)
  "/" -> if b == 0 then Nothing else Just (a / b)
  "^" -> if a < 0 && snd (properFraction b :: (Integer, Double)) /= 0
           then Nothing
           else Just (a ** b)
  _ -> Nothing

calc :: String -> String -> String -> Maybe Double
calc sa op sb = do
  a <- parseNumber sa
  b <- parseNumber sb
  r <- applyOp a op b
  if finite r then Just r else Nothing

main :: IO ()
main = do
  tokens <- words <$> getContents
  case tokens of
    [sa, op, sb] -> putStrLn (maybe "ERR" show (calc sa op sb))
    _ -> putStrLn "ERR"
