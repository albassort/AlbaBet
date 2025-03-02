import std/parseutils
import sequtils
import strutils
import times
import std/options
import std/uri
import tables
import strscans
import std/typetraits
import ../btc/src/NimBTC
import db_connector/db_postgres
export options
import json
type Unix* = distinct uint64

proc parsePostgresTime*(a : string) : DateTime =
  let str =
    if not a.contains("."):
      a & ".0"
    else:
      a
  var year, month, day, hour, minute, second, microsecond: int
  var identifier: string
  if scanf(str, "$i-$i-$i $i:$i:$i.$i", year, month, day, hour, minute, second, microsecond):
    return  dateTime(
                  year = year, month = Month(month), monthday = day,
                  second = second, hour = hour, minute = minute,
                  nanosecond = microsecond, zone = utc() )
  else:
    raise new CatchableError

proc toUnix*(a : DateTime) : Unix =
  result = Unix a.toTime().toUnix()

proc assignFromString[T](a : string, b : var T) {.gcsafe.}  =
  let boolConverstionTable = {"f" : false, "t" : true}.toTable()

  when b is string:
    if a.len != 0:
      b = a
  when b is int or b is int64 or b is int32 or b is int16 or b is int8:
    if a!= "":
      b = parseInt(a)
    else:
      b = 0
  when b is uint or b is uint8 or b is uint16 or b is uint32 or b is uint64:
    if a != "":
      b = parseUInt(a)
    else:
      b = 0
  when b is DateTime:
    b = parsePostgresTime(a)
  when b is Time:
    let date = parsePostgresTime(a)
    b = date.toTime()
  when b is Unix:
    let date = parsePostgresTime(a)
    b = toUnix date
  when b is bool:
    if a in boolConverstionTable:
      b = boolConverstionTable[a]
    else:
      b = parseBool(a)
  when b is float:
    b = parseFloat(a)
  when b is seq:
    let indices = a[1 .. ^2].split(",")
    b = newSeq[typeof(indices[0])](indices.len)
    for x in 0 .. indices.high:
      #TODO: MAKE THIS MORE SAFE! 
      when typeof(indices[0]) is string:
        if indices[x].contains(" "):
          try:
            let new = indices[x][1 .. ^2]
            assignFromString(new, b[x])
          except:
            assignFromString(indices[x], b[x])
        else:
          assignFromString(indices[x], b[x])
      else:
        assignFromString(indices[x], b[x])
  when b is Option:
    if a.high == -1:
      b = none[b.T]()
    else:
      let newVariable = new b.T
      var dereference = newVariable[]
      assignFromString(a, dereference)
      b = some(dereference)
  when b is JsonNode:
    b = parseJson(a)
proc convertRow*[T](row: Row) : Option[T] {.gcsafe.}  =
 # echo row
  try:
    var generic = new result.T
    var i = 0
    for x,y in fieldPairs(generic[]):
     # echo (x, row[i], $typeof(y))
     # echo ("before->", row[i], x, y)
      assignFromString(row[i], y)
      i+=1
    doAssert(i == row.len)
    return some(generic[])
  except:
    echo row
  
    echo getCurrentException()[]
    return none(T)

iterator fastRowsTyped*[T](db: DbConn,
                        query: SqlQuery,
                        args: varargs[string, `$`]) : Option[T] =

  for row in db.fastRows(query, args):
    yield convertRow[T](row)

iterator fastRowsTyped*[T](db: DbConn,
                        query: SqlPrepared) : Option[T]  {.gcsafe.} =

  for row in db.fastRows(query):
    yield convertRow[T](row)

proc getRowTyped*[T](db: DbConn,
                        query: SqlQuery,
                        args: varargs[string, `$`]) : Option[T] {.gcsafe.}  =

  return convertRow[T] db.getRow(query, args)

proc convertUriQueryToTable*(a : Uri) : Table[string, string] =
  let decode = decodeQuery(a.query).toSeq()
  for keyval in decode:
    let key = keyval[0]
    let val = keyval[1]
    if not key.isEmptyOrWhitespace():
   #   echo (key,val)
      result[key.toUpper()] = val
 # echo result

proc convertQueryToObject*[T](a : Table[string, string]) : T =
  for x,y in fieldPairs[T](result):
    when  y is Option:
      let up = x.toUpper()
      if up in a:
        try:
          let newy = new y.T
          if a[up].len == 0:
            y = none(y.T)
          else:
            assignFromString(a[up], newy[])
            y = some(newy[])
        except CatchableError:
          y = none(y.T)
      else:
        y = none(y.T)
    else:
      {.error: "This function only handles option[T]".}

# iterator getAllRowedMultiTyped*[T: seq[typedesc]](db : DbConn, query : SqlQuery, args: varargs[string, `$`]) : T=
#   var splitPoses = newSeq[int](T.len-1)
#   var paramLengthsInit = false
#   var count = 0
#   for row in db.fastRows(query, args):
#     if not paramLengthsInit:
#       for x in 0 .. row.high:
#         if row[x] == "->":
#           echo splitPoses
#           echo  ("COUNT", count)
#           splitPoses[count] = x-1
#           count+=1
#       paramLengthsInit = true
#     var prev = 0
#     for x in 0 .. T.tuplelen-2:
#       let pos = splitPoses[x]
#       let split = row[prev .. pos]
#       echo convertRow[T[x]](split)

#       prev = pos

#     echo convertRow[T[^1]](row[prev+2 .. ^1 ])
