import json
import strutils
import tables
const UUIDLengths = {
  0 : 8, 1 : 4, 2 : 4, 3 : 4, 4 : 12
}.toTable()

type
  UUID* = distinct string

proc toUUID*(a : string) : UUID =
  let split = (string(a)).split("-")
  doAssert(split.len == 5)
  for x in 0 .. split.high:
    doAssert(split[x].len == UUIDLengths[x])
  #TODO: add hex check? Might be to computationally intensive
  return UUID(a)

proc `$`*(a : UUID) : string =
  string(a)
proc `%`*(a : UUID) : JsonNode =
  % string(a)

type 
  NotString = concept x
    x isnot string
    $(x) 
    $(x)
  
proc `%`*[B](a : Table[NotString, B]) : JsonNode =
  var inter : Table[string, B] 
  for key,val in a.pairs:
    inter[$key] = val
  result = %* inter
    
