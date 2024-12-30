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
import sets
type
  QBetExceptions* = enum
    SignupError, PassWordWrongSize, DisplayWrongSize,
    UserNameWrongSize,
    DisplayNameTaken, MiscError, UncaughtException,
    UserNameTaken,
    TargetNotFound, TargetDoesntMatchUser, InsufficientGems, InsufficientGemsCrirical
    UserNotFound, WithdrawalFundingError,
    WithdrawalMethodNotSupported,
    MissingConfTarget, NoWithdrawalType, IncorrectGroupingStratagy,
    insufficientFunds, TransactionTriedToSend, UnsupportedWithdrawalMethod,
    MissingAddressForCryptoWithdrawal, DisplayNameCannotEqualUserName,
    PasswordCannotBePublic, FailedToInsertUser, NotFundedEnough, FailedToChangeRow,
    FailedToChangeBalance, BTCAddressNotFound, DepositTimeOut, FailedToInsertTransaction, FailedToInsertOutgoing
  GroupingStratagy* = enum
    NotCrypto, Group, Single, Special
  Deposit* = object
    address* : string
    amount* : float
  WithdrawalMethod* = enum
    BTC = "BTC"
  CryptoClients* = object
    btc* : BTCClient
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
  echo (text, getMonoTime()-t1)


proc formatForPostgres(a : DateTime) : string =
  return a.format("yyyy-MM-dd HH:mm:ss.ffffff")

proc convertGemsToBTC(db : DbConn, gems : int) : float =
    echo getGemConversionRate(db)
    return getGemConversionRate(db)*float(gems)

proc btcDiv(btcVal, divisor : float) : float =
  let satoshi = btcVal * 100000000.0
  satoshi / divisor

proc getAesKey*() : string =
  let aesKeyRaw = "Temporary"
  let aesKeyArray = argon2("i", aesKeyRaw, "somesaltyman", 5, 4096, 4, 64)
  return $(aesKeyArray.raw.map(x=>char(x))).join("")

let aesKey = getAesKey()
const displayNameSearch = sql"select * from private.Users where DisplayName = ?"
const userNameSearch = sql"select * from private.Users where UserName = ?"

proc signUp*(db : DbConn, userName, displayName, password, email : string) : Result[User, QBetExceptions] =
  if 3 >= displayName.len  or displayName.len >= 26:
    echo (displayName, displayName.len)
    return err DisplayWrongSize
  if 8 >= password.len or password.len >= 128:
    return err PasswordCannotBePublic
  if 3 >= userName.len or userName.len >= 26:
    return err PasswordCannotBePublic

  if userName == displayName:
    return err DisplayNameCannotEqualUserName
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
  let encrypted = encryptPassword(password, aesKey)
  let newUser = insertNewUser(db, userName, displayName, encrypted.passwordCipher, encrypted.ivCipher, email)
  if newUser.isErr():
    return err FailedToInsertUser

  Result[User, QBetExceptions].ok(newUser.get())

proc createDepositInteraction*(clients : CryptoClients, db : DbConn, withdrawalMethod : WithdrawalMethod, user: User, gems : uint64) : Deposit =
  case withdrawalMethod:
    of BTC:
        let t1 = getMonoTime()
        let totalBtc = convertGemsToBTC(db, int(gems))
        echo totalBtc
        let currentPrice = getLatestCoinPrice(db, "BTC")
        echo (currentPrice, totalBtc, totalBtc*currentPrice)
        let x = now().utc
        let fuck =  &"{user.userId}-{x}"

        let newAddress = getNewAddress(clients.btc, fuck, BECH32).resultObject.getStr()

        let insert = insertUserDepositEvent(db, user.userRowId, newAddress, "BTC", currentPrice, totalBtc, int(gems))

        return Deposit(address : newAddress, amount : totalBtc)

proc validateDeposits*(client : BTCClient, db : DbConn, a : UserDepositEvent) : Result[int, QBetExceptions] {.gcsafe.} =
  let currentTime = now().utc
  let hours = initDuration(hours = 2)
  echo(currentTime, a.timeStarted+hours)
  if currentTime > a.timeStarted+hours:
    discard judgeDeposit(db, true, false, a.rowid)
    return err(DepositTimeOut)

  var addressFound : BTCResponse
  {.gcsafe.}:
    addressFound = getreceivedbyaddress(client, a.recievingAddress)
  echo addressFound
  if addressFound.errorCode != RpcNoError:
    return err(BTCAddressNotFound)
  let amountDeposited = addressFound.resultObject.getFloat()

  if a.depositAmount > amountDeposited:
    return err NotFundedEnough

  let depositJudge = judgeDeposit(db, true, true, a.rowid)
  if depositJudge.isErr():
    return err FailedToChangeRow

  let balanceChange = commitBalanceChange(db, a.userRowId, a.resultGems, a.rowId, "deposit")
  if balanceChange.isErr():
      echo judgeDeposit(db, false, false, a.rowid)
      return err FailedToChangeBalance
  else:
    return ok(balanceChange.get())

proc judgeAllDeposits*(client : BTCClient, db : DbConn) {.gcsafe.} =
  let rows = fastRowsTyped[UserDepositEvent](db, sql"Select * from private.UserDepositEvent where finished = false").toSeq()
  for row in rows:
    ## TODO: IMPLEMENT BACKGROUND ERROR HANDLER
    if row.isSome():
      echo validateDeposits(client, db, row.get())

proc createWithdrawalInteraction*(db : DbConn, userRowId : int, target : int, gems : uint, depositType = NotCrypto ) : Result[void, QBetExceptions] =
  let gems = int(gems)
  let targetValidate = getRowTyped[WithdrawalTargets](db, sql"select * from private.WithdrawalTargets where rowid = ? and userRowId = ?", target, userRowId)
  if targetValidate.isNone():
    return err(TargetNotFound)

  let gemsBalance = getUsersGems(db, userRowId)
  if gemsBalance.isErr():
    return err(UserNotFound)
  if gems > gemsBalance.get():
    return err(InsufficientGems)
  var withdrawalId : int

  case depositType
    of NotCrypto, Special:
      return err(WithdrawalMethodNotSupported)
    of Group:
      let coinType = targetValidate.get().withdrawalType
      let price = getLatestCoinPrice(db, coinType)
      withdrawalId = createWithdrawalEventGroup(db, userRowId, target, uint(gems), 6, price).get()
    of Single:
      ## TODO: Make conf target configurable
      let coinType = targetValidate.get().withdrawalType
      let price = getLatestCoinPrice(db, coinType)
      withdrawalId = createWithdrawalEventSingle(db, userRowId, target, uint(gems), 6, price).get()
  echo withdrawalId
  discard commitBalanceChange(db, userRowId, gems * -1, withdrawalId, "withdrawal")
  ok()

proc validateSingleWithdrawal*(clients : CryptoClients, db : DbConn, a : UserWithdrawalEvent) : Result[void, QBetExceptions] =
  let withdrawalTargetValidate = getRowTyped[WithdrawalTargets](db, sql"select * from private.WithdrawalTargets where rowid = ? and userRowId = ?", a.withdrawalTarget, a.userRowId)
  if withdrawalTargetValidate.isNone():
    return err(TargetNotFound)
  let withdrawalTarget = withdrawalTargetValidate.get()
  var withdrawalType : WithdrawalMethod
  try:
    withdrawalType = parseEnum[WithdrawalMethod](withdrawalTarget.withdrawalType)
  except:
    return err UnsupportedWithdrawalMethod

  if a.confTargets.isNone():
    echo a
    return err(MissingConfTarget)


  if a.groupingStratagy != "single":
    return err(IncorrectGroupingStratagy)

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
      ##TODO: PROBABLY MAKE A price in the row.
      let withdrawalAmount = convertGemsToBTC(db, a.totalGems)
      let rawTransaction = createSingleTransaction(clients.btc, address, withdrawalAmount, a.confTargets.get())

      if rawTransaction.isErr():
        print rawTransaction
        return err(insufficientFunds)

      let hex = rawTransaction.get().resultObject["hex"].getStr()
      let fee = rawTransaction.get().resultObject["fee"].getFloat()

      let signed = signRawTransactionWithWallet(clients.btc, hex)
      if signed.errorCode != RpcNoError:
        echo signed
        return err TransactionTriedToSend

      let signedHex = signed.resultObject["hex"].getStr()
      let outputTransaction = sendRawTransaction(clients.btc, signedHex)
      if outputTransaction.errorCode != RpcNoError:
        echo outputTransaction
        return err TransactionTriedToSend
      let resultTxid = outputTransaction.resultObject.getStr()

      let decodedTransaction = decoderawtransaction(clients.btc, signedHex).resultObject
      let txRowId = insertTransaction(db, fee, uint 1,
          decodedTransaction, resultTxid)

      if txRowId.isErr():
        return err FailedToInsertTransaction

      let btcPrice = getLatestCoinPrice(db, "BTC")

      let trans = insertOutputTransactionCrypto(db, a.rowId, txRowId.get(), "BTC", btcPrice, withdrawalAmount, withdrawalAmount*a.priceUsdATOTS, fee)
      if trans.isErr():
        return err FailedToInsertOutgoing
      let stateChange = setWithdrawalState(db, a.rowId, true, true)
    else:
      return err(WithdrawalMethodNotSupported)
  ok()

proc judgeGroupWithdrawal*(client : BTCClient, db : DbConn) {.gcsafe.} =
  for row in fastRowsTyped[UserWithdrawalEvent](db, sql"Select * from private.UserWithdrawalEvent where IsComplete = false and IsActive = true and GroupingStratagy = 'group'"):
    echo row
