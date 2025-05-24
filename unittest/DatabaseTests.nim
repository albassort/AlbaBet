{.define: regTest.}
import std/unittest
import random
import ../lib/postgresssy
import ../apiimpl
import ../lib/btccode
import nimcrypto
import db_connector/db_postgres
import ../btc/src/NimBTC
import strutils
import results
import std/options
import ../util/cheaporm
import json
import os
import sugar
import sequtils
import ../btcschedules
import tables
import std/sets
randomize()

let db = db_postgres.open("/run/postgresql", "new_user", "password", "qbet")
let client = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
let clients = CryptoClients(btc : client)

var accounts : seq[User]
var passwords : seq[string]

let numOfUsers = 10
let gems = 50000

proc createHexStr() : string =
  var a: array[6, byte]
  discard randomBytes(a)
  for x in 0 .. a.high:
    result.add toHex(a[x])

proc makeRandomAccount() : User =
  var passwordArray: seq[byte]
  var userNameArray: array[12, byte]
  var displayNameArray : array[12, byte]
  var emailArray: array[10, byte]
  passwordArray.setLen(rand(11 .. 36))
  discard randomBytes(passwordArray)
  discard randomBytes(userNameArray)
  discard randomBytes(displayNameArray)
  discard randomBytes(emailArray)

  let password =  createHexStr(passwordArray)
  let username = createHexStr(userNameArray)
  let displayname = createHexStr(displayNameArray)
  let email = createHexStr(emailArray) & "@test.com"

  echo (password, username, email)
  passwords.add(password)
  return signUp(db, username, displayname, password, email).get()

proc doBisqPrice() =
  let db = db_postgres.open("/run/postgresql", "new_user", "password", "qbettest")
  while true:
    genBisqPrice(db)
    sleep 3000

proc doGenerateThread() {.gcsafe.} =
  {.gcsafe.}:
    let client = initBTCClient("http://127.0.0.1:18443/", "user", "7wFULRLmjxXSH1kqUSB2NLR3MrsYCc8l0GWP_6nccug")
    let address = getnewaddress(client, "!", BECH32).resultObject.getStr()
    while true:
      discard generatetoaddress(client, 10, address)
      sleep 10

#genBisqPrice(db)
var bisqthread : Thread[void]
#createThread(bisqthread, doBisqPrice)
var generateThread : Thread[void]
createThread(generateThread, doGenerateThread)

var userToWithdrawalSingle = newTable[int, int]()
var userToWithdrawalGroup = newTable[int, int]()

var addressesSingle : seq[string]
var addressesGroup : seq[string]
echo "start!"
echo loadWallet(client, "user")
suite "Database":
  test "Creating 100 Accounts":
    accounts = collect(for x in 0 .. numOfUsers: makeRandomAccount())
  test "Decrypt Password":
    let aesKey = getAesKey()
    for x in 0 .. passwords.high:
      let decryptedPassword = decryptPassword(accounts[x], aesKey)
      check decryptedPassword  == passwords[x]
  test "Deposit Tests":
    db.exec(sql"delete from private.UserDepositEvent where Finished = false")

    for x in 0 .. accounts.high:
        let account = accounts[x]
        let deposit = createDepositInteraction(clients, db, BTC, account, uint64(gems))
        let sent = send(client, {deposit.address : deposit.amount+0.00001  }.toTable(), feeRate = some(1.0))
        check sent.errorCode == RpcNoError
    #We try for 100 seconds
    var i = 100
    var pendingTransactions = 100
    while (i != 0 and pendingTransactions != 0) :
      let pending = db.getRow(sql"select count(*) From private.UserDepositEvent where Finished = false;")
      pendingTransactions = parseInt(pending[0])
      judgeAllDeposits(client, db)
      echo "so far: " & $pendingTransactions
      i-=1
      sleep 1000

    check pendingTransactions == 0
  test "Creating Withdrawal Targets Single":
    for account in accounts:
      let address = getnewaddress(client, account.userName, BECH32).resultObject.getStr()
      addressesSingle.add(address)
      let withdrawlTarget = addCryptoWithdrawalTarget(db, account.userRowId, "BTC",  address, "UnitTest1")
      check withdrawlTarget.isOk()
      userToWithdrawalSingle[account.userRowId] = withdrawlTarget.get()

  test "Individual Withdrawal Testing":
    var withdrawalEvents : seq[UserWithdrawalEvent]
    for (userId, target) in userToWithdrawalSingle.pairs:
      let withdrawal = createWithdrawalInteraction(db, userId, target, uint(gems/3), Single)
      if withdrawal.isErr:
        echo withdrawal
      check isOk withdrawal

      withdrawalEvents.add(withdrawal.get())
    let results = validateAllSingleWithdrawal(clients, db)
    let hashSetUserIds = toHashSet accounts.map(x=>x.userRowId)
    check results==hashSetUserIds
    let amounts = collect(for x in addressesSingle: getreceivedbyaddress(client, x).resultObject.getFloat())
    for x in amounts:
      echo x
      check x > 0.0

  test "Creating Withdrawal Targets Group":
    for account in accounts:
      let address = getnewaddress(client, account.userName, BECH32).resultObject.getStr()
      addressesGroup.add(address)
      let withdrawlTarget = addCryptoWithdrawalTarget(db, account.userRowId, "BTC",  address, "UnitTest2")
      check withdrawlTarget.isOk()
      userToWithdrawalGroup[account.userRowId] = withdrawlTarget.get()

  test "Group Withdrawal Testing":
    var withdrawalEvents : seq[UserWithdrawalEvent]
    for (userId, target) in userToWithdrawalGroup.pairs:
      let withdrawal = createWithdrawalInteraction(db, userId, target, uint(gems/3), Group)
      if withdrawal.isErr:
        echo withdrawal
      check isOk withdrawal

      withdrawalEvents.add(withdrawal.get())

    echo validateGroupWithdrawalBTC(clients.btc, db)
    let amounts = collect(for x in addressesGroup: getreceivedbyaddress(client, x).resultObject.getFloat())
    sleep 5
    for x in amounts:
      echo x
      check x > 0.0
