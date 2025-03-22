<script>
  import * as echarts from 'echarts';
  import { onMount } from 'svelte';
  import { betCache, page, user } from '../lib/store';
  import InflunecerData from './constituent/InflunecerData.svelte';
  import A from './constituent/A.svelte';
  import ManageGems from './ManageGems.svelte';
  import WithdrawalTable from './WithdrawalTable.svelte';
  import WithdrawalModal from './WithdrawalModal.svelte';
  import DepositTable from './DepositTable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  import { callAPIGet, callAPIPost, changePage } from '@app/lib/consts';
  import Messages from './constituent/Messages.svelte';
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
  let stackOption = {
    xAxis: [
      {
        type: 'time',
        boundaryGap: false,
      },
    ],
    tooltip: {
      trigger: 'axis',
      axisPointer: {
        // Use axis to trigger tooltip
        type: 'shadow', // 'shadow' as default; can also be 'line' or 'shadow'
      },
    },
    legend: {
      data: [{ name: 'Gems' }],
    },

    yAxis: {},
    series: [
      {
        name: 'Gems',
        data: [],
        step: 'end',
        type: 'line',
        smooth: false,
        areaStyle: {
          opacity: 0.5,
        },
      },
    ],
  };
  var donut;
  var stackChart;
  function doStackedChart(node) {
    stackChart = echarts.init(node, 'dark');
    let data = {};
    $user.userInfo.gemChangeOverTime.forEach((x) => {
      let time = x.time * 1000;
      if (time in data) {
        if (x.currentGems > data[time]) {
          data[time] = x.currentGems;
        }
      } else {
        data[time] = x.currentGems;
      }
    });

    Object.entries(data).forEach(([x, y]) => {
      stackOption.series[0].data.push([Number(x), y]);
    });
    let time = Math.floor(new Date().getTime());
    let legnth = stackOption.series[0].data.length;
    let lastvalue = stackOption.series[0].data[legnth - 1];
    let last = [time, lastvalue[1]];

    stackOption.series[0].data.push(last);
    stackChart.setOption(stackOption);
  }
  let totalLost = 0;
  let totalWon = 0;
  let totalInBets = 0;
  let lifetimeBets = 0;
  function getTotalDeposit() {
    let result = { pending: 0, refund: 0, win: 0, lost: 0 };
    console.lo;
    Object.keys($user.userInfo.matchOutcomes).forEach((key) => {
      let obj = $user.userInfo.matchOutcomes[key];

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

    let donutNode = document.getElementById('donut');
    donut = echarts.init(donutNode, 'dark');
    donut.setOption(donutOption);

    let linePoint = document.getElementById('linePoint');
    doStackedChart(linePoint);
    totalLost = result.lost;
    totalWon = result.win;
    totalInBets = result.pending;
    lifetimeBets = totalWon + totalLost + totalInBets + result.refund;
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
    Influencer: Symbol('INFLUENCER'),
    Messages: Symbol('Messages'),
  });
  function matchIdToMatch(matchId) {
    return Object.values($betCache).filter((x) => x.rowId == matchId)[0];
  }
  let shown = show.BETS;
  // for ESM environment, need to import modules as:
  // import bb, {donut} from "billboard.js";
  function init() {
    if (!$user.set) {
      changePage('/');
    }
    let location = new URL(window.location);
    let place = location.searchParams.get('view');
    console.log(place);
    switch (place) {
      case 'OVERVIEW': {
        shown = show.OVERVIEW;
        break;
      }
      case 'Bets': {
        shown = show.BETS;
        break;
      }
      case 'INFLUENCER': {
        shown = show.Influencer;
        break;
      }
      case 'IDVerification': {
        shown = show.IDVerification;
        break;
      }
      case 'WITHDRAWAL': {
        shown = show.WITHDRAWAL;
        break;
      }
      case 'DEPOSIT': {
        shown = show.DEPOSIT;
        break;
      }
      case 'Messages': {
        shown = show.Messages;
        break;
      }
      default: {
        shown = show.OVERVIEW;
        break;
      }
    }
  }
  onMount(async (x) => {
    init();
  });

  function formatTime(time) {
    var date = new Date(time * 1000);
    return date.toLocaleString();
  }

  let images = {
    imageFront: null,
    imageBack: null,
  };
  function handleFileUpload(id, event) {
    let file = event.target.files[0];
    let image = null;
    const reader = new FileReader();
    reader.onload = () => {
      image = reader.result;
      images[id] = image;
    };
    reader.readAsDataURL(file);
  }

  function setParams(param) {
    let location = new URL(window.location);
    location.searchParams.set('view', param);
    window.history.pushState(null, '', location.toString());
  }
</script>

{#if $user.set}
  <div id="main">
    <div id="sidebar">
      <button
        on:click={() => {
          shown = show.OVERVIEW;
          setParams('OVERVIEW');
        }}>Overview</button
      >
      {#if $user.userInfo.isInfluencer}
        <button
          on:click={() => {
            setParams('INFLUENCER');
            shown = show.Influencer;
          }}>Influencer</button
        >
      {/if}

      <button
        on:click={() => {
          setParams('BETS');
          shown = show.BETS;
        }}>Bet History</button
      >
      <button
        on:click={() => {
          setParams('DEPOSIT');
          shown = show.DEPOSIT;
        }}>Deposit</button
      >

      <button
        on:click={() => {
          setParams('WITHDRAWAL');
          shown = show.WITHDRAWAL;
        }}>Withdrawal</button
      >

      {#if !$user.userInfo.idVerified}
        <button
          on:click={() => {
            setParams('IDVerification');
            shown = show.IDVerification;
          }}>Verify Id</button
        >
      {/if}

      <button
        on:click={() => {
          setParams('WITHDRAWAL');
          shown = show.WITHDRAWAL;
        }}>Contact Support</button
      >
      <button
        on:click={() => {
          setParams('Messages');
          shown = show.Messages;
        }}>Messages</button
      >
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
                <p3>{lifetimeBets} </p3>
              </div>
              <div>
                <p2>Total withdrawals</p2>
                <p3> </p3>
              </div>

              <div>
                <p2>Total Deposits</p2>
                <p3> </p3>
              </div>
              <div>
                <p2>Total Won From Bets</p2>
                <p3 id="won">
                  {totalWon}
                </p3>
              </div>
              <div>
                <p2>Currently in bets</p2>
                <p3 id="betting">{totalInBets}</p3>
              </div>

              <div>
                <p2>Total Lost</p2>
                <p3 id="lost"> {totalLost} </p3>
              </div>
            </div>
          </div>

          <div use:doStackedChart id="linePoint" />
        </div>
      {:else if shown == show.DEPOSIT}
        <DepositTable />
      {:else if shown == show.WITHDRAWAL}
        <WithdrawalTable />
      {:else if shown == show.BETS}
        <table style="width : 100%">
          <thead>
            <tr>
              <th>Match</th>
              <th>Event</th>
              <th>Gems</th>
              <th>Outcome</th>
            </tr>
          </thead>
          <tbody>
            {#each Object.entries($user.userInfo.matchOutcomes) as [key, val]}
              <tr>
                <td style="max-width: 20%">
                  <A href="/match?matchid={key}">
                    <u style="cursor: grabbing">
                      {val[2].split(' at ')[0]}
                    </u>
                  </A>
                </td>
                <td style="max-width: 20%">{val[2].split(' at ')[1]}</td>
                <td style="width: 5%">{val[0]}</td>
                <td>{val[1]}</td>
              </tr>
            {/each}
          </tbody>
        </table>
      {:else if shown == show.IDVerification}
        <div style="margin:2vw; display: flex; flex-direction: column;">
          <h1>Id Verification</h1>
          <p1>
            In order to allow smooth and legal operations, and to protect teenagers and other young
            people, we require ID verification in order to allow the purchase of cryptocurrency
            using gems.
          </p1>

          <br />
          <p1>
            In accordance with consumer privacy, we do not store <u>Any User Identification</u>
            after verification.
          </p1>
          <br />
          <p1>See <A href="/FAQ"><a href="/FAQ">The FAQ</a></A> for more information</p1>
          <div class="mid-break"></div>
          <div
            style="display: flex; justify-content: space-between; margin-left: 10%; margin-right: 10%;"
          >
            <div>
              <p2>Some examples of valid ID include the following</p2>
              <ul>
                <li>Passport</li>
                <li>Local/Country Identification</li>
                <li>Drivers License</li>
                <li>etc. Any legal identifying document</li>
              </ul>
            </div>
            <div>
              <p2>As long as it meets the following criteria</p2>
              <ul>
                <li>Is not expired</li>
                <li>Has a valid recent photo of you</li>
                <li>Has your First name, Last name, Date of Birth, and, Address</li>
              </ul>
            </div>
          </div>
          <p2>Non-English Identification may take a bit longer due to translation and research.</p2>
          <div class="mid-break"></div>
          <form>
            <div id="id-photo">
              <div class="input-holder">
                <h2>
                  Id Front<icon>publish</icon>
                </h2>

                {#if images.imageFront != null}
                  <img class="preview-images" alt="front-image" src={images.imageFront} />
                {/if}
                <input
                  id="front"
                  on:change={(event) => handleFileUpload('imageFront', event)}
                  required
                  type="file"
                  accept="image/*"
                />
              </div>

              <div class="input-holder">
                <h2>
                  Id Back

                  <icon>publish</icon>
                  {#if images.imageBack != null}
                    <img class="preview-images" alt="back-image" src={images.imageBack} />
                  {/if}
                </h2>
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
                callAPIPost('idverification', images);
              }}>Submit</button
            >
          </form>
        </div>
      {:else if shown == show.Influencer}
        <InflunecerData></InflunecerData>
      {:else if shown == show.Messages}
        <Messages />
      {/if}
    </div>
  </div>
{/if}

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
    padding-top: 20px;
    display: flex;
    flex-direction: column;
    gap: 20px;
    min-height: 100%;
    width: 300px;
    margin-right: auto;
    border-right: 0.1px dashed black;
  }
  #sidebar * {
    width: 75%;
    height: 40px;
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
    background-color: var(--BackTone0);
    color: var(--TextColor);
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
    height: 50vh;
  }
  :global(#linePoint *) {
    stroke-width: 4px;
  }
  #container {
    width: 100%;
    min-height: 100%;
  }
  th {
    text-align: left;
  }
  input[type='file'] {
    background-color: var(--HighlightTone0);
    position: absolute;
    height: 100px;
    opacity: 0;
  }
  .input-holder {
    display: flex;
    flex-direction: column;
    justify-content: center;
    text-align: center;
    align-items: center;
    width: 100%;
    min-height: 100px;
    background-color: var(--BackTone1);
    padding-top: 10px;
    padding-bottom: 10px;
  }
  .input-holder icon {
    align-self: center;
  }
  #id-photo {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  .preview-images {
    display: block;
    max-width: 400px;
    max-height: 400x;
    overflow: hidden;
  }
</style>
