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
import sequtils
import sugar
import times
import ../lib/[postgresssy,cryptography,cheaporm, groupby]
import ../btc/src/NimBTC
import zstd/compress
import db_connector/db_postgres
import ../apiimpl
import pretty
import os
import sets
import brotli
import uuid4
import std/nativesockets
import nimPGP
import nimcrypto
import random
import taskman
import ../discord/discordapi
randomize()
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
  DepositRequest = object
    depositMethod : WithdrawalMethod
    amount : uint
  DepositResponse = object
    case withdrawalMethod: WithdrawalMethod
      of BTC:
        #TODO: INCLUDE EXPIRE TIME
        address : string
        amountBTC : float
        gems : uint
  UserDepositEventPublic = object
    timeStarted* : Unix
    receivingAddress* : string
    coinType* : string
    depositAmount* : float
    resultGems* : uint64
    finished* : bool
    expired* : bool
    TimeEnded* : Option[Unix]
  WithdrawalEventRequest = object
    name : string
    amount : uint
    stratagy : GroupingStratagy
  LoginRequest = object
    password : string
    username : string
    email : string
    adminAuthCode : Option[string]
  UserWithdrawalEventResponse = object
    time : Unix
    isComplete : bool
    isActive : bool
    totalGems : int
    groupingStratagy : string
    targetName : string
    timeCompleted : Option[DateTime]
  UserDataResponse = object
    userId : string
    displayName : string
    username : string
    accountCreationTime* : Unix
    email : string
    idVerified : bool
    gems: uint64
    withdrawaltargets : Table[string, WithdrawaltargetsPublic]
    withdrawalEvents : seq[UserWithdrawalEventPublic]
    depositEvents : seq[UserDepositEventPublic]
  AllocateBetRequest = object
    amount : uint
    choiceIndex : uint
    matchIndex : uint
  GenericResponse[T] = object
    code : T
  BetResponse = object
    totalOnBet : uint
    totalUserBet : uint
    totalLeft : uint
    totalRight : uint
    returnRate : float
    percentageLeft : float

    indexToGems : Table[uint, uint]
  KeepAlivePacketType = enum
    NewConnection, SendMessageToPath, SendMessageToUser, SendMessageToAll, SendMessageToToken
  KeepAlivePacket = object
    message : string
    case packetType: KeepAlivePacketType
      of NewConnection:
        request : ptr Request
      of SendMessageToPath:
        path : string
      of SendMessageToUser:
        userRowId : int
      of SendMessageToAll:
        loggedIn : bool
      of SendMessageToToken:
        token : string
  CompressionOptions = enum
    None, ZSTD, BR
  UserWithdrawalEventPublic* = object
    withdrawalTargetName* : string
    time* : Unix
    isComplete* : bool
    totalGems* : int
    groupingStratagy* : string
    timeCompleted* : Option[Unix]
  WithdrawalTargetsPublic* = object
    withdrawalType : string
    TimeAdded : Unix
    cryptoAddress  : Option[string]
    name : string
    IsActive : bool

var keepAliveChannel : Channel[KeepAlivePacket]
keepAliveChannel.open()



proc respondPreflight() : TableRef[string, string] =
  result = newTable({
      "Access-Control-Allow-Origin" : "*",
      "Access-Control-Allow-Methods": "POST, GET",
      "Access-Control-Allow-Headers": "Authorization, Content-Type"
  })

proc procNameAux*(name:cstring): string =
  let temp=($name).rsplit('_', 2)
    #CHECKME: IMPROVE; the magic '4' chosen to be enough for most cases
    # EG: bar_baz_9c8JPzPvtM9azO6OB23bjc3Q_3
  if temp.len>=3 and temp[2].len < 4:
    ($name).rsplit('_', 2)[0]
  else:
    # EG: foo_9c8JPzPvtM9azO6OB23bjc3Q
    ($name).rsplit('_', 1)[0]

template procName*: string =
  var name2: cstring
  {.emit: "`name2` = __func__;".}
  procNameAux(name2)


proc createHexStr(a : openArray[byte]) : string =
  for x in 0 .. a.high:
    result.add toHex(a[x])

template ApiJsonRequest[T](a : Request, b : ApiData, body : var T, verifiedUser : var User) =
  body =
    try:
      (parseJson a.body).to(T)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  let user = checkBarrer(a,b)
  if user.isNone():
    return
  verifiedUser = user.get()

template logException[T](a : Request, b : ApiData, params : T,  bodyName = "", bodyExec : untyped) =
  try:
    bodyExec
  except:
    echo (a.path, toJson params, bodyName, procName())

proc makeJsonHeaders(a : Request, compressionMethod : var CompressionOptions) : TableRef[string, string] =
  result = newTable({"Content-Type" : "application/json", "Access-Control-Allow-Origin" : "*"})


  if "Accept-Encoding" notin a.headers:
    compressionMethod = None
    return
  else:
    let options = a.headers["Accept-Encoding"].split(", ").toHashSet()
    if "zstd" in options:
      compressionMethod = ZSTD
    elif "br" in options:
      compressionMethod = BR

    result["Content-Encoding"] =
      case compressionMethod:
        of ZSTD:
          "zstd"
        of BR:
          "br"
        of None:
          return

template respondJson[T](a : Request, b : ApiData, successful : bool, params : T) =
  let response = makeResponse(successful, params)
  var compressionMethod : CompressionOptions
  var headers = makeJsonheaders(a, compressionMethod)
  let compressedResponse =
    case compressionMethod
      of ZSTD:
        let compressed = compress(response, level=22)
        let compressedString = newString(compressed.len)
        copyMem(addr compressedString[0], addr compressed[0], compressed.len)
        compressedString
      of BR:
        compressBrotli(response)
      of None:
        response

  headers["content-length"] = $(compressedResponse.len)
  a.respond(200, compressedResponse, headers)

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

proc `%`(a : Unix) : JsonNode =
  newJInt(int(a))

proc dumpHook(s : var string; v : DateTime) =
  s = $(v.toTime().toUnix())

proc parseIntFromParams(key : string, default : int, params : Table[string, string]) : int =
  let keyCaps = key.capitalizeAscii()
  result =
    if key notin params:
      default
    else:
      try:
        parseInt(params[keyCaps])
      except:
        default

proc parseUintFromParams(key : string, default : uint, params : Table[string, string]) : uint =
  let keyCaps = key.toUpperAscii()

  echo (keyCaps,params)
  result =
    if keyCaps notin params:
      default
    else:
      try:
        parseUint(params[keyCaps])
      except CatchableError as e:
        echo e[]
        default

proc checkBarrer(a : Request, b : ApiData, close = true) : Option[User] =
  if "Authorization" notin a.headers:
    if close:
      a.respond(400, "No Auth Token")
    return none[User]()

  let token = a.headers["Authorization"]
  let split = token.split("Bearer ")
  if split.len != 2:
    if close:
      a.respond(400, "No Bearer.")
    return none[User]()

  let jwtToken = split[1]
  let parsedJwt =
    try:
      toJWT(jwtToken)
    except Exception as e:
      echo jwtToken
      echo e[]
      if close:
        a.respond(400, "Failed to parse JWT.")
      return none[User]()

  if not verify(parsedJwt, getJWSKey(), HS256):
    if close:
      a.respond(400, "Invalid signature on JWT. Malitious Intent?")
    return none[User]()

  let row = b.db.getRow(sql"select UserRowId from private.TokenIssued where token = ? and UTC() between TimeIssued and TimeExpires and IsRevoked = false", jwtToken)
  if row[0] == "":
    if close:
      a.respond(418, "Invalid Bearer", respondPreflight())
    return none[User]()
  let user = getUserByRowid(b.db, parseInt row[0])

  if user.isNone():
    if row[0] == "":
      if close:
        a.respond(400, "User Not Found/Inactive. Your Bearer should be revoked, but it is not. Make a Ticket.")
      return none[User]()

  return user


proc validateParams(a : JsonNode, b : varargs[string])  : bool =
  for x in b:
    if not a.hasKey(x):
      return false
  return true

proc copyToSubset[A;B](src : A, dst : var B) =
  for name1, field1  in src.fieldPairs:
    for name2, field2 in dst.fieldPairs:
      when name1 == name2:
        when field2 is Unix:
          field2 = toUnix field1
        when field2 is Option[Unix] and field1 is Option[DateTime]:
          if field1.isSome():
            field2 = some(toUnix field1.get())
          else:
            field2 = none[Unix]()
        when field2 isnot Option[Unix] and field2 isnot Unix and field2 isnot Option[DateTime]:
          field2 = field1

#API ENDPOINTS START HERE

proc generateAdminLoginCode(a : Request, b : ApiData) =
  var code: array[32, byte]
  discard randomBytes(code)


  let hexStr = createHexStr(code)
  echo hexStr.len
  b.db.exec(sql"INSERT INTO private.AdminLoginCode(Code) VALUES(?)", hexStr)
  var response : GenericResponse[string]
  response.code = hexStr

  respondJson(a,b, true, response)
  return

proc login(a : Request, b : ApiData) =
  let body =
    try:
      (parseJson a.body).to(LoginRequest)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!", respondPreflight())
      return

  var successful = false
  var user : User
  var codeRowId = 0
  block validateLogin:

    let isValid = validateLogin(b.db, body.username, body.email, body.password)
    if isValid.isOk():
      user = isValid.get()

    if isValid.isErr():
      successful = false
      break validateLogin

    if not user.isAdminProtected:
      successful = true
      break validateLogin

    if isValid.get().isAdminProtected and body.adminAuthCode.isNone():
      successful = false
      break validateLogin

    # we logged in right, and we are admin protected and we have an authcode
    echo body
    let signedAuth = body.adminAuthCode.get()
    let codes = b.db.getAllRows(sql" SELECT rowid, code  FROM private.AdminLoginCode  WHERE IsUsed = false AND (TimeIssued + (ExpireTimeSeconds * INTERVAL '1 second')) > UTC()")
    echo "2"
    for code in codes:
      echo code
      echo user.pgpPubKey.get()
      let verify =
        try:
          verifySignature(PublicKey(user.pgpPubKey.get()), signedAuth)
        except Exception as e:
          echo e[]
          continue
      if verify.isValid and verify.body == code[1]:
        successful = true
        echo "UPDATING"
        b.db.exec(sql"update private.AdminLoginCode set IsUsed = true where Code = ?", code[1])
        codeRowId = parseInt code[0]
        break

  if not successful:
    let encryptedPassword = encryptPassword(body.password, getAesKey())
    let attempt = insertPasswordAttempt(b.db, a.address, body.username, encryptedPassword.passwordCipher, encryptedPassword.ivCipher, body.email, a.headers)
    if attempt.isNone:
      echo "!"
    a.respond(401, "", respondPreflight())
    return

  let time = now().utc
  #

  let loginTimes =  b.db.getRow(sql"select * from meta.Login")

  let expireLength =
    if user.isAdminProtected:
      parseInt loginTimes[1]
    else:
      parseInt loginTimes[0]

  let durationValid = initDuration(seconds = expireLength)
  let endTime = time+durationValid


  let jwtObject = %* {
    "displayName" : user.displayName,
    "userName" : user.username,

    "timeIssued" : toUnix toTime(time),
    "expiresBy" : toUnix toTime(endTime),
    "duration" : expireLength
  }

  let token = signJsonObject(jwtObject)

  discard logJWT(b.db, user.userRowId, token, time, endTime, expireLength, jwtObject)

  let response = {
      "token" : token
  }

  b.db.exec(sql"insert into private.UserLoginEvent(UserRowId, IpAddress, RequestHeader, LoginTokenRowId) Values(?,?,?, ?) ",
    user.userRowId, a.address, toJson(a.headers), codeRowId
  )

  respondJson(a,b, true, response)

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

    return

  login(a,b)

proc createWithdrawalTarget(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : NewWithdrawalTarget
  ApiJsonRequest[NewWithdrawalTarget](a, b, body, verifiedUser)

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
        a.respond(400, "Invalid BTC Address 4!", respondPreflight())
        return

      let name = b.db.getRow(sql"select * from private.WithdrawalTargets where userRowId = ? and (name = ? or CryptoAddress = ?) and IsActive = true limit 1", verifiedUser.userRowId, body.name, body.address)
      # print name
      if name[0].len != 0:
        a.respond(400, "Name/Address already taken by other target!", respondPreflight())
        return

      let newWithdrawalTarget = addCryptoWithdrawalTarget(b.db, verifiedUser.userRowId, $(body.withdrawalMethod), body.address, body.name)

      a.respond(200, "", respondPreflight())
      return


proc createDepositEvent(a : Request, b : ApiData) =
  #TODO: Randomly this just doesn't work and idk why.'
  var verifiedUser : User
  var body : DepositRequest
  ApiJsonRequest[DepositRequest](a, b, body, verifiedUser)

  if 200 > body.amount:
    a.respond(400, "Deposit amount must be at least 200 gems!",  respondPreflight())
    return
  let deposit = createDepositInteraction(b.cryptoClients, b.db, body.depositMethod, verifiedUser, body.amount)
  let responseObject = new DepositResponse
  responseObject[].address = deposit.address
  responseObject[].amountBTC = deposit.amount
  responseObject[].gems = body.amount

  respondJson(a,b, true, responseObject[])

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

proc getDepositEvents(user : User ,b : ApiData) : seq[UserDepositEventPublic] =

  let totalEvents = fastRowsTyped[UserDepositEvent](b.db, sql"""
        select * from private.UserDepositEvent where userRowId = ?""", user.userRowId).toSeq().map(x=>x.get())
  var publicEvents = newSeq[UserDepositEventPublic](totalEvents.len)
  for x in 0 .. totalEvents.high:
    let newObj = new UserDepositEventPublic
    copyToSubset(totalEvents[x], newObj[])
    publicEvents[x] = newObj[]
  return publicEvents

proc createWithdrawalEvent(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : WithdrawalEventRequest
  ApiJsonRequest[WithdrawalEventRequest](a, b, body, verifiedUser)

  if 200 > body.amount:
    a.respond(400, "Withdrawal amount must be at least 200 gems!")
    return

  if body.name.len > 64 or 3 > body.name.len:
    a.respond(400, "Invalid name length!",  respondPreflight())

  let target = b.db.getRow(sql"""select rowId from private.WithdrawalTargets where userRowId = ? and Name = ? and IsActive = true""",
    verifiedUser.userRowid, body.name
  )[0]

  if target.len == 0:
    a.respond(400, "No withdrawal target found!",  respondPreflight())
    return
  let request = createWithdrawalInteraction(b.db, verifiedUser.userRowId, parseInt target, body.amount, body.stratagy )
  if request.isErr():
    a.respond(400, $request.error(),  respondPreflight())
    return

  let validRequest = request.get()
  var result = new UserWithdrawalEventResponse

  result[].targetName = body.name
  result[].time = toUnix validRequest.time
  result[].isComplete = validRequest.isComplete
  result[].isActive = validRequest.isActive
  result[].groupingStratagy = validRequest.groupingStratagy
  result[].timeCompleted =  validRequest.timeCompleted

  respondJson(a,b, true, result[])

proc getUserData(a : Request, b : ApiData) =
  let user = checkBarrer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()

  let gems = parseUint b.db.getRow(sqL"select gems from private.userData where rowId = ?", verifiedUser.userRowId)[0]

  let withdrawalTargets = fastRowstyped[WithdrawalTargets](b.db, sql"select * from private.WithdrawalTargets where UserRowId = ? order by TimeAdded asc", verifiedUser.userRowId).toSeq().map(x=>x.get())
  var publicWithdrawalTargets =  initTable[string, WithdrawalTargetsPublic]()
  for x in 0 .. withdrawaltargets.high:
    let target =  withdrawaltargets[x]
    if not target.isActive:
      continue

    let public = new WithdrawalTargetsPublic
    copyToSubset(target, public[])
    publicWithdrawalTargets[public.name] = public[]

  let withdrawalEvents = fastRowstyped[UserWithdrawalEvent](b.db, sql"select * from private.UserWithdrawalEvent where UserRowId = ? order by Time asc", verifiedUser.userRowId).toSeq().map(x=>x.get())
  var publicEvents : seq[UserWithdrawalEventPublic]
  publicEvents.setLen(withdrawalEvents.len)
  for x in 0 .. withdrawalEvents.high:
    let event = withdrawalEvents[x]
    let public = new UserWithdrawalEventPublic
    copyToSubset(event, public[])
    let target = withdrawalTargets.filter(x=>x.rowId == event.withdrawalTarget)
    public[].withdrawalTargetName = target[0].name
    publicEvents[x] = public[]
    # print publicEvents

  let depositEvents = getDepositEvents(verifiedUser, b)
  var response = new UserDataResponse
  response[].withdrawalTargets = publicWithdrawalTargets
  response[].withdrawalEvents = publicEvents
  response[].depositEvents = depositEvents
  response[].userId = verifiedUser.userId
  response[].displayName = verifiedUser.displayName
  response[].username = verifiedUser.username
  response[].accountCreationTime = toUnix verifiedUser.accountCreationTime
  response[].email = verifiedUser.email
  response[].idVerified = verifiedUser.idVerified
  response[].gems = gems

  # print toJson response

  var message = KeepAlivePacket(packetType : SendMessageToUser)
  message.packetType = SendMessageToUser
  message.userRowId = verifiedUser.userRowId
  message.message = "Someone just requested your data!"
  keepAliveChannel.send(message)

  respondJson(a,b, true, response[])

proc makeBet(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : AllocateBetRequest
  ApiJsonRequest[AllocateBetRequest](a, b, body, verifiedUser)

  let betResult = allocateBet(b.db, verifiedUser.userRowId, int body.matchIndex, int body.choiceIndex, body.amount)

  if betResult.isErr():
    var response : GenericResponse[string]
    response.code = $betResult.error()
    respondJson(a,b, false, response)
    return

  let gemsByChoiceIndex = b.db.getAllRows(sql"select choiceIndex, sum(GemsBet) from bets.pots where matchid = ? group by choiceindex", body.matchIndex)

  let numberOfOptions = parseUint b.db.getRow(sql"select NumberOfOptions from bets.Match where rowId = ?",
      body.matchIndex)[0]

  let userBet = parseUint b.db.getRow(sql"select sum(GemsBet) from bets.Pots where MatchId = ? and UserRowId = ?",
      body.matchIndex, verifiedUser.userRowId)[0];

  var optionsToBet = initTable[uint, uint]()

  var totalOnBet : uint
  for x in gemsByChoiceIndex:
    let choice = parseUint x[0]
    let gems = parseUint x[1]
    totalOnBet+=gems
    optionsToBet[choice] = gems

  for x in 1 .. numberOfOptions:
    if x notin optionsToBet:
      optionsToBet[x] = 0

  let totalLeft = optionsToBet[body.choiceIndex]
  let totalRight =  totalOnBet-totalLeft
  let percentOfUserSide =  (int(userBet) / int totalLeft )*100
  let returnRate =  (int(userBet) / int(totalOnBet) )
  var betResponse : BetResponse

  betResponse.returnRate = returnRate
  betResponse.totalOnBet = userBet
  betResponse.totalLeft = totalLeft
  betResponse.totalRight = totalRight
  betResponse.percentageLeft = percentOfUserSide
  betResponse.indexToGems = optionsToBet

  respondJson(a,b, true, betResponse)


proc initOrIncl[A,B](key : A, a : B, b : var TableRef[A, HashSet[B]]) =
  if b.hasKey(key):
    b[key].incl(a)
  else:
    b[key] = toHashSet[B](@[a])

proc manageTable[A,B](value : B, b : var TableRef[A, HashSet[B]]) =
  var keysToDel : seq[A]
  for (key,val) in b.pairs:
    if value in val:
      b[key].excl(value)
      if b[key].len == 0:
        keysToDel.add(key)
  for key in keysToDel:
    b.del(key)

proc removeUUIDFromCache(
      uuid : Uuid,
      paths: var TableRef[string, HashSet[Uuid]],
      userIds : var TableRef[int, HashSet[Uuid]],
      tokens : var TableRef[string, HashSet[Uuid]]
) =
  manageTable(uuid, paths)
  manageTable(uuid, userIds)
  manageTable(uuid, tokens)

proc purgeClosedUUIDs(
  requests : var TableRef[Uuid, Request],
  paths: var TableRef[string, HashSet[Uuid]],
  userIds : var TableRef[int, HashSet[Uuid]],
  tokens : var TableRef[string, HashSet[Uuid]]) : int =
  var deadUuids : seq[Uuid]
  for (key, val) in requests.pairs:
    if val.socket.getFd() == osInvalidSocket:
      echo "DEAD"
      deadUuids.add(key)
    else:
      echo "NOT DEAD"
      result+=1
  for uuid in deadUuids:
    removeUUIDFromCache(uuid, paths, userIds, tokens)

proc manageKeepAliveConnections()  {.gcsafe, thread.}=
  var sleepInterval = 5
  var numOfConnections = 0
  var openConnections = newTable[Uuid, Request]()
  var tokenToRequest = newTable[string, HashSet[Uuid]]()
  var userIdToRequest = newTable[int, HashSet[Uuid]]()
  var endPointToRequest = newTable[string, HashSet[Uuid]]()
  let b = init()
  while true:
    let request = keepAliveChannel.tryRecv()
    if not request.dataAvailable:
      sleep sleepInterval*4
      continue
    var requests = @[request.msg]
    let messages = keepAliveChannel.peek
    if messages != 0:
      for x in 1 .. messages:
        let recv = keepAliveChannel.tryRecv()
        if recv.dataAvailable:
          requests.add(recv.msg)

    echo "NUM OF MESSAGES: " & $messages

    numOfConnections = purgeClosedUUIDs(openConnections, tokenToRequest, userIdToRequest, endPointToRequest)
    for msg in requests:
      echo msg
      case msg.packetType
        of NewConnection:
          echo "HERE"
          # We need to move the FD between threads for capacity reasons.
          # We send it as a shared bloc, then free it.

          var newUuid = uuid4()

          openConnections[newUUid] = deepCopy(msg.request[])
          let req = openConnections[newUUid]
          freeShared(msg.request)
          req.sendEventSourceMessage("world!")
          let path = processPath(req.path.path)
          let user = checkBarrer(req,b, false)
          initOrIncl(path, newUuid, endPointToRequest)
          if user.isSome():
            let token = req.headers["Authorization"].split("Bearer ")[1]
            let userRowId = user.get().userRowId
            initOrIncl(userRowId, newUuid, userIdToRequest)
            initOrIncl(token, newUuid, tokenToRequest)

          numOfConnections+=1
        of SendMessageToUser:
          if msg.userRowId in userIdToRequest:
            let connectedClients = userIdToRequest[msg.userRowId]
            for connection in connectedClients:
              sendEventSourceMessage(openConnections[connection], msg.message)
        of SendMessageToAll:
          echo "HERE2~!"
          echo "Num of Connections: " & $openConnections.keys.toSeq().len
          var brokenUUids : seq[Uuid]
          for (uuid, request) in openConnections.pairs:
            try:

              sendEventSourceMessage(request, msg.message)
            except Exception as e:

              removeUUIDFromCache(uuid,  endPointToRequest, userIdToRequest, tokenToRequest)
              brokenUUids.add(uuid)
              echo e[]
              continue
            echo "END"

          for uuid in brokenUUids:
            openConnections.del(uuid)
        else:
          discard
    echo "3"
    sleep 5
    echo numOfConnections

proc meow() =
  var old = 0
  while true:
    let new = rand(0 .. 100)+old
    let obj = %* {
      "old" : old ,
      "new" : new
    }
    old = new
    let packet = KeepAlivePacket(message: toJson obj, packetType: SendMEssageToAll)
    echo obj
    keepAliveChannel.send(packet)
    sleep 1000

proc scheduledTasks() =
  let b = init()

  let tasks = newScheduler()
  tasks.every(cron(x/5, x, x, x, x)) do ():
    let rows = fastRowsTyped[UserDepositEvent](b.db, sql"""
      select * from private.UserDepositEvent where finished = false
    """).toSeq().map(x=>x.get())

    if rows.len == 0:
      return

    let t1 = now().utc()
    var results : seq[(int, QBetExceptions)]
    var good : HashSet[int]
    var totalGems : uint64 = 0
    var totalAwarded : uint64 = 0
    var totalPending : uint64 = 0
    var totalExpired : uint64 = 0

    var totalRequests = rows.len
    var failedCount = 0
    var succeededCount = 0
    var errors : Table[string, seq[int]]
    for row in rows:
      totalGems += row.resultGems
      let judge = validateDeposits(b.cryptoClients.btc, b.db, row)
      if judge.isOk():
          succeededCount+=1
          totalAwarded += row.resultGems
          good.incl(row.rowId)
      else:
        let error = judge.error()
        results.add((row.rowid, error))
        failedCount+=1
        totalPending += row.resultGems
        if error == DepositTimeOut:
          totalExpired+=1

    errors = results.groupBy(x=> $x[1], x=> x[0])

    let over = now().utc().toTime()

    let jsonData = %* {
      "bad" : bad,
    "good" : good.toSeq(),
      "totalGems" : totalGems,
      "totalWarded" : totalAwarded,
      "totalPending" : totalPending,
      "totalExpired" : totalExpired,
      "totalRequests" : totalRequests,
      "failedCount" : failedCount,
      "succeededCount" : succeededCount
    }

    insertProfile(b.db, "Judge Deposits Job", t1, true, true, ("", uint64 0), over, jsonData)

  tasks.every(cron(0, x/1, x, x, x)) do ():

    let databaseDump = "pg_dump -d qbet -U new_user | openssl enc -aes-256-cbc -pass pass:test -pbkdf2 -in /dev/stdin -out file.enc"
  tasks.start()


var t : Thread[void]
var t2 : Thread[void]
createThread(t, manageKeepAliveConnections)
createThread(t2, meow)

var paths : Table[string, proc(a: Request, b: ApiData){.gcsafe.}]
paths["/"] = doThing
paths["login"] = login
paths["register"] = register
paths["createwithdrawaltarget"] = createWithdrawalTarget
paths["deposit"] = createDepositEvent
paths["withdrawal"] = createWithdrawalEvent
paths["userinfo"] = getUserData
paths["bet"] = makeBet
paths["getadmincode"] = generateAdminLoginCode
#
# let signingKey = newSubkey({ForSigning})
# let transportKey = newSubkey({ForTransport, ForStorageEncryption})
# let certUnencrypted = newCert(@[signingKey, transportKey])
# echo certUnencrypted
# var signedMessage = signMessage(certUnencrypted.private, "hello")
# echo signedMessage
# echo verifySignature(certUnencrypted.public, signedMessage)

var eventSourcePaths : HashSet[string]
eventSourcePaths.incl("events")
let eventSourceHeaders = newTable {
  "Content-Type": "text/event-stream",
  "Connection" : "Keep-Alive",
  "Access-Control-Allow-Origin" : "*",
  "Access-Control-Allow-Methods": "GET",
}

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
      req.respond(200, "", respondpreflight())
      continue
    let path = processPath(req.path.path)
    if path in eventSourcePaths:
      if "Accept" notin req.headers or "Connection" notin req.headers:
        #Wrong content
        echo "2"
        req.respond(406, "", eventSourceHeaders)
        continue
      let accept = req.headers["Accept"]
      let connection = req.headers["Connection"]
      if accept != "text/event-stream" or connection != "keep-alive":
        echo "1"
        req.respond(406, "")
        continue
      var message = new KeepAlivePacket

      req.respond(200, "body: hello", eventSourceHeaders, false)

      message[].packetType = NewConnection
      var requestShared = createShared(Request, sizeof(Request))
      requestShared[] = req
      message[].request = requestShared
      keepAliveChannel.send(message[])
    else:
      dispatch(req, handler)
