import puppeteerRPC
import groupby
import std/uri
import pretty
import strformat
import db_connector/db_postgres
import strutils
import sets
import net
import jsony
import json
import tables
import std/options
import Results
import checksums/sha1
import ./postgresssy
import ./webParsers
import sugar 
import sequtils
import times


const goToHltv = PuppeteerRequest(call: GoToPage, url : "https://hltv.org/matches/" )
const dumpRequest = PuppeteerRequest(call: DumpPage, includeNetwork : true)
const getALlMatchesClick = PuppeteerRequest(call: Click, selector : "div.matches-sort-by-toggle:nth-child(2)")

proc teamToImage*(dump : PageDump, hltvData : seq[HltvMatch], urls: var HashSet[string]): Table[string, ImageDataAndType] = 
  var imgData = newTable[string, string]()
  var picUrlToName = newTable[string, string]()
  var imageToUrl = initTable[string, ImageDataAndType]() 

  for match in hltvData:
    let players = @[match.playerLeft, match.playerRight] 
    for player in players:
      if player.isNone():
        continue
      let playerGot = player.get()
      picUrlToName[playerGot.playerImg] = playerGot.playerName
      urls.incl(playerGot.playerImg)
  for url in urls:
    if url notin dump.responses: 
      echo "not found:"
      echo url
      continue
    let data = dump.responses[url].body 
    let imageFormat = dump.responses[url].headers["content-type"]
    let output = new ImageDataAndType
    output[].data = data 
    output[].format = imageFormat
    #TODO: This doesn't handle all image formats.
    imageToUrl[picUrlToName[url]] = output[]

  result = imageToUrl

proc scrapeHltv*(db : DbConn, socket : Socket) {.gcsafe.} =
    
    discard requestPuppeteer(socket, goToHltv)
    discard requestPuppeteer(socket, getALlMatchesClick)

    let dump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)

    let hltvData = parseHltv(dump.html)
    echo hltvData
    var urls : HashSet[string]
    let imageUrls = teamToImage(dump, hltvData, urls)
    var leftPage = false
    for playerName, imageUrlData in imageUrls.pairs:
      let sum = secureHash(imageUrlData.data)
      db.exec(insertImage, sum, imageUrlData.data, imageUrlData.format, "players-csgo-small/" & playerName  )
    #we need to also scrape the big imageUrls. We will only do this if we do not have them in the database

    let bigUrlsRetrieved = db.getAllRows(sql"select VanityUrl from meta.images").map(x=> x[0]).toHashSet()

    proc formatName(a : string) : string = 
      "players-csgo-big/" & a
    var urlsToScrape : HashSet[string]
    let matchesAlreadyScraped = db.getAllRows(sql"""select HltvMatchId from scraping.HltvMatches""").map(x=> parseInt x[0]) 

    db.exec(sql"BEGIN")
    echo hltvData.map(x=> x.matchId)
    for match in hltvData:
      let players = @[match.playerLeft, match.playerRight]
      for player in players:
        if player.isNone():
          continue
        let playerGot = player.get()

        if playerGot.playerImg.contains("placeholder"):
          continue

        if formatName(playerGot.playerName) notin bigUrlsRetrieved:
          urlsToScrape.incl(match.url)

    # Only if the match isn't scraped already and both players are already valid
    #
      if match.matchId in matchesAlreadyScraped:
        continue 

      if players.any(x=> x.isNone()):
        continue

      let leftName = match.playerLeft.get().playerName
      let rightName = match.playerRight.get().playerName
      let matchName = match.matchEventName 
      let title =  &"{leftName} V.S {rightName} at {matchName}"

      let meta = %* {"Game" : "CS2", "Event" : matchName}
      
      let matchId = createNewMatch(db, title, "View match at " & match.url,
                                  @[leftName, rightName], @[formatName(leftName), 
                                  formatName(rightName)], float 0.0, 
                                  int match.timeStart.toUnix(), meta)     
                                  
      db.exec(sql"insert into scraping.hltvMatches(MatchId, HltvMatchId, HltvMatchLink) VALUES(?, ?, ?)", matchId.get(), match.matchId, match.url)

    db.exec(sql"COMMIT")

    
    if urlsToScrape.len == 0:
      return
    else:
      leftPage = true

    db.exec(sql"BEGIN")
    for url in urlsToScrape:
      let goto = PuppeteerRequest(call: GoToPage, url : url, waitForNetwork : true) 

      try:
        discard requestPuppeteer(socket, goto)
      except:
        discard
      let pageDump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
      let imageUrls = getHltvBigImage(pageDump.html) 
      for (name, imageUrlUrl) in imageUrls:
        if imageUrlUrl in pageDump.responses:

          let response = pageDump.responses[imageUrlUrl]
          let format = response.headers["content-type"]
          let data = pageDump.responses[imageUrlUrl].body 
          let sum = secureHash(data)
          db.exec(insertImage, sum, data, format, formatName(name) )

    db.exec(sql"COMMIT")
    if leftPage:
      try:
        discard requestPuppeteer(socket, goToHltv).get()
      except:
        discard


proc searchForTeam(socket : Socket, player : string) : Option[(string, string)] {.gcsafe.} =
  let teamSearchPage = "https://game-tournaments.com/en/lol/team?t=" & player
  let teamSearch = PuppeteerRequest(call: GoToPage, url :  teamSearchPage)
  discard requestPuppeteer(socket, teamSearch)
  let teamDump = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
  let players = getPlayersOnGLPage(teamDump.html)    
  if player in players:
    return some(players[player])
  return none[(string, string)]()

proc searchForUrl(url : string, response : Table[string, PuppeteerResponse]) : Option[PuppeteerResponse]=

  let uri = parseUri(url)
  var path = uri.path
  let pathSplit = path.split(".")
  if path.len > 1:
    path = pathSplit[0 .. ^2].join("")
  for (key,val) in response.pairs:
    if key.contains(path):
      return some(val)


proc scrapeLole*(db : DbConn, socket : Socket) {.gcsafe.} =
  
  let url = "https://lolesports.com/en-US/"
  let pageRequest = PuppeteerRequest(call: GoToPage, url :  url)
  let clickAllData = """button.group div.ai_center svg[width='24']"""

  let doClick = PuppeteerRequest(call: Click, selector: clickAllData) 
    
  let dumpRequest = PuppeteerRequest(call: DumpPage, includeNetwork : false)
  discard requestPuppeteer(socket, pageRequest)

  for x in 0 .. 1000:
    discard requestPuppeteer(socket, doClick)

  let dump = requestPuppeteer(socket, dumpRequest).get()
  var protoMatches = getLoleProtoMatches(dump["html"].getStr())
  let matchIds = toHashSet db.getAllRows(sql"select LoleMatchId from scraping.LOlEMatches").map(x=> x[0])  
  var teamsAlreadyFound = db.getAllRows(sql"select TeamNameShort, GTLink from scraping.LOLETeamLookup").keyval(x=> x[0], y=> y[1])
  # If match already scraped, dont bother.
  var players : HashSet[string]
  var protoClone = protoMatches
  for match in protoMatches: 
    
    if match.matchId in matchIds or match.playerLeft == "TBD" or match.playerRight == "TBD" or matchIds.toSeq().contains(match.matchId):
      protoClone.excl(match)
      continue

    if match.playerLeft notin teamsAlreadyFound: 
      players.incl(match.playerLeft)
    if match.playerRight notin teamsAlreadyFound:
      players.incl(match.playerRight)
  protoMatches = protoClone
  
  let teamQuery = "#team_list > tr > td.teamlogosm a"
  var result = newTable[string, string]()
  
  let teamsAlreadyFoundHashSet = toHashSet(teamsAlreadyFound.keys.toSeq())
  let willAndHaveFound = players+teamsAlreadyFoundHashSet

  var playerToImage = newTable[string, PuppeteerResponse]()
  var matchesToScrape : Hashset[LOLEProtoMatch]
  db.exec(sql"BEGIN")
  print players
  for player in players:
    if player in teamsAlreadyFound:
      continue
    let lookForPlayer = searchForTeam(socket, player)
    if lookForPlayer.isNone():
      continue                 
    #We're getting the data on the new found player page!
    let (longName, url) = lookForPlayer.get()
    teamsAlreadyFound[player] = url
    let teamPage = PuppeteerRequest(call: GoToPage, url :  url)
    discard requestPuppeteer(socket, teamPage)

    let teamPageResponse = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
    var imageUrl : string
    let allMatches = getGLImgAndUpcoming(teamPageResponse.html, imageUrl)
    var extraPlayers : HashSet[string]
    # GET EXTRA PLAYERS
    for match in allMatches:
      let playerRight = match.playerRight

      let playerLeft = match.playerLeft
      if playerRight notin willAndHaveFound:
        extraPlayers.incl(playerRight)
      if playerLeft notin willAndHaveFound:
        extraPlayers.incl(playerLeft) 
    # Now we're getting the extra player images 
    for extraPlayer in extraPlayers:
      let found = searchForTeam(socket, extraPlayer)
      if found.isNone():
        continue                 
      let (longName, url) = found.get()

      teamsAlreadyFound[extraPlayer] = url
      let teamPage = PuppeteerRequest(call: GoToPage, url :  url)
      let teamPageResponse = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
      var extraUrl : string
      #we don't care about the matches on their page it might cause duplicates
      let allMatches = getGLImgAndUpcoming(teamPageResponse.html, extraUrl)
      let responseFound = searchForUrl(extraUrl, teamPageResponse.responses)
      if responseFound.isNone():
        echo "AAAAAAAAAAAAAAAA 2"
        continue
      let response = responseFound.get()
      playerToImage[extraPlayer] = response


    let responseFound = searchForUrl(imageUrl, teamPageResponse.responses)
    if responseFound.isNone():
      echo "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAa"
      echo imageUrl
      break;

    playerToImage[player] = responseFound.get()
    matchesToScrape.incl(toHashSet(allMatches))
    db.exec(sql"INSERT INTO scraping.LOLETeamLookup(TeamNameShort, TeamNameLong, GTLink) VALUES (?, ?, ?)",      player, longName, url)    

  for (playerName, response) in  playerToImage.pairs:
    let format = response.headers["content-type"]
    let data =  response.body
    let sum = secureHash(data)
    db.exec(insertImage, sum, data, format, "players-lol-large/" & playerName  )

  var playersScraped : HashSet[string]
  # Now we're getting all of the matches we found originally
  for match in protoMatches:
    for team in @[match.playerLeft, match.playerRight]:
      # We already scraped them so we should have their ggames
      if team in playersScraped: continue
      playersScraped.incl(team)
      if team notin teamsAlreadyFound:
        echo "THIS SHOULDN'T HAPPEN PLEASE I HOPE I SEE THIS LOLE"
        continue
      if match.matchId notin matchIds.toSeq(): continue
      if match.matchId in matchIds: continue
      for x in matchIds:
        echo x.toOpenArrayByte(0, x.high)
        echo match.matchId.toOpenArrayByte(0, match.matchId.high)
      let url = teamsAlreadyFound[team]
      let pageRequest = PuppeteerRequest(call: GoToPage, url : url)
      discard requestPuppeteer(socket, pageRequest)
      let teamPageResponse = requestPuppeteer(socket, dumpRequest).get().to(PageDump)
      var image : string
      let allMatches = getGLImgAndUpcoming(teamPageResponse.html, image)
      print matchIds
      print allMatches
      matchesToScrape.incl(toHashSet allMatches)

  var matchIdsScraped : HashSet[string]

  proc formatName(a : string) : string = 
    "players-lol-large/" & a

  for match in matchesToScrape:
    if match.matchId in matchIdsScraped or match.matchId in matchIds: continue
    matchIdsScraped.incl(match.matchId)
    let leftName = match.playerLeft
    let rightName = match.playerRight
    let matchName = match.tournament
    let title =  &"{leftName} V.S {rightName} at {matchName}"

    let meta = %* {"Game" : "LOL", "Event" : matchName, "Url" : match.matchUrl }
    let matchId = createNewMatch(db, title, "",
                                  @[leftName, rightName], @[formatName(leftName), 
                                  formatName(rightName)], float 5.0, 
                                  int match.time.toUnix(), meta).get()
    db.exec(sql"""
    insert into scraping.LOlEMatches(MatchId, LoleMatchId,GTMatchLink) Values (?,?,?)
    """, matchId, match.matchId, match.matchUrl)
    
  db.exec(sql"COMMIT")

when isMainModule:
  let socket = newSocket(AF_UNIX,SOCK_SEQPACKET, IPPROTO_IP)
  connectUnix(socket, "../puppeteer/puppeteer.sock")
  let db = makeNewDbConn()
  scrapeLole(db, socket)

