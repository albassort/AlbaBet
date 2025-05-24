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
import pretty
randomize()

let db = db_postgres.open("/run/postgresql", "new_user", "password", "qbet")
var accounts : seq[(int, float, string)]
var passwords : seq[string]
let numOfUsers = 10
var match : int
var promoCodes : seq[string]
proc createHexStr() : string =
  var a: array[6, byte]
  discard randomBytes(a)
  for x in 0 .. a.high:
    result.add toHex(a[x])

suite "InfluencerTest":
  test "Creating Promo Code":
    promoCodes = db.getAllRows(sql"select Code from meta.PromoCodes where userrowid = ?", 1055).map(x=> x[0])
  test "Adding promocode":
    accounts = fastRowsTyped[(int, float64, string)](db, sql"""
        select  rowid, gems, PromoCode from private.UserData order by Gems desc limit 10
    """).toSeq().map(x=> x.get())
    for (id, gems, code) in accounts:
      db.exec(sql"Update private.Users set PromoCode = ? where rowid = ?", promoCodes[rand(0 .. promoCodes.high)], id)
  test "Betting":
    let randomMatch = parseInt db.getRow(sql"select RowId from bets.OpenMatches order by RANDOM()")[0]
    match = randomMatch
  test "Doing Bet":
    for (rowid, gems, string) in accounts:
      check allocateBet(db, rowid, match, rand(1 .. 2), uint(gems/10), false).get() > 0
