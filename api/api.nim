import albaHttpServer
import httpclient
import tables
import net
import strutils
import options
import jsony
import json
import results
import times
import jwt

import ../lib/postgresssy
import ../lib/cryptography

import db_connector/db_postgres
import ../apiimpl

type ApiData = object
  db : DbConn

type Response[T] = object
  successful : bool
  body : T

proc makeResponse[T](successful : bool, a : T) : string =
  var responseObject = new Response[T]
  responseObject[].successful = successful
  responseObject[].body = a
  return toJson responseObject[]

proc init() : ApiData =
  result.db = makeNewDbConn()

proc onUncaughtException(a : Request, b : ApiData) =
  a.respond(500, "")



proc checkBarrer(a : Request, b : ApiData) : Option[User] =
  if "Authorization" notin a.headers:
    a.respond(400, "No Auth Token")
    return none[User]()

  let token = a.headers["Authorization"]
  let split = token.split("Bearer ")
  if split.len != 2:
    a.respond(400, "No Bearer.")
    return none[User]()

  let jwtToken = split[1]
  let parsedJwt =
    try:
      toJWT(jwtToken)
    except:
      a.respond(400, "Failed to parse JWT.")
      return none[User]()

  if not verify(parsedJwt, getJWSKey(), HS256):
    a.respond(400, "Invalid signature on JWT. Malitious Intent?")

    return none[User]()

  let row = b.db.getRow(sql"select UserRowId from private.TokenIssued where token = ? and UTC() between TimeIssued and TimeExpires and IsRevoked = false", jwtToken)
  if row[0] == "":
    a.respond(400, "Invalid Bearer")
    return none[User]()
  let user = getUserByRowid(b.db, parseInt row[0])

  if user.isNone():
    if row[0] == "":
      a.respond(400, "User Not Found/Inactive. Your Bearer should be revoked, but it is not. Make a Ticket.")
      return none[User]()

  return user


proc validateParams(a : JsonNode, b : varargs[string])  : bool =
  for x in b:
    if not a.hasKey(x):
      return false
  return true


proc respondJson(length : int) : TableRef[string, string] =
  result = newTable({"Content-Type" : "application/json", "content-length" : $length})


proc Login(a : Request, b : ApiData) =

  let body = parseJson a.body
  let params = validateParams(body, "username", "password", "email")
  if not params:
    a.respond(400, "")
    return

  let userName = body["username"].getStr()
  let password = body["password"].getStr()
  let email = body["email"].getStr()

  let isValid = validateLogin(b.db, userName, email, password)
  if isValid.isErr():
    let encryptedPassword = encryptPassword(password, getAesKey())
    let attempt = insertPasswordAttempt(b.db, a.address, username, encryptedPassword.passwordCipher, encryptedPassword.ivCipher, email, a.headers)
    if attempt.isNone:
      echo "!"
    a.respond(401, "")
    return

  let time = now().utc
  let expireLength = parseInt b.db.getRow(sql"select * from meta.Login")[0]
  let durationValid = initDuration(seconds = expireLength)
  let endTime = time+durationValid
  let user = isValid.get()

  let jwtObject = %* {
    "displayName" : user.displayName,
    "userName" : user.username,

    "timeIssued" : toUnix toTime(time),
    "expiresBy" : toUnix toTime(endTime),
    "duration" : expireLength
  }

  let token = signJsonObject(jwtObject)

  discard logJWT(b.db, user.userRowId, token, time, endTime, expireLength, jwtObject)
  let response = makeResponse(true, {
      "token" : token
  })
  let headers = respondJson(response.len)
  a.respond(200, response, headers)

  b.db.exec(sql"insert into private.UserLoginEvent(UserRowId, IpAddress, RequestHeader) Values(?,?,?) ",
    user.userRowId, a.address, toJson(a.headers)
  )


proc doThing(a : Request, b : ApiData) =
  try:
    let user = checkBarrer(a,b)
    if user.isNone():
      echo "No auth!"
      return
    a.respond(200, "AUTH!")
  except CatchableError as e:
    echo e[]

var paths : Table[string, proc(a: Request, b: ApiData){.gcsafe.}]
paths["/"] = doThing
paths["login"] = Login
let handler = initHandler[ApiData](init, paths, 12, onUncaughtException)

let socket = newSocket()
socket.setSockOpt(OptReusePort, true)
socket.bindAddr(Port(7069))
socket.listen()
while true:
  var request = getRequest(socket)
  #Checks for invalid requests.
  if request.isNone():
    continue
  else:
    let req = request.get()
    echo req.path
    dispatch(req, handler)
