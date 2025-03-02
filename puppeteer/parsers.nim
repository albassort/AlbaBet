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
const getBigImages = "div.standard-box  div.team a img" 
type
  Player* = object
    playerName* : string
    playerImg* : string
  HltvMatch* = object
    matchId* : int
    playerLeft* : Option[Player]
    playerRight* : Option[Player]
    timeStart* : Time
    url* : string 
    matchEventName* : string 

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

proc parseHltv*(hltvDump : string) : seq[HltvMatch] = 
  let parsed = parseHtml(hltvDump)
  let matches = parsed.querySelectorAll("div.match")
  for match in matches:
    if nullCheck match:
      continue
    let url = match.querySelector("a").attr("href")
    let matchId = parseInt(url.split("/")[2]) 
    try:
      let team1 = match.querySelector("div.team1 img")
      let team2 = match.querySelector("div.team2 img")
      let time = match.querySelectorAll(".match-time")
      let timeParsed = int(parseInt(time[0].attr("data-unix"))/ 1000) 
      let timeStart = fromUnix timeParsed
      let player1 = getPlayerFromTeam(team1)
      let player2 = getPlayerFromTeam(team2)
      let matchEvent = match.querySelector(".match-event")
      if $matchEvent == "":
        continue
      let matchEventName = matchEvent.innerText.strip()
      let matchEventLogo = matchEvent.querySelector("img")

      let match = new HltvMatch
      match[].matchEventName = matchEventName
      match[].playerLeft = player1
      match[].playerRight = player2
      match[].matchId = matchId 
      match[].timeStart = timeStart
      match[].url = "https://hltv.org" & url

      result.add(match[])
    except: 
      discard match
    
  #echo team1.attr("alt")
# echo team2.attr("alt")
proc getHltvBigImage*(a : string) : seq[(string, string)] {.gcsafe.} = 
  let parsed = parseHtml(a)

  let images = parsed.querySelectorAll(getBigImages)
  for image in images:
    try:
      let url = image.attr("src")
      let name = image.attr("alt")
      result.add((name, url))
    except:
      continue

proc getHltvWinners*(a : string): Option[string] =
  let parsed = parseHtml(a)

  let teams = parsed.querySelectorAll("div.team")
  for team in teams:

    let won = team.querySelector("div.won") 
    echo won
    if not nullCheck won:
      let teamname = team.querySelector(".teamName")
      echo teamname
      if not nullCheck teamname:
        result = some(teamname.innerText)

