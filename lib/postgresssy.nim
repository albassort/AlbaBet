import db_connector/db_postgres
import strutils
import times
import ../util/cheaporm
import std/options
import ./cryptography
import strutils
import results
import Json
import sugar
import sequtils
import std/algorithm
import jsony
import tables
export db_postgres
type
  User* = object of RootObj
    userRowId* : int
    userId* : string
    displayName* : string
    username* : string
    password* : string
    saltIv* : string
    accountCreationTime* : DateTime
    email* : string
    idVerified* : bool
    isActive* : bool
    isAdminProtected* : bool
    pgpPubKey* : Option[string]
    specialRoles* : seq[string]
    promoCodesOwned*: seq[string]
    promoCode*: Option[string]
    isInfluencer*: bool
    influencerLinks*: JsonNode
  UserDepositEvent* = object
    rowId* : int
    userRowId* : int
    timeStarted* : DateTime
    receivingAddress* : string
    coinType* : string
    priceUsdATOTS* : float
    totalValue* : float
    depositAmount* : float
    resultGems* : uint64
    finished* : bool
    expired* : bool
    timeEnded* : Option[DateTime]
    preBetId* : Option[int]
  UserWithdrawalEvent* = object
    rowId* : int
    userRowId* : int
    withdrawalTarget* : int
    time* : Datetime
    isComplete* : bool
    isActive* : bool
    totalGems* : int
    groupingStrategy* : string
    confTargets* : Option[uint]
    priceUsdATOTS* : float
    timeCompleted* : Option[DateTime]
  WithdrawalTargets* = object
    rowId* : int
    userRowId* : int
    withdrawalType* : string
    TimeAdded* : DateTime
    creditCardBlock* : Option[string]
    creditCardBlockIv* : Option[string]
    cryptoAddress*  : Option[string]
    name* : string
    isActive* : bool
  Match* = object
    rowId* : int
    matchId* : string
    title* : string
    description* : string
    timeCreated* : Unix
    timeToOpen* : Unix
    isComplete* : bool
    options* : seq[string]
    # Base64
    optionsImages* : seq[string]
    numOfOptions* : int
    timeEnded* : Unix
    commissionPercentage* : float
    isActive* : bool
    metaData* : JsonNode
  OpenMatches* = object
    rowId* : int
    matchId* : string
    title* : string
    description* : string
    timeCreated* : Unix
    timeToOpen* : Unix
    isComplete* : bool
    options* : seq[string]
    # Base64
    optionsImages* : seq[string]
    numOfOptions* : int
    timeEnded* : Unix
    commissionPercentage* : float
    isActive* : bool
    metaData* : JsonNode
    gems* : seq[float64]
  MatchMetaData* = object
    percentageOfTotal : float
    returnRate : float
    totalOnBet : int
    choiceIndex : int
    accountsBetting : int
  GeneralProfile* = object
    rowid*: int64
    blockname*: string
    timestart*: DateTime
    params*: Option[JsonNode]
    timeend*: Option[DateTime]
    successful*: Option[bool]
    discordmessagesent*: bool
    discordmessage*: Option[string]
    discordchannel*: Option[float64]
  DbExceptions* = enum
    UserNotFound,
    InsufficientFunds,
    InvalidChoice,
    InvalidMatch,
    UnkownError
  PortableException* = object
    message* : string
    foundException* : Exception
  DepositPreBet* = object
    rowid*: int64
    timecreated*: DateTime
    matchId*: int64
    userRowId*: int64
    choiceIndex*: int64
    gemsBet*: uint64
    betId* : Option[int]
    anonymous* : bool
  Pots* = object
    rowid*: int64
    timecreated*: DateTime
    matchid*: int64
    userrowid*: int64
    choiceindex*: int64
    gemsbet*: float64
    anonymous*: bool
    pinned*: bool
    pinnedlength*: int64
    PromoCode* : string
  IdVerificationPictures* = object
    rowid* : int
    userRowId* : int
    Time* : Unix
    FirstPhoto* : string
    SecondPhoto* : string
    IsPending* : bool
  UserLoginEvent* = object
    rowId* : int
    userRowId* : int
    loginTime* : Unix
    IpAddress* : string
    RequestHeader* : JsonNode
    LoginTokenRowId* : int
  UserInboxMessages* = object
    rowid*: int64
    time*: DateTime
    recipient*: int64
    header*: string
    body*: string
    relatedinquiry*: Option[int64]
    readnotification*: bool
    readinbox*: bool
    timenotificationread*: Option[DateTime]
    timeinboxread*: Option[DateTime]
    author*: string
    parentid*: Option[int64]
    toadmin*: bool
    canreply*: bool

  Inquiry* = object
    rowid*: int64
    time*: DateTime
    userrowid*: Option[int64]
    viewed*: bool
    viewtime*: Option[DateTime]
    complete*: bool
    completetime*: Option[DateTime]
    category*: string
    subject*: string
    body*: string
    email*: string


template formPortableException() : PortableException =
  let e = getCurrentException()
  let msg = getCurrentExceptionMsg()
  PortableException(message : msg, foundException: e[])

proc makeNewDbConn*() : DbConn =
  return db_postgres.open("/run/postgresql", "new_user", "password", "qbet")
const preBetInsert = sql"""
    insert into bets.DepositPreBet(MatchId, UserRowid, ChoiceIndex, GemsBet, Anonymous) VALUES (?,?,?,?,?) returning rowid
"""
const UsernameInsert = sql"""insert into private.Users(
                DisplayName,
                UserName,
                Password,
                SaltIv,
                Email,
                IdVerified)
    values(?, ?, decode(?, 'hex'), decode(?, 'hex'), ?, false) returning *
  """

const adminInsert* = sql"""insert into private.Users(
                DisplayName,
                UserName,
                Password,
                SaltIv,
                Email,
                IdVerified,
                IsAdminProtected,
                PGPPubKey)
    values(?, ?, decode(?, 'hex'), decode(?, 'hex'), ?, false, true, ?) returning *
  """

const passordAttemptInsert = sql"""insert into private.FailedLoginAttempt(
    IpAddress, Headers, UserName, Password, SaltIv, Email)
    values(?, ?, ?, decode(?, 'hex'), decode(?, 'hex'), ?) returning Rowid
  """

const getUser = sql"select * from private.Users where Username = ? and IsActive = true"

const getUserByUserId = sql"select * from private.Users where Rowid = ? and IsActive = true"

const bisqPriceQuery = sql"select price from private.BisqPrice where cointype = ? order by time desc LIMIT 1;"

const setDepositState = sql"""
      UPDATE private.UserDepositEvent
      SET
          Finished = ?,
          Expired = ?,
          TimeEnded = UTC()
      WHERE RowId = ? returning RowId
  """

const setWithdrawalStatePrepared = sql"""
      UPDATE private.UserWithdrawalEvent
      SET
          IsComplete = ?,
          IsActive = ?,
          TimeCompleted = UTC()
      WHERE RowId = ? returning RowId
  """
const balanceChangeInsert = sql"""
insert into private.UserGemBalanceChange
    (UserRowId, Gems,
    DepositRowId, WithdrawalRowId, PotRowId, MatchWinningRowId, MiscCause)
values (?,?,
    NULLIF(?, -1),
    NULLIF(?, -1),
    NULLIF(?, -1),
    NULLIF(?, -1),
    NULLIF(?, '')
) returning RowId;
"""

const insertGeneralProfile = sql"""
insert into Profiling.GeneralProfile(
    BlockName, TimeStart,
    Params, TimeEnd,
    Successful, DiscordMessageSent,
    DiscordMessage, DiscordChannel, ExceptionText
) VALUES
(
?, to_timestamp(?) AT TIME ZONE 'UTC',
NULLIF(?, '{}'::jsonb), to_timestamp(?) AT TIME ZONE 'UTC',
?, ?,
NULLIF(?, ''), NULLIF(?, 0::decimal), NULLIF(?, '')
)

"""

const withdrawlEventSingle = sql"""insert into
  private.UserWithdrawalEvent(
  UserRowId, WithdrawalTarget, TotalGems, GroupingStratagy, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'single', ?, ?) returning *"""

const withdrawlEventGroup = sql"""insert into
  private.UserWithdrawalEvent(
  UserRowId, WithdrawalTarget, TotalGems, GroupingStratagy, ConfTarget, PriceUsdATOTS)
  values (?,?,?, 'group', ?, ?) returning *"""

const addCrytpoWithdrawlTarget = sql"""insert into private.WithdrawalTargets(UserRowId, Type, CryptoAddress, Name) Values(?,?,?,?) returning rowid """

const insertImage* = sql"""
INSERT INTO meta.Images(Sha1Sum, Image, ImageFormat, VanityUrl) VALUES (?, ?, ?, NULLIF(?, '')) on Conflict(VanityUrl) do Update 
set Image = excluded.Image, 
Sha1Sum = excluded.Sha1Sum, 
ImageFormat = excluded.ImageFormat
"""

const getUserGemsPrepared = sql"select Gems from private.UserData where RowId = ?"

const insertOutgoingTransaction = sql"""
insert into private.OutgoingTransaction
(WithdrawalEventId, PriceUsdATOTS, CoinType,
CoinValue, ValueUsd, TransactionId,
ValueUsdAtGeneration, FeeValueUsd)
VALUES (?, ?, ?,    ?, ?, ?,   ?, ?) returning RowId
"""

const insertTransactionLog = sql"""
insert into private.TransactionData(Fee, NumberOfOutputs, Transaction, TxId, OutputTotal) VALUES(?,?,?,?, ?) returning RowId
"""

const depositEvent = sql"""INSERT INTO private.UserDepositEvent
  (userRowId, TimeStarted, receivingAddress, CoinType, PriceUsdATOTS, ValueATOTS, DepositAmount, ResultGems, preBetId)
  Values(?, UTC(), ?, ?, ?, ?, ?, ?, NULLIF(?, -1)) RETURNING RowId
  """

const insertMatch* = sql"""
    insert into bets.Match(

    Title, Description, Options, OptionsImages, NumberOfOptions,CommissionPercent, TimeToClose, MetaData)
    VALUES (?, ?, ?, ?, ?, ?, TO_TIMESTAMP(?) AT TIME ZONE 'UTC', ?)  returning rowid"""

const allocateBetPrepared = sql"select AllocateBet(?,?,?,?,?)"

const generateRandomBetsPrepared = sql"""
                SELECT AllocateBet(RowId, ?, PRIVATE.RAND(?), PRIVATE.Rand(Floor(gems / 100)))
                FROM   PRIVATE.userdata
                WHERE  gems != 0;
"""

const insertToken = sql"""insert into private.TokenIssued(
    UserRowId,
    Token,
    TimeIssued,
    Duration,
    TimeExpires,
    JsonObject
) VALUES (?, ?, ?, ?, ?, ?) returning rowid
""";

const insertInquiry* = sql"""
insert into Meta.Inquiry(UserRowId, Category, Subject, Body, Email) 
VALUES(NULLIF(?, -1), ?, ?, ?, ?) RETURNING ROWID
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
    ok parseInt db.getRow(setDepositState, finished, expired, rowid)[0]

proc commitBalanceChange*(db : DbConn, userRowId : int, gems : float64 | SomeInteger,
    depositRowId = -1,
    withdrawalRowId = -1, potRowId = -1,
    matchWinningRowId = -1, miscReason = "") : Result[int, PortableException] =

      ok parseInt db.getRow(balanceChangeInsert,  userRowId, gems,
      depositRowId, withdrawalRowId, potRowId, matchWinningRowId, miscReason)[0]


proc addCryptoWithdrawalTarget*(db : DbConn, userRowId, : int, coinType : string,  address : string, name : string) : Result[int, PortableException]  =
    ok parseInt db.getRow(addCrytpoWithdrawlTarget, userRowId, coinType, address, name)[0]

proc createWithdrawalEventSingle*(db : DbConn, userRowId : int, withdrawlTarget : int, gems, confTarget : uint, coinToUsd = 1.0) : Result[UserWithdrawalEvent, PortableException]  =
    ok getRowTyped[UserWithdrawalEvent](db, withdrawlEventSingle, userRowId, withdrawlTarget, gems, confTarget, coinToUsd).get()

proc createWithdrawalEventGroup*(db : DbConn, userRowId : int, withdrawlTarget : int, gems : uint, confTarget : int ,coinToUsd = 1.0) : Result[UserWithdrawalEvent, PortableException]  =
    ok getRowTyped[UserWithdrawalEvent](db, withdrawlEventGroup, userRowId, withdrawlTarget, gems, confTarget, coinToUsd).get()

proc insertTransaction*(db : DbConn, fee : float, NumOfOutputs : uint, transaction : JsonNode, Txid : string, totalOutput : float) : Result[int, PortableException]  =
    ok parseInt db.getRow(insertTransactionLog, fee, NumOfOutputs, transaction, Txid, totalOutput)[0]

proc insertOutputTransactionCrypto*(db : DbConn, withdrawalId, transactionId : int,
                                  CoinType : string,
                                  UsdPrice, CoinValue, oldValue, fee : float ) : Result[int, PortableException]  =
    ok parseInt db.getRow(insertOutgoingTransaction, withdrawalId, UsdPrice, CoinType, 
    CoinValue, UsdPrice*CoinValue, transactionId, oldValue, UsdPrice * fee )[0]

proc getUsersGems*(db : DbConn, userRowId : int) : Result[float, DbExceptions] =
   let output = db.getRow(getUserGemsPrepared, userRowId)[0]
   if output == "":
     return err(UserNotFound)
   else:
     ok(parseFloat(output))

proc getGemConversionRate*(db : DbConn) : float =
   return parseFloat db.getRow(sql"select GemToBtc from meta.ConfigTable;")[0]

proc setWithdrawalState*(db : DbConn, id : int, isComplete : bool, isActive = true) : Result[int, PortableException] =
  ok parseInt db.getRow(setWithdrawalStatePrepared, isComplete, isActive, id )[0]

proc insertUserDepositEvent*(db : DbConn, userRowId : int, newAddress, coinType : string, currentPrice, depositAmount : float, resultGems : int, preBetId : int = -1) : Result[int, void]  =
  ok parseInt db.getRow(depositEvent, userRowId, newAddress, coinType, currentPrice, depositAmount*currentPrice, depositAmount, resultGems, preBetId)[0]


proc dollarPostgres*[T](a : seq[T]) : string = 
  #I don't actually know why this works. -- It doesn't work in raw psql, so I think its binding to ? which allows this to function. It works for all types that i've tested, strings and integers. It may not work for some. 
  result = "{"
  result.add(a.join(", "))
  result.add("}")

proc `$`[T](a : seq[T]) : string =
  dollarPostgres(a)

proc dollarSqlite*[T](a : seq[T]) : string =
  result = "("
  result.add(a.join(","))
  result.add(")")

proc createNewMatch*(db : DbConn, title, description : string, choices : seq[string], images : seq[string], commission : float, timeToClose : int | int64, metaData = newJNull() ) : Option[int] =
  var json : string
  if metaData.kind == JNull:
    json = "{}"
  else:
    json = metaData.toJson()
  return some parseInt db.getRow(insertMatch, title, description, dollarPostgres choices, dollarPostgres images, choices.len, commission,  timeToClose, metaData)[0]

proc generateRandomBets*(db : DbConn, MatchId,  choiceIndexLength : uint) =
  db.exec(generateRandomBetsPrepared, MatchId, choiceIndexLength)

proc validatePreBet*(db : DbConn, userId : int, matchId, choiceIndex : uint) : bool =
  let user = getRowTyped[User](db, sql"select * from private.users where rowid = ?", userId)

  if user.isNone():
    return false

  let match = getRowTyped[Match](db, sql"select * from bets.match where rowid = ?", matchId)

  if match.isNone():
    return false

  let alreadBet = db.getRow(sql"select choiceIndex from bets.pots where userRowId = ? and matchId = ?", userId, choiceIndex)

  if alreadBet.len != 0 and alreadBet[0] != "" and (parseUInt alreadBet[0]) != choiceIndex:
    return false


  return true


proc allocateBet*(db : DbConn, userId, matchId, choiceIndex : int, gems : uint, anonymous : bool = false) : Result[int, DbExceptions] =

  let userGems = db.getRow(sql"select gems from private.UserData where rowid = ?", userId) 

  if userGems.len == 0 or userGems[0] == "":
    return err UserNotFound
  let totalgems = parseFloat(userGems[0])

  if float(gems) > totalgems:
    return err InsufficientFunds
  
  let alreadBet = db.getRow(sql"select choiceIndex from bets.pots where userRowId = ? and matchId = ?", userId, choiceIndex)

  if alreadBet.len != 0 and alreadBet[0] != "" and (parseInt alreadBet[0]) != choiceIndex:
    return err InvalidChoice

  let user = getRowTyped[User](db, sql"select * from private.users where rowid = ?", userId)
  if user.isNone():
      return err UserNotFound
  let userGot = user.get()

  let promoCode =
    if userGot.promoCode.isNone():
      ""
    else:
      userGot.promoCode.get()

  let match = getRowTyped[Match](db, sql"select * from bets.match where rowid = ?", matchId)

  if match.isNone():
    return err InvalidMatch

  let commission = match.get().commissionPercentage
  
  let postCommission = (float gems)*(1.0-commission/100)
  let potRowId = db.getRow(sql""" 
    INSERT INTO bets.pots (matchid, userrowid, choiceIndex, gemsbet, anonymous, promocode) VALUES
    (?,?,?,?,?,NULLIF(?, '')) returning rowid
  """, matchId, userId, choiceIndex,postCommission, anonymous, promoCode)[0]
  echo potRowId

  db.exec(sql""" 
  insert into  private.UserGemBalanceChange (UserRowId, Gems, PotRowId, Taxed, GemsSpentInternally, GemsTaxed) Values (?,?*-1,?,?,?,?)
  """, userId, gems, potRowId, true, postCommission, (float gems)*(commission/100))

  return ok parseInt potRowId

proc allocatePreBet*(db : DbConn, a : DepositPreBet) : Result[int, DbExceptions] =
  result = allocateBet(db, a.userRowId, a.matchId, a.choiceIndex, a.gemsBet, a.anonymous)
  if result.isOK():
    db.exec(sql"UPDATE bets.DEPOSITPREBET SET BetId = ? where RowId = ?", result.get(), a.rowid)

proc refundBet*(db : DbConn, matchId : int) : int =
  let isComplete = db.getRow(sql"select isComplete from bets.match where rowid = ?", matchId)
  if isComplete.len == 0 or isComplete[0] != "f":
    echo "returning early"
    return

  let resultId = db.getRow(sql"""insert into bets.MatchResult(MatchId, Outcome, LargestBetter, TotalGemsBet, TotalBetters, AveragePerBetter, TotalGemsBetByCatagory) values  (?, 0, 1, 0,0,0,ARRAY[0,0]) returning rowid;""", matchId)[0]

  db.exec(sql"""
    insert into private.UserGemBalanceChange(Gems, UserRowId, MatchWinningRowId, MiscCause)
  select Gems*-1, pots.UserRowId, ?, 'refund' from private.UserGemBalanceChange join bets.pots on pots.rowId = potRowId where matchId = ?
""", resultId, matchId)
 
  db.exec(sql"""update bets.Match set isComplete = true where rowId = ? """, matchId)
  
  return parseInt resultId

proc endMatch*(db : DbConn, matchId, winningChoice : int, userId = 0) : Result[int, void] =
  let matchData = getRowTyped[Match](db, sql"select * from bets.Match where rowId = ?", matchId).get()
  if matchData.isComplete:
    #match already judged
    echo "ALREADY DONE"
    return err()

  var totals = newSeq[float64](matchData.numOfOptions)
  for x in fastRowsTyped[(uint, float)](db, sql"""
      select choiceIndex, sum(gemsBet) from bets.pots where MatchId = ? group by choiceIndex
    """, matchId):
      let (choice, gems) = x.get()
      totals[choice-1] = gems
  #TODO: make this work for 3 choices or more
  if totals.any(x=> x==0) or winningChoice == 0:
    let refund = refundBet(db, matchId)
    echo "Refunded"
    return ok(refund) 

  let total = totals.foldl(a+b)
  let winningTotal = totals[winningChoice-1]
  let winningRatio = int(total) / int winningTotal
  let portions = fastRowsTyped[(int, float64, float64)](db, sql"""select userRowId, sum(GemsBet)*?, sum(GemsBet) from  bets.pots where MatchId = ? and ChoiceIndex = ? group by userRowId""", winningRatio, matchId, winningChoice).toSeq().map(x=>x.get())
  echo portions 
  if portions.len == 0:
    echo "no winnings..."
    return err()
  let topBetter = portions.sorted((x,y)=> cmp(x[2], y[2])).reversed()[0][0]

  db.exec(sql"UPDATE bets.Match SET isComplete = true where rowId = ?", matchId)

  let matchResultRowId = parseInt db.getRow(sql"""
    insert into bets.MatchResult(
    MatchId, Outcome, LargestBetter, TotalGemsBet, TotalBetters,
    AveragePerBetter, TotalGemsBetByCatagory, Judge)
    Values(?, ?, ?, ?, ?, ?, ?, NULLIF(?, 0)) returning rowId
    
    """,
    matchId, winningChoice, topBetter, total, len(portions), int(total)/len(portions), $totals, userId)[0]

  for (userId, winning, originalSum) in portions:
    discard commitBalanceChange(db, int userId, winning, matchWinningRowId = matchResultRowId) 

  echo db.getRow(sql"select TaxResults(?);", matchId)

  return ok(matchResultRowId)


proc insertPasswordAttempt*(db : DbConn, ip, username, password, saltiv, email : string, headers : Table[string, string]) : Option[int] =
  try:
    let row = db.getRow(passordAttemptInsert, ip, toJson headers, username, password.toHex(), saltiv.toHex(), email)
    return some parseint(row[0])
  except:
    none[int]()

proc logJWT*(db : DbConn,
  userRowId : int, token : string, startTime, expireTime : DateTime, duration : int, data : JsonNode) : int =

  return parseInt db.getRow(insertToken,
    userRowId, token,  startTime, duration, expireTime, data )[0]

proc getUserByRowid*(db : DbConn, id : int) : Option[User] =
  return getRowTyped[User](db, getUserByUserId, id)

proc getMatchData(db : DbConn, matchId : int, choiceIdToName : var TableRef[int, string]) : Table[string, MatchMetaData]=

  let matchData = getRowTyped[Match](db, sql"select * from bets.match where rowId = ?", matchId).get()

  let betData = fastRowsTyped[(int, int, int)](db, sql"select sum(gemsbet), choiceIndex, count(*) from bets.pots where matchId = ? group by choiceIndex", matchId).toSeq().map(x=>x.get())
  let totalGems = betData.map(x=>x[0]).foldl(a+b)
  var indicesWithData : seq[int]

  for (gemsBet, choiceIndex, totalPeople) in betData:
    let returnRate = totalgems / gemsBet
    let name = matchData.options[choiceIndex-1]
    let percentage = (gemsBet / totalGems)*100
    let matchMeta = MatchMetaData(
      percentageOfTotal : percentage,
      returnRate : returnRate,
      totalOnBet : gemsBet,
      choiceIndex : choiceIndex,
      accountsBetting : totalPeople
    )
    indicesWithData.add(choiceIndex)
    result[name] = matchMeta

  for x in 1 .. matchData.numOfOptions:
    if x notin indicesWithData:
      let name = matchData.options[x-1]
      result[name] = MatchMetaData()
      result[name].choiceIndex = x

  for (x,y) in result.pairs:
    choiceIdToName[y.choiceIndex] = x

proc estimateReturn*(db : DbConn, gems : uint, matchIndex, choiceIndex : uint) : int =
  var indexToName = newTable[int, string]()
  echo ("MATCHINDEX:", matchIndex)
  let metaData = getMatchData(db, int matchIndex, indexToName)
  let nameIndex = indexToName[int choiceIndex]
  let meta = metaData[nameIndex]
  echo meta.returnRate
  let boosted = float(gems)*meta.returnRate
  return int(boosted)

proc insertPreBet*(db : DbConn, matchId, userRowId, choiceIndex : int, gemsBet : uint64, anonymous : bool = false) : int =
  parseInt db.getRow(preBetInsert, matchId, userRowId, choiceIndex, gemsBet, anonymous)[0]

proc insertProfile*(db : DbConn, blockName : string, timeStart : DateTime = now(), successful = false, discordMessageSent : bool = false,
  discordData = ("", uint64(0)), timeEnd = fromUnix(0), jsonData : string, exceptionText = "") =

  let timeEndedStr =
    if timeEnd.toUnix() == 0:
      "-1"
    else:
      $timeEnd.toUnix()

  let startTime = uint64(timeStart.utc().toUnix())


  db.exec(insertGeneralProfile,
    blockName, startTime,
    jsonData, timeEndedStr,
    successful, discordMessageSent,
    discordData[0], discordData[1], exceptionText)

  echo "!"
  #db.exec(insertGeneralProfile)



import random
randomize()
when isMainModule:
  let db = makeNewDbConn()
  let rows = db.getAllRows(sql"select matchId from bets.pots where userRowId = 1055 group by matcHId ").map(x=> parseInt x[0])
  for i in rows:
    echo i
    echo endMatch(db, 1707  , 1)
  echo "!"
#[]
  let test = @["Really Cool Guy1"]
  echo db.getAllRows(sql"select * from bets.match where options && ?", dollarPostgres test)
  discard
  let db = makeNewDbConn()
  let now = int now().utc().toTime().toUnix()
  let matchId = createNewMatch(db, "!#$", "test", @["a","b"], @["!", "!"], 3.0, now+200000).get()
  echo matchId
  echo db.getRow(sql"select MatchId from bets.Match where rowid = ? ", matchId)
  ]#
