<script>
  import * as echarts from 'echarts';
  import { onMount } from 'svelte';
  import { betCache, user } from '../lib/store';
  import InflunecerData from './constituent/InflunecerData.svelte';
  import A from './constituent/A.svelte';
  import ManageGems from './ManageGems.svelte';
  import WithdrawalTable from './WithdrawalTable.svelte';
  import WithdrawalModal from './WithdrawalModal.svelte';
  import DepositTable from './DepositTable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  import { callAPIPost } from '@app/lib/consts';
  let currentlyBetting = 0;
  let totalIthdraals;
  let lifetimebets;
  let totaldeposits;
  let totalLost;
  let betsLost = [];
  let betsWon = [];
  let betsPending = [];
  let donutOption = {
    tooltip: {
      trigger: 'item',
      formatter: '{a} <br/>{b}: {c} ({d}%)',
    },
    grid: {
      left: 0,
      right: 0,
      bottom: 0,
      top: 0,
    },
    legend: {
      data: [],
    },
    series: [
      {
        name: 'Access From',
        type: 'pie',
        selectedMode: 'single',
        label: {
          position: 'inner',
          fontSize: 14,
        },
        labelLine: {
          show: false,
        },
        data: [
          { value: 1548, name: 'Search Engine' },
          { value: 775, name: 'Direct' },
          { value: 679, name: 'Marketing' },
        ],
      },
    ],
  };
  var donut;
  function getTotalDeposit() {
    let pending = 0;
    let won = 0;
    let lost = 0;
    let refunded = 0;
    let result = { pending: 0, refund: 0, won: 0, lost: 0 };
    Object.keys($user.userInfo.matchOutcomes).forEach((key) => {
      let obj = $user.userInfo.matchOutcomes[key];
      console.log(obj);
      result[obj[1]] += obj[0];
    });
    donutOption.series[0].data.length = 0;
    Object.entries(result).forEach(([key, val]) => {
      if (val != 0 && key != 'refund') {
        donutOption.series[0].data.push({
          value: val,
          name: key,
        });
      }
    });

    console.log(result);
    let donutNode = document.getElementById('donut');
    donut = echarts.init(donutNode);
    donut.setOption(donutOption);
  }

  let unsub = () => {};
  unsub = user.subscribe((x) => {
    if (x == null) {
      return;
    }
    if (x.set == false) {
      return;
    } else {
      try {
        getTotalDeposit();
      } catch (e) {}
    }
  });

  const show = Object.freeze({
    OVERVIEW: Symbol('OVERVIEW'),
    BETS: Symbol('BETS'),
    DEPOSIT: Symbol('DEPOSIT'),
    WITHDRAWAL: Symbol('WITHDRAWAL'),
    IDVerification: Symbol('ID'),
    Influencer: Symbol('Influencer'),
  });
  function matchIdToMatch(matchId) {
    console.log(matchId);
    console.log(Object.values($betCache));
    return Object.values($betCache).filter((x) => x.rowId == matchId)[0];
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

  let images = {
    imageFront: null,
    imageBack: null,
  };
  function handleFileUpload(id, event) {
    console.log(id);
    let file = event.target.files[0];
    let image = null;
    const reader = new FileReader();
    reader.onload = () => {
      image = reader.result;
      images[id] = image;
      console.log(images);
    };
    reader.readAsDataURL(file);
  }
</script>

<div id="main">
  <div id="sidebar">
    <button
      on:click={() => {
        shown = show.OVERVIEW;
      }}>Overview</button
    >
    <button on:click={() => (shown = show.Influencer)}>Influencer</button>

    <button on:click={() => (shown = show.BETS)}>Bet History</button>
    <button on:click={() => (shown = show.DEPOSIT)}>Deposit</button>

    <button on:click={() => (shown = show.WITHDRAWAL)}>Withdrawal</button>

    <button on:click={() => (shown = show.IDVerification)}>Verify Id</button>

    <button on:click={() => (shown = show.WITHDRAWAL)}>Contact Support</button>
  </div>
  <div id="container">
    {#if shown == show.OVERVIEW}
      <div id="body">
        <div id="Name-Holder">
          {#if $user}
            <h2>Hello {$user.userInfo.displayName}!</h2>
          {/if}
        </div>
        <div id="content">
          <div use:getTotalDeposit id="donut" />
          <div id="top-stats">
            <div>
              <p2>Account Creation Time</p2>
              {#if $user}
                <p3> {formatTime($user.userInfo.accountCreationTime)} </p3>
              {/if}
            </div>

            <div>
              <p2>Id Verified</p2>
              {#if user}
                <p3> {$user.userInfo.idVerified} </p3>
              {/if}
            </div>
            <div>
              <p2>Lifetime bets</p2>
              <p3> {lifetimebets || 0} </p3>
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
                {#if $user}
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
    {:else if shown == show.IDVerification}
      <div style="margin:2vw; display: flex; flex-direction: column;">
        <h1>Id Verification</h1>
        <p1>
          In order to allow smooth and legal operations, and to protect teenagers and other young
          people, we require ID verification in order to allow the purchase of cryptocurrency using
          gems.
        </p1>

        <br />
        <p1>
          In accordance with consumer privacy, we do not store <u>Any User Identification</u>
          after verification.
        </p1>
        <br />
        <p1>See <A href="/FAQ"><a href="/FAQ">The FAQ</a></A> for more information</p1>
        <form s>
          <div>
            <div>
              <label for="front">
                <h1>Id front</h1>
              </label>
              <input
                id="front"
                on:change={(event) => handleFileUpload('imageFront', event)}
                required
                type="file"
                accept="image/*"
              />
            </div>
            <div>
              <label for="back">
                <h1>Id Back</h1>
              </label>
              <input
                on:change={(event) => handleFileUpload('imageBack', event)}
                required
                id="back"
                type="file"
                accept="image/*"
              />
            </div>
          </div>
          <br />
          <button
            style="margin-top: 2vw; width: 15vw"
            on:click={(e) => {
              e.preventDefault();
              console.log(images.imageFront.length + images.imageBack.length);
              callAPIPost('idverification', images);
            }}>Submit</button
          >
        </form>
      </div>
    {:else if shown == show.Influencer}
      <InflunecerData></InflunecerData>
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
  #donut {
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
    min-height: 100%;
  }
</style>
