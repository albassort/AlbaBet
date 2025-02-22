<script>
  import { onMount } from 'svelte';
  import { betMeta, user } from '../lib/store';
  import ManageGems from './ManageGems.svelte';
  import WithdrawalTable from './WithdrawalTable.svelte';
  import WithdrawalModal from './WithdrawalModal.svelte';
  import DepositTable from './DepositTable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  let currentlyBetting = 0;
  let totalIthdraals;
  let lifetimebets;
  let totaldeposits;
  let totalLost;
  let betsLost = [];
  let betsWon = [];
  let betsPending = [];

  let unsub = () => {};
  unsub = user.subscribe((x) => {
    if (x == null) {
      return;
    }
    if (x.set == false) {
      return;
    } else {
      getTotalDeposit();
    }
  });

  var donut;
  function getTotalDeposit() {
    if ($user.set == false) {
      return;
    }
    console.log($user);
    let depositEvents = $user.userInfo.depositEvents;
    let completeDeposits = depositEvents.filter((x) => x.finished == true && x.expired == false);
    let withdrawals = $user.userInfo.withdrawalEvents;
    let totals = completeDeposits.map((x) => x.resultGems);
    totaldeposits = totals.reduce((acc, cur) => acc + cur, 0);

    totalIthdraals = withdrawals.map((x) => x.totalGems).reduce((acc, cur) => acc + cur, 0);
    totalLost = 0;
    console.log($user.userInfo.betsPending);
    $user.userInfo.bets.forEach((x) => {
      if ($user.userInfo.betsPending.includes(x.rowid)) {
        console.log('!!!');
        currentlyBetting += x.gemsbet;
        betsPending.push(x.rowid);
      } else if ($user.userInfo.betsWon.includes(x.matchid)) {
        betsWon.push(x.rowid);
      } else {
        console.log(x);
        totalLost += x.gemsbet;
        betsLost.push(x.rowid);
      }
    });

    if ($user.userInfo.bets.length > 0) {
      lifetimebets = $user.userInfo.bets.map((x) => x.gemsbet).reduce((a, b) => a + b);
    }

    donut = bb.generate({
      data: {
        columns: [
          ['Gems Betting', currentlyBetting],
          ['Gems Won', $user.userInfo.gemsWon],
          ['Gems Lost', totalLost],
        ],

        colors: {
          'Gems Betting': '#0A0AFF',
          'Gems Won': '#00CF4F',
          'Gems Lost': '#CF0F0F',
        },
        type: 'donut', // for ESM specify as: donut()
        onclick: function (d, i) {
          console.log('onclick', d, i);
        },
        onover: function (d, i) {
          console.log('onover', d, i);
        },
        onout: function (d, i) {
          console.log('onout', d, i);
        },
      },
      donut: {
        title: 'Iris Petal Width',
      },
      bindto: '#donutchart',
    });
    let changeOverTime = structuredClone(
      $user.userInfo.gemChangeOverTime.map((x) => x.currentGems),
    );
    changeOverTime.unshift('gems');

    let time = structuredClone($user.userInfo.gemChangeOverTime.map((x) => x.time * 1000));
    time.unshift('x');
    console.log(changeOverTime);
    bb.generate({
      data: {
        x: 'x',
        columns: [changeOverTime, time],
        type: 'line', // for ESM specify as: line()
      },
      axis: {
        x: {
          min: time[1] - 6000,
          max: time[time.length - 1] + 6000,
          type: 'timeseries',
          tick: {
            format: '%Y-%m-%d',
          },
        },
      },

      grid: {
        y: {
          lines: [
            {
              value: time[1],
              text: 'Label with some bublly background',
              position: 'middle',
              axis: 'gems',
            },
          ],
        },
      },
      line: {
        point: ['data1'],
      },
      bindto: '#linePoint',
    });
  }

  const show = Object.freeze({
    OVERVIEW: Symbol('OVERVIEW'),
    BETS: Symbol('BETS'),
    DEPOSIT: Symbol('DEPOSIT'),
    WITHDRAWAL: Symbol('WITHDRAWAL'),
  });
  function matchIdToMatch(matchId) {
    console.log(matchId);
    console.log(Object.values($betMeta));
    return Object.values($betMeta).filter((x) => x.rowId == matchId)[0];
  }
  function getMatchOutcome(betId) {
    console.log(betId);

    console.log(betsLost);
    console.log(betsWon);
    console.log(betsPending);
    if (betsLost.includes(betId)) {
      return 'LOSS';
    }
    if (betsWon.includes(betId)) {
      return 'WON';
    }
    if (betsPending.includes(betId)) {
      return 'PENDING';
    }
    return 'ERROR';
  }
  let shown = show.OVERVIEW;
  // for ESM environment, need to import modules as:
  // import bb, {donut} from "billboard.js";
  onMount((x) => {});

  function formatTime(time) {
    var date = new Date(time * 1000);
    return date.toLocaleString();
  }
</script>

<div id="main">
  <div id="sidebar">
    <button
      on:click={() => {
        shown = show.OVERVIEW;
      }}>Overview</button
    >
    <button on:click={() => (shown = show.BETS)}>Bet History</button>
    <button on:click={() => (shown = show.DEPOSIT)}>Deposit</button>

    <button on:click={() => (shown = show.WITHDRAWAL)}>Withdrawal</button>

    <button on:click={() => (shown = show.WITHDRAWAL)}>Verify Id</button>

    <button on:click={() => (shown = show.WITHDRAWAL)}>Contact Support</button>
  </div>
  <div id="container">
    {#if shown == show.OVERVIEW}
      <div id="body">
        <div id="Name-Holder">
          <h2>Hello {$user.userInfo.displayName}!</h2>
        </div>
        <div id="content">
          <div use:getTotalDeposit id="donutchart" />
          <div id="top-stats">
            <div>
              <p2>Account Creation Time</p2>
              <p3> {formatTime($user.userInfo.accountCreationTime)} </p3>
            </div>

            <div>
              <p2>Id Verified</p2>
              <p3> {$user.userInfo.idVerified} </p3>
            </div>
            <div>
              <p2>Lifetime bets</p2>
              <p3> {lifetimebets} </p3>
            </div>
            <div>
              <p2>Total withdrawals</p2>
              <p3> {totalIthdraals} </p3>
            </div>

            <div>
              <p2>Total Deposits</p2>
              <p3> {totaldeposits} </p3>
            </div>
            <div>
              <p2>Total Won From Bets</p2>
              <p3 id="won">
                {#if $user.userInfo !== null}
                  {$user.userInfo.gemsWon}
                {/if}
              </p3>
            </div>
            <div>
              <p2>Currently in bets</p2>
              <p3 id="betting">{currentlyBetting}</p3>
            </div>

            <div>
              <p2>Total Lost</p2>
              <p3 id="lost"> {totalLost} </p3>
            </div>
          </div>
        </div>

        <div id="linePoint" />
      </div>
    {:else if shown == show.DEPOSIT}
      <DepositTable />
    {:else if shown == show.WITHDRAWAL}
      <WithdrawalTable />
    {:else if shown == show.BETS}
      <TableContainer rowLength={7}>
        <thead>
          <tr>
            <th>Title</th>
            <th>Choice</th>
            <th>Gems Bet</th>
            <th>Outcome</th>
            <th>Bet Title</th>
            <th>Time</th>
            <th>Gems Change</th>
          </tr>
        </thead>
        <tbody>
          {#each $user.userInfo.bets as b}
            <tr>
              <td>{matchIdToMatch(b.matchid).title}</td>

              <td>{matchIdToMatch(b.matchid).options[b.choiceindex - 1]}</td>
              <td>{b.gemsbet}</td>
              <td>{getMatchOutcome(b.rowid)}</td>
              <td>{matchIdToMatch(b.matchid).title}</td>
              <td>{formatTime(b.timecreated)}</td>
              <td>
                {#if getMatchOutcome(b.rowid) != 'WON'}
                  -{b.gemsbet}
                {:else}
                  {$user.userInfo.winnings[b.matchid]}
                {/if}
              </td>
            </tr>
          {/each}
        </tbody>
      </TableContainer>
    {/if}
  </div>
</div>

<style>
  :root {
    --betting: #0a0aff;
    --won: #00cf4f;
    --lost: #cf0f0f;
  }
  #lost {
    color: var(--lost);
  }
  #betting {
    color: var(--betting);
  }
  #won {
    color: var(--won);
  }
  #sidebar {
    padding-top: 1vw;
    display: flex;
    flex-direction: column;
    gap: 0.9vw;
    min-height: 100%;
    width: 12%;
    margin-right: auto;
    border-right: 0.1px dashed black;
  }
  #sidebar * {
    width: 75%;
    min-height: 2%;
    transition: width, 200ms;
  }
  #sidebar *:hover {
    width: 88%;
  }
  #main {
    width: 100vw;
    min-height: 75vh;
    height: 100%;
    display: flex;
    flex-direction: row;
    justify-content: center;
    align-content: center;
  }
  #donutchart {
    justify-self: center;
    width: 35%;
    height: 100%;
  }
  #top-stats {
    margin-left: 10%;
    height: 100%;
    width: 80%;
    display: grid;
    gap: 1vw;
    grid-template-rows: 1fr 1fr 1fr;
    grid-template-columns: 1fr 1fr;
    justify-content: right;
    border: 2px dashed black;
  }
  p2 {
  }
  #top-stats div {
    display: flex;
    flex-direction: column;
    text-align: center;
  }
  h2 {
    margin-top: 0px;
  }
  #content {
    display: flex;
    flex-direction: row;
    height: 40vh;
  }
  #body {
    width: 100%;
  }
  p2 {
    font-size: 1.3vw;
  }
  p3 {
    font-weight: 200;
    font-size: 1.8vw;
    letter-spacing: 6px;
  }

  #linePoint {
    margin-top: 5vw;
    align-self: flex-end;
    width: 85vw;
    height: 40%;
  }
  :global(#linePoint *) {
    stroke-width: 4px;
  }
  #container {
    width: 100%;
    overflow: scroll;
  }
</style>
