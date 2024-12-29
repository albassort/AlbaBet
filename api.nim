import lib/[postgresssy, btccode, cryptography, cheaporm]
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
type
  QBetExceptions = enum
    SignupError, PassWordWrongSize, DisplayWrongSize,
    UserNameWrongSize,
    DisplayNameTaken, MiscError, UncaughtException,
    UserNameTaken,
    TargetNotFound, TargetDoesntMatchUser, InsufficientGems, InsufficientGemsCrirical
    UserNotFound, WithdrawalFundingError,
    WithdrawalMethodNotSupported,
    MissingConfTarget, NoWithdrawalType, IncorrectWithdrawalType,
    insufficientFunds, TransactionTriedToSend, UnsupportedCrypto
  WithdrawalType* = enum
    NotCrypto, Group, Single, Special
  Deposit = object
    address : string
    amount : float
  SupportedCrypto = enum
    BTC = "BTC"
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

proc formatForPostgres(a : DateTime) : string =
  return a.format("yyyy-MM-dd HH:mm:ss.ffffff")

proc convertGemsToBTC(gems : int) : float =
    return getGemConversionRate()*float(gems)

let aesKeyRaw = "Temporary"
let aesKeyArray = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 64)
let aesKey = $(aesKeyArray.raw.map(x=>char(x))).join("")
const displayNameSearch = sql"select * from private.Users where DisplayName = ?"
const userNameSearch = sql"select * from private.Users where UserName = ?"

proc signUp*(userName, displayName, password, email : string) : Result[void, QBetExceptions] =
  if 3 >= displayName.len  or displayName.len >= 26:
    return err DisplayWrongSize
  if 8 >= password.len or password.len >= 128:
    return err PassWordWrongSize
  if 3 >= userName.len or userName.len >= 26:
    return err UserNameWrongSize

  let isUserNameTaken = db.getRow(displayNameSearch, displayName)[0] != ""
  let isDisplayNameTaken = db.getRow(userNameSearch, displayName)[0] != ""
  echo isUserNameTaken
  if isUserNameTaken:
    return err UserNameTaken
  if isDisplayNameTaken:
    return err DisplayNameTaken
  let encrypted = encryptPassword(password, aesKey)
  insertNewUser(userName, displayName, encrypted.passwordCipher, encrypted.ivCipher, email)
  ok()

proc createDepositInteraction*(user: User, gems : uint64, cryptoCurrency : string) : Deposit =
  let totalBtc = convertGemsToBTC(int(gems))
  let currentPrice = getLatestCoinPrice("BTC")
  let x = now().utc
  let timeStamp = formatForPostgres x
  let fuck =  &"{user.userId}-{timeStamp}"
  let newAddress = getNewAddress(client, fuck, BECH32).resultObject.getStr()

  db.exec(sql"""INSERT INTO private.UserDepositEvent
    (UserId, TimeStarted, RecievingAddress, CoinType, PriceUsdATOTS, DepositAmount, ResultGems)
    Values(?, UTC(), ?, 'BTC', ?, ?, ?)""", user.userId, newAddress, totalBtc*currentPrice, totalBtc, gems)

  return Deposit(address : newAddress, amount : totalBtc)

proc validateDeposits*(client : BTCClient, db : DbConn, a : UserDepositEvent) {.gcsafe.} =
  let currentTime = now().utc
  let hours = initDuration(hours = 2)
  if currentTime < a.timeStarted+hours:
    discard judgeDeposit(true, false, a.rowid)
    return

  var addressFound : BTCResponse
  {.gcsafe.}:
    addressFound = listReceivedByAddress(client, 2, addressFilter = some(a.recievingAddress))
  if addressFound.resultObject.len == 0:
    return
  let amountDeposited = addressFound.resultObject[0]["amount"].getFloat()
  if a.depositAmount > amountDeposited:
    return
  discard judgeDeposit(true, true, a.rowid)
  discard commitBalanceChange(a.userRowId, a.resultGems, a.rowId, "deposit")

proc judgeAllDeposits*(client : BTCClient, db : DbConn) {.gcsafe.} =
  for row in fastRowsTyped[UserDepositEvent](db, sql"Select * from private.UserDepositEvent where finished = false"):
    if row.isSome():
      validateDeposits(client, db, row.get())

proc createWithdrawalInteraction*(userRowId : int, target : int, gems : uint, depositType = NotCrypto ) : Result[void, QBetExceptions] =
  let gems = int(gems)
  let targetValidate = getRowTyped[WithdrawalTargets](db, sql"select * from private.WithdrawalTargets where rowid = ? and userRowId = ?", target, userRowId)
  if targetValidate.isNone():
    return err(TargetNotFound)

  let gemsBalance = getUsersGems(userRowId)
  if gemsBalance.isErr():
    return err(UserNotFound)
  if gems > gemsBalance.get():
    return err(InsufficientGems)
  var withdrawalId : int

  case depositType
    of NotCrypto, Special:
      discard
    of Group:
      let coinType = targetValidate.get().coinType.get()
      let price = getLatestCoinPrice(coinType)
      withdrawalId = createWithdrawalEventGroup(userRowId, target, uint(gems), 6, price).get()
    of Single:
      ## TODO: Make conf target configurable
      let coinType = targetValidate.get().coinType.get()
      let price = getLatestCoinPrice(coinType)
      withdrawalId = createWithdrawalEventSingle(userRowId, target, uint(gems), 6, price).get()
  echo withdrawalId
  discard commitBalanceChange(userRowId, gems * -1, withdrawalId, "withdrawal")
  ok()

proc validateSingleWithdrawalCrypto(a : UserWithdrawalEvent) : Result[void, QBetExceptions] =
  let targetAddress = db.getRow(sql"select Type, CryptoAddress from private.WithdrawalTargets where rowid = ? and userRowId = ?", a.withdrawalTarget, a.userRowId)
  var withdrawalType : SupportedCrypto
  try:
    withdrawalType = parseEnum[SupportedCrypto](targetAddress[0])
  except:
    return err UnsupportedCrypto

  let address = targetAddress[1]
  echo address
  if a.confTargets.isNone():
    echo a
    return err(MissingConfTarget)

  if targetAddress[0] == "":
    return err(TargetNotFound)

  if a.cryptoWithdrawalType.isNone():
    return err(NoWithdrawalType)

  if a.cryptoWithdrawalType.get() != "single":
    return err(IncorrectWithdrawalType)

  let gems = getUsersGems(a.userRowId)
  if gems.isErr():
    return err(UserNotFound)
  if -1 >= gems.get():
    return err(InsufficientGemsCrirical)
  case withdrawalType:
    of BTC:
      ##TODO: PROBABLY MAKE A price in the row.
      let withdrawalAmount = convertGemsToBTC(a.totalGems)
      let rawTransaction = createSingleTransaction(address, withdrawalAmount, a.confTargets.get())

      if rawTransaction.isErr():
        print rawTransaction
        return err(insufficientFunds)

      let hex = rawTransaction.get().resultObject["hex"].getStr()
      let fee = rawTransaction.get().resultObject["fee"].getFloat()

      let signed = signRawTransactionWithWallet(client, hex)
      if signed.errorCode != RpcNoError:
        return err TransactionTriedToSend

      let signedHex = signed.resultObject["hex"].getStr()
      let outputTransaction = sendRawTransaction(client, signedHex)
      if outputTransaction.errorCode != RpcNoError:
        return err TransactionTriedToSend
      let resultTxid = outputTransaction.resultObject.getStr()

      let decodedTransaction = decoderawtransaction(client, signedHex).resultObject
      let txRowId = insertTransaction(fee, uint 1,
          decodedTransaction, resultTxid).get()
      let btcPrice = getLatestCoinPrice("BTC")

      echo insertOutputTransactionCrypto(a.rowId, txRowId, "BTC", btcPrice, withdrawalAmount, withdrawalAmount*a.priceUsdATOTS ).get()
      echo setWithdrawalState(a.rowId, true, true)
    else:
      return err(WithdrawalMethodNotSupported)
  ok()
proc judgeGroupWithdrawal*(client : BTCClient, db : DbConn) {.gcsafe.} =
  for row in fastRowsTyped[UserWithdrawalEvent](db, sql"Select * from private.UserWithdrawalEvent where IsComplete = false and IsActive = true and CryptoWithdrawalType = 'group'"):
    echo row


when isMainModule:
#  let user = getUserByUsername("Albassort").get()
#  echo createWithdrawalInteraction(user.userId, 1, 1200, Single)
  for row in fastRowsTyped[UserWithdrawalEvent](db, sql"Select * from private.UserWithdrawalEvent where IsComplete = false and IsActive = true"):
    echo validateSingleWithdrawalCrypto(row.get())
