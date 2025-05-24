import lib/[postgresssy, btccode, cryptography]
import groupby
import util/cheaporm
import db_connector/db_postgres
import std/options
import math
import results
import argon2
import sugar
import sequtils
import strutils
import times
import strformat
import json
import btc/src/NimBTC
import tables
import pretty
import std/monotimes
import std/enumutils
import sets
import jwt
import osproc
import std/strtabs
import std/base64
import discord/discordapi
import jsony
type
  QBetExceptions* = enum
    SignupError, PassWordWrongSize, DisplayWrongSize,
    UserNameWrongSize,
    DisplayNameTaken, MiscError, UncaughtException,
    UserNameTaken,
    TargetNotFound, TargetDoesntMatchUser, InsufficientGems, InsufficientGemsCrirical
    UserNotFound, WithdrawalFundingError,
    WithdrawalMethodNotSupported,
    MissingConfTarget, NoWithdrawalType, IncorrectGroupingStrategy,
    insufficientFunds, TransactionTriedToSend, UnsupportedWithdrawalMethod,
    MissingAddressForCryptoWithdrawal, DisplayNameCannotEqualUserName,
    PasswordCannotBePublic, FailedToInsertUser, NotFundedEnough, FailedToChangeRow,
    FailedToChangeBalance, BTCAddressNotFound, DepositTimeOut, FailedToInsertTransaction, FailedToInsertOutgoing,
    EmailDoesNotMatch, IncorrectPassword, InvalidPreBet, PreBetFaliedToCommit, InvalidCryptoAddress
  GroupingStrategy* = enum
    NotCrypto, Group, Single, Special
  Deposit* = object
    address* : string
    amount* : float
  WithdrawalMethod* = enum
    BTC = "BTC"
  CryptoClients* = object
    btc* : BTCClient
  DiscordChannels* = enum
    JobUpdates = 1334109123255734313
    UrgentErrors = 1334108878799110176
    MinorErrors = 1334108934700666910
    Inquires = 1344155376484089876
    IdVerification = 01345557757058748526 
    MatchEnd = 1345783072968282183
    SecurityUpdates = 1351238867470127196
  PreBet* = object
    matchId : uint
    choiceIndex : uint
    anonymous : bool 
  PreBetOutput* = tuple[userRowId : int, matchId : string, gemsBet :uint64, choiceIndex : int64, anonymous :  bool]
const cryptoWithdrawalMethods* = {BTC}
##[
template NoExceptionRaise(a : untyped) =
  try:
    a
  except CatchableError:
    let e = getCurrentException()
    let msg = getCurrentExceptionMsg()
    e[].msg = msg
    return DurableReturn[e](exception: some(e[]))
]##
template timeit*(text : string, a : untyped) =
  let t1 = getMonoTime()
  a

proc dumpHook*(s : var string, v : cstring) {.gcsafe.} =

  dumpHook(s, $v)

proc dumpHook*(s : var string, v : Time) {.gcsafe.} =
  s.add $v.toUnix()

proc dumpHook*(s : var string; v : DateTime) {.gcsafe.} =
  s.add $(v.toTime().toUnix())

proc formatForPostgres(a : DateTime) : string =
  return a.format("yyyy-MM-dd HH:mm:ss.ffffff")

proc convertGemsToBTC(db : DbConn, gems : int) : float =
    return getGemConversionRate(db)*float(gems)

proc btcDiv(btcVal, divisor : float) : float =
  let satoshi = btcVal * 100000000.0
  satoshi / divisor

proc getAesKey*() : string =
  let aesKeyRaw = "Temporary"
  let aesKeyArray = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 64)
  return $(aesKeyArray.raw.map(x=>char(x))).join("")

proc getJWSKey*() : string =
  let aesKeyRaw = "PizzaPasta"
  let aesKeyArray = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 64)
  return $(aesKeyArray.raw.map(x=>char(x))).join("")

proc getDatabaseDump*(encryptionPassword : string): string =
  let aesKeyRaw = encryptionPassword
  let aesKeyArray = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 64)
  let key = aesKeyArray.raw.encode()
  let database = "qbet"
  let user = "new_user"
  let dbPassword = "password"
  let params = {"PGPASSWORD": dbPassword}.newStringTable
  return execProcess(&"""
    pg_dump -d {database} -U {user}  | openssl enc -aes-256-cbc -pass pass:{key} -pbkdf2 -in /dev/stdin -out /dev/stdout
  """,

  options={poEvalCommand, poUsePath}, env = params)

const displayNameSearch = sql"select * from private.Users where DisplayName = ?"
const userNameSearch = sql"select * from private.Users where UserName = ?"

proc signUp*(db : DbConn, userName, displayName, password, email : string, isAdmin = false, pgpKey = "") : Result[User, QBetExceptions] =
  if 3 >= displayName.len  or displayName.len >= 26:
    return err DisplayWrongSize
  if 8 >= password.len or password.len >= 128:
    return err PasswordCannotBePublic
  if 3 >= userName.len or userName.len >= 26:
    return err PasswordCannotBePublic

  if password == displayName:
    return err DisplayNameCannotEqualUserName
  if password == userName:
    return err DisplayNameCannotEqualUserName

  let isUserNameTaken = db.getRow(displayNameSearch, displayName)[0] != ""
  let isDisplayNameTaken = db.getRow(userNameSearch, displayName)[0] != ""
  if isUserNameTaken:
    return err UserNameTaken
  if isDisplayNameTaken:
    return err DisplayNameTaken

  let encrypted = encryptPassword(password, getAesKey())
  if isAdmin:
    let newUser = getRowTyped[User](db, adminInsert, displayName, userName,  encrypted.passwordCipher.toHex(), encrypted.ivCipher .toHex(), email, pgpKey)
    if newUser.isNone():
      return err FailedToInsertUser
    Result[User, QBetExceptions].ok(newUser.get())
  else:
    let newUser = insertNewUser(db, userName, displayName, encrypted.passwordCipher, encrypted.ivCipher, email)
    if newUser.isErr():
      return err FailedToInsertUser

    Result[User, QBetExceptions].ok(newUser.get())

proc createDepositInteraction*(
  clients : CryptoClients, db : DbConn, withdrawalMethod : WithdrawalMethod, user: User, gems : uint64,
  depositPreBet : Option[PreBet] = none[PreBet]()
) : Result[Deposit, QbetExceptions] =
  case withdrawalMethod:
    of BTC:
        let t1 = getMonoTime()
        let totalBtc = convertGemsToBTC(db, int(gems))
        let currentPrice = getLatestCoinPrice(db, "BTC")
        let x = now().utc
        let fuck =  &"{user.userId}-{x}"
        let address = getNewAddress(clients.btc, fuck, BECH32)
        if not address.hasResult:
          return err InvalidCryptoAddress
        let newAddress = address.resultObject.getStr()
        var preBet = -1
#        echo "!!!"
        if depositPreBet.isSome():
          let validPreBet = depositPreBet.get()
          if 0 == validPreBet.matchId or 0 == validPreBet.choiceIndex:
            return err InvalidPreBet
          if not validatePreBet(db, user.userRowId, validPreBet.matchId, validPreBet.choiceIndex):
            return err InvalidPreBet
          preBet = insertPreBet(db, int validPreBet.matchId, user.userRowid, int validPreBet.choiceIndex,  gems, validPreBet.anonymous)
#        echo "!!!#"
        let insert = insertUserDepositEvent(db, user.userRowId, newAddress, "BTC", currentPrice, totalBtc, int(gems), preBet)
#        echo "!!!!2"
        return ok Deposit(address : newAddress, amount : totalBtc)

proc formatDiscordString*[T](header : string, json : JsonNode | string | T) : string =
  var body : string
  when json is string:
    body = json
  when json is JsoNNode:
    body = $json
  when json is T:
    body = toJson json
  return &"""
    {header}
    ```json
    {body}
    ```
  """

proc nowUtc*() : int64 =
  now().utc().toTime().toUnix()

template profile*[T](db : DbCOnn, blockName : string, params : T,
                    discordChannel : uint64, sendOnNoError = false, body : untyped) =

  let t1 = now().utc()
  var exc : string
  try:
    body
  except Exception as e:
    {.gcsafe.}:
      exc = toJson e[]

  let t2 = now().utc().toTime()
  var discordString : string
  if (discordChannel != 0) and (exc != "" or sendOnNoError):
    discordString = formatDiscordString(blockName, (params, exc))
    sendMessageToDiscord(discordString, discordChannel)
  let hasDiscord = discordString.len != 0
  echo exc
  var paramsToJson : string
  {.gcsafe.}:
    paramsToJson = toJson params
  insertProfile(db, blockName, t1, exc == "", hasDiscord, (discordString, uint64 discordChannel), t2, paramsToJson, exc)

template profile*[T](db : DbCOnn, blockName : string, params : T, body : untyped) =
  profile db, blockname, params, 0, false:
    body

proc validateDeposits*(client : BTCClient, db : DbConn, 
                      a : UserDepositEvent,
                      preBetOutput : var seq[PreBetOutput]): Result[int, QBetExceptions] {.gcsafe.} =
  let currentTime = now().utc
  let hours = initDuration(hours = 2)
  if currentTime > a.timeStarted+hours:
    discard judgeDeposit(db, true, true, a.rowid)
    return err(DepositTimeOut)


  let addressFound = getreceivedbyaddress(client, a.receivingAddress)
  #???? Too much paranoia. Maybe>>
  # echo addressFound
  # if addressFound.errorCode != RpcNoError:
    # return err(BTCAddressNotFound)
  let amountDeposited = addressFound.resultObject.getFloat()

  if a.depositAmount > amountDeposited:
    return err NotFundedEnough

  let depositJudge = judgeDeposit(db, true, false, a.rowid)
  if depositJudge.isErr():
    return err FailedToChangeRow

  let balanceChange = commitBalanceChange(db, a.userRowId, a.resultGems, depositRowId = a.rowId)
  if balanceChange.isErr():
      return err FailedToChangeBalance
  else:
    if a.preBetId.isSome():

        let preBet = getRowTyped[DepositPreBet](db, sql"select * from bets.DepositPreBet where RowId = ?", a.preBetId.get()).get()
        let matchId = getRowTyped[Match](db, sql"select * from bets.match where RowId = ?", preBet.matchId).get().matchId

        preBetOutput.add((a.userRowid, matchId, a.resultGems, preBet.choiceIndex, preBet.anonymous))

        profile db, "Allocate prebet", prebet, uint64 UrgentErrors, false:
          let preBetId = allocatePreBet(db, preBet)
          if preBetId.isErr():
            raise new CatchableError

    return ok(balanceChange.get())

proc judgeAllDeposits*(client : BTCClient, db : DbConn, preBets : var seq[PreBetOutput]) : HashSet[int] {.discardable, gcsafe.} =
  let rows = fastRowsTyped[UserDepositEvent](db, sql"""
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
    let judge = validateDeposits(client, db, row, preBets)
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
    "bad" : errors,
    "good" : good.toSeq(),
    "totalGems" : totalGems,
    "totalWarded" : totalAwarded,
    "totalPending" : totalPending,
    "totalExpired" : totalExpired,
    "totalRequests" : totalRequests,
    "failedCount" : failedCount,
    "succeededCount" : succeededCount
  }


  let discordString = formatDiscordString("Judge Deposits Update: ", jsonData)
  sendMessageToDiscord(discordString, uint64 JobUpdates)
  insertProfile(db, "Judge Deposits Job", t1, true, true, (discordString, uint64 JobUpdates), over, $jsonData)

  return good

proc createWithdrawalInteraction*(db : DbConn, userRowId : int, target : int, gems : uint, depositType = NotCrypto ) : Result[UserWithdrawalEvent, QBetExceptions] =
  let gems = float(gems)
  let targetValidate = getRowTyped[WithdrawalTargets](db, sql"select * from private.WithdrawalTargets where rowid = ? and userRowId = ? and IsActive = true ", target, userRowId)
  if targetValidate.isNone():
    return err(TargetNotFound)

  let gemsBalance = getUsersGems(db, userRowId)
  if gemsBalance.isErr():
    return err(UserNotFound)
  if gems > gemsBalance.get():
    return err(InsufficientGems)
  var withdrawalEvent : UserWithdrawalEvent

  case depositType
    of NotCrypto, Special:
      return err(WithdrawalMethodNotSupported)
    of Group:
      let coinType = targetValidate.get().withdrawalType
      let price = getLatestCoinPrice(db, coinType)
      withdrawalEvent = createWithdrawalEventGroup(db, userRowId, target, uint(gems), 6, price).get()
    of Single:
      ## TODO: Make conf target configurable
      let coinType = targetValidate.get().withdrawalType
      let price = getLatestCoinPrice(db, coinType)
      withdrawalEvent = createWithdrawalEventSingle(db, userRowId, target, uint(gems), 6, price).get()
  discard commitBalanceChange(db, userRowId, gems * -1, withdrawalRowId = withdrawalEvent.rowId)
  ok withdrawalEvent

proc sendBTC*(db : DbConn, client : BTCClient, outputs : Table[string, float],  confTargets : uint, feeResult : var float) : Result[(int), QBetExceptions]  {.gcsafe.} =

  let rawTransaction = createTransaction(client, outputs, confTargets)

  if rawTransaction.isErr():
    print rawTransaction
    return err(insufficientFunds)

  let hex = rawTransaction.get().resultObject["hex"].getStr()
  feeResult = rawTransaction.get().resultObject["fee"].getFloat()

  let signed = signRawTransactionWithWallet(client, hex)
  if signed.errorCode != RpcNoError:
    return err TransactionTriedToSend

  let signedHex = signed.resultObject["hex"].getStr()
  let outputTransaction = sendRawTransaction(client, signedHex)
  if outputTransaction.errorCode != RpcNoError:
    return err TransactionTriedToSend

  let decodedTransaction = decoderawtransaction(client, signedHex).resultObject
  let resultTxid = outputTransaction.resultObject.getStr()

  let totalSent = outputs.values.toSeq().foldl(a+b)
  let txRowId = insertTransaction(db, feeResult, uint len(outputs),
      decodedTransaction, resultTxid, totalSent)
  if txRowId.isErr():
    ## This NEEDS! to be handled on the other side to prevent double spending
    return err FailedToInsertTransaction
  return ok txRowId.get()

proc validateSingleWithdrawal*(clients : CryptoClients, db : DbConn, a : UserWithdrawalEvent) : Result[void, QBetExceptions] =
  let withdrawalTargetValidate = getRowTyped[WithdrawalTargets](db, sql"select * from private.WithdrawalTargets where rowid = ? and userRowId = ? and IsActive = true", a.withdrawalTarget, a.userRowId)
  if withdrawalTargetValidate.isNone():
    return err(TargetNotFound)
  let withdrawalTarget = withdrawalTargetValidate.get()
  var withdrawalType : WithdrawalMethod
  try:
    withdrawalType = parseEnum[WithdrawalMethod](withdrawalTarget.withdrawalType)
  except:
    return err UnsupportedWithdrawalMethod

  if a.confTargets.isNone():
    return err(MissingConfTarget)


  if a.groupingStrategy != "single":
    return err(IncorrectGroupingStrategy)

  let gems = getUsersGems(db, a.userRowId)
  if gems.isErr():
    return err(UserNotFound)
  if -1 >= gems.get():
    return err(InsufficientGemsCrirical)
  var address : string
  if withdrawalType in cryptoWithdrawalMethods:
    if withdrawalTarget.cryptoAddress.isNone():
      return err MissingAddressForCryptoWithdrawal
    else:
      address = withdrawalTarget.cryptoAddress.get()

  case withdrawalType:
    of BTC:
      let withdrawalAmount = convertGemsToBTC(db, a.totalGems)
      var feeResult = 0.0
      let transId = sendBTC(db, clients.btc, {address: withdrawalAmount}.toTable(), a.confTargets.get(), feeResult)
      if transId.isErr():
        if transId.error() == FailedToInsertTransaction:
          let stateChange = setWithdrawalState(db, a.rowId, true, true)
        return err transId.error()

      let stateChange = setWithdrawalState(db, a.rowId, true, true)
      let btcPrice = getLatestCoinPrice(db, "BTC")

      let trans = insertOutputTransactionCrypto(db, a.rowId, transId.get(), "BTC", btcPrice, withdrawalAmount, withdrawalAmount*a.priceUsdATOTS, feeResult)
      if trans.isErr():
        return err FailedToInsertOutgoing

    else:
      return err(WithdrawalMethodNotSupported)

  ok()


proc validateAllSingleWithdrawal*(clients : CryptoClients, db : DbConn) : HashSet[int] =
  let start = now().utc()

  let rows = fastRowsTyped[UserWithdrawalEvent](db, sql"""
      SELECT *
      FROM   private.userwithdrawalevent AS uwe
      WHERE  groupingstratagy =  'single'
              AND uwe.isactive = true
              AND iscomplete = false
    """).toSeq().map(x=>x.get())

  if rows.len == 0:
    return
  var failures : Table[string, string]
  var successful = 0
  var totalFailures = 0
  for row in rows:
    successful+=1

    let output = validateSingleWithdrawal(clients, db, row)
    echo output
    if output.isOk():
      result.incl(row.userRowId)
    else:
      totalFailures+=1
      failures[$row.userRowid] = $output.error()

  let over = now().utc().toTime()

  let jsonData = %*{
    "total" : rows.len,
    "successful" : successful,
    "failures" : totalFailures,
    "good" : result.toSeq(),
    "bad" : failures
  }

  let discordString  = formatDiscordString("Single Withdrawals Update:", jsonData)
  sendMessageToDiscord(discordString, uint64 JobUpdates)

  insertProfile(db, "Validate Single Withdrawal Job", start, true, true, (discordString, uint64 JobUpdates  ), over, $jsonData)
proc validateGroupWithdrawalBTC*(client : BTCClient, db : DbConn)  : Result[HashSet[int], QBetExceptions] {.gcsafe.} =
  let rows = db.getAllRows(sql"""
    SELECT uwe.rowid,
            wt.cryptoaddress,
            uwe.totalgems,
            uwe.priceusdatots,
            wt.type
        FROM   private.userwithdrawalevent AS uwe
                JOIN private.withdrawaltargets AS wt
                ON wt.rowid = uwe.withdrawaltarget
        WHERE  iscomplete = false
                AND uwe.isactive = true
                AND groupingstratagy = 'group'
                AND wt.type = 'BTC'
      """).map(x=> (parseInt x[0], x[1], parseInt x[2], parseFloat x[3], x[4] ))
  if 0 >= rows.len:
    return
  var outputs : Table[string, float]
  for row in rows:
    let address = row[1]
    let gems = row[2]
    let btcValue = convertGemsToBTC(db, gems)
    if address in outputs:
      outputs[address] += btcValue
    else:
      outputs[address] = btcValue
  echo rows
  var feeResult = 0.0

  let transId = sendBTC(db, client, outputs, uint 6, feeResult)
  if transId.isErr():
    if transId.error() == FailedToInsertTransaction:
      for row in rows:
        let rowid = row[0]
        let stateChange = setWithdrawalState(db, rowid, true, true)

    return err transId.error()
  let transIdValid = transId.get()
  let btcPrice = getLatestCoinPrice(db, "BTC")
  for row in rows:
    let rowid = row[0]
    let address = row[1]
    let oldPrice = row[3]

    let withdrawAmount = outputs[address]
    let stateChange = setWithdrawalState(db, rowid, true, true)
    let trans = insertOutputTransactionCrypto(db, rowid, transIdValid, "BTC", btcPrice, withdrawAmount, withdrawAmount*oldPrice, feeResult)
    if trans.isErr():
      return err FailedToInsertOutgoing

  let users = rows.map(x=> x[0]).toHashSet()
  return ok(users)

proc signJsonObject*(jwtObject : JsonNode, jwtKey : string = getJWSKey()) : string =
  var token = toJWT(%*{
     "header": {
       "alg": "HS256",
       "typ": "JWT"
     },
     "claims": jwtObject
   })
  token.sign(jwtKey)
  return $token

proc validateLogin*(db : DbConn, userName, email, password : string, aesKey = getAesKey())  : Result[User, QBetExceptions] {.gcsafe.} =
  let user = getUserByUsername(db, userName)
  if user.isNone():
    return err(UserNotFound)
  let existingUser = user.get()
  if existingUser.email != email:
    return err(EmailDoesNotMatch)
  let userPassword = decryptPassword(existingUser, aesKey)
  if userPassword != password:
    return err(IncorrectPassword)
  else:
    return ok(existingUser)

when isMainModule:
  let db = makeNewDbConn()
  profile db, "test", 1, 0:
    doAssert(1 != 1)
