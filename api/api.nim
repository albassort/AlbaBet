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
import strformat
import std/base64
import ../lib/postgresssy
import ../lib/cryptography
import zstd/compress
import db_connector/db_postgres
import ../apiimpl
import ../btc/src/NimBTC

type
  ApiData = object
    db : DbConn
    cryptoClients : CryptoClients
  Response[T] = object
    successful : bool
    body : T
  PersonalInfo = object
    zip : int
    address : string
    state : string
    city : string
    firstName : string
    lastName : string
  RegisterRequest = object
    username : string
    displayName : string
    password : string
    email : string
    personalInfo : Option[PersonalInfo]
  NewWithdrawalTarget = object
    name : string
    case withdrawalMethod: WithdrawalMethod
      of BTC:
        address : string
  DepositEvent = object
    depositMethod : WithdrawalMethod
    amount : uint
  DepositResponse = object
    case withdrawalMethod: WithdrawalMethod
      of BTC:
        #TODO: INCLUDE EXPIRE TIME
        address : string
        amountBTC : float
        gems : uint

proc makeResponse[T](successful : bool, a : T) : string =
  var responseObject = new Response[T]
  responseObject[].successful = successful
  responseObject[].body = a
  return toJson responseObject[]

proc init() : ApiData =
  result.db = makeNewDbConn()
  result.cryptoClients.btc = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")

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
  result = newTable({"Content-Type" : "application/json",

    "content-length" : $length,

    "Access-Control-Allow-Origin" : "*"})

proc respondPreflight() : TableRef[string, string] =
  result = newTable({
      "Access-Control-Allow-Origin" : "*",
      "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
      "Access-Control-Allow-Headers": "Authorization, Content-Type"

  })




proc login(a : Request, b : ApiData) =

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


proc register(a : Request, b : ApiData) =
  let body =
    try:
      (parseJson a.body).to(RegisterRequest)
    except CatchableError as e:
      echo e[]
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  var signUpResult = signUp(b.db, body.username, body.displayname, body.password, body.email)
  if signupResult.isErr():
    let err = signUpResult.error()
    a.respond(400, &"Failed to register ({$signUpResult})")
    return

  login(a,b)

proc createWithdrawalTarget(a : Request, b : ApiData) =
  let user = checkBarrer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()
  let body =
    try:
      (parseJson a.body).to(NewWithdrawalTarget)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return
  case body.withdrawalMethod:
    of BTC:
      let length = body.address.len
      if not (length > 25 and 50 >= length):
        a.respond(400, "Invalid BTC Address! 1 ")
        return
      let start = body.address[0 .. 1]
      if start[0] != '1' and start[0] != '3' and start != "bc":
        a.respond(400, "Invalid BTC Address! 2 ")
        return

      let addressValidate = validateAddress(b.cryptoClients.btc, body.address)
      if not addressValidate.hasResult:
        a.respond(400, "Invalid BTC Address! 3")
        return
        #do debug thing
      let valid = addressValidate.resultObject["isvalid"].getBool()
      if not valid:
        a.respond(400, "Invalid BTC Address 4!")
        return

      let name = b.db.getRow(sql"select * from private.WithdrawalTargets where name = ? or CryptoAddress = ? limit 1", body.name, body.address)[0]
      if name.len != 0:
        a.respond(400, "Name/Address already taken by other target!")
        return

      let newWithdrawalTarget = addCryptoWithdrawalTarget(b.db, verifiedUser.userRowId, $(body.withdrawalMethod), body.address)

      a.respond(200, "YAY!")
      return


proc createDepositEvent(a : Request, b : ApiData) =
  #TODO: Randomly this just doesn't work and idk why.'
  echo a.body
  echo a.headers
  let body =
    try:
      (parseJson a.body).to(DepositEvent)
    except CatchableError as e:
      echo e[]
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  let user = checkBarrer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()

  echo "before"
  let deposit = createDepositInteraction(b.cryptoClients, b.db, body.depositMethod, verifiedUser, body.amount)
  #[#
    let qr = newQR(deposit.address)
    let presented = qr.printSvg("#1d2021","#98971a",100,100)
    var compressed = compress(presented, level=22).encode()
    responseObject[].qrCode = compressed
  #]#
  let responseObject = new DepositResponse

  responseObject[].address = deposit.address
  responseObject[].amountBTC = deposit.amount
  responseObject[].gems = body.amount
  echo deposit
  echo "kill"
  let response = makeResponse(true, responseObject[])
  echo "kill2"
  let headers = respondJson(response.len)
  echo "kill3"
  a.respond(200, response, headers)
  echo "kil4"
  return
#proc createDepositRequest(a : Request, b : ApiData) =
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
paths["login"] = login
paths["register"] = register
paths["createWithdrawalTarget"] = createWithdrawalTarget
paths["deposit"] = createDepositEvent


#[
let test = (%*{
  "name" : "LOLE",
  "withdrawalMethod": "BTC",
  "address" : "123"
}).to(NewWithdrawalTarget)
]#

let handler = initHandler[ApiData](init, paths, 12, onUncaughtException)
let socket = newSocket()
socket.setSockOpt(OptReusePort, true)
socket.bindAddr(Port(7070))
socket.listen()
while true:
  var request = getRequest(socket)
  #Checks for invalid requests.
  if request.isNone():
    echo "No!"
    continue
  else:
    let req = request.get()
    if req.verb == HttpOptions:
      req.respond(200, "", respondPreflight())
      continue
    dispatch(req, handler)
