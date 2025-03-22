import ./apihelper
import std/uri
import math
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
import std/nativesockets
import nimPGP
import nimcrypto
import random
import taskman
import db_connector/db_sqlite
import ../discord/discordapi
import ../lib/btccode
import std/monotimes
import checksums/sha1
import ../puppeteer/puppeteerWrapper
import ../puppeteer/parsers
import ../lib/pupppeteerScraping
randomize()
type
  ApiData = object
    db : db_postgres.DbConn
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
    preBet : Option[PreBet]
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
    timeEnded* : Option[Unix]
  UserInboxNotification* = object
    time : Unix 
    header : string
    messageId : int
  WithdrawalEventRequest = object
    name : string
    amount : uint
    strategy : GroupingStrategy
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
    groupingStrategy : string
    targetName : string
    timeCompleted : Option[DateTime]
  InfluencerData = object
    code : string
    time : Unix
    sum : float64
    matchId : string
    choiceIndex : int

  PromoCodes = object 
    time : Unix
    code : string
    commission : float
    isActive : bool
    numOfUsers : int
  UserDataResponse = object
    userId : string
    displayName : string
    username : string
    accountCreationTime* : Unix
    email : string
    idVerified : bool
    gems: float64
    withdrawaltargets : Table[string, WithdrawaltargetsPublic]
    withdrawalEvents : seq[UserWithdrawalEventPublic]
    depositEvents : seq[UserDepositEventPublic]
    bets : seq[Pots]
    matchOutcomes : Table[string, (float, string,string, int)]
    gemChangeOverTime : seq[Option[GemChangeEvent]]
    isInfluencer : bool
    influnecerData : seq[InfluencerData]
    promoCodeData : seq[Option[PromoCodes]]
    roles : seq[string]
    unreadMessages : seq[UserInboxNotification]
  GemChangeEvent = object
    time : Unix
    isDeposit : bool
    isPot : bool
    isMatchWin : bool
    isWithdrawal : bool
    currentGems : float
  UserBetPositions = object
    betComplete : bool = false
    totalBet : uint64 = 0
    totalWon : uint64 = 0
  AllocateBetRequest = object
    anonymous : bool
    amount : uint
    choiceIndex : uint
    matchId : UUID
  GenericResponse[T] = object
    code : T
  BetResponse = object
    totalOnBet : float
    totalUserBet : float
    totalLeft : float
    totalRight : uint
    returnRate : float
    percentageLeft : float

    indexToGems : Table[string, uint]
  KeepAlivePacketType = enum
    NewConnection, Query
  KeepAlivePacket = object
    #if drop connection, don't send message
    dropConnection : bool = false
    message : string
    case packetType: KeepAlivePacketType
      of NewConnection:
        request : ptr Request
      of Query:
        path : string = "-1"
        userRowId : int = -1
        loggedIn : Option[bool] = none[bool]()
        token : string = "-1"
        ipAddress = "-1"
        matchesKeys : Option[JsonNode]
        sql : Option[SqlQuery]
  CompressionOptions = enum
    None = "", ZSTD = "zstd", BR = "br"
  UserWithdrawalEventPublic* = object
    withdrawalTargetName* : string
    time* : Unix
    isComplete* : bool
    totalGems* : int
    groupingStrategy* : string
    timeCompleted* : Option[Unix]
  WithdrawalTargetsPublic* = object
    withdrawalType : string
    TimeAdded : Unix
    cryptoAddress  : Option[string]
    name : string
    IsActive : bool
  IdVerificationSubmission = object
    imageFront : string
    imageBack : string
  BetUpdateTypes = enum
   FullDump = 0, IndividualBet = 1, LocalState = 2
  Bet = object
    gemsBet : float
    name : string = "ANONYMOUS"
    choiceIndex : int
    betId : int
    pinnedBet : bool = false
    pinnedLength : int = 60
    timeBet : uint
    newBetter : bool
    isInfluencer : bool
    influencerLinks : JsonNode
  BetUpdate = object
    matchId : string
    bet : Bet
  PendingIds = object
    pending : seq[IdVerificationPictures]
    users : Table[string, User]
    loginEvents : Table[string, seq[UserLoginEvent]]
  BetState = object
    largestBets : seq[Bet]
    latestBets : seq[Bet]
    pinnedBets : seq[Bet]
    uniqueBetters : seq[int]
    gems : seq[float]
    timeToOpen : Unix
    timeToClose : Unix
    betDecided : bool
    winner : int = -1
    commissionPercentage : float
  InquiryRequest = object
    subject : string
    category : string
    body : string
    email : string
  SearchRequest = object 
    players : Option[seq[string]]
    events : Option[seq[string]]
    games : Option[seq[string]]
  #the one that actually goes out

  BetPush = object
    case pushType : BetUpdateTypes
      of FullDump:
        bets : Table[string, BetState]
      of LocalState:
        localBet : BetState
      of IndividualBet:
        bet : Bet
        newBetter : bool

var keepAliveChannel : Channel[KeepAlivePacket]
keepAliveChannel.open()

const runtimeSchema = sql(staticRead("./runtimeSchema.sql"))
let runtimeDb = createShared(db_sqlite.DbConn, sizeof(db_sqlite.DbConn))
runtimeDb[] = db_sqlite.open(":memory:", "", "", "")
runtimeDb[].exec(runtimeSchema)

proc displayOrAnon(name : string, anon : bool) : string =
  result =
    if anon:
      "ANONYMOUS"
    else:
      name

proc getBearer(a : Request) : Option[string] =
  if "Authorization" notin a.headers:
    return none[string]()
  else:
    let token = a.headers["Authorization"]
    let split = token.split("Bearer ")
    if split.len != 2:
      return none[string]()
    else:
      return some(split[1])

proc getLastAccessed(a : Request, cacheRowId : var int) : Option[int] =
  let bearer = getBearer(a)
  let path = processPath(a.path.path)
  echo "=="
  echo runtimeDb[].getAllRows(sql"select * from CacheControl")
  echo "=="
  let query =
    if bearer.isNone():
      runtimeDb[].getRow(sql"""
      select
          rowid,
          coalesce(sum(LastProvided), 0)
      from
          CacheControl
      where
          Ip = ?
          and Endpoint = ?

        limit
          1;
      """, a.address, path)
    else:
      runtimeDb[].getRow(sql"""
      select
          rowid,
          coalesce(sum(LastProvided), 0)
      from
          CacheControl
      where
          Token = ?
      limit
          1;
    """, bearer.get())
  if query[0] == "":
    cacheRowId = -1
  else:
    cacheRowId = parseInt(query[0])

  let integer = parseInt query[1]
  if integer == 0:
    return none[int]()
  return some(integer)

proc rejectEventSource(req : Request) : bool =
  if "Accept" notin req.headers or "Connection" notin req.headers:
    return true
  let accept = req.headers["Accept"]
  let connection = req.headers["Connection"]
  if accept != "text/event-stream" or connection != "keep-alive":
    return true


var message = new KeepAlivePacket
proc setLastAccessed(a: Request, cacheRowId : int) =
  let bearer = getBearer(a)
  let path = processPath(a.path.path)
  if cacheRowId != -1:

    echo "PATH 1 = " & $cacheRowId
    runtimeDb[].exec(
      sql"""
          update CacheControl set LastProvided = strftime('%s', CURRENT_TIMESTAMP) where
          rowid = ?
      """, cacheRowId)
  else:
    if bearer.isNone():
      runtimeDb[].exec(sql"""insert into
      CacheControl(EndPoint, Ip, LastProvided) values(
          ?,?,
          strftime('%s', CURRENT_TIMESTAMP)
      );
      """, path, a.address)
    else:
      echo "PATH 3"
      runtimeDb[].exec(sql"""insert into
        CacheControl(EndPoint, Token, Ip, LastProvided) values(
            ?,?,?,
            strftime('%s', CURRENT_TIMESTAMP)
        );
        """, path, bearer.get(), a.address)

proc shouldBeCached(a : Request, expirationTime : int) : bool =
  #if it should be rejected, it returns true
  #TODO get bearer here and then provide it as a function so it isn't acquired multiple times'
  var rowId = 0
  let time = getLastAccessed(a, rowid)
  if time.isNone():
    setLastAccessed(a, rowid)
    return false
  else:
    let currentTime = nowUtc()
    let lastAccessed = time.get()
    let timeSince = currentTime - lastAccessed
    if expirationTime >= timeSince:
      return true
    else:
      setLastAccessed(a, rowid)
      return false

proc respondPreflight(a : Request) : TableRef[string, string] =
  let origin =
    if "Origin" notin a.headers:
      "*"
    else:
      a.headers["Origin"]
  result = newTable({
      "Access-Control-Allow-Credentials" : "true",
      "Access-Control-Allow-Origin" : origin,
      "Access-Control-Allow-Methods": "POST, GET",
      "Access-Control-Allow-Headers": "Authorization, Content-Type"
  })

proc createHexStr(a : openArray[byte]) : string =
  for x in 0 .. a.high:
    result.add toHex(a[x])

template ApiJsonRequest[T](a : Request, b : ApiData, body : var T, verifiedUser : var User) =
  body =
    try:
      (parseJson a.body).to(T)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!", respondPreflight(a))
      return

  let user = checkBearer(a,b)
  if user.isNone():
    return
  verifiedUser = user.get()



template logException[T](a : Request, b : ApiData, params : T,  bodyName = "", bodyExec : untyped) =
  try:
    bodyExec
  except:
    echo (a.path, toJson params, bodyName, procName())

proc getCompresionMethod(a : Request) : CompressionOptions =
  if "Accept-Encoding" notin a.headers:
    result = None
    return
  else:
    let options = a.headers["Accept-Encoding"].split(", ").toHashSet()
    if "zstd" in options:
      result = ZSTD
    elif "br" in options:
      result = BR
    else:
      result = None

proc makeJsonHeaders(a : Request, compressionMethod : var CompressionOptions) : TableRef[string, string] =
  result = respondPreflight(a)
  result["Content-Type"] = "application/json"

  compressionMethod = getCompresionMethod(a)

  result["Content-Encoding"] =
      case compressionMethod:
        of ZSTD:
          "zstd"
        of BR:
          "br"
        of None:
          return

proc compressData(a : CompressionOptions, body : string) : string =
  result =  
    case a:  
      of ZSTD:
        let compressed = compress(body, level=22)
        let compressedString = newString(compressed.len)
        copyMem(addr compressedString[0], addr compressed[0], compressed.len)
        compressedString
      of BR:
        #TODO FIgure out why this takes so long
        compressBrotli(body)
      of None:
        body 


template respondJson[T](a : Request, b : ApiData, successful : bool, params : T, customHeaders : TableRef[string, string] = nil) =
  let t1 = getMonoTime()
  let response = makeResponse(successful, params)
  var compressionMethod : CompressionOptions
  var headers = makeJsonheaders(a, compressionMethod)
  let compressedResponse = compressData(compressionMethod, response)
  headers["content-length"] = $(compressedResponse.len)
  if customHeaders != nil:
    for (key,pair) in customHeaders.pairs:
      headers[key] = pair
  
  a.respond(200, compressedResponse, headers)

proc makeResponse[T](successful : bool, a : T) : string =
  var responseObject = new Response[T]
  responseObject[].successful = successful
  responseObject[].body = a
  return toJson responseObject[]

proc init() : ApiData =
  result.db = makeNewDbConn()
  result.cryptoClients.btc = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")

proc onUncaughtException(a : Request, b : ApiData, e : ref Exception ) {.gcsafe, nimcall.} =
  let path = processPath(a.path.path)
  let discordMessage = &"""
    Urgent Error at {path} from {a.address}:
    ```
        {$e[]}
    ```

    ```
    Request:
        {$a.headers}
    ```
        """
  let jsonObject = %* {
      "path" : path,
      "headers" : toJson(a.headers),
      "ip" : a. address
  }
  sendMessageToDiscord(discordMessage, uint64 UrgentErrors)
  insertProfile(b.db, processPath(a.path.path), now(), false, true,
    (discordMessage, uint64 UrgentErrors), fromUnix(0),  $jsonObject)
  try:
    a.respond(500, "")
  except:
    return

proc `%`(a : Unix) : JsonNode =
  newJInt(int(a))
proc `%`(a : DateTime) : JsonNode =

  newJInt(int(a.toUnix()))

proc parseIntFromParams(key : string, default : int, params : Table[string, string]) : int =
  let keyCaps = key.capitalizeAscii()
  result = parseInt(getOrDefault(params, key, $default))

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

proc checkBearer(a : Request, b : ApiData, close = true) : Option[User] =
  let tokenSome = getBearer(a)
  if tokenSome.isNone():
    if close:
      a.respond(400, "No Auth Token")
    return none[User]()

  let jwtToken = tokenSome.get()
  let parsedJwt =
    try:
      toJWT(jwtToken)
    except Exception as e:
      echo jwtToken
      echo e[]
      if close:
        a.respond(400, "Failed to parse JWT.", respondPreflight(a))
      return none[User]()

  if not verify(parsedJwt, getJWSKey(), HS256):
    if close:
      a.respond(400, "Invalid signature on JWT. Malitious Intent?", respondPreflight(a))
    return none[User]()

  let row = b.db.getRow(sql"select UserRowId from private.TokenIssued where token = ? and UTC() between TimeIssued and TimeExpires and IsRevoked = false", jwtToken)
  if row[0] == "":
    if close:
      a.respond(418, "Invalid Bearer", respondPreflight(a))
    return none[User]()
  let user = getUserByRowid(b.db, parseInt row[0])

  if user.isNone():
    if row[0] == "":
      if close:
        a.respond(400, "User Not Found/Inactive. Your Bearer should be revoked, but it is not. Make a Ticket.", respondPreflight(a))
      return none[User]()

  return user

proc isUnauthorized(a : Request, b : ApiData, thePath : string, rolesAllowed : HashSet[string], userRowId : var int) : bool =  
  let user = checkBearer(a,b)
  let path = thePath
  if user.isNone():
    sendMessageToDiscord(
      &"""
      Attempt to get unauthorized path {path} from {toJson a.address} 
      ```json
      {a.address} - {toJson a.headers}
      ```
      """, 
    uint64 SecurityUpdates)
    a.respond(405, "")
    return true 
  let verifiedUser = user.get()
  userRowId = verifiedUser.userRowId
  if verifiedUser.isAdminProtected:
    return false

  let hashSetRoles = toHashSet verifiedUser.specialRoles
  let overlap = rolesAllowed*hashSetRoles
  if overlap.len == 0:
    a.respond(405, "Not Allowed")
    sendMessageToDiscord(
      &"""
      Attempt to get unauthorized path {path} from {toJson a.address} 
      ```json
      user:
      {toJson verifiedUser}
      headers:
      {toJson a.headers}
      ```
      """, 
    uint64 SecurityUpdates) 
    return true

  return false 

proc validateParams(a : JsonNode, b : varargs[string])  : bool =
  for x in b:
    if not a.hasKey(x):
      return false
  return true

proc copyToSubset[A;B](src : A, dst : var B) =
  for name1, field1  in src.fieldPairs:
    for name2, field2 in dst.fieldPairs:
      when name1 == name2:
        when field2 is Unix and field1 is DateTime:
          field2 = toUnix field1
        when field2 is Option[Unix] and field1 is Option[DateTime]:
          if field1.isSome():
            field2 = some(toUnix field1.get())
          else:
            field2 = none[Unix]()
        when field2 isnot Option[Unix] and field2 isnot Unix:
          field2 = field1

#API ENDPOINTS START HERE

proc generateAdminLoginCode(a : Request, b : ApiData) =
  var code: array[32, byte]
  discard randomBytes(code)


  let hexStr = createHexStr(code)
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
      a.respond(400, "Missing/Incorrect paramaters!", respondPreflight(a))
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
    a.respond(401, "", respondPreflight(a))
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
  let customHeaders = {"Set-Cookie" : &"auth={token}; Path=/"}.newTable()
  respondJson(a,b, true, response, customHeaders)

proc register(a : Request, b : ApiData) =
  let body =
    try:
      (parseJson a.body).to(RegisterRequest)
    except CatchableError as e:
      echo e[]
      a.respond(400, "Missing/Incorrect paramaters!", respondPreflight(a))
      return

  var signUpResult = signUp(b.db, body.username, body.displayname, body.password, body.email)
  if signupResult.isErr():
    let err = signUpResult.error()

    a.respond(503, $err, respondPreflight(a))
    return

  login(a,b)


proc createDepositEvent(a : Request, b : ApiData) =
  #TODO: Randomly this just doesn't work and idk why.'
  var verifiedUser : User
  var body : DepositRequest
  ApiJsonRequest[DepositRequest](a, b, body, verifiedUser)

  if 200 > body.amount:
    a.respond(400, "Deposit amount must be at least 200 gems!",  respondPreflight(a))
    return
  let deposit = createDepositInteraction(b.cryptoClients, b.db, body.depositMethod, verifiedUser, body.amount, body.preBet)
  if deposit.isErr():
    a.respond(400, $deposit.error(), respondPreflight (a))
    return

  let depositValid = deposit.get()
  let responseObject = new DepositResponse
  responseObject[].address = depositValid.address
  responseObject[].amountBTC = depositValid.amount
  responseObject[].gems = body.amount

  respondJson(a,b, true, responseObject[])

#proc createDepositRequest(a : Request, b : ApiData) =

proc doThing(a : Request, b : ApiData) =
  try:
    let user = checkBearer(a,b)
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
  # print totalEvents
  #print b.db.getAllRows(sql"select * from private.UserDepositEvent where userRowId = ?", user.userRowId)

  for x in 0 .. totalEvents.high:
    let newObj = new UserDepositEventPublic
    copyToSubset(totalEvents[x], newObj[])
    publicEvents[x] = newObj[]

# print totalEvents
  return publicEvents


proc getUserDataImpl(verifiedUser : User, b : ApiData) : UserDataResponse =
  let gems = parseFloat b.db.getRow(sqL"select gems from private.userData where rowId = ?", verifiedUser.userRowId)[0]
  let withdrawalTargets = fastRowstyped[WithdrawalTargets](b.db, sql"select * from private.WithdrawalTargets where UserRowId = ? order by TimeAdded asc", verifiedUser.userRowId).toSeq().map(x=>x.get())
  var publicWithdrawalTargets = initTable[string, WithdrawalTargetsPublic]() 
  for x in 0 .. withdrawaltargets.high: 
    let target =  withdrawaltargets[x] 
    if not target.isActive: continue
    let public = new WithdrawalTargetsPublic
    copyToSubset(target, public[])
    publicWithdrawalTargets[public.name] = public[]

  let withdrawalEvents = fastRowstyped[UserWithdrawalEvent](b.db, sql"""
    select * from private.UserWithdrawalEvent where UserRowId = ? and IsActive = true order by Time asc"""
  , verifiedUser.userRowId).toSeq().map(x=>x.get())
  var publicEvents : seq[UserWithdrawalEventPublic]
  publicEvents.setLen(withdrawalEvents.len)
  for x in 0 .. withdrawalEvents.high:
    let event = withdrawalEvents[x]
    echo event
    let public = new UserWithdrawalEventPublic
    copyToSubset(event, public[])
    let target = withdrawalTargets.filter(x=>x.rowId == event.withdrawalTarget)
    public[].withdrawalTargetName = target[0].name
    publicEvents[x] = public[]
    echo publicEvents.len
 
  let allBets = fastRowsTyped[Pots](b.db, sql"""
      select * from bets.pots where userRowId = ? order by TimeCreated asc
    """, verifiedUser.userRowId).toSeq().map(x=>x.get())

  let rollingSum =  fastRowsTyped[GemChangeEvent](b.db, sql"""
        SELECT   time,
                depositrowid IS not NULL,
                potrowid IS NOT NULL,
                matchwinningrowid IS NOT NULL,
                withdrawalrowid IS NOT NULL,
                sum(gems) OVER(ORDER BY rowid) AS rolling
        FROM     private.usergembalancechange
        WHERE    userrowid = ?
        ORDER BY rowid ASC;
    """, verifiedUser.userRowId, verifiedUser.userRowId).toSeq()

  let gemsWonByMatch = b.db.getAllRows(
    sql"""
        select 
            match.matchid, sum(gemsbet),
            case 
                when iscomplete then 
                case 
                  when outcome is null then 'error'
                  when outcome = choiceindex then 'win'
                  when outcome = 0 then 'refund'
                  else 'lost'
                end
                else 'pending'
            end as output_string,
            match.title,
            choiceIndex
          from bets.pots 
        left join bets.match on pots.matchid = match.rowid 
        left join bets.matchresult on pots.matchid = matchresult.matchid
        where userrowid = 1055 group by pots.matchid, choiceindex, outcome, iscomplete, match.matchid, match.title;
     """, verifiedUser.userRowId
  ).keyval(x=> x[0], x=> (parseFloat(x[1]), x[2], x[3], parseInt(x[4])))

  let influnecerData = fastRowsTyped[InfluencerData](b.db, sql""" 
            WITH choices
                AS (SELECT code AS c
                    FROM   meta.promocodes
                    WHERE  userrowid = ?)
            SELECT pots.PromoCode,
                  pots.TimeCreated,
                  Sum((GemsBet*(Match.CommissionPercent/100))*(1-(PromoCodes.CommissionPercent/100))) OVER(ORDER BY pots.rowid),
                  match.matchid,
                  choiceindex
            FROM  bets.pots 
            join bets.match on match.rowid = pots.matchId
            join meta.promoCodes on code = pots.promocode
            where pots.PromoCode in (select c from choices)
          """, verifiedUser.userRowId).toSeq().map(x=>x.get())

  let promoCodes = fastRowsTyped[PromoCodes](b.db, sql"select PromoCodes.timeCreated, PromoCode, CommissionPercent, PromoCodes.IsActive, count(*) from private.Users join Meta.PromoCodes on Code = PromoCode  where PromoCode in (select Code from meta.PromoCodes where userRowId = 1055) group by PromoCode, TimeCreated, CommissionPercent, PromoCodes.isActive;", $verifiedUser.userrowid).toSeq()

  let pendingMessages = fastRowsTyped[UserInboxNotification](b.db, sql"select time, header, rowid from private.userinboxmessages where readnotification = false and recipient = ?", verifiedUser.userRowId).toSeq().map(x=>x.get())

  let depositEvents = getDepositEvents(verifiedUser, b)
  var response = new UserDataResponse
  response[].unreadMessages = pendingMessages
  response[].promoCodeData = promocodes
  response[].matcHOutcomes = gemsWonByMatch
  response[].gemChangeOverTime = rollingSum
  response[].bets = allBets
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
  response[].isInfluencer = verifiedUser.isInfluencer
  response[].influnecerData = influnecerData
  response[].roles = verifiedUser.specialRoles
  print response[].withdrawalEvents
  return response[]
  
proc sendUserUpdate(verifiedUser : User, b : ApiData) = 
    var userPacket = KeepAlivePacket(packetType: Query)
    let newUserInfo = getUserDataImpl(verifiedUser, b)
    userPacket.message = toJson newUserInfo
    userPacket.path = "userevents"
    userPacket.userRowId = verifiedUser.userRowId
    keepAliveChannel.send(userPacket)

proc getMessages(a : Request, b : ApiData) =
  let user = checkBearer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()

  let uri = convertUriQueryToTable a.path
  var page = parseInt uri.getOrDefault("PAGE", "0")
  let id = parseInt uri.getOrDefault("ID", "-1")
  let chain = parseBool uri.getOrDefault("CHAIN", "false")
  var results : seq[UserInboxMessages]

  if (id == -1 and page == 0 and not chain) or page != 0:
    results = fastRowsTyped[UserInboxMessages](b.db, sql"select * from private.userinboxmessages where recipient = ? order by rowid desc limit 10 offset 10*? ", verifiedUser.userRowId, page).toSeq().map(x=>x.get())
  elif chain and id != -1:
    results = fastRowsTyped[UserInboxMessages](b.db,
              sql""" 
              with recursive parents as (
                select * from private.UserInboxMessages where rowid = ? and recipient = ?
                UNION ALL
                select uim.* from private.UserInboxMessages as uim join parents on uim.rowid = parents.ParentId
              ), children as (
                select * from private.UserInboxMessages where rowid = ? and recipient = ?
                UNION ALL
                select uim.* from private.UserInboxMessages as uim join children on uim.parentId = children.rowid
              ) 
              select * from parents union select * from children order by time desc;
              """, id, verifiedUser.userRowId, id, verifiedUser.userRowId 
    ).toSeq().map(x=>x.get)
  else:
    results = fastRowsTyped[UserInboxMessages](b.db, sql"select * from private.userinboxmessages where recipient = ? and rowId = ?", verifiedUser.userRowId, id).toSeq().map(x=>x.get())

  let rowids = results.map(x=>x.rowid)

  b.db.exec(sql"BEGIN;")
  var failure = false 
  try:
    for x in rowids:
      b.db.exec(sql"update private.userinboxmessages set ReadInbox = true, TimeNotificationRead = UTC(), readnotification = true, ReadInbox = true where rowid = ?", rowids)
  except:
    b.db.exec(sql"ROLLBACK;")
    failure = true
  if not failure:
    b.db.exec(sql"commit")
  
  let total = parseInt b.db.getRow(sql"select count(*) from private.UserInboxMessages where recipient = ?", verifiedUser.userRowId)[0]

  let inquires = results.filter(x=> x.relatedinquiry.isSome).map(x=>x.relatedinquiry.get())
  let inquired = fastRowsTyped[Inquiry](b.db, sql"select * from meta.Inquiry where rowid = any (?)", dollarPostgres(inquires)).toSeq().keyval(x=> x.get().rowid, y=> y.get())
  let result = %* {
      "messages" : results,
      "totalMessages" : total,
      "pageLength" : 10,
      "page" : page,
      "inquires" : inquired
    }

  sendUserUpdate(verifiedUser, b)
  respondJson(a,b, true, result)


proc setRead(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : seq[int]
  ApiJsonRequest(a, b, body, verifiedUser)
  print body
  b.db.exec(sql"update private.userinboxmessages set ReadInbox = true, readnotification = true where rowid = any (?) and recipient = ?", dollarPostgres(body), verifiedUser.userRowId)
  a.respond(200, "", respondPreflight(a))
  sendUserUpdate(verifiedUser, b)

proc sendMessage(a : Request, b : ApiData) =
  var userId : int
  let rejected = isUnauthorized(a, b,  "sendMessage", toHashSet(@["moderator"]), userId)
  if rejected:
    return 

  let body = parseJson(a.body)
  
  let user = body["user"].getInt()
  let header = body["header"].getStr()
  let textbody = body["body"].getStr()
  let inquieryId = body["inquiry"].getInt()
  let canReply = body["canReply"].getBool()

  let verifiedUser = getRowTyped[User](b.db, sql"select * from private.users where rowid = ?", user).get()

  b.db.exec(sql"insert into private.UserInboxMessages(Recipient, Header, Body, relatedInquiry, CanReply) values (?,?,?, NULLIF(?, -1), ?)", user, header, textbody, inquieryId, canReply)
  a.respond(200, "", respondPreflight(a))

  sendUserUpdate(verifiedUser, b)

proc submitMessage(a : Request, b : ApiData) =
  let user = checkBearer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()

  let body = parseJson(a.body)
  
  let textbody = body["body"].getStr()
  let parent = body["parentId"].getInt()

  echo (verifiedUser.userRowId, parent) 

  let parentMessage = getRowTyped[UserInboxMessages](b.db, sql"select * from private.userinboxmessages where recipient = ? and rowId = ?", verifiedUser.userRowId, parent)

  if parentMessage.isNone():
    a.respond(404, "Not Found!", respondPreflight(a))
    return

  if not parentMessage.get().canReply:
    a.respond(400, "Cant Reply!", respondPreflight(a))
    return
  b.db.exec(sql"""insert into private.UserInboxMessages
  (ToAdmin, Header, Author, Body, ParentId) 
  values (true, 'User Reply', ?, ?, ?)
  """, verifiedUser.displayName, textbody, parent)

  b.db.exec(sql"UPDATE private.UserInboxMessages set CanReply = false where rowId = ?", parent)

  a.respond(200, "", respondPreflight(a))

  sendUserUpdate(verifiedUser, b)

proc createWithdrawalEvent(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : WithdrawalEventRequest
  ApiJsonRequest[WithdrawalEventRequest](a, b, body, verifiedUser)

  if 200 > body.amount:
    a.respond(400, "Must be at least 200 gems!")
    return

  let target = b.db.getRow(sql"""select rowId from private.WithdrawalTargets where userRowId = ? and Name = ? and IsActive = true""",
    verifiedUser.userRowid, body.name
  )[0]

  if target.len == 0:
    a.respond(400, "No target found!",  respondPreflight(a))
    return
  let request = createWithdrawalInteraction(b.db, verifiedUser.userRowId, parseInt target, body.amount, body.strategy )
  if request.isErr():
    a.respond(400, $request.error(),  respondPreflight(a))
    return

  let validRequest = request.get()
  var result = new UserWithdrawalEventResponse

  result[].targetName = body.name
  result[].time = toUnix validRequest.time
  result[].isComplete = validRequest.isComplete
  result[].isActive = validRequest.isActive
  result[].groupingStrategy = validRequest.groupingStrategy
  result[].timeCompleted =  validRequest.timeCompleted

  sendUserUpdate(verifiedUser, b)
  respondJson(a,b, true, result[])

proc createWithdrawalTarget(a : Request, b : ApiData) =

  var verifiedUser : User
  var body : NewWithdrawalTarget
  ApiJsonRequest[NewWithdrawalTarget](a, b, body, verifiedUser)

  case body.withdrawalMethod:
    of BTC:
      let length = body.address.len
      if not (length > 25 and 64 >= length):
        a.respond(400, "Invalid BTC Address! 1 ", respondPreflight(a))
        return

      let addressValidate = validateAddress(b.cryptoClients.btc, body.address)
      if not addressValidate.hasResult:
        a.respond(400, "Invalid BTC Address! 3", respondPreflight(a))
        return
        #do debug thing
      let valid = addressValidate.resultObject["isvalid"].getBool()
      if not valid:
        a.respond(400, "Invalid BTC Address 4!", respondPreflight(a))
        return

      let name = b.db.getRow(sql"select * from private.WithdrawalTargets where userRowId = ? and (name = ? or CryptoAddress = ?) and IsActive = true limit 1", verifiedUser.userRowId, body.name, body.address)
      # print name
      if name[0].len != 0:
        a.respond(400, "Name/Address already taken by other target!", respondPreflight(a))
        return

      let newWithdrawalTarget = addCryptoWithdrawalTarget(b.db, verifiedUser.userRowId, $(body.withdrawalMethod), body.address, body.name)

      sendUserUpdate(verifiedUser, b)
      respondJson(a,b, true, "")
      return

proc getUserData(a : Request, b : ApiData) =
  let user = checkBearer(a,b)
  if user.isNone():
    return
  let verifiedUser = user.get()

  let response =  getUserDataImpl(verifiedUser, b)

  respondJson(a,b, true, response)

proc getPendingIds(a : Request, b : ApiData) =
  var userId : int
  let rejected = isUnauthorized(a, b,  "getPendingIds", toHashSet(@["moderator"]), userId)
  if rejected:
    return 
    
  let pending = fastRowsTyped[IdVerificationPictures](b.db, sql"select * from private.IdVerificationPictures where isPending = true").toSeq().map(x=> x.get())
  let userIds = pending.map(x => x.userRowId)
  let users = fastRowsTyped[User](b.db, sql"select * from private.users where rowId = any (?) ", dollarPostgres(userIds))
                                                              .toSeq().map(x=>x.get()).keyVal(x=> $x.userRowId, y=> y)
  let loginEvents = fastRowsTyped[UserLoginEvent](b.db, sql"select * from private.UserLoginEvent where  userRowId = any (?)", dollarPostgres(userIds))
                                                              .toSeq().map(x=>x.get()).groupBy(x=> $x.userRowId, y=> y)
  let result = new PendingIds

  result[].pending = pending
  result[].users = users
  result[].loginEvents = loginEvents
  a.respond(200, toJson result, respondPreflight(a))

proc judgeIdVerification(a : Request, b : ApiData) = 
  var userId : int
  let rejected = isUnauthorized(a, b,  "judgeIdVerification", toHashSet(@["moderator"]), userId)
  if rejected:
    return  

  let body = 
    try: 
      parseJson a.body
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  let accepted = body["accepted"].getBool() 
  let rowId = body["rowId"].getInt() 
  
  b.db.exec(sql"insert into private.IdVerificationJudgements(VerifyId, IsValid, Judge) VALUES(?, ?, ?)", rowId, accepted, userId)
  b.db.exec(sql"update private.IdVerificationPictures set  IsPending = false where rowId = ?", rowId)
  if accepted:
    b.db.exec(sql"update private.users set Idverified = true where rowId = (select users.rowid from private.IdVerificationPictures as t join private.users on users.rowId = t.userRowid where t.rowId = ?)", rowId)


proc makeBet(a : Request, b : ApiData) =
  var verifiedUser : User
  var body : AllocateBetRequest
  ApiJsonRequest[AllocateBetRequest](a, b, body, verifiedUser)

  let match =
    try:
      getRowTyped[Match](b.db, sql"select * from bets.match where matchId = ?", body.matchId).get()
    except:
      a.respond(404, "", respondPreFlight(a))
      return
  let matchIndex = match.rowId
  let betResult = allocateBet(b.db, verifiedUser.userRowId, matchIndex, int body.choiceIndex, body.amount, body.anonymous)

  if betResult.isErr():
    var response : GenericResponse[string]
    response.code = $betResult.error()
    
    a.respond(400, $betResult.error(), respondPreflight(a))
    return

  let gemsByChoiceIndex = b.db.getAllRows(sql"select choiceIndex, sum(GemsBet) from bets.pots where matchid = ? group by choiceindex", matchIndex)

  let numberOfOptions = parseUint b.db.getRow(sql"select NumberOfOptions from bets.Match where rowId = ?",
      matchIndex)[0]

  let userData = b.db.getRow(sql"select sum(GemsBet), Count(GemsBet) from bets.Pots where MatchId = ? and UserRowId = ?",
      matchIndex, verifiedUser.userRowId);

  let userBet = parseFloat userData[0]
  let count = parseUint userData[1]
  var optionsToBet = initTable[string, float]()

  for x in 1 .. numberOfOptions:
    if $x notin optionsToBet:
      optionsToBet[$x] = 0

  var betResponse : BetResponse

  let betName =
      if body.anonymous:
        "Anonymous"
      else:
        verifiedUser.displayName
  let com = 1-(match.commissionPercentage/100)
  let postCommission = parseFloat b.db.getRow(sql"select gemsbet from bets.pots where rowid = ?", betResult.get())[0]
  let obj = Bet(
          gemsBet : postCommission,
          choiceIndex : int body.choiceIndex,
          pinnedBet : false,
          name : betName,
          timeBet : uint nowUtc(),
          newBetter : count == 1,
          isInfluencer : verifiedUser.isInfluencer,
          influencerLinks: verifiedUser.influencerLinks
        )

  var packet = KeepAlivePacket(packetType: Query)

  let push = BetPush(pushType : IndividualBet, bet : obj)
  packet.message = toJson push
  packet.path = "events"
  packet.matchesKeys = some %*{
    "MATCHID" : body.matchId
  }
  keepAliveChannel.send(packet)

  betResponse.totalOnBet = userBet

  sendUserUpdate(verifiedUser, b)
  let matchidString = $(body.matchId)

  let newGems = fastRowsTyped[(seq[float],)](b.db, sql"select gems from bets.matchData where matchId = ?", matchidString).toSeq()[0].get()[0]
  let newGemsSend = toJson (%* {matchidString : newGems})
  let users = fastRowsTyped[(int,)](b.db,  sql"select distinct userRowId from bets.pots where matchId = ?", matchIndex).toSeq().map(x=> x.get()[0])

  for user in users:
    var userPacket = KeepAlivePacket(packetType: Query)
    userPacket.userRowId = user
    userPacket.path = "usersmatchupdates"
    userPacket.message = newGemsSend
    keepAliveChannel.send(userPacket)
  respondJson(a,b, true, betResponse)

proc getAllMatches(a : Request, b : ApiData) =
  let matches = fastRowsTyped[(int, string, int, int)](b.db, sql"select pots.MatchId, Match.MatchId, ChoiceIndex, sum(GemsBet) from bets.pots join bets.Match on Match.rowid = pots.MatchId group by pots.Matchid, Match.MatchId, ChoiceIndex order by pots.matchid, choiceIndex;").toSeq().map(x=> x.get()).groupBy(x=> x[1], x=> x) 
  var result = newJObject()
  for (key,val) in matches.pairs:
    result[key] = newJObject() 
    var gemsOrdered = newSeq[int](2)
    for x in val:
      let index = x[2]-1
      if index >= gemsOrdered.len:
        gemsOrdered.setLen(index+1)
      gemsOrdered[index] = x[3]
  
    result[key]["gems"] = %* gemsOrdered
  respondJson(a,b, true, result)

proc getMatches(a : Request, b : ApiData)  =
  let t1 = getMonoTime()
  let data = fastRowsTyped[Match](b.db, sql"select * from bets.Match where IsActive = true")
  .toSeq()
  .keyVal(x=> x.get(). matchId, x=> x.get())
  let shasum = $secureHash(toJson(data))
  # print a.headers
  if "If-None-Match" in a.headers:
    if a.headers["If-None-Match"] == shasum:
      a.respond(304, "")
      return
  let maxAge = {"ETag" : shasum }.newTable()
  respondJson(a, b, true, data, maxAge)

proc getBetData(betValid : Match, b : ApiData) : BetState = 
  let matchId = betValid.matchId
  let largestBets = fastRowsTyped[(float, bool, string, int, Time)](b.db, sql"""
      WITH choices AS (
          SELECT choiceIndex AS c
          FROM bets.pots
          WHERE matchId = ?
          GROUP BY choiceIndex
      )
      SELECT sub.gemsbet, sub.anonymous, displayName, c, TimeCreated
      FROM choices
      JOIN LATERAL (
          SELECT *
          FROM bets.pots
          WHERE choiceIndex = choices.c
          and MatchId = ?
          order by gemsBet desc
          LIMIT 1
      ) sub on true join private.Users on sub.userRowId = users.rowid
    """, betValid.rowId, betvalid.rowid
  ).toSeq().map(x=>x.get())

  let pinnedBetters = fastRowsTyped[(float, bool, string, int, Time)](b.db, sql"""
      select gemsbet, anonymous, displayname, choiceindex, TimeCreated from bets.pots
      join private.users on users.rowId = userRowId
      where Pinned = true and matchId = ?

      order by TimeCreated asc
    """, betValid.rowId).toSeq().map(x=> x.get())

  let latestBetters = fastRowsTyped[(float, bool, string, int, Time)](b.db, sql"""
      WITH choices AS (
          SELECT choiceIndex AS c
          FROM bets.pots
          WHERE matchId = ?
          GROUP BY choiceIndex
      )
      SELECT sub.gemsbet, sub.anonymous, displayName, c, TimeCreated
      FROM choices
      JOIN LATERAL (
          SELECT *
          FROM bets.pots
          WHERE choiceIndex = choices.c and matchId = ? order by timecreated desc
          LIMIT 1
      ) sub on true join private.Users on sub.userRowId = users.rowid; """,
      betValid.rowId, betValid.rowId
  ).toSeq().map(x=> x.get())

  let choiceByUniqueBetters = fastRowsTyped[(int, int)](b.db, sql"""
    select ChoiceIndex, count(distinct(UserRowId))
    from bets.pots where matchId = ? group by choiceindex;
    """, betValid.rowId
  ).toSeq().map(x=> x.get())

  let betsByChoice = fastRowsTyped[(int, float)](b.db, sql"""
      select ChoiceIndex, sum(GemsBet) from bets.pots where matchId = ? group by ChoiceIndex;
    """, betValid.rowId ).toSeq().map(x=>x.get())

  proc atob(a :(float, bool, string, int, Time) ) : Bet =
    result.gemsBet = a[0]
    result.choiceIndex = a[3]
    result.name = displayOrAnon(a[2], a[1])
    result.timeBet = uint a[4].toUnix()

  var largestBettersOutput = newSeq[Bet](betvalid.numOfOptions)
  var latestBettersOutput = newSeq[Bet](betvalid.numOfOptions)
  var totalGems = newSeq[float](betValid.numOfOptions)
  var totalBetters = newSeq[int](betValid.numOfOptions)
  for (choice, gems) in betsByChoice:
    totalGems[choice-1] =float gems

  for bet in largestBets:
    let choice = bet[3]
    largestBettersOutput[choice-1] = atob(bet)

  for bet in latestBetters:
    let choice = bet[3]
    latestBettersOutput[choice-1] = atob(bet)

  for (choiceIndex, count) in choiceByUniqueBetters:
    totalBetters[choiceIndex-1] = count
  let pinnedOutput = pinnedBetters.map(x=> atob(x))

  let push = new BetState

  let winnerRaw = b.db.getRow(sql"select coalesce(outcome, -1) from bets.match join bets.matchresult on matchResult.matchid = match.rowid  where match.matchid = ?", matchId)[0]
  let winner =
    if winnerRaw == "":
      -1
    else:
      parseInt winnerRaw

  result.betDecided = winner != -1
  result.winner = winner
  result.largestBets = largestBettersOutput
  result.latestBets = latestBettersOutput
  result.pinnedBets = pinnedOutput
  result.gems = totalGems
  result.uniqueBetters = totalBetters
  result.commissionPercentage = betValid.commissionPercentage

proc getDoneMatches(a : Request, b : ApiData)  =
  var userId : int
  let rejected = isUnauthorized(a, b,  "getDoneMatches", toHashSet(@["moderator"]), userId)
  if rejected:
    return  

  let result = fastRowsTyped[(int, seq[string], string)](b.db, sql"select match.rowid, options, link from (select hltvmatches.Matchid, hltvmatches.HltvMatchLink as link, CompletionNotified from scraping.hltvmatches union select LoleMatches.MatchId, LoleMatches.GTMatchLink as link, CompletionNotified from scraping.lolematches) as t join bets.match on match.rowid = t.matchId where t.CompletionNotified = true and isComplete = false").toSeq()

  respondJson(a,b, true, result)

proc endMatch(a : Request, b : ApiData)  =
  var userId : int
  let rejected = isUnauthorized(a, b,  "endMatch", toHashSet(@["moderator"]), userId)

  if rejected:
    return  

  let body = 
    try: 
      parseJson a.body
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  #We are assuming here that the choicees that come in are 1 indexed, as the DB IS 

  let choiceIndex = body["choiceIndex"].getInt() 
  let rowId = body["rowId"].getInt()  
  
  let result = endMatch(b.db, rowId, choiceIndex, userId)
  let match = getRowTyped[Match](b.db, sql"select * from bets.match where rowid = ?", rowId).get()

  let push = getBetData(match, b)
  let toPush = BetPush(pushType : LocalState, localBet : push)
  var packet = KeepAlivePacket(packetType: Query)
  packet.message = toJson toPush
  packet.path = "events"
  packet.matchesKeys = some %*{
    "MATCHID" : match.matchId
  }
  keepAliveChannel.send(packet)
  a.respond(200, toJson result, respondPreflight(a))


proc matchUpdates(a : Request, b : ApiData)  =
  if rejectEventSource(a):
    a.respond(406, "", respondPreflight(a))

  let uri = convertUriQueryToTable a.path
  let matchId =
    try:
      toUUID(getOrDefault(uri, "MATCHID", ""))
    except:
      a.respond(403, "", respondPreflight(a))
      return
  var bet =
    try:
      getRowTyped[Match](b.db, sql"select * from bets.Match where  MatchId = ?", matchId )
    except:
      a.respond(404, "", respondPreFlight(a))
      return

  if bet.isNone():
    a.respond(404, "", respondPreFlight(a))

  let betValid = bet.get()

  let push = getBetData(bet.get(), b)
  let result = BetPush(pushType : LocalState, localBet : push)

  var eventSourceHeaders = respondPreflight(a)
  eventSourceHeaders["Content-Type"] = "text/event-stream"
  a.respond(200, "", eventSourceHeaders, false)
  sendEventSourceMessage(a, toJson result)

  var message = new KeepAlivePacket
  message[].packetType = NewConnection
  var requestShared = createShared(Request, sizeof(Request))
  requestShared[] = a
  message[].request = requestShared
  keepAliveChannel.send(message[])
  #  TODO: Maybe, when i use LMDB fast storage, just do a keyval thing here

proc getPinnedBets(db : db_postgres.DBConn) : seq[OpenMatches] =
  #TODO: IMPLEMENT ALGORITHM FOR THIS, PROHBABLY IF WE HAVE ACTIVE USERS
  fastRowsTyped[OpenMatches](db, sql"select * from bets.OpenMatches order by RANDOM() limit 4;").toSeq().map(x=>x.get())

proc getPinnedPage(a : Request, b : ApiData) =
  let timeout = 60*3
  let mostRecentClosing = fastRowsTyped[OpenMatches](b.db, sql"select * from bets.openMatches order by TimeToClose limit 3;").toSeq().map(x=> x.get())

  let allGames = b.db.getAllRows(sql"select distinct metaData->>'Game' from bets.match where length(metaData->>'Game') > 1 ;").map(x=> x[0])
  let allEvents = b.db.getAllRows(sql"select distinct metaData->>'Event' from bets.match where length(metaData->>'Event') > 1 ;").map(x=> x[0])
  let allPlayers = fastRowsTyped[(seq[string],)](b.db, sql"select array_agg(distinct options_flat) from bets.match, lateral unnest(options) as options_flat").toSeq().map(x=> x.get()[0])

  let pinned = getPinnedBets(b.db)
  let response = %* {
      "pinned" : pinned.keyVal(x=> x.matchId, y=> y),
      "closingSoon" : mostRecentClosing.keyVal(x=> x.matchId, y=> y),
      "allPlayers" : (toSeq toHashSet allPlayers)[0],
      "allEvents" : allEvents,
      "allGames" : allGames
    }

  let customHeaders = {"Cache-Control" : "max-age=" & $timeout}.newTable()
  respondJson(a,b, true, response, customHeaders)

proc searchForBets(a : Request, b : ApiData) =
  let params =
    try: 
      (parseJson a.body).to(SearchRequest)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  if params.players.isNone() and params.events.isNone() and params.games.isNone():
    a.respond(200, "{}", respondPreflight(a))
    return

  var queryString = "select * from bets.matchData where 1=1"
  var players : string  
  var events: string
  var games : string  

  if params.players.isSome() and params.players.get().len > 0:
    queryString.add(" and options && ?")
    players = dollarPostgres(params.players.get())
  else:
    queryString.add(" and ? is not null")
    players = "!" 

  if params.games.isSome() and params.games.get().len > 0:
    queryString.add(" and metadata->>'Game' = any (?)")
    games = dollarPostgres(params.games.get())
  else:
    queryString.add(" and ? is not null")
    games = "!" 

  if params.events.isSome() and params.events.get().len > 0:
    queryString.add(" and metaData->>'Event' = any (?)")
    events = dollarPostgres(params.events.get())
  else:
    queryString.add(" and ? is not null")
    events = "!" 
  
  let query = fastRowsTyped[OpenMatches](b.db, sql(queryString), players, games, events).toSeq().map(x=> x.get).keyval(x=> x.matchId, y=> y)
  respondJson(a,b, true, query)

proc usersMatchUpdates(a : Request, b : ApiData) =
  let user = checkBearer(a,b)
  if user.isNone():
    a.respond(400, "")
  let verifiedUser = user.get()


  let matchids = b.db.getAllRows(sql"select match.matchid from bets.pots join bets.match on pots.matchid = match.rowid left join bets.matchresult on matchresult.matchid = pots.matchid where userRowId = ? and matchresult.rowid is null group by match.matchid", verifiedUser.userRowId).map(x=>x[0]).join(" ")

  var eventSourceHeaders = respondPreflight(a)
  eventSourceHeaders["Content-Type"] = "text/event-stream"
  a.respond(200, "", eventSourceHeaders, false)
  sendEventSourceMessage(a, "{}")

  var message = new KeepAlivePacket
  message[].packetType = NewConnection
  var requestShared = createShared(Request, sizeof(Request))
  requestShared[] = a
  message[].request = requestShared

  sendEventSourceMessage(a, "{}")

  keepAliveChannel.send(message[])

proc getMatchById(a : Request, b : ApiData) =


  let uri = convertUriQueryToTable a.path
  let matchId =
    try:
      toUUID(getOrDefault(uri, "MATCHID", ""))
    except:
      a.respond(403, "", respondPreflight(a))
      return

  let result = getRowTyped[OpenMatches](b.db, sql"select * from bets.matchdata where matchId = ?", $matchId)

  if result.isNone():
    a.respond(400, "{}", respondPreflight(a))
  let gotten = result.get()
  let response = %* {gotten.matchid : gotten}
  respondJson(a,b, true, response)
    
proc taken(a : Request, b : ApiData) =

  let uri = convertUriQueryToTable a.path
  let col = getOrDefault(uri, "TYPE", "")
  let val = getOrDefault(uri, "VAL", "")
  if val == "" or col == "" or val.high > 64 or val.contains(" "):
    a.respond(403, "", respondPreflight(a))
    return

  let boolConversionTable = {"f" : false, "t" : true}.toTable()
  var output = true
  let found =
    case col:
      of "username":
        b.db.getRow(sql"""
            select count(username) = 1 from private.Users where Username = ?
          """, val)[0]
      of "displayname":
        b.db.getRow(sql"""
          select count(DisplayName) = 1 from private.Users where DisplayName = ?
          """, val)[0]
      of "email":
        b.db.getRow(sql"""
          select count(email) = 1 from private.Users where email = ?
        """, val)[0]
      else:
        ""

  let result = boolConversionTable[found]

  respondJson(a,b, true, result)

proc takeInquiry(a : Request, b : ApiData) {.gcsafe.}=
  let inquiry =
    try: 
      (parseJson a.body).to(InquiryRequest)
    except CatchableError as e:
      a.respond(400, "Missing/Incorrect paramaters!")
      return

  let user = checkBearer(a,b, false)
  let userId = 
    if user.isNone():
      -1
    else:
      user.get().userRowId

  let inquiryId = b.db.getRow(insertInquiry, userId, inquiry.category, inquiry.subject, inquiry.body, inquiry.email)  

  #sendMessageToDiscord(discordMessage, uint64 Inquires)
  respondJson(a,b, true, "")


proc submitIdVeriification(a : Request, b : ApiData) =
  var user : User
  var body : IdVerificationSubmission 
  ApiJsonRequest[IdVerificationSubmission](a,b,body, user)

  if user.idVerified:
    a.respond(400, "", respondPreflight(a))
    return

  let duplicareCheck = b.db.getRow(sql"select rowid from private.IdVerificationPictures where IsPending = true and userRowId = ?", user.userRowId)
  if duplicareCheck[0] != "": 
    a.respond(400, "Id Verification Pending", respondPreflight(a))
    return
  
  b.db.exec(sql"""
      insert into private.IdVerificationPictures(userRowid, FirstPhoto, SecondPhoto) 
      Values(?,?,?)
  """, user.userRowid, body.imageFront, body.imageBack)
  
  respondJson(a,b, true, "")

proc manageKeepAliveConnections() {.gcsafe, thread.} =
  const connectionSchema = staticRead("connections.sql")
  let connections = db_sqlite.open(":memory:", "", "", "")
  discard connections.tryExec(sql(connectionSchema))
  var sleepInterval = 5
  var numOfConnections = 0
  var openConnections = newTable[int, Request]()

  let insert = sql"""
    insert into OpenConnection(Path, Query, IpAddress, UserId, Token) values (
        ?, nullif(?, ''),  ?, nullif(?, -1), nullif(?, '')
    );
  """
  let delete = sql"""
    delete from OpenConnection where rowid in ?
  """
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

    for msg in requests:
      print connections.getAllRows(sql"select * from OpenConnection")
      case msg.packetType
        of NewConnection:
          echo "HERE"
          let req = msg.request[]
          # We need to move the FD between threads for capacity reasons.
          # We send it as a shared bloc, then free it.
          let path = processPath(req.path.path)
          let user = checkBearer(req,b, false)

          let token =
            if user.isSome():
              req.headers["Authorization"].split("Bearer ")[1]
            else:
              ""
          let userId =
            if user.isSome():
              user.get().userRowId
            else:
              -1
          let params = toJson convertUriQueryToTable msg.request[].path
          let rowId = connections.insertId(insert, path, params, req.address, userId, token)
          openConnections[rowId] = deepCopy(msg.request[])
          freeShared(msg.request)
          numOfConnections+=1
        of Query:
          var brokenConnections : seq[int]
          let t1 = getMonoTime()
          var query : SqlQuery
          if msg.sql.isNone():
            var brokenConnections : seq[int]
            let userId =
              if msg.loggedIn.isSome():
                if msg.loggedIn.get():
                  -2
                else:
                  -1
              else:
                msg.userRowId
            var connectionBase = """
            SELECT rowid
            FROM OpenConnection
            WHERE 1=1
            """
            if msg.userRowId != -1:
              connectionBase.add((&" and UserId = {msg.userRowId} "))
            if msg.token != "-1":
              connectionBase.add((&" and Token = '{msg.token}' "))
            if msg.path != "-1":
              connectionBase.add((&" and Path = '{msg.path}' "))
            if msg.ipAddress != "-1":
              connectionBase.add((&" and IpAddress = '{msg.ipAddress}' "))
            if msg.matchesKeys.isSome():
              let json = msg.matchesKeys.get()
              for (key,val) in json.pairs:
                connectionBase.add(&" and Query->'$.{key}' like '%{val}%' ")
            query = sql(connectionBase)
          else:
            query = msg.sql.get()
          # print query

          for row in connections.fastRows(query):
            print row
            let rowId = parseInt(row[0])
            try:
              if msg.dropConnection:
                openConnections[rowid].socket.close()
                brokenConnections.add(rowid)
              sendEventSourceMessage(openConnections[rowid], msg.message)
            except Exception as e:
              brokenConnections.add(rowId)
              continue
            # echo "END"

          for id in brokenConnections:
            try: openConnections[id].socket.close()
            except: discard

            numOfConnections-=1
            openConnections.del(id)
          if brokenConnections.len != 0:
            #NEVER DO THIS OTHERWISE
            let array = dollarSqlite(brokenConnections)
            let str = sql("delete from OpenConnection where rowid in " & array)
            connections.exec(str)
          # echo getMonoTime()-t1
        else:
          discard
    sleep 5
    echo numOfConnections

proc getImage(a : Request, b : ApiData) =
  #TODO: REDIRECT TO A SPECIFIC URL WHEN AN IMAGE IS NOT IN THE DATABASE
  let uri = convertUriQueryToTable a.path
  let col = getOrDefault(uri, "TYPE", "")
  let val = getOrDefault(uri, "VAL", "")
  let image = 
    case col:
      of "uuid":
        let uuid = toUUID(col)
        b.db.getRow(sql"select Sha1Sum, Image, ImageId, ImageFormat, VanityUrl from meta.Images where ImageId = ?", uuid)
      of "url":
        b.db.getRow(sql"select Sha1Sum, Image, ImageId, ImageFormat, VanityUrl from meta.Images where VanityUrl = ?",val)
      else:
        respond(a, 503, "", respondPreflight(a))
        return

  if image[1] == "":
      respond(a, 404, "", respondPreflight(a))
      return

  if "If-None-Match" in a.headers:
    if a.headers["If-None-Match"] == image[0]: 
      respond(a, 304, "", respondPreflight(a))
      return


  var headers = respondPreflight(a) 
  
  let imageDecoded = decode(image[1])
  headers["Content-Length"]= $imageDecoded.len
  headers["ETag"] = image[0] 
  headers["content-type"] = image[3]
  a.respond(200, imageDecoded, headers) 


proc meow() =
  while true:
    let weight = rand(1 .. 100)
    let bet =
      if weight == 1:
        rand(1000 .. 5000)
      elif weight >= 2 and 80 >= weight:
        rand(0 .. 99)
      else:
        rand(3000 .. 6000)
    let randomName = collect(for x in 0 .. 16 : char(rand(0 .. 255))).encode()[0 .. 23]

    let isInfluencer = rand(0 .. 9) == 1
    let influencerLinks = 
      if isInfluencer:
        newJNull()
      else:
        %* { 
          "youtube" :  "https://www.youtube.com/@Vormithrax",
          "twitch" : "https://www.twitch.tv/VargSkeleThor"
        }
    let obj = Bet(
      gemsBet : float bet,
      choiceIndex : rand(1 .. 2),
      pinnedBet : rand(0 .. 10) == 1,
      name : randomName,
      timeBet : uint nowUtc(),
      newBetter : rand(0 .. 9) == 1,
      isInfluencer : isInfluencer,
      influencerLinks : influencerLinks
    )
    let push = BetPush(pushType : IndividualBet, bet : obj)
    var packet = KeepAlivePacket(packetType: Query)
    packet.message = toJson push
    packet.path = "events"

    packet.matchesKeys = some %*{
      "MATCHID" : "831a798a-e16d-11ef-8fe6-4715cbb4d6d6"
    }

    keepAliveChannel.send(packet)
    packet.path = "userevents"
    keepAliveChannel.send(packet)
    sleep 1000

proc scheduledTasks() {.thread, gcsafe.} =
  let backupDb = db_sqlite.open("db_backup.db", "", "", "")
  const backupSchema = sql(staticRead("db_backup.sql"))
  backupDb.exec(backupSchema)

  var socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
  connectUnix(socket, "../puppeteer/puppeteer.sock")

  let b = init()
  try:
    scrapeHltv(b.db, socket)

    scrapeLole(b.db, socket)    
  except Exception as e: 
    echo e[]
    discard 
  let tasks = newScheduler()

  #Deposit Rqeuests
  tasks.every(cron(x/1, x, x, x, x)) do ():
    var preBets : seq[PreBetOutput]

    let usersToUpdate = judgeAllDeposits(b.cryptoClients.btc, b.db, preBets)
    var users = initTable[int, User]()
  #Do database dump
  #Is triggered after the deposits are judged, after single withdrawals are calculated, etc

    for bet in preBets:
      var user : User 
      if bet.userRowId in users:
        user = users[bet.userRowid] 
      else:
        user = getRowTyped[User](b.db, sql"select * from private.Users where rowid = ?", bet.userRowId).get()
        users[bet.userRowId] = user

      
      let match = getRowTyped[Match](b.db, sqL"select * from bets.match where matchId = ?", bet.matchId).get()
      #TODO: make this better and fit for when someone as multiple prebets
      let isFirstbetter = b.db.getRow(sql"select count(pots.*) = 1 from bets.pots join bets.match on match.rowId = pots.matchId where  match.matchId = ? and pots.userRowId = ?", bet.matcHid, bet.userRowId)[0]

      let com = 1-(match.commissionPercentage/100)
      let obj = Bet(
        gemsBet : float64(bet.gemsBet) * com,
        choiceIndex : bet.choiceIndex,
        pinnedBet : false,
        name : displayOrAnon(user.displayName, bet.anonymous),
        timeBet : uint nowUtc(),
        newBetter : isFirstbetter == "t",
        isInfluencer : user.isInfluencer,
        influencerLinks : user.influencerLinks
      )
      let push = BetPush(pushType : IndividualBet, bet : obj)
      var packet = KeepAlivePacket(packetType: Query)
      packet.message = toJson push
      packet.path = "events"
      packet.matchesKeys = some %*{
        "MATCHID" : bet.matchId
      }
      keepAliveChannel.send(packet)

    for userRowId in users.keys:
      var userPacket = KeepAlivePacket(packetType: Query)
      var user = users[userRowId]
      let newUserInfo = getUserDataImpl(user, b)
      userPacket.message = toJson newUserInfo
      userPacket.path = "userevents"
      userPacket.userRowId = userRowId
      keepAliveChannel.send(userPacket)


  tasks.every(cron({11,31,51}, x, x, x, x)) do ():
    let dbDump = getDatabaseDump("password")
    backupDb.exec(sql"insert into DatabaseBackup(Backup) values (?)", dbDump.encode());
    backupDb.exec(sql"VACUUM;")

  #Single Withdrawal Request
  tasks.every(cron(x/5, x, x, x, x)) do ():
    let usersToUpdate = validateAllSingleWithdrawal(b.cryptoClients, b.db)

  #group Withdrawal Request
  tasks.every(cron(x/20, x, x, x, x)) do ():
    let users = validateGroupWithdrawalBTC(b.cryptoClients.btc, b.db)
  #Webscraping
  tasks.every(cron({31}, x/2, x, x, x)) do ():
    #TODO: Hook this up to the database. Its output should be recorded in the job update
    try:
      scrapeHltv(b.db, socket)
      scrapeLole(b.db, socket)    
    except:
      socket.close()     
      socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
      connectUnix(socket, "../puppeteer/puppeteer.sock")

  #Checks matches to see if they have completed
  tasks.every(cron(x/30, x,x,x,x)) do ():
    let hltvRows = b.db.getAllRows(sql"""
        SELECT hltvmatches.rowid,
              match.rowid,
              match.metadata ->> 'Url'
        FROM   scraping.hltvmatches
              JOIN bets.match
                ON bets.match.rowid = hltvmatches.matchid
        WHERE  iscomplete = false
              AND Utc() > timetoclose
              AND completionnotified = false;  
    """).map(x=> (x[0], x[1], x[2]))

    let dumpRequest = PuppeteerRequest(call: DumpPage, includeNetwork : false)

    for (hltvId, matchId, url) in hltvRows: 
      if url == "": continue
      let goto = PuppeteerRequest(call: GoToPage, url : url, waitForNetwork : true) 
      try:
        discard requestPuppeteer(socket, goto)
        let page = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
        var delete = false
        let winners = getHltvWinners(page.html, delete)
        echo delete
        if delete:
          echo delete
          echo hltvId
          b.db.exec(sql"delete from scraping.hltvmatches where rowid = ?", hltvId)
          discard endMatch(b.db, parseInt matchId, 0, 0)
          
        if winners.isNone(): continue
        let message = &""" 
        @everyone
        CS2 Match ended in {winners.get()}'s victory. 
        Please review the victory here and confirm:
        {url}
        """
        sendMessageToDiscord(message, uint64 MatchEnd)
        b.db.exec(sql"update scraping.hltvmatches set CompletionNotified = true where rowId = ? ", hltvId ) 
      except:
        socket.close()
        socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
        connectUnix(socket, "../puppeteer/puppeteer.sock")

    let loleRows = b.db.getAllRows(sql"select LOLEMatches.rowid, GTMatchLink from scraping.LOLEMatches join bets.match on bets.match.rowid = lolematches.matchid where UTC() > match.TimeToClose and isComplete = false and CompletionNotified = false;").map(x=> (x[0], x[1]))

    for (id, url) in loleRows:

      let goto = PuppeteerRequest(call: GoToPage, url : url, waitForNetwork : true) 
      discard requestPuppeteer(socket, goto)
      let buttonSelector = "a.btn-default"
      let revealWinner = PuppeteerRequest(call: click, selector : buttonSelector)

      discard requestPuppeteer(socket, revealWinner)
      sleep 500
      let page = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
      let winner = getGLWinner(page.html)
      echo winner
      if winner.isNone():
        continue
      let message = &"""@everyone
      LOL Match ended in {winner.get()}'s victory. 
      Please review the victory here and confirm:
      {url}
      """
      sendMessageToDiscord(message, uint64 MatchEnd)
      b.db.exec(sql"update scraping.LOLEMatches set CompletionNotified = true where rowId = ? ", id ) 

  {.gcsafe}:
    tasks.start()

let db = makeNewDbConn()
var t : Thread[void]
var t2 : Thread[void]
var t3: Thread[void]
var discordThread : Thread[(string, cint)]

#TODO: IMPROVE AUTH
let discordAuth = "REDACTED"
let discordPort = cint 5912
initDiscord(discordAuth, discordPort, discordThread)
createThread(t, manageKeepAliveConnections)
createThread(t2, meow)
createThread(t3, scheduledTasks)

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
paths["getmatches"] = getMatches
paths["events"] = matchUpdates
paths["taken"] = taken
paths["getAllMatches"] = getAllMatches
paths["cdn"] = getImage
paths["inquire"] = takeInquiry
paths["idverification"] =  submitIdVeriification
paths["getpinned"] = getPinnedPage
paths["searchmatches"] = searchForBets
paths["matchbyid"] = getMatchById
paths["usersmatchupdates"] = usersMatchUpdates
paths["idpending"] = getPendingIds
paths["judgeid"] =judgeIdVerification 
paths["getdonematches"] = getdonematches 
paths["endmatch"] = endmatch 
paths["getinbox"] = getMessages 
paths["setread"] = setRead
paths["sendmessage"] = sendMessage
paths["submitmessage"] = submitMessage
# let signingKey = newSubkey({ForSigning})
# let transportKey = newSubkey({ForTransport, ForStorageEncryption})
# let certUnencrypted = newCert(@[signingKey, transportKey])
# echo certUnencrypted
# var signedMessage = signMessage(certUnencrypted.private, "hello")
# echo signedMessage
# echo verifySignature(certUnencrypted.public, signedMessage)

var eventSourcePaths : HashSet[string]
eventSourcePaths.incl("userevents")

proc doStartupTasks() =
  let b = init()
  let btcClient = b.cryptoClients.btc
  try:
    discard ping(btcClient)
  except:
    quit("Turn on the fuckin api you silly")
  if not getWalletInfo(btcClient).hasResult:
    #TODO: ADD MORE COMPLEX THING
    echo btcClient.loadWallet("user")


when defined(regTest):
  let btcClient  = init().cryptoClients.btc
  echo "Regtest defined, making genration thread"
  var generationThread : Thread[BTCClient]
  createThread(generationThread,  generateThread, btcClient)

doStartupTasks()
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
    # print req.headers
    if req.verb == HttpOptions:
      req.respond(200, "", respondPreflight(req))
      continue
    let path = processPath(req.path.path)
    if path in eventSourcePaths:

      var eventSourceHeaders = respondPreflight(req)
      eventSourceHeaders["Content-Type"] = "text/event-stream"
      if rejectEventSource(req):
        req.respond(406, "", respondPreflight(req))
        continue

      req.respond(200, "", eventSourceHeaders, false)

      message[].packetType = NewConnection
      var requestShared = createShared(Request, sizeof(Request))
      requestShared[] = req
      message[].request = requestShared
      keepAliveChannel.send(message[])
    else:
      dispatch(req, handler)
