import std/cmdline
import Options
import math
import times
import htmlparser
import nimquery
import xmltree
import pretty
import sugar
import sequtils
import strutils
let small = "div a.small-event"
let ongoing = "div a.ongoing-event"
let big = "div a.big-event"
const file = staticRead("./output.html")
let parsed = parseHtml(file)
let matches = parsed.querySelectorAll("div a.match")


type
  Player = object
    playerName : string
    playerImg : string
  Match = object
    matchId : int
    playerLeft : Option[Player]
    playerRight: Option[Player]
    timeStart : Time
proc nullCheck(a : XmlNode) : bool =
  return ($a).len == 0

proc getPlayerFromTeam(a : XmlNode) : Option[Player] =
  result = 
    if nullCheck a:
      none[Player]()
    else:
      some Player(
          playerName : a.attr("alt"),
          playerImg : a.attr("src")
      )

for match in matches:
  if nullCheck match:
    continue
  echo "+="
  let url = match.attr("href")
  echo url 
  let matchId = parseInt(url.split("/")[2]) 
  try:
    let team1 = match.querySelector("div.team1 img")
    let team2 = match.querySelector("div.team2 img")
    let time = match.querySelectorAll(".matchTime")
    let timeParsed = int(parseInt(time[0].attr("data-unix"))/ 1000) 
    let timeStart = fromUnix timeParsed
    let player1 = getPlayerFromTeam(team1)
    let player2 = getPlayerFromTeam(team2)

    let matchEventName = match.querySelector(".matchEventName")
    let matchEventLogo = match.querySelector(".matchEventLogo")
    let match = new Match
    match[].playerLeft = player1
    match[].playerRight = player2
    match[].matchId = matchId 
    match[].timeStart = timeStart
    print match[]
  except: 
    discard match
  
  echo "=+"
 #echo team1.attr("alt")
# echo team2.attr("alt")
