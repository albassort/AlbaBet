<script>
  import { fade, fly, scale, slide } from 'svelte/transition';
  import InputText from './constituent/InputText.svelte';

  import createFuzzySearch from '@nozbe/microfuzz';
  import MatchSearchResult from './constituent/MatchSearchResult.svelte';
  import { onMount } from 'svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import { useTooltip, callAPIGet, changePage, sleep, getApiPath } from '@app/lib/consts';
  import { betLocalStore, betMeta } from '@app/lib/store';
  import ToggleViewButton from './constituent/ToggleViewButton.svelte';
  import ToggleButton from './constituent/ToggleButton.svelte';

  //TODO: Not sure if its a good idea to like, do this logic on a need-to-use basis. Maybe making a webworker that does this stuff could be a good idea
  //
  let searchOptions = {
    showClosedBets: false,
  };
  onMount(async () => {
    let matches = await callAPIGet('getAllMatches');
    let store = $betLocalStore;
    if (store == null) {
      store = {};
    }
    Object.entries(matches.body).forEach(([key, val]) => {
      if (store != null && key in store) {
        store[key].gems = val.gems;
      } else {
        store[key] = {
          gems: [],
        };

        store[key].gems = val.gems;
      }
    });
    betLocalStore.set(store);
  });
  let matchesFiltered = {};
  let hideClosed = true;
  betMeta.subscribe((x) => {
    if (x != null && x != undefined && x.set == true) {
      filterMatches();

      console.log(x);

      submitSearch();
    }
  });
  function filterMatches() {
    console.log('#~!!@!@#@!');
    if ($betMeta == undefined || $betMeta == null || $betMeta.set == false) {
      return;
    }

    matchesFiltered = structuredClone($betMeta);
    let nowUnix = Math.floor(Date.now() / 1000);
    console.log(nowUnix);
    console.log(matchesFiltered);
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
  let temporaryTesting = [];
  betMeta.subscribe((meta) => {
    if (!meta) {
      return;
    }
    let i = 0;
    let max = 4;
    Object.keys(meta).forEach((key) => {
      if (i == max) {
        return;
      }
      temporaryTesting.push(key);
      i += 1;
    });

    temporaryTesting = temporaryTesting;

    console.log(temporaryTesting);
  });

  let searchcache = null;
  let playerSearch = () => {};
  let eventSearch = () => {};

  let playersFound = [];
  let eventsFound = [];

  let showPlayersFound = false;
  let showEventsFound = false;
  let mounted = false;

  let closingSoon = [];
  onMount(async () => {
    show = true;
    let response = await callAPIGet('matchsearchoptions');
    searchcache = response;
    playerSearch = createFuzzySearch(searchcache.players);
    eventSearch = createFuzzySearch(searchcache.events);
    let location = new URL(window.location);
    let players = JSON.parse(location.searchParams.get('players')) || [];
    let events = JSON.parse(location.searchParams.get('events')) || [];
    players.forEach((x) => {
      searchConfig.players.selectedPlayers[x] = true;
    });

    events.forEach((x) => {
      searchConfig.events.selectedEvents[x] = true;
    });

    let i;
    let c = 0;
    for (i = 0; 10 - players.length > c; i++) {
      let player = searchcache.players[i];
      if (player in searchConfig.players.selectedPlayers) {
        continue;
      }
      c += 1;
      searchConfig.players.selectedPlayers[player] = false;
    }

    c = 0;
    for (i = 0; 10 - events.length > c; i++) {
      let event = searchcache.events[i];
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
    while (!$betMeta) {
      await sleep(1);
    }

    submitSearch();
    let now = new Date().getTime() / 1000;
    let openInter = [];
    for (const [key, val] of Object.entries($betMeta)) {
      if (val.timeEnded > now) {
        openInter.push([key, val.timeEnded - now]);
      }
    }
    console.log(openInter);
    openInter.sort((a, b) => a[1] - b[1]);
    openInter = openInter.map((x) => x[0]);
    closingSoon = openInter.slice(0, 3);
    console.log(closingSoon);
  });
  $: hideClosed, filterMatches();

  let searchConfig = {
    search: {
      showOrderByDropDown: false,
      showClosedBets: true,
      orderMode: 'None',
      direction: 'Asc',
      showDirectionMenu: false,
    },
    games: {
      cs2: false,
      league: true,
    },
    players: {
      playerInputBuffer: '',
      selectedPlayers: {},
      arbitraryPlayers: [],
    },
    events: {
      eventInputBuffer: '',
      selectedEvents: {},
      arbitraryEvents: [],
    },
  };
  let found = [];
  let filtered = [];
  function idToGems(id) {
    let amount = $betLocalStore[id] || [];
    let total = 0;
    amount.forEach((num) => {
      total += num;
    });
    return total;
  }
  function idToReturnRate(id) {
    let amount = $betLocalStore[id] || [];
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
    console.log('enter!');
    filtered = [];
    for (const x of found) {
      let meta = $betMeta[x];
      //TODO: test
      //
      let now = new Date().getTime() / 1000;
      if (!searchConfig.search.showClosedBets) {
        if (meta.timeEnded > now) {
          filtered.push(x);
        }
      } else {
        filtered.push(x);
      }
    }

    console.log(searchConfig);
    switch (searchConfig.search.orderMode) {
      case 'Gems':
        filtered = filtered.toSorted((a, b) => idToGems(a) - idToGems(b));
        break;
      case 'Time':
        filtered = filtered.toSorted((a, b) => $betMeta[b].timeEnded - $betMeta[a].timeEnded);
        break;
      case 'Return Rate':
        filtered = filtered.toSorted((a, b) => idToReturnRate(a) - idToReturnRate(b));

        break;
    }
    if (searchConfig.search.direction == 'Desc') {
      filtered = filtered.toReversed();
    }
  }
  function getSelectedNames(table) {
    let result = [];
    Object.entries(table).forEach(([a, b]) => {
      if (b) {
        console.log(a);
        result.push(a);
      }
    });
    return result;
  }
  let showSearch = false;
  function submitSearch() {
    console.log('meooow~!');
    if (!mounted || $betMeta == null) {
      console.log(mounted);
      console.log($betMeta);
      console.log('2!');
      return;
    }
    console.log(searchConfig);
    let teams = searchConfig.players.arbitraryPlayers;
    let events = searchConfig.events.arbitraryEvents;
    let events2 = getSelectedNames(searchConfig.events.selectedEvents);
    let teams2 = getSelectedNames(searchConfig.players.selectedPlayers);

    teams = [...teams, ...teams2];
    events = [...events, ...events2];
    if (!mounted) {
      return;
    }
    let url = new URL(window.location);
    url.searchParams.set('players', JSON.stringify(teams));
    url.searchParams.set('events', JSON.stringify(events));
    window.history.pushState(null, '', url.toString());
    console.log(teams);
    console.log(events);

    if (teams.length == 0 && events.length == 0) {
      showSearch = false;
      return;
    }

    found = [];
    Object.entries($betMeta).forEach(([a, b]) => {
      let playerAdd = false;
      if (teams.length != 0) {
        for (const team of teams) {
          if (b.options.includes(team)) {
            playerAdd = true;
            break;
          }
        }
      } else {
        playerAdd = true;
      }
      let eventAdd = false;
      if (events.length != 0) {
        for (const event of events) {
          if ((b.metaData.Event || '') === event) {
            eventAdd = true;
            break;
          }
        }
      } else {
        eventAdd = true;
      }
      if (eventAdd && playerAdd) {
        found.push(a);
      }
    });
    found = found;
    filterFound();

    showSearch = true;
    //callAPIGet()
  }
  function abitraryInputHandler(event, buff, outputObj, objKey) {
    if (event.key == 'Enter') {
      let cloned = structuredClone(buff);
      outputObj[objKey] = [...outputObj[objKey], buff];
      return '';
    } else {
      return buff;
    }
  }
  $: searchConfig, submitSearch(searchConfig);

  $: searchConfig.search, filterFound(searchConfig.search);
</script>

<div id="container">
  <div id="sidebar">
    <h3>Filter</h3>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Players</h5>

      <div class="toggle-buttons">
        <div>
          <input
            on:focusin={(e) => (showPlayersFound = true)}
            on:focusout={async (e) => {
              await sleep(500);
              showPlayersFound = false;
            }}
            on:keypress={(e) => {
              playersFound = playerSearch(searchConfig.players.playerInputBuffer);
              searchConfig.players.playerInputBuffer = abitraryInputHandler(
                e,
                searchConfig.players.playerInputBuffer,
                searchConfig.players,
                'arbitraryPlayers',
              );
              if (searchConfig.players.playerInputBuffer != '') {
                showPlayersFound = true;
              } else {
                showPlayersFound = false;
              }
            }}
            on:keyup={(e) => {
              playersFound = playerSearch(searchConfig.players.playerInputBuffer);
            }}
            bind:value={searchConfig.players.playerInputBuffer}
            class="arbitrary-input"
            style="width: 100%; padding: 0px; height: 100%"
          />

          <div class="select-dropdown">
            {#if showPlayersFound}
              {#each playersFound.slice(0, 1) as p, i}
                <button
                  on:click={() => {
                    searchConfig.players.playerInputBuffer = '';
                    showPlayersFound = false;
                    searchConfig.players.arbitraryPlayers = [
                      ...searchConfig.players.arbitraryPlayers,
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
          {#each Object.keys(searchConfig.players.selectedPlayers) as player, i}
            <div in:scale>
              <ToggleButton bind:toggle={searchConfig.players.selectedPlayers[player]}>
                <p3 use:useTooltip={player}>{player}</p3>
              </ToggleButton>
            </div>
          {/each}
        {/if}

        {#each searchConfig.players.arbitraryPlayers as a, i}
          <ToggleButton
            onClick={() => {
              searchConfig.players.arbitraryPlayers.splice(i, 1);
              searchConfig.players.arbitraryPlayers = searchConfig.players.arbitraryPlayers;
            }}
            toggle={true}>{a}</ToggleButton
          >
        {/each}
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
              searchConfig.events.eventInputBuffer = abitraryInputHandler(
                e,
                searchConfig.events.eventInputBuffer,
                searchConfig.events,
                'arbitraryEvents',
              );
              if (searchConfig.events.eventInputBuffer != '') {
                showEventsFound = true;
              } else {
                showEventsFound = false;
              }
            }}
            on:keyup={(e) => {
              eventsFound = eventSearch(searchConfig.events.eventInputBuffer);
              console.log(eventsFound);
            }}
            bind:value={searchConfig.events.eventInputBuffer}
            class="arbitrary-input"
            style="width: 100%; padding: 0px; height: 100%"
          />

          <div class="select-dropdown">
            {#if showEventsFound}
              {#each eventsFound.slice(0, 3) as p, i}
                <button
                  on:click={() => {
                    searchConfig.events.eventInputBuffer = '';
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
            <h3 style="margin: 1vw; margin-right: auto;">Search Results</h3>
            <div id="search-options">
              <div style="width: 100px">
                <ToggleButton bind:toggle={searchConfig.search.showClosedBets}
                  >Show Closed Bets</ToggleButton
                >
              </div>
              <div style=" display: flex; justify-content: space-between; flex-direction: column;">
                <ToggleViewButton
                  autoClose={true}
                  bind:show={searchConfig.search.showOrderByDropDown}
                >
                  <h5 style="margin-top: auto; margin-bottom: auto;" slot="title">Order By</h5>
                  <div id="order-dropdown">
                    <button
                      on:click={() => {
                        console.log('settting');
                        searchConfig.search.orderMode = 'Time';
                      }}
                      out:fade
                      in:scale>Time To Close</button
                    >
                    <button
                      on:click={() => {
                        searchConfig.search.orderMode = 'Gems';
                      }}
                      out:fade
                      in:scale>Total Gems</button
                    >
                    <button
                      on:click={() => {
                        searchConfig.search.orderMode = 'Return Rate';
                      }}
                      out:fade
                      in:scale>Largest Return Rate</button
                    >
                  </div>
                </ToggleViewButton>
                <br />
              </div>

              <div style=" display: flex; flex-direction: column;">
                <ToggleViewButton
                  autoClose={true}
                  bind:show={searchConfig.search.showDirectionMenu}
                >
                  <h5 style="margin-top: auto; margin-bottom: auto;" slot="title">Direction</h5>
                  <div id="order-dropdown">
                    <button
                      on:click={() => {
                        searchConfig.search.direction = 'Asc';
                      }}
                      out:fade
                      in:scale>Ascending</button
                    >
                    <button
                      on:click={() => {
                        searchConfig.search.direction = 'Desc';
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
                <MatchSearchResult id={uuid} />
              </button>
            {/each}
          </div>
        {:else}
          <div style="width: 95%;">
            <h3 style="margin: 1vw">Featured Bets</h3>
            <div class="mid-break" />
            <div id="pinned" class={'l' + temporaryTesting.length}>
              {#each temporaryTesting as temp, i}
                <button
                  in:scale
                  style="all: unset; cursor: grab;"
                  on:click={() => {
                    changePage(`/match?matchid=${temp}`);
                  }}
                  class={'d' + i}
                >
                  <MatchSearchResult id={temp} />
                </button>
              {/each}
            </div>

            <h3 style="margin: 1vw">Bets Closing Soon</h3>
            <div class="mid-break" />
            <div class="long">
              {#each closingSoon as uuid}
                <button
                  style="all: unset; cursor: grab;"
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
  </div>
</div>

{#if $betMeta}
  <div hidden use:submitSearch></div>
{/if}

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
    padding-right: auto;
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
    grid-template-columns: repeat(2, minmax(40px, 1fr));
    min-height: 40px;
  }
  .arbitrary-input {
    align-self: center;
    height: 40%;
  }
  .select-dropdown {
    position: absolute;
    display: flex;
    flex-direction: column;
    width: 17vw;
    left: 0;
  }
  #search-results {
    width: 100%;
    overflow: scroll;
    display: grid;
    grid-template-columns: repeat(3, 30%);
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
    gap: 30px;
    grid-auto-rows: 110px;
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
