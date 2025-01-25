import tables
import sugar
import sequtils
import ./postgresssy
import ./cheaporm
import strformat
import pretty
proc groupBy*[A,B,C](a : openArray[A],
                    b : proc(a : A) : B,
                    c : proc(a : A) : C) : Table[B, seq[C]] =
  for x in a:
    let bOfX = b(x)
    let cOfX = c(x)
    if bOfX notin result:
      result[bOfX] = @[cOfX]
    else:
      result[bOfX].add(cOfX)
