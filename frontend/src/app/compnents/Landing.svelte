<script>
  import { callAPIGet, changePage } from '@app/lib/consts';
  import { betCache, addToBetCache } from '@app/lib/store';
  import { onMount } from 'svelte';
  import { fly, slide } from 'svelte/transition';
  import MatchSearchResult from './constituent/MatchSearchResult.svelte';
  import A from './constituent/A.svelte';
  let current = 0;
  let word = '';
  function change() {
    if (current == phrases.length - 1) {
      current = 0;
    } else {
      current = current + 1;
    }
    word = phrases[current];
  }
  let pinned;
  onMount(async () => {
    setInterval(change, 1000);
    pinned = await callAPIGet('getpinned');
    addToBetCache(pinned.body.closingSoon);
    console.log(pinned);
  });
  let phrases = ['Free', 'Esports', 'Game'];
</script>

<div id="container">
  <div id="tagline">
    <h1>Tea House Bets</h1>
  </div>
  {#key word}
    <h1 style="margin:0px; margin-bottom: 2vw;" in:fly>
      {word}
    </h1>
  {/key}

  <div in:fly id="cards">
    <div in:fly>
      <h1>Free - Not For Profit</h1>
      <ul>
        <li>
          <p2>Get <strong>50,000<icon>diamond</icon></strong> on signup!</p2>
        </li>
        <li>
          <p2><strong> Gems have no value! </strong></p2>
        </li>
        <li>
          <p2> Compete Against your friends! </p2>
        </li>
      </ul>
    </div>
    <div>
      <h1>Esports</h1>
      <ul>
        <li>
          <p2>New <strong>CS2 and LOL</strong> matches as they happen!</p2>
        </li>
        <li>
          <p2> Bet on your favorite teams </p2>
        </li>
      </ul>
    </div>
    <div>
      <h1>Compete</h1>
      <ul>
        <li><p2>Everyone starts out on the same footing</p2></li>
        <li>
          <p2>Claim your spot on the <A href="/Leaderboard">Leaderboard</A></p2>
        </li>
      </ul>
    </div>
  </div>

  <div style="margin-top: 50px;">
    <A href="/MatchSearch">
      <button>Explore Matches</button>
    </A>
    <A href="/match?matchid=f67730d9-05ca-11f0-8fe6-abf8e599c204">
      <button>See Animation Example</button>
    </A>
  </div>
  <div class="mid-break"></div>

  <div style="width: 70%">
    <h2>Matches soon to close</h2>
    <div id="matches">
      {#if pinned}
        {#each Object.keys(pinned.body.closingSoon) as id}
          <button
            on:click={() => {
              changePage(`/match?matchid=${id}`);
            }}
            style="all: unset; cursor: grab;"
          >
            <MatchSearchResult {id} />
          </button>
        {/each}
      {/if}
    </div>
  </div>
  <div class="mid-break"></div>
  <div id="examples">
    <img src="https://s6.gifyu.com/images/bzgKV.gif" alt="example" />
  </div>
  <div id="cards" style="margin-bottom: 50px;">
    <div>
      <h1>My Git</h1>
      <ul>
        <li>
          <p2
            >You can find my git here: <a href="https://git.dog/Caroline"
              >https://git.dog/Caroline</a
            ></p2
          >
        </li>
      </ul>
    </div>
    <div>
      <h1>My Linkedin</h1>
      <ul>
        <li>
          <p2
            >Find my Linkedin here: <a href="https://www.linkedin.com/in/caroline-m-883220315/"
              >https://www.linkedin.com/in/caroline-m-883220315/</a
            ></p2
          >
        </li>
      </ul>
    </div>
  </div>
</div>

<style>
  #container {
    min-height: 100vh;
    width: 99vw;
    display: flex;
    flex-direction: column;
    align-items: center;
  }
  #tag {
    display: flex;
    font-size: 1.3vw;
    font-style: monospace;
    gap: 10px;
    align-self: center;
  }
  #examples {
    width: 80vw;
    height: 300px;
    display: flex;
    justify-content: center;
    margin-bottom: 50px;
  }
  #cards {
    display: flex;
    justify-content: space-between;
    gap: 30px;
    width: 80%;
  }
  #matches {
    display: grid;
    grid-template-columns: 1fr 1fr 1fr;
    gap: 50px;
    grid-auto-rows: 200px;
    margin-bottom: 50px;
  }
  #matches > * {
    margin: 0px;
  }
  #cards > div {
    height: 250px;
    outline: 1px solid var(--HighlightTone2);
    padding: 30px;
    box-shadow: 0px 5px 2px 3px var(--HighlightTone2);
    overflow: scroll;
  }
  #cards p2 {
    font-size: 1.4rem;
  }

  img {
    height: 100%;
  }
</style>
