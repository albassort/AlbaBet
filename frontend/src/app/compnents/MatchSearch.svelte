<script>
  import { fade, fly, scale, slide } from 'svelte/transition';
  import InputText from './constituent/InputText.svelte';

  import createFuzzySearch from '@nozbe/microfuzz';
  import MatchSearchResult from './constituent/MatchSearchResult.svelte';
  import { onMount } from 'svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import {
    useTooltip,
    callAPIGet,
    changePage,
    sleep,
    getApiPath,
    callAPIPost,
  } from '@app/lib/consts';

  import { betCache, addToBetCache } from '@app/lib/store';
  import ToggleViewButton from './constituent/ToggleViewButton.svelte';
  import ToggleButton from './constituent/ToggleButton.svelte';

  //TODO: Not sure if its a good idea to like, do this logic on a need-to-use basis. Maybe making a webworker that does this stuff could be a good idea
  //
  let searchOptions = {};
  let pinned = {};
  let pinnedCount = 0;
  let soonClosing = {};

  let searchcache = null;
  async function searchInit() {
    let location = new URL(window.location);
    let players = JSON.parse(location.searchParams.get('players')) || [];
    let events = JSON.parse(location.searchParams.get('events')) || [];
    searchConfig.players.selectedPlayers = {};
    searchConfig.events.selectedEvents = {};

    searchConfig.players.arbitraryPlayers = [];
    searchConfig.events.arbitraryEvents = [];
    players.forEach((x) => {
      searchConfig.players.selectedPlayers[x] = true;
    });

    events.forEach((x) => {
      searchConfig.events.selectedEvents[x] = true;
    });

    addEventListener('popstate', (event) => {});
    let i;
    let c = 0;
    console.log(searchConfig.players.selectedPlayers);
    for (i = 0; 10 - players.length > c; i++) {
      console.log(searchcache);
      let player = searchcache.allPlayers[i];

      if (i > searchcache.allPlayers.length) {
        break;
      }
      if (player in searchConfig.players.selectedPlayers) {
        console.log(searchConfig.players.selectedPlayers);
        continue;
      }
      c += 1;
      searchConfig.players.selectedPlayers[player] = false;
    }

    c = 0;
    for (i = 0; 10 - events.length > c; i++) {
      let event = searchcache.allEvents[i];

      if (i > searchcache.allEvents.length) {
        break;
      }
      if (event in searchConfig.events.selectedEvents) {
        continue;
      }
      c += 1;
      searchConfig.events.selectedEvents[event] = false;
    }

    mounted = true;

    if (events.length != 0 || players.length != 0) {
      submitSearch();
      showSearch = true;
    }
    while (!$betCache) {
      await sleep(1);
    }

    let now = new Date().getTime() / 1000;
    let openInter = [];
    for (const [key, val] of Object.entries($betCache)) {
      if (val.timeEnded > now) {
        openInter.push([key, val.timeEnded - now]);
      }
    }
    console.log(openInter);
    openInter.sort((a, b) => a[1] - b[1]);
    openInter = openInter.map((x) => x[0]);
    closingSoon = openInter.slice(0, 3);
    console.log(closingSoon);
  }
  onMount(async () => {
    let matches = await callAPIGet('getpinned');
    console.log(matches);
    addToBetCache(matches.body.pinned);
    addToBetCache(matches.body.closingSoon);
    pinned = matches.body.pinned;
    soonClosing = matches.body.closingSoon;
    pinnedCount = Object.keys(pinned).length;
    show = true;

    searchcache = matches.body;
    console.log(matches.body.allPlayers);
    playerSearch = createFuzzySearch(matches.body.allPlayers);
    eventSearch = createFuzzySearch(matches.body.allEvents);

    addEventListener('popstate', (event) => {
      searchInit();
    });
    searchInit();
  });
  let matchesFiltered = {};
  let hideClosed = true;
  betCache.subscribe((x) => {
    if (x != null && x != undefined && x.set == true) {
      filterMatches();
    }
  });
  function filterMatches() {
    if ($betCache == undefined || $betCache == null || $betCache.set == false) {
      return;
    }

    matchesFiltered = structuredClone($betCache);
    let nowUnix = Math.floor(Date.now() / 1000);

    if (hideClosed) {
      Object.entries(matchesFiltered).forEach(([key, val]) => {
        if (nowUnix > val.timeEnded) {
          delete matchesFiltered[key];
        }
      });
    }

    console.log(matchesFiltered);
  }
  let options = [];
  let show = false;

  let playerSearch = () => {};
  let eventSearch = () => {};

  let playersFound = [];
  let eventsFound = [];

  let showPlayersFound = false;
  let showEventsFound = false;
  let mounted = false;

  let closingSoon = [];
  onMount(async () => {});

  let searchConfigNoAction = {
    showClosedBets: true,
    orderMode: 'None',
    direction: 'Asc',
    showDirectionMenu: false,

    eventInputBuffer: '',
    playerInputBuffer: '',
    showOrderByDropDown: false,
  };
  let searchConfig = {
    games: {
      cs2: false,
      league: true,
    },
    players: {
      selectedPlayers: {},
      arbitraryPlayers: [],
    },
    events: {
      selectedEvents: {},
      arbitraryEvents: [],
    },
  };
  let found = [];
  let filtered = [];
  function idToGems(id) {
    let amount = $betCache[id].gems;
    let total = 0;
    amount.forEach((num) => {
      total += num;
    });
    return total;
  }
  function idToReturnRate(id) {
    let amount = $betCache[id].gems || { gems: [] };
    if (amount.length == 0) {
      return;
    }
    let total = idToGems(id);
    let highest = 0;
    amount.forEach((num) => {
      let returnRate = total / num;
      if (returnRate > highest) {
        highest = returnRate;
      }
    });
    return highest;
  }
  function filterFound() {
    console.log($betCache);
    filtered = [];

    for (const x of found) {
      let meta = $betCache[x];
      //TODO: test
      //
      let now = new Date().getTime() / 1000;
      if (!searchConfigNoAction.showClosedBets) {
        if (meta.timeEnded > now) {
          filtered.push(x);
        }
      } else {
        filtered.push(x);
      }
    }

    switch (searchConfigNoAction.orderMode) {
      case 'Gems':
        filtered = filtered.toSorted((a, b) => idToGems(a) - idToGems(b));
        break;
      case 'Time':
        filtered = filtered.toSorted((a, b) => $betCache[b].timeEnded - $betCache[a].timeEnded);
        break;
      case 'Return Rate':
        filtered = filtered.toSorted((a, b) => idToReturnRate(a) - idToReturnRate(b));

        break;
    }

    if (searchConfigNoAction.direction == 'Desc') {
      filtered = filtered.toReversed();
    }
  }
  function getSelectedNames(table) {
    let result = [];
    Object.entries(table).forEach(([a, b]) => {
      if (b) {
        result.push(a);
      }
    });
    return result;
  }
  let showSearch = false;

  async function submitSearch() {
    if (!mounted || $betCache == null) {
      return;
    }

    let teams = searchConfig.players.arbitraryPlayers;
    let events = searchConfig.events.arbitraryEvents;
    let events2 = getSelectedNames(searchConfig.events.selectedEvents);
    let teams2 = getSelectedNames(searchConfig.players.selectedPlayers);

    teams = [...teams, ...teams2];
    events = [...events, ...events2];

    let url = new URL(window.location);
    let currentTeams = JSON.stringify(teams);
    let currentEvents = JSON.stringify(events);
    if (
      url.searchParams.get('events') != currentEvents ||
      url.searchParams.get('players') != currentTeams
    ) {
      let change = false;

      if (url.searchParams.get('players') != JSON.stringify(teams)) {
        change = true;
        url.searchParams.set('players', JSON.stringify(teams));
      }

      if (url.searchParams.get('events') != JSON.stringify(events)) {
        change = true;
        url.searchParams.set('events', JSON.stringify(events));
      }
      if (change) {
        window.history.pushState(null, '', url.toString());
      }
    }

    if (teams.length == 0 && events.length == 0) {
      showSearch = false;
      return;
    }

    console.log(teams);
    let foundFromApi = await callAPIPost('searchmatches', {
      players: teams,
      events: events,
    });
    console.log(foundFromApi);
    addToBetCache(foundFromApi.body);
    found = Object.keys(foundFromApi.body);
    found = found;
    filterFound();

    showSearch = true;
  }
  function abitraryInputHandler(event, buff, outputObj, objKey) {
    console.log(outputObj);
    if (event.key == 'Enter') {
      console.log(outputObj[objKey]);
      outputObj[objKey] = [...outputObj[objKey], buff];
      submitSearch();
      console.log(outputObj[objKey]);
      return '';
    } else {
      return buff;
    }
  }
  $: searchConfig.events.arbitraryEvents, submitSearch(searchConfig.events.arbitraryEvents);
  $: searchConfig.events.selectedEvents, submitSearch(searchConfig.events.selectedEvents);
  $: searchConfig.players.selectedPlayers, submitSearch(searchConfig.players.selectedPlayers);
  $: searchConfig.players.arbitraryPlayers, submitSearch(searchConfig.players.arbitraryPlayers);

  $: searchConfigNoAction, filterFound(searchConfigNoAction);
  function getX(i) {
    let mod = i % 2;
    if (mod == 0) {
      return -100;
    } else {
      return 100;
    }
  }
</script>

<div id="container">
  <div id="sidebar">
    <h3>Filter</h3>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Players</h5>

      <div class="toggle-buttons">
        <input
          list="players"
          on:focusin={(e) => (showPlayersFound = true)}
          on:focusout={async (e) => {
            await sleep(500);
            showPlayersFound = false;
          }}
          on:keypress={(e) => {
            playersFound = playerSearch(searchConfigNoAction.playerInputBuffer);
            searchConfigNoAction.playerInputBuffer = abitraryInputHandler(
              e,
              searchConfigNoAction.playerInputBuffer,
              searchConfig.players,
              'arbitraryPlayers',
            );
            if (searchConfigNoAction.playerInputBuffer != '') {
              showPlayersFound = true;
            } else {
              searchConfig.players.arbitraryPlayers = searchConfig.players.arbitraryPlayers;
              showPlayersFound = false;
            }
          }}
          on:keyup={(e) => {
            playersFound = playerSearch(searchConfigNoAction.playerInputBuffer);
          }}
          bind:value={searchConfigNoAction.playerInputBuffer}
          class="arbitrary-input"
          style="width: 100%; padding: 0px; height: 100%"
        />

        <datalist id="players">
          <option value="test"></option>
          {#each playersFound.slice(0, 10) as p, i}
            <option value={p.item} />
          {/each}
        </datalist>

        {#if searchcache != null}
          {#each Object.keys(searchConfig.players.selectedPlayers) as player, i}
            <ToggleButton bind:toggle={searchConfig.players.selectedPlayers[player]}>
              <p3 use:useTooltip={player}>{player}</p3>
            </ToggleButton>
          {/each}
        {/if}

        {#key searchConfig.players.arbitraryPlayers}
          {#each searchConfig.players.arbitraryPlayers as a, i}
            <ToggleButton
              onClick={() => {
                searchConfig.players.arbitraryPlayers.splice(i, 1);
                searchConfig.players.arbitraryPlayers = searchConfig.players.arbitraryPlayers;
              }}
              toggle={true}>{a}</ToggleButton
            >
          {/each}
        {/key}
      </div>
    </ToggleViewButton>

    <div class="mid-break"></div>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Games</h5>
      <div class="toggle-buttons">
        <ToggleButton bind:toggle={searchConfig.games.cs2}>CS2</ToggleButton>
      </div>
    </ToggleViewButton>

    <div class="mid-break"></div>

    <!--TODO:Make this into a svelte component lol -->

    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Events</h5>
      <div class="toggle-buttons">
        <div>
          <input
            on:focusin={(e) => (showEventsFound = true)}
            on:focusout={async (e) => {
              await sleep(500);
              showEventsFound = false;
            }}
            on:keypress={(e) => {
              searchConfigNoAction.eventInputBuffer = abitraryInputHandler(
                e,
                searchConfigNoAction.eventInputBuffer,
                searchConfig.events,
                'arbitraryEvents',
              );
              if (searchConfigNoAction.eventInputBuffer != '') {
                showEventsFound = true;
              } else {
                searchConfig.events.arbitraryEvents = searchConfig.events.arbitraryEvents;
                showEventsFound = false;
              }
            }}
            on:keyup={(e) => {
              eventsFound = eventSearch(searchConfigNoAction.eventInputBuffer);
              console.log(eventsFound);
            }}
            bind:value={searchConfigNoAction.eventInputBuffer}
            class="arbitrary-input"
            style="width: 100%; padding: 0px; height: 100%"
          />

          <div class="select-dropdown">
            {#if showEventsFound}
              {#each eventsFound.slice(0, 3) as p, i}
                <button
                  on:click={() => {
                    searchConfigNoAction.eventInputBuffer = '';
                    showEventsFound = false;
                    searchConfig.events.arbitraryEvents = [
                      ...searchConfig.events.arbitraryEvents,
                      p.item,
                    ];
                    console.log(searchConfig.players.arbitraryPlayers);
                    playersFound = [];
                  }}>{p.item}</button
                >
              {/each}
            {/if}
          </div>
        </div>

        {#if searchcache != null}
          {#each Object.keys(searchConfig.events.selectedEvents) as event, i}
            <ToggleButton bind:toggle={searchConfig.events.selectedEvents[event]}>
              <p3 use:useTooltip={event}>{event}</p3>
            </ToggleButton>
          {/each}
        {/if}

        {#each searchConfig.events.arbitraryEvents as e, i}
          <ToggleButton
            onClick={() => {
              searchConfig.events.arbitraryEvents.splice(i, 1);
              searchConfig.events.arbitraryEvents = searchConfig.events.arbitraryEvents;
            }}
            toggle={true}
          >
            <p3 use:useTooltip={e}>{e}</p3>
          </ToggleButton>
        {/each}
      </div>
    </ToggleViewButton>
    <!--This is a spacer to make scrolling easier-->
    <div style="margin-bottom: 30vh;"></div>
  </div>
  <div id="main">
    <div id="content">
      <div style="width: 100%; ">
        {#if showSearch}
          <div id="search-options-header">
            <h3 style="margin-top: 1vw; margin-right: auto;">Search Results</h3>
            <div id="search-options">
              <div style="width: 100px">
                <ToggleButton bind:toggle={searchConfigNoAction.showClosedBets}
                  >Show Closed Bets</ToggleButton
                >
              </div>
              <div style=" display: flex; justify-content: space-between; flex-direction: column;">
                <ToggleViewButton
                  autoClose={true}
                  bind:show={searchConfigNoAction.showOrderByDropDown}
                >
                  <h5 style="margin-top: auto; margin-bottom: auto;" slot="title">Order By</h5>
                  <div id="order-dropdown">
                    <button
                      on:click={() => {
                        console.log('settting');
                        searchConfigNoAction.orderMode = 'Time';
                      }}
                      out:fade
                      in:scale={{ duration: 100 }}>Time To Close</button
                    >
                    <button
                      on:click={() => {
                        searchConfigNoAction.orderMode = 'Gems';
                      }}
                      out:fade
                      in:scale={{ duration: 100 }}>Total Gems</button
                    >
                    <button
                      on:click={() => {
                        searchConfigNoAction.orderMode = 'Return Rate';
                      }}
                      out:fade
                      in:scale={{ duration: 100 }}>Largest Return Rate</button
                    >
                  </div>
                </ToggleViewButton>
                <br />
              </div>

              <div style=" display: flex; flex-direction: column;">
                <ToggleViewButton
                  autoClose={true}
                  bind:show={searchConfigNoAction.showDirectionMenu}
                >
                  <h5 style="margin-top: auto; margin-bottom: auto;" slot="title">Direction</h5>
                  <div id="order-dropdown">
                    <button
                      on:click={() => {
                        console.log('!!');
                        searchConfigNoAction.direction = 'Asc';
                      }}
                      out:fade
                      in:scale>Ascending</button
                    >
                    <button
                      on:click={() => {
                        console.log('!!');
                        searchConfigNoAction.direction = 'Desc';
                      }}
                      out:fade
                      in:scale>Descending</button
                    >
                  </div>
                </ToggleViewButton>
                <br />
              </div>
            </div>
          </div>
          <div id="search-results">
            {#each filtered as uuid}
              <button
                style="all: unset; cursor: grab;"
                on:click={() => {
                  changePage(`
/match?matchid=${uuid}
`);
                }}
              >
                <MatchSearchResult bind:id={uuid} />
              </button>
            {/each}
          </div>
        {:else}
          <div style="width: 95%;">
            <h3 style="margin-top: 1vw">Featured Bets</h3>
            <div class="mid-break" />
            <div id="pinned" class={'l' + pinnedCount}>
              {#each Object.keys(pinned) as temp, i}
                <button
                  in:fly={{ x: getX(i), delay: 50 * i }}
                  style="background-color: transparent; padding: 0px"
                  on:click={() => {
                    changePage(`/match?matchid=${temp}`);
                  }}
                  class={'d' + i}
                >
                  <MatchSearchResult id={temp} />
                </button>
              {/each}
            </div>

            <h3 style="margin-top: 1vw">Bets Closing Soon</h3>
            <div class="mid-break" />
            <div id="pinned" class="l3">
              {#each closingSoon as uuid, i}
                <button
                  style="background-color: transparent; padding: 0px"
                  class={'d' + i}
                  on:click={() => {
                    changePage(`/match?matchid=${uuid}`);
                  }}
                >
                  <MatchSearchResult id={uuid} />
                </button>
              {/each}
            </div>
          </div>
        {/if}
      </div>
    </div>
    <div style="margin-top: 30%"></div>
  </div>
</div>

<style>
  #main {
    width: 81vw;
    overflow-x: hidden;
    background: var(--BackToneSpecial);
    color: var(--TextColor);
    margin-right: auto;
    height: 120vh;
  }
  #sidebar {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    height: 120vh;
    width: 21vw;
    padding-left: 10px;
    padding-right: 10px;
    background: var(--BackTone0);
    color: var(--TextColor);
    overflow-y: scroll;
    border-right: 1px solid var(--HighlightTone1);
  }
  .search-option {
    width: 100%;
    height: fit-content;
    gap: 15px;
    display: flex;
    padding-right: 20vw;
  }
  #content {
    display: flex;

    height: 90%;
    width: 100%;
    padding-bottom: 2vh;
    margin-left: 2vw;
  }
  #container {
    height: 120vh;
    width: 100vw;
    display: flex;
  }
  .checkbox {
    box-sizing: border-box;
    display: block;
  }
  #pinned.l3 {
    display: grid;

    grid-auto-rows: max-content;
    grid-template-columns: 1fr 1fr;
    grid-template-rows: 1fr 1fr;
    grid-template-areas:
      'one two'
      'three three';
  }
  #pinned.l4 {
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-template-rows: 1fr 1fr;
    column-fill: balance;
    margin-left: auto;
    margin-right: auto;
  }
  #pinned.l3 .d2 {
    grid-area: three;
  }

  #pinned.l2 {
    display: flex;
    flex-direction: column;
  }
  #pinned {
    gap: 20px;
  }

  .changematch {
    all: initial;
  }
  .changematch:hover {
    cursor: grab;
  }
  .toggle-buttons {
    margin-top: 1vw;
    display: grid;
    gap: 10px;
    grid-template-columns: repeat(2, 1fr);
    min-height: 40px;
    width: 100%;
  }
  .arbitrary-input {
    align-self: center;
    height: 40%;
  }
  .select-dropdown {
    position: absolute;
    display: flex;
    flex-direction: column;
    max-width: 100%;
    left: 0;
  }
  #search-results {
    width: 100%;
    overflow: scroll;
    display: grid;
    grid-template-columns: repeat(3, 1fr);
    gap: 30px;
    height: 100%;
    grid-auto-rows: 150px;
  }
  @media (max-width: 900px) {
    #search-results {
      grid-template-columns: repeat(1, 1fr);

      grid-auto-rows: 100px;
    }
  }
  #search-options {
    display: flex;
    justify-content: center;
    vertical-align: mid;
    width: 40%;
    gap: 20px;
    justify-content: space-between;
    margin-right: 3vw;
  }
  #search-options * {
    margin-top: auto;
    margin-bottom: auto;
  }
  #search-options-header {
    display: flex;
    height: fit-content;
    width: 96%;
    border-bottom: 4px solid var(--HighlightTone2);
    justify-content: space-;
  }
  .long {
    display: grid;
    grid-template-columns: 1fr 1fr;
    grid-auto-rows: 1fr 1fr;
    gap: 30px;
    grid-auto-rows: 120px;
    grid-template-areas:
      'one two'
      'three three';
  }
  #order-dropdown {
    position: absolute;
    display: flex;
    flex-direction: column;
    margin-top: 1vw;
    gap: 5px;
    z-index: 999;
    padding-right: 5vw;
  }
  #order-dropdown * {
    width: 10vw;
  }
</style>
