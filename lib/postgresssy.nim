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
    userRowId* : int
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
    userRowId* : int
    timeStarted* : DateTime
    recievingAddress* : string
    coinType* : string
    priceUsdATOTS* : float
    totalValue* : float
    depositAmount* : float
    resultGems* : uint64
    finished* : bool
    expired* : bool
    TimeEnded* : Option[DateTime]


  UserWithdrawalEvent* = object
    rowId* : int
    userRowId* : int
    withdrawalTarget* : int
    time* : Datetime
    isComplete* : bool
    isActive* : bool
    totalGems* : int
    groupingStratagy* : string
    confTargets* : Option[uint]
    priceUsdATOTS* : float
  WithdrawalTargets* = object
    rowId* : int
    userRowId* : int
    withdrawalType* : string
    TimeAdded* : DateTime
    creditCardBlock* : Option[string]
    creditCardBlockIv* : Option[string]
    cryptoAddress*  : Option[string]
  DbExceptions* = enum
    UserNotFound
  PortableException* = object
    message* : string
    foundException* : Exception

template formPortableException() : PortableException =
  let e = getCurrentException()
  let msg = getCurrentExceptionMsg()
  PortableException(message : msg, foundException: e[])

proc makeNewDbConn*() : DbConn =
  return db_postgres.open("/run/postgresql", "new_user", "password", "qbet")


const UsernameInsert = sql"""insert into private.Users(
                DisplayName,
                UserName,
                Password,
                SaltIv,
                Email,
                IdVerified)
    values(?, ?, decode(?, 'hex'), decode(?, 'hex'), ?, false) returning *
  """
const getUser = sql"select * from private.Users where Username = ?"

const bisqPriceQuery = sql"select price from private.BisqPrice where cointype = ? order by time desc LIMIT 1;"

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
    private.UserGemBalanceChange(UserRowId, Gems, EventCause, EventCauseTable) values (?,?,?,?) returning RowId"""

const withdrawlEventSingle = sql"""insert into
  private.UserWithdrawalEvent(
  UserRowId, WithdrawalTarget, TotalGems, GroupingStratagy, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'single', ?, ?) returning rowid"""

const withdrawlEventGroup = sql"""insert into
  private.UserWithdrawalEvent(
  UserRowId, WithdrawalTarget, TotalGems, GroupingStratagy, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'group', ?, ?) returning rowid"""

const addCrytpoWithdrawlTarget = sql"""insert into private.WithdrawalTargets(UserRowId, Type, CryptoAddress) Values(?,?,?) returning rowid """

const getUserGemsPrepared = sql"select Gems from private.UserData where RowId = ?"

const insertOutgoingTransaction = sql"""
insert into private.OutgoingTransaction
(WithdrawalEventId, PriceUsdATOTS, CoinType,    CoinValue, ValueUsd, TransactionId,    ValueUsdAtGeneration, FeeValueUsd)
VALUES (?, ?, ?,    ?, ?, ?,   ?, ?) returning RowId
"""

const insertTransactionLog = sql"""
insert into private.TransactionData(Fee, NumberOfOutputs, Transaction, TxId) VALUES(?,?,?,?) returning RowId
"""

const depositEvent = sql"""INSERT INTO private.UserDepositEvent
  (userRowId, TimeStarted, RecievingAddress, CoinType, PriceUsdATOTS, ValueATOTS, DepositAmount, ResultGems)
  Values(?, UTC(), ?, ?, ?, ?, ?, ?) RETURNING RowId
  """

proc insertNewUser*(db : DbConn, userName, displayName, passwordBlock, saltIv, email : string) : Result[User, PortableException] =
  try:
    let result = getRowTyped[User](db, UsernameInsert, displayName, userName, passwordBlock.toHex(), saltIv.toHex(), email)
    return Result[User, PortableException].ok(result.get())
  except CatchableError as e:
    return err(formPortableException())

proc getUserByUsername*(db : DbConn, userName : string) :  Option[User] =
  return getRowTyped[User](db, getUser, userName)

proc getLatestCoinPrice*(db : DbConn, a : string) : float64 =
  return parseFloat(getRow(db, bisqPriceQuery, a)[0])

proc decryptPassword*(a : User, aesKey : string) : string =
  let encrypted = EncryptedPassword(
    passwordCipher : parseHexStr a.password[2 .. ^1],
    ivCipher : parseHexStr a.saltIv[2 .. ^1]
  )

  return decryptPassword(encrypted, aesKey)

proc judgeDeposit*(db : DbConn, finished, expired : bool, rowid : int) : Result[int, PortableException] =
  try:
    return ok parseInt db.getRow(setDepositState, finished, expired, rowid)[0]
  except CatchableError as e:
    return err(formPortableException())

proc commitBalanceChange*(db : DbConn, userRowId : int, gems : SomeInteger, foreginKeyRow : int, causeTable : string) : Result[int, PortableException] =
  try:
    ok parseInt db.getRow(balanceChangeInsert,  userRowId, gems, foreginKeyRow, causeTable)[0]
  except CatchableError as e:
    echo "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA"
    echo getCurrentExceptionMsg()
    return err(formPortableException())

proc addCryptoWithdrawalTarget*(db : DbConn, userRowId, : int, coinType : string,  address : string) : Result[int, PortableException]  =
  try:
    ok parseInt db.getRow(addCrytpoWithdrawlTarget, userRowId, coinType, address)[0]
  except CatchableError as e:
    return err(formPortableException())

proc createWithdrawalEventSingle*(db : DbConn, userRowId : int, withdrawlTarget : int, gems, confTarget : uint, coinToUsd = 1.0) : Result[int, PortableException]  =
  try:
    ok parseInt db.getRow(withdrawlEventSingle, userRowId, withdrawlTarget, gems, confTarget, coinToUsd)[0]
  except CatchableError as e:
    return err(formPortableException())
proc createWithdrawalEventGroup*(db : DbConn, userRowId : int, withdrawlTarget : int, gems : uint, confTarget : int ,coinToUsd = 1.0) : Result[int, PortableException]  =
  try:
    ok parseInt db.getRow(withdrawlEventGroup, userRowId, withdrawlTarget, gems, confTarget, coinToUsd)[0]
  except CatchableError as e:
    return err(formPortableException())
proc insertTransaction*(db : DbConn, fee : float, NumOfOutputs : uint, transaction : JsonNode, Txid : string) : Result[int, PortableException]  =
  try:
    ok parseInt db.getRow(insertTransactionLog, fee, NumOfOutputs, transaction, Txid)[0]
  except CatchableError as e:
    return err(formPortableException())

proc insertOutputTransactionCrypto*(db : DbConn, withdrawalId, transactionId : int,
                                  CoinType : string,
                                  UsdPrice, CoinValue, oldValue : float, fee : float ) : Result[int, PortableException]  =
  try:
    ok parseInt db.getRow(insertOutgoingTransaction, withdrawalId, UsdPrice, CoinType, CoinValue, UsdPrice*CoinValue, transactionId,oldValue, UsdPrice * fee )[0]
  except CatchableError as e:
    return err(formPortableException())
proc getUsersGems*(db : DbConn, userRowId : int) : Result[int, DbExceptions] =
   let output = db.getRow(getUserGemsPrepared, userRowId)[0]
   if output == "":
     return err(UserNotFound)
   else:
     ok(parseInt(output))

proc getGemConversionRate*(db : DbConn) : float =
   return parseFloat db.getRow(sql"select GemToBtc from meta.ConfigTable;")[0]

proc setWithdrawalState*(db : DbConn, id : int, isComplete : bool, isActive = true) : Result[int, PortableException] =
  try:
    ok parseInt db.getRow(setWithdrawalStatePrepared, isComplete, isActive, id )[0]
  except CatchableError as e:
    return err(formPortableException())

proc insertUserDepositEvent*(db : DbConn, userRowId : int, newAddress, coinType : string, currentPrice, depositAmount : float, resultGems : int) : Result[int, PortableException]  =
  try:
    db.exec(depositEvent, userRowId, newAddress, coinType, currentPrice, depositAmount*currentPrice, depositAmount, resultGems)
  except CatchableError as e:
    return err(formPortableException())
