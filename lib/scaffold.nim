import std/json
import std/options
import std/times
type
  userwithdrawalevent* = object
    rowid*: int64
    userrowid*: int64
    withdrawaltarget*: int64
    time*: DateTime
    iscomplete*: bool
    isactive*: bool
    totalgems*: float64
    groupingstratagy*: string
    conftarget*: Option[float64]
    priceusdatots*: float64
    timecompleted*: Option[DateTime]
  users* = object
    rowid*: int64
    userid*: string
    displayname*: string
    username*: string
    password*: seq[byte]
    saltiv*: seq[byte]
    accountcreationtime*: DateTime
    email*: string
    idverified*: bool
    isactive*: bool
    isadminprotected*: bool
    pgppubkey*: Option[string]
    specialroles*: seq[string]
  userdata* = object
    rowid*: Option[int64]
    userid*: Option[string]
    displayname*: Option[string]
    username*: Option[string]
    password*: Option[seq[byte]]
    saltiv*: Option[seq[byte]]
    accountcreationtime*: Option[DateTime]
    email*: Option[string]
    idverified*: Option[bool]
    isactive*: Option[bool]
    isadminprotected*: Option[bool]
    gems*: Option[float64]
  withdrawaltargets* = object
    rowid*: int64
    userrowid*: int64
    typeOf*: string
    timeadded*: DateTime
    creditcardblob*: Option[seq[byte]]
    creditcardblobiv*: Option[seq[byte]]
    cryptoaddress*: Option[string]
    name*: string
    isactive*: Option[bool]
  adminlogincode* = object
    rowid*: int64
    code*: string
    timeissued*: DateTime
    expiretimeseconds*: float64
    isused*: bool
  userdepositevent* = object
    rowid*: int64
    userrowid*: int64
    timestarted*: DateTime
    receivingaddress*: string
    cointype*: string
    priceusdatots*: float64
    valueatots*: Option[float64]
    depositamount*: float64
    resultgems*: float64
    finished*: bool
    expired*: bool
    timeended*: Option[DateTime]
  userloginevent* = object
    rowid*: int64
    userrowid*: int64
    logintime*: DateTime
    ipaddress*: string
    requestheader*: JsonNode
    logintokenrowid*: Option[int64]
  houseprofits* = object
    rowid*: int64
    gems*: float64
    balancechangeid*: Option[int64]
    time*: DateTime
    reason*: Option[string]
  transactionaggregate* = object
    userrowid*: Option[int64]
    cointype*: Option[string]
    coinvalue*: Option[float64]
    recievedafterfees*: Option[float64]
    totalgems*: Option[float64]
    valueusd*: Option[float64]
    valueusdatgeneration*: Option[float64]
    fee*: Option[float64]
    feevalueusd*: Option[float64]
    priceusdcurrent*: Option[float64]
    priceusdold*: Option[float64]
    numberofoutputs*: Option[float64]
    feeperperson*: Option[float64]
    cryptoaddress*: Option[string]
  transactiondata* = object
    rowid*: int64
    time*: DateTime
    fee*: float64
    outputtotal*: Option[float64]
    numberofoutputs*: float64
    transaction*: JsonNode
    txid*: string
  bisqprice* = object
    rowid*: int64
    price*: float64
    time*: DateTime
    cointype*: string
  failedloginattempt* = object
    rowid*: int64
    ipaddress*: string
    headers*: JsonNode
    time*: DateTime
    username*: string
    password*: seq[byte]
    saltiv*: seq[byte]
    email*: string
  usergembalancechange* = object
    rowid*: int64
    userrowid*: int64
    gems*: float64
    depositrowid*: Option[int64]
    withdrawalrowid*: Option[int64]
    potrowid*: Option[int64]
    matchwinningrowid*: Option[int64]
    misccause*: Option[string]
    taxed*: bool
    gemsspentinternally*: Option[float64]
    gemstaxed*: Option[float64]
  outgoingtransaction* = object
    rowid*: int64
    withdrawaleventid*: int64
    priceusdatots*: float64
    cointype*: Option[string]
    coinvalue*: Option[float64]
    valueusd*: float64
    feevalueusd*: float64
    valueusdatgeneration*: float64
    transactionid*: Option[int64]
    time*: DateTime
  tokenissued* = object
    rowid*: int64
    userrowid*: int64
    token*: string
    timeissued*: DateTime
    duration*: float64
    timeexpires*: DateTime
    jsonobject*: JsonNode
    isrevoked*: bool
    timerevoked*: Option[DateTime]
  indexprice* = object
    rowid*: int64
    price*: float64
    time*: DateTime
    cointype*: string
    indexused*: string
