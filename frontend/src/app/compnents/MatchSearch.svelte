<script>
  import { fade, fly, scale, slide } from 'svelte/transition';
  import InputText from './constituent/InputText.svelte';
  import MatchSearchResult from './constituent/MatchSearchResult.svelte';
  import { onMount } from 'svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import { callAPIGet, changePage, getApiPath } from '@app/lib/consts';
  import { betLocalStore, betMeta } from '@app/lib/store';
  import ToggleViewButton from './constituent/ToggleViewButton.svelte';
  import ToggleButton from './constituent/ToggleButton.svelte';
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
        console.log(val.timeEnded);
        console.log(nowUnix);
        console.log(val.timeEnded > nowUnix);
        if (nowUnix > val.timeEnded) {
          console.log('deleting key: ' + key);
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
  onMount((x) => {
    show = true;
  });

  $: hideClosed, filterMatches();

  let searchConfig = {
    games: {
      cs2: false,
      league: true,
    },
    players: {
      playerInputBuffer: '',
      arbitraryPlayers: [],
    },
  };
  function abitraryInputHandler(event, buff, outputObj, objKey) {
    if (event.key == 'Enter') {
      let cloned = structuredClone(buff);
      outputObj[objKey] = [...outputObj[objKey], buff];
      return '';
    } else {
      return buff;
    }
  }
</script>

<div id="container">
  <div id="sidebar">
    <h3>Filter</h3>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Players</h5>
      <div class="toggle-buttons">
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button</ToggleButton>
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button Toggle</ToggleButton>
        {#each searchConfig.players.arbitraryPlayers as a, i}
          <ToggleButton
            onClick={() => {
              console.log(i);

              console.log(searchConfig.players.arbitraryPlayers);

              searchConfig.players.arbitraryPlayers.splice(i, 1);
              searchConfig.players.arbitraryPlayers = searchConfig.players.arbitraryPlayers;
              console.log(searchConfig.players.arbitraryPlayers);
              console.log(a);
            }}
            toggle={true}>{a}</ToggleButton
          >
        {/each}
        <input
          on:keypress={(e) => {
            searchConfig.players.playerInputBuffer = abitraryInputHandler(
              e,
              searchConfig.players.playerInputBuffer,
              searchConfig.players,
              'arbitraryPlayers',
            );
          }}
          bind:value={searchConfig.players.playerInputBuffer}
          class="arbitrary-input"
        />
      </div>
    </ToggleViewButton>
    <div class="mid-break"></div>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Games</h5>
      <div class="toggle-buttons">
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button</ToggleButton>
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button Toggle</ToggleButton>
      </div>
    </ToggleViewButton>

    <div class="mid-break"></div>
    <ToggleViewButton>
      <h5 style="margin: 0px;" slot="title">Maps</h5>
      <div class="toggle-buttons">
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button</ToggleButton>
        <ToggleButton bind:toggle={searchConfig.games.cs2}>Button Toggle</ToggleButton>
      </div>
    </ToggleViewButton>
  </div>
  <div id="main">
    <InputText placeholder="title" />

    <div id="content">
      <div style="width: 90%">
        <h3>Featured Bets</h3>
        <div class="mid-break" />
        <div id="pinned" class={'l' + temporaryTesting.length}>
          {#each temporaryTesting as temp, i}
            <div class={'d' + i}>
              <MatchSearchResult id={temp} />
            </div>
          {/each}
        </div>
      </div>
    </div>
  </div>
</div>

<style>
  #main {
    width: 100%;
  }
  #sidebar {
    display: flex;
    flex-direction: column;
    border: 1px solid black;
    height: 100vh;
    width: 20%;
    padding-left: 10px;
    padding-right: 10px;
    background: var(--BackTone0);
    color: var(--TextColor);
    overflow-y: scroll;
    padding-right: auto;
  }
  .search-option {
    height: fit-content;
    gap: 15px;
    display: flex;
  }
  #content {
    display: flex;
    width: 100%;
    margin: 2vw;
  }
  #container {
    width: 99vw;
    display: flex;
    justify-content: space-between;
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
    display: grid;
    gap: 10px;
    grid-template-columns: repeat(2, minmax(40px, 1fr));
    min-height: 40px;
  }
  .arbitrary-input {
    align-self: center;
    height: 40%;
  }
</style>
