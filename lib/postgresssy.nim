import db_connector/db_postgres
import strutils
import uuid4
import times
import cheaporm
import std/options
import ./cryptography
import strutils
import results
import Json
type
  User* = object
    userId* : string
    displayName* : string
    username* : string
    password* : string
    saltIv* : string
    accountCreationTime* : DateTime
    email* : string
    IdVerified* : bool
  UserDepositEvent* = object
    rowId* : int
    userId* : string
    timeStarted* : DateTime
    recievingAddress* : string
    coinType* : string
    priceUsdATOTS* : float
    depositAmount* : float
    resultGems* : uint64
    finished* : bool
    expired* : bool
    TimeEnded* : Option[DateTime]
  UserWithdrawalEvent* = object
    rowId* : int
    userId* : string
    withdrawalTarget* : int
    time* : Datetime
    isComplete* : bool
    isActive* : bool
    totalGems* : int
    cryptoWithdrawalType* : Option[string]
    confTargets* : Option[uint]
    priceUsdATOTS* : float
  WithdrawalTargets* = object
    rowId* : int
    userId* : string
    coinType* : Option[string]
    TimeAdded* : DateTime
    creditCardBlock* : Option[string]
    creditCardBlockIv* : Option[string]
    cryptoAddress*  : Option[string]

  DbExceptions* = enum
    UserNotFound


proc makeNewDbConn*() : DbConn =
  return db_postgres.open("/run/postgresql", "new_user", "password", "qbet")

let db* = makeNewDbConn()

const UsernameInsert = sql"""insert into private.Users(
                UserId,
                DisplayName,
                UserName,
                Password,
                SaltIv,
                AccountCreationTime,
                Email,
                IdVerified)
    values(?, ?, ?, decode(?, 'hex'), decode(?, 'hex'), timezone('UTC', NOW()), ?, false)
  """
const getUser = sql"select * from private.Users where Username = ?"

const bisqPriceQuery = sql"select * from private.BisqPrice where cointype like ? order by time desc LIMIT 1;"

const setDepositState = sql"""
      UPDATE private.UserDepositEvent
      SET
          Finished = ?,
          Expired = ?,
          TimeEnded = timezone('UTC', NOW())
      WHERE RowId = ? returning RowId
  """

const setWithdrawalStatePrepared = sql"""
      UPDATE private.UserWithdrawalEvent
      SET
          IsComplete = ?,
          IsActive = ?
      WHERE RowId = ? returning RowId
  """
const balanceChangeInsert = sql"""insert into
    private.UserGemBalanceChange(UserId, Gems, EventCause, EventCauseTable) values (?,?,?,?) returning RowId"""

const withdrawlEventSingle = sql"""insert into
  private.UserWithdrawalEvent(
  UserId, WithdrawalTarget, TotalGems, CryptoWithdrawalType, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'single', ?, ?) returning rowid"""

const withdrawlEventGroup = sql"""insert into
  private.UserWithdrawalEvent(
  UserId, WithdrawalTarget, TotalGems, CryptoWithdrawalType, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'group', ?, ?) returning rowid"""

const addCrytpoWithdrawlTarget = sql"""insert into private.WithdrawalTargets(Userid, Type, CryptoAddress) Values(?,?,?) returning rowid """

const getUserGemsPrepared = sql"select Gems from private.UserData where UserId = ?"

const insertOutgoingTransaction = sql"""
insert into private.OutgoingTransaction(WithdrawalEventId, PriceUsdATOTS, CoinType, CoinValue, ValueUsd, TransactionId, ValueUsdAtGeneration) VALUES (?, ?, ?, ?, ?,?, ?) returning RowId
"""

const insertTransactionLog = sql"""
insert into private.TransactionData(Fee, NumberOfOutputs, Transaction, TxId) VALUES(?,?,?,?) returning RowId
"""

proc insertNewUser*(userName, displayName, passwordBlock, saltIv, email : string) =
  db.exec(UsernameInsert, uuid4(), displayName, userName, passwordBlock.toHex(), saltIv.toHex(), email)

proc getUserByUsername*(userName : string) :  Option[User] =
  return getRowTyped[User](db, getUser, userName)

proc getLatestCoinPrice*(a : string) : float64 =
  return parseFloat(getRow(db, bisqPriceQuery, a)[0])

proc decryptPassword*(a : User, aesKey : string) : string =
  let encrypted = EncryptedPassword(
    passwordCipher : parseHexStr a.password[2 .. ^1],
    ivCipher : parseHexStr a.saltIv[2 .. ^1]
  )

  return decryptPassword(encrypted, aesKey)

proc judgeDeposit*(finished, expired : bool, rowid : int) : Result[int,  CatchableError] =
  try:
    return ok parseInt db.getRow(setDepositState, finished, expired, rowid)[0]
  except CatchableError as e:
    return err(e[])

proc commitBalanceChange*(userId : string, gems : SomeInteger, foreginKeyRow : int, causeTable : string) : Result[int,  CatchableError] =
  try:
    ok parseInt db.getRow(balanceChangeInsert,  userId, gems, foreginKeyRow, causeTable)[0]
  except CatchableError as e:
    return err(e[])
proc addPaymentCrypto*(userId, coinType, address : string) : Result[int,  CatchableError]  =
  try:
    ok parseInt db.getRow(addCrytpoWithdrawlTarget, userId, coinType, address)[0]
  except CatchableError as e:
    return err(e[])
proc createWithdrawalEventSingle*(userId : string, withdrawlTarget : int, gems, confTarget : uint, coinToUsd = 1.0) : Result[int,  CatchableError]  =
  try:
    ok parseInt db.getRow(withdrawlEventSingle, userId, withdrawlTarget, gems, confTarget, coinToUsd)[0]
  except CatchableError as e:
    return err(e[])
proc createWithdrawalEventGroup*(userId : string, withdrawlTarget : int, gems : uint, confTarget : int ,coinToUsd = 1.0) : Result[int,  CatchableError]  =
  try:
    ok parseInt db.getRow(withdrawlEventGroup, userId, withdrawlTarget, gems, confTarget, coinToUsd)[0]
  except CatchableError as e:
    return err(e[])
proc insertTransaction*(fee : float, NumOfOutputs : uint, transaction : JsonNode, Txid : string) : Result[int,  CatchableError]  =
  try:
    ok parseInt db.getRow(insertTransactionLog, fee, NumOfOutputs, transaction, Txid)[0]
  except CatchableError as e:
    return err(e[])
proc insertOutputTransactionCrypto*(withdrawalId, transactionId : int,
                                  CoinType : string,
                                  UsdPrice, CoinValue, oldValue : float ) : Result[int,  CatchableError]  =
  try:
    ok parseInt db.getRow(insertOutgoingTransaction, withdrawalId, UsdPrice, CoinType, CoinValue, UsdPrice*CoinValue,transactionId,oldValue )[0]
  except CatchableError as e:
    return err(e[])
proc getUsersGems*(userid : string) : Result[int, DbExceptions] =
   let output = db.getRow(getUserGemsPrepared, userId)[0]
   if output == "":
     return err(UserNotFound)
   else:
     ok(parseInt(output))

proc getGemConversionRate*() : float =
   return parseFloat db.getRow(sql"select GemToBtc from meta.ConfigTable;")[0]

proc setWithdrawalState*(id : int, isComplete : bool, isActive = true) : Result[int, CatchableError] =
  try:
    ok parseInt db.getRow(setWithdrawalStatePrepared, isComplete, isActive, id )[0]
  except CatchableError as e:
    return err(e[])
