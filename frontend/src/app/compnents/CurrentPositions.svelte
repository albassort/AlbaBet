<script>
  import { onMount } from 'svelte';
  import A from './constituent/A.svelte';
  import { addToBetCache, betCache, user } from '@app/lib/store';
  import { callAPIGet, newEventStreamsFetch } from '@app/lib/consts';
  import MatchDashbaord from './constituent/MatchDashboard.svelte';
  let matches = {};
  let keys = [];
  async function main() {
    keys.length = 0;
    let outcomes = $user.userInfo.matchOutcomes;
    Object.keys(outcomes).forEach(async (x) => {
      if (!(x in betCache)) {
        let matchData = await callAPIGet(`matchbyid?matchid=${x}`);
        addToBetCache(matchData);
      }
      if (outcomes[x][1] != 'pending') {
        return;
      }
      let match = $betCache[x];
      let choiceIndex = outcomes[x][3] - 1;
      let amount = match.gems[choiceIndex];
      let total = 0;
      match.gems.forEach((x) => {
        total += x;
      });
      let returnRatio = total / amount;
      let returning = amount * returnRatio || amount;
      let newMatch = {
        amount: amount,
        returnAmount: returning,
        match: match,
      };
      matches[newMatch.match.matchId] = newMatch;
      keys = [...keys, newMatch.match.matchId];
      console.log(newMatch);
    });
  }

  onMount(async () => {
    main();
  });
  let abort = new AbortController();
  onMount(async () => {
    void newEventStreamsFetch(
      `/usersmatchupdates`,
      {
        method: 'GET',
        headers: { Authorization: 'HEHE LOOOLLS' },
        signal: abort.signal,
      },
      (obj) => {
        let outcomes = $user.userInfo.matchOutcomes;
        console.log(obj);
        let key = Object.keys(obj)[0];
        console.log(key);
        if (!key) {
          return;
        }
        let choice = outcomes[key][3] - 1;
        let gems = obj[key];

        let newtotal = 0;
        gems.forEach((x) => {
          newtotal += x;
        });
        let myChoice = gems[choice];
        let ratio = newtotal / myChoice;
        let returning = myChoice * ratio;
        let newMatch = structuredClone(matches[key]);
        console.log(returning);
        newMatch.amount = myChoice;
        newMatch.returnAmount = returning;
        matches[key] = newMatch;
        console.log('AAAAAAAAAAAAAAAAAAAAAA');
        console.log(obj);
      },
    );
  });
</script>

<div id="container">
  <div id="inner">
    <h4 style="">
      These are your current open bets! You can search for more here <A href="/MatchSearch"
        ><button>Natch Search</button></A
      >
    </h4>
    <div id="matches">
      {#each keys as key}
        <div class="a">
          <A href="/match?matchid={key}">
            <MatchDashbaord
              id={key}
              bind:originalAmount={matches[key].amount}
              bind:returning={matches[key].returnAmount}
            />
          </A>
        </div>
      {/each}
    </div>

    {#if matches.length == 0}
      <h1>You don't have any active bets</h1>
      <div>
        <A href="/MatchSearch">
          <button><h1 style="margin: 0px">Search For Bets</h1></button>
        </A>
      </div>
    {/if}
    <div id="bottom"></div>
  </div>
</div>

<style>
  #container {
    min-width: 100vw;
    min-height: 100vh;
  }
  #inner {
    display: flex;
    flex-direction: column;
    text-align: center;
    justify-content: center;
    align-items: center;
    min-height: 100vh;
    min-width: 100vw;
    background: var(--BackTone0);
    color: var(--TextColor);
  }
  #matches {
    display: grid;
    grid-template-columns: repeat(4, 1fr);

    grid-template-rows: repeat(fit-conent, 1fr);
    gap: 30px;
    padding: 20px;
    height: 50%;
  }
  @media (max-width: 960px) {
    #matches {
      grid-template-columns: repeat(2, 1fr);
    }
  }
  @media (min-width: 1920px) {
    #matches {
      grid-template-columns: repeat(7, 1fr);
    }
  }
  #bottom {
    margin-bottom: auto;
    height: 1px;
    width: 1px;
  }
  .a {
    display: contents;
  }
</style>
