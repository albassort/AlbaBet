import std/cmdline
import streams
import tables
import algorithm
import sets
import css3selectors
import chame/minidom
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

  MatchTemplate* = object of RootObj
    matchId* : int
    playerLeft* : Option[Player]
    playerRight* : Option[Player]
    timeStart* : Time
    url* : string 
    matchEventName* :string 

  HltvMatch* = object of MatchTemplate
  LOLEMatch* = object of MatchTemplate
  #This is used to figure out which mathces have been scraped and which haven't. 
  LOLEProtoMatch* = object
    matchId* : string
    playerLeft* : string
    playerRight* : string 
    time* : Time
    matchUrl* : string
    tournament* : string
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

proc getHltvWinners*(a : string, delete : var bool ): Option[string] =
  let parsed = parseHtml(a)

  let teams = parsed.querySelectorAll("div.team")
  let county = parsed.querySelector(".countdown")
  echo county 
  if nullCheck(county):
    discard
  else:
    if county.innerText == "Match postponed" or county.innerText == "Match deleted":
      delete = true
      return

  for team in teams:

    let won = team.querySelector("div.won") 
    if not nullCheck won:
      let teamname = team.querySelector(".teamName")
      if not nullCheck teamname:
        result = some(teamname.innerText)

proc getLoleProtoMatches*(a : string) : HashSet[LOLEProtoMatch] =  

  let html = parseHtml(a)

  let getAllMatches = """div.px_200.py_75  div.bdr_4px.w_100\%  div.w_100\%.jc_center.ai_center"""
  let matches = html.querySelectorAll(getAllMatches) 
  for match in matches:
    let timeinter = match.querySelector("time")
    if $timeinter == "": continue
    let time = timeinter.attr("datetime")
    let matchResult = new LOLEMatch
    let timeParsed = parseTime(time, "yyyy-MM-dd'T'HH:mm:sszzz", utc())
    let queries = match.querySelectorAll("p")
    var playersFound : seq[string]
    for q in queries:
      let name = q.innerText
      if name == "THB": continue
      playersFound.add(name)
    if playersFound.len != 2:
      continue
    var sum = 0
    playersFound.sort()
    let id = playersFound.join("-") & "-" & $timeParsed
    let protoMatch = new LOLEProtoMatch 
    protoMatch[].matchId = id
    protoMatch[].playerLeft = playersFound[0]
    protoMatch[].playerRight = playersFound[1]
    protoMatch[].time = timeParsed
    result.incl(protoMatch[])

proc getPlayersOnGLPage*(a : string) : Table[string, (string, string)] = 
  let parsed = parseHtml(a)
  let teamQuery = "#team_list > tr > td.teamlogosm a"
  let parent = "https://game-tournaments.com"
  for team in parsed.querySelectorAll(teamQuery):
    let shortName = team.innerText
    let longName = team.attr("title")
    let url =  parent & team.attr("href")
    result[shortName] = (longName, url)

proc getGLImgAndUpcoming*(html : string, url : var string) : seq[LOLEProtoMatch] =
  let parsedPre : Document = minidom.parseHtml(newStringStream(html))

  let parsed = Node(parsedPre)
  let getPicture = ".teamheader  picture img"

  let parent = "https://game-tournaments.com"
  let getAllUpcomingMatches = "#block_matches_current tr"
  let getTournament = "td.tournament a"
  let getTime = "span.sct"
  let playersSearch = "a.mlink b"
  let getLink = "a.mlink"
  let interurl = parsed.querySelector(getPicture)
  if not interurl.isNil:
    url = parent & interurl.getAttr("src")

  let upcoming = parsed.querySelectorAll(getAllUpcomingMatches)  

  for match in upcoming:
    let output = new LOLEProtoMatch
    var players : seq[string]
    for found in match.querySelectorAll(playersSearch):
      if found.isNil:
        continue
      players.add($found.childList[0])
    if players.len != 2: 
      continue
    
    players.sort()
    let tournament =  match.querySelector(getTournament).getAttr("data-original-title")
    let time = match.querySelector(getTime).getAttr("data-time")
    let timeParsed = parseTime(time, "yyyy-MM-dd' 'HH:mm:ss", utc())

    let id = players.join("-") & "-" & $timeParsed
    let matchUrl = "https://game-tournaments.com" & match.querySelector(getLink).getAttr("href")

    output[].matchId = id
    output[].playerLeft = players[0] 
    output[].playerRight = players[1] 
    output[].time = timeParsed
    output[].matchUrl = matchUrl
    output[].tournament = tournament
    result.add(output[])


proc getGLWinner*(html : string) : Option[string] =
  let parsedPre : Document = minidom.parseHtml(newStringStream(html))
  let parsed = Node(parsedPre)
  let getResult = "a.btn-default"
  let winners = "h3.mteamname a"
  let win = parsed.querySelectorAll(winners).map(x=> $x.childList[0])
  let matchWin = parsed.querySelector(getResult)

  if matchWin.isNil:
    return none[string]()

  let inner = $matchWin.childList[0]
  let split =
    try:
      inner.split(" : ").map(x=> parseInt(x))
    except:
      return none[string]()

  if split.len != 2:
    return none[string]()
  
  if split[0] > split[1]:
    return some(win[0])
  elif split[1] > split[0]:
    return some(win[1])

