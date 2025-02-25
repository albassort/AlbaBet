<script>
  import { FileCopyAltSolid, CheckOutline } from 'flowbite-svelte-icons';
  import NumberFlow from '@number-flow/svelte';
  import Slide from 'flowbite-svelte/Slide.svelte';
  import Typewriter, { concurrent } from 'svelte-typewriter';
  import ModalTest from './constituent/ModalTest.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import Deposit from './Deposit.svelte';

  import { fade, fly, scale, slide } from 'svelte/transition';
  import {
    sleep,
    formatImageUrl,
    getApiPath,
    newEventStreamsFetch,
    callAPIPost,
  } from '@app/lib/consts';
  import {
    loginSignupStore,
    betMeta,
    cacheData,
    popupStore,
    user,
    betLocalStore,
  } from '@app/lib/store';
  import { onDestroy, onMount } from 'svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  let dataLeft = '23498ewroihjdfoilgjdriloghsefq';
  let timeRemaining = 947379;
  let hourDiv = 60 * 60 * 1000;
  let test = '';
  let msTimer;
  export let popup;
  function pad(num, size) {
    num = num.toString();
    while (num.length < size) num = '0' + num;
    return num;
  }
  let nowUnix = 0;
  function managePins(sidestr) {
    let side = betData[sidestr];
    if (side.pinnedBet == null && side.pinnedBets.length == 0) {
      return;
    }
    nowUnix = Math.floor(Date.now() / 1000);
    let shift = true;
    if (side.pinnedBet != null) {
      if (side.pinnedStartTime + side.pinnedLength >= nowUnix) {
        side.pinnedPercentage =
          (side.pinnedStartTime + (side.pinnedLength - nowUnix)) / side.pinnedLength;

        shift = false;
      }
    }
    if (side.pinnedBets.length == 0 && shift) {
      side.pinnedBet = null;
    } else if (side.pinnedBets.length != 0 && shift) {
      side.pinnedBet = structuredClone(side.pinnedBets[0]);
      side.pinnedStartTime = structuredClone(nowUnix);
      side.pinnedLength = 5;
      side.pinnedBets.shift();

      side.pinnedPercentage = 1;
    }
  }
  let pinnedManage = setInterval(() => {
    managePins('left');
    managePins('right');
  }, 1000);
  let timer = setInterval(() => {
    if ($betMeta && id != null) {
      if (!(id in $betMeta)) {
        clearInterval(timer);
      }
      timeRemaining = timeUntil($betMeta[id].timeEnded);
      // console.log(timeRemaining);
      if (0 >= timeRemaining) {
        test = 'BETTING CLOSED';
        clearInterval(timer);
        return;
      }
      let hours = Math.floor(timeRemaining / hourDiv);
      let minutesSeconds = timeRemaining - hours * hourDiv;
      let minutes = Math.floor(minutesSeconds / (60 * 1000));
      let secondsWithMili = (minutesSeconds - minutes * (60 * 1000)) / 1000;
      let seconds = Math.floor(secondsWithMili);
      let mili = Math.floor((secondsWithMili % 1) * 1000);
      let miliString = String(mili);
      test = `${pad(hours, 2)}:${pad(minutes, 2)}:${pad(seconds, 2)}.${pad(miliString, 3)}`;
    }
  }, 50);
  function choiceToSide() {
    //todo optimize, this gets called a lot
    // console.log(betData.meta);
    if (betData.meta.choice == 1) {
      return 'right';
    }

    if (betData.meta.choice == 0) {
      return 'left';
    }
  }
  let betData = {
    meta: {
      currentBet: 0,
      choice: -1,

      bettingClosed: false,
      nowUnix: 0,
      betConcluded: false,
      betVictor: 0,
      commissionPercentage: 0.0,
    },
    left: {
      q: [],
      pinnedBets: [],
      showChange: false,
      gems: 100,
      change: 0,
      totalBetters: 100,
      returnRate: '1:1.25',
      latestBet: null,
      pinnedBet: null,
      pinnedStartTime: 0,
      pinnedLength: 0,
      topBet: null,
      pinnedPercentage: 0.0,
      victor: false,
    },
    right: {
      q: [],
      pinnedBets: [],
      showChange: false,
      gems: 100,
      change: 0,
      totalBetters: 100,
      returnRate: '1:1.25',
      latestBet: null,
      pinnedBet: null,

      pinnedStartTime: 0,
      pinnedLength: 0,
      topBet: null,
      pinnedPercentage: 0.0,
      victor: false,
    },
  };

  function getCommission(num) {
    console.log(betData.meta.commissionPercentage / 100);
    return Math.ceil(num * (betData.meta.commissionPercentage / 100));
  }
  function getAfterCommission(num) {
    return Math.floor(num * (1 - betData.meta.commissionPercentage / 100));
  }
  function calculateBetMeta(left, right, metaData) {
    let sum = left + right;

    let leftData = (sum / left).toFixed(3);
    let rightData = (sum / right).toFixed(3);

    metaData.left.returnRate = leftData;
    metaData.right.returnRate = rightData;

    return { left: leftData, right: rightData };
  }
  async function increaseNumber(key) {
    while (true) {
      if (betData[key].change > 0) {
        betData[key].showChange = true;
        await sleep(400);
        while (betData[key].change > 0) {
          if (betData[key].change >= 10000) {
            betData[key].change -= 1000;
            await sleep(10);
            betData[key].gems += 1000;
          }
          if (betData[key].change >= 1000) {
            betData[key].change -= 10;
            await sleep(1);
            betData[key].gems += 10;
          } else {
            betData[key].change -= 1;
            betData[key].gems += 1;
          }
          await sleep(2);
        }
      }
      betData[key].showChange = false;
      await sleep(10);
    }
  }

  increaseNumber('left');
  increaseNumber('right');
  let delay = 500;
  let qLeft = [];
  let qRight = [];
  let unsubscribe = () => {};
  let unsubscribeUser = () => {};
  let abort = new AbortController();

  let id = null;
  onMount(() => {
    const params = new URLSearchParams(window.location.search);
    console.log(params);
    let matchId = params.get('matchid');
    id = matchId;

    //TODO: DO SOMETHING :3
    if (matchId == '') {
      throw 'EEE';
    }
    void newEventStreamsFetch(
      `/events?matchid=${matchId}`,
      {
        method: 'GET',
        headers: { Authorization: 'HEHE LOOOLLS' },
        signal: abort.signal,
      },
      (obj) => {
        console.log(obj);
        // console.log(obj);
        switch (obj.pushType) {
          case 'IndividualBet': {
            let store = $betLocalStore;
            store[id].gems[obj.bet.choiceIndex - 1] += obj.bet.gemsBet;
            betLocalStore.set(store);

            if (obj.bet.choiceIndex == 1) {
              betData.left.q.push(obj);
            } else {
              console.log('SEND');
              betData.right.q.push(obj);
            }
            break;
          }
          case 'LocalState': {
            betData.left.gems = obj.localBet.gems[0];
            betData.right.gems = obj.localBet.gems[1];
            betData.left.latestBet = obj.localBet.latestBets[0];
            betData.right.latestBet = obj.localBet.latestBets[1];

            let store = $betLocalStore;

            store[id] = obj.localBet;
            betLocalStore.set(store);

            betData.left.topBet = obj.localBet.largestBets[0];
            betData.right.topBet = obj.localBet.largestBets[1];

            betData.left.totalBetters = obj.localBet.uniqueBetters[0];
            betData.right.totalBetters = obj.localBet.uniqueBetters[1];
            console.log(obj);
            betData.meta.commissionPercentage = obj.localBet.commissionPercentage;
          }
        }
        // console.log(obj.old);
      },
    );

    // console.log(timeRemaining);
    unsubscribe();
  });
  unsubscribeUser = user.subscribe((x) => {
    if (x.set == false) {
      return;
    }

    console.log($user);
    let betRowId = $betMeta[id].rowId;
    console.log(betRowId);
    let currentBets = $user.userInfo.bets.filter((x) => x.matchid == betRowId);
    if (currentBets.length != 0) {
      betData.meta.choice = currentBets[0].choiceindex - 1;
      let totalbet = currentBets.map((x) => x.gemsbet).reduce((acc, x) => acc + x);

      betData.meta.currentBet = totalbet;
    }
    console.log(currentBets);
  });

  async function doTHing(q, showText, sideStr) {
    while (true) {
      if (betData[sideStr].q.length != 0) {
        betData[sideStr].showChange = true;
        let jsonData = betData[sideStr].q[0];
        console.log(jsonData);
        let bet = jsonData.bet;
        betData[sideStr].pinnedBets.push(bet);
        // console.log(jsonData);
        betData[sideStr].latestBet = jsonData.bet;

        let gemsChange = bet.gemsBet;
        betData[sideStr].change += gemsChange;
        if (gemsChange >= betData[sideStr].topBet.gemsBet) {
          betData[sideStr].topBet = bet;
        }
        if (bet.newBetter) {
          betData[sideStr].totalBetters += 1;
        }
        if (betData[sideStr].q.length == 1) {
          betData[sideStr].q = [];
        } else {
          betData[sideStr].q.shift();
        }
      }

      await sleep(500);
    }
  }
  //import { renderQR } from '@app/lib/generated/qr';
  // let x = renderQR('meow');
  let showModal = false;
  let showTextLeft = false;
  let showTextRight = false;

  doTHing(qLeft, showTextLeft, 'left');
  doTHing(qLeft, showTextLeft, 'right');
  let betValue = null;
  let betMode = 'none';
  let checkLeft = false;
  let checkRight = false;
  let agreed = false;
  let anon = false;
  function change(on, option) {
    if (on) {
      if (option == 'right') {
        checkLeft = false;
        betMode = 'right';
      } else if (option == 'left') {
        checkRight = false;
        betMode = 'left';
      }
    }
    // console.log(on, option);
    if (!checkLeft && !checkRight) {
      betMode = 'none';
    }
  }
  let previewData = structuredClone(betData);

  function mutatePreviewData(gems, concurrentData, betMode) {
    // console.log('Preview Data Mutation');
    if (gems == 0 || betMode == 'none') {
      previewData = structuredClone(concurrentData);
      return;
    }
    let gemsNumber = Number(gems);
    let result;
    if (betMode == 'left') {
      result = calculateBetMeta(
        concurrentData.left.gems + gemsNumber,
        concurrentData.right.gems,
        previewData,
      );
    } else if (betMode == 'right') {
      result = calculateBetMeta(
        concurrentData.left.gems,
        concurrentData.right.gems + gemsNumber,
        previewData,
      );
    }
    previewData.left.returnRate = result.left;
    previewData.right.returnRate = result.right;
  }
  function hideDepositModal(modal) {
    if (modal) {
      depositModal = false;
    }
  }
  $: change(checkLeft, 'left');
  $: change(checkRight, 'right');
  $: calculateBetMeta(betData.left.gems, betData.right.gems, betData);
  $: mutatePreviewData(getAfterCommission(betValue), betData, betMode, previewData);
  $: hideDepositModal(showModal);
  let showTooltip = false;
  let tooltipx = 0;
  let tooltipy = 0;
  let toolTipText = '';
  let depositModal = false;
  function tooltip(element, str) {
    let mouseLeft = false;
    let attempt = 0;
    element.addEventListener('mouseover', async (event) => {
      mouseLeft = false;
      showTooltip = false;
      attempt += 1;
      let currentAttempt = structuredClone(attempt);
      await sleep(700);

      if (showTooltip || mouseLeft) {
        // console.log('mouseleft', mouseLeft);
        showTooltip = false;
        return;
      }
      if (currentAttempt != attempt) {
        return;
      }
      toolTipText = str;
      showTooltip = true;
    });

    element.addEventListener('mouseleave', async () => {
      showTooltip = false;
    });

    element.addEventListener('mouseout', async () => {
      showTooltip = false;
      mouseLeft = true;
    });

    element.addEventListener('mousemove', async (event) => {
      // console.log(event);
      tooltipy = event.clientY - 50;
      tooltipx = event.clientX - 20;
    });
  }

  onMount(async () => {
    while (0) {
      await sleep(2000);
      commentMeta.left.largestBetUser = 'CumSex68';
      await sleep(2000);
      commentMeta.left.largestBetUser = 'Drabon';
    }
  });

  onDestroy(() => {
    abort.abort();
  });

  function timeUntil(t2) {
    let t1 = new Date();
    return t2 * 1000 - t1.getTime();
  }

  let showBetWindow = true;
  let showCheck = false;
</script>

<div
  id="tooltip"
  style="opacity : {showTooltip ? '0.85' : '0'}; top : {tooltipy}px; left : {tooltipx}px  "
>
  <p5>{toolTipText}</p5>
</div>
<ModalTest bind:showModal>
  <div class="modal-container">
    {#if showCheck}
      <div class="checkbox circle" in:fade={{ delay: 10 }}>
        <CheckOutline color="#00BC0F" strokeWidth={0.3} />
      </div>
    {/if}
    {#if showBetWindow}
      <div style="width : 100%">
        <h2>Confirm Bet</h2>
        <div class="bet-selection">
          <CheckBox bind:checked={checkLeft} checkBoxLabel="Name 1" />
          <CheckBox bind:checked={checkRight} checkBoxLabel="Name 2" />
        </div>
        <div class="mid-break" />

        <div id="total-box">
          <p5>Total Placed: </p5>
          <p5 id="coin-total">{betValue}</p5>
        </div>
        <div id="total-box">
          <p5>Commission ({betData.meta.commissionPercentage}%): </p5>
          <p5 id="coin-total">{getCommission(betValue)}</p5>
        </div>
        <div id="total-box">
          <p3>Total on position: </p3>
          <p3 id="coin-total">{getAfterCommission(betValue)}</p3>
        </div>
        <div style="margin-top: 30px;">
          <InputNumber bind:value={betValue} min="10" max="10000000000" placeholder="Gems To Bet" />
        </div>
        {#if betMode != 'none'}
          <div class="middle-data preview {betMode}">
            <p4 id="coin-total">
              {getAfterCommission(betValue) + betData.meta.currentBet} -> {(
                (getAfterCommission(betValue) + betData.meta.currentBet) *
                previewData[betMode].returnRate
              ).toFixed(3)}</p4
            >
            <p4>1:{previewData[betMode].returnRate}</p4>
          </div>
        {/if}
        <div class="mid-break" style="margin : 30px;" />
        <div id="consent-box">
          <small>
            "By clicking you confirm that your choice is __non changeable__. You can increase your
            position, never decrease it. You cannot bet to multiple sides, either."
          </small>
          <div style="height: 40px;">
            <CheckBox bind:checked={agreed} checkBoxLabel="I understand" />
          </div>

          <div style="height: 40px;">
            <CheckBox bind:checked={anon} checkBoxLabel="Bet Anonymously" />
          </div>
        </div>
        {#if betValue > 10 && betMode != 'none' && agreed}
          <div class="mid-break" style="margin : 5px;" />
          <button
            on:click={async () => {
              if (Number(betValue) > $user.userInfo.gems) {
                depositModal = true;
              } else {
                if (betMode == 'left') {
                  betData.meta.choice = 0;
                } else {
                  betData.meta.choice = 1;
                }
                betData.meta.currentBet += getAfterCommission(Number(structuredClone(betValue)));
                showBetWindow = false;
                await sleep(300);
                showCheck = true;
                await sleep(1500);
                showModal = false;
                showCheck = false;
                showBetWindow = true;
                let bet = await callAPIPost(
                  'bet',
                  {
                    amount: Number(betValue),
                    choiceIndex: betData.meta.choice + 1,
                    matchId: id,
                    anonymous: anon,
                  },
                  $popupStore,
                );
                console.log(bet);
                betValue = 0;
              }
            }}
            in:fly
            id="submit">Submit</button
          >
          <ModalTest bind:showModal={depositModal}>
            <Deposit />
          </ModalTest>
        {/if}
      </div>
    {/if}
  </div>
</ModalTest>

<div id="test-container">
  <div id="title">
    {#if id != null && $betMeta != null && id in $betMeta}
      <h3>{$betMeta[id].title}</h3>
    {/if}
  </div>
  <div id="container">
    <div id="upper">
      <div class="image-holder left">
        <div style="text-align: left;" class="name-holder">
          <p5 id="name">
            {#if $betMeta != null}
              {$betMeta[id].options[0]}
            {/if}
          </p5>
        </div>
        <div class="img">
          {#if id != null && $betMeta != null && id in $betMeta}
            <img alt="mario" src={formatImageUrl($betMeta[id].optionsImages[0])} />
          {/if}
        </div>
      </div>
      <div use:tooltip={'The amount on the position for Name2'} class="bet left">
        {#if betData.left.victor}
          <p6 class="winner left">WINNER!</p6>
        {/if}
        {#if betData.left.showChange}
          <p6
            id="left-bump"
            in:fly={{ delay: 20, x: 0, y: -50, duration: delay, opacity: 0.2 }}
            out:fly>+{betData.left.change}</p6
          >/
        {/if}
        <p6 data-tooltip="Test" class="bet-left-amount">
          {betData.left.gems}
        </p6>
      </div>
      <p4></p4>
      <p4 id="vs">V.S</p4>
      <div class="bet right">
        {#if betData.right.victor}
          <p6 class="winner right">WINNER!</p6>
        {/if}
        {#if betData.right.showChange}
          <p6
            id="right-bump"
            in:fly={{ delay: 20, x: 0, y: -50, duration: delay, opacity: 0.2 }}
            out:fly>+{betData.right.change}</p6
          >
        {/if}
        <p6 class="bet-right-amount">{betData.right.gems}</p6>
      </div>
      <div class="image-holder right">
        <div class="name-holder right">
          <p5 style="" id="name">
            {#if id != null && $betMeta != null && id in $betMeta}
              {$betMeta[id].options[1]}
            {/if}
          </p5>
        </div>
        <div class="img right">
          {#if id != null && $betMeta != null && id in $betMeta}
            <img alt="mario" src={formatImageUrl($betMeta[id].optionsImages[1])} />
          {/if}
        </div>
      </div>
    </div>
    <div id="middle">
      <div class="middle-data left">
        <div class=" flex flex-col">
          <p4 use:tooltip={'Users betting for Name1'}>{betData.left.totalBetters}</p4>
          <p3>Num. Of Betters</p3>
        </div>
        <div class="flex flex-col">
          <p4 use:tooltip={'Return ratio'}>1:{betData.left.returnRate}</p4>
          <p3>Return Ratio</p3>
        </div>
        <div class="flex flex-col">
          <p4 use:tooltip={'Largest bet on Name1'}>
            {#if betData.left.topBet != null}
              {betData.left.topBet.gemsBet}
            {:else}
              --
            {/if}
          </p4>
          <p3>Largest Bet</p3>
        </div>
      </div>

      <div class="middle-data right">
        <div class="flex flex-col">
          <p4>
            {#if betData.right.topBet != null}
              {betData.right.topBet.gemsBet}
            {:else}
              --
            {/if}
          </p4>

          <p3>Largest Bet</p3>
        </div>

        <div class="flex flex-col">
          <p4>1:{betData.right.returnRate}</p4>
          <p3>Return Ratio</p3>
        </div>

        <div class="flex flex-col">
          <p4>{betData.right.totalBetters}</p4>

          <p3>Num. Of Betters</p3>
        </div>
      </div>
    </div>
    <div id="lower">
      {#if betData.meta.bettingClosed}
        <button class="bet-button left closed">Betting Closed</button>
      {:else if betData.meta.choice == 1}
        <button class="bet-button left closed">Bet On Left</button>
      {:else}
        <button
          on:click={() => {
            console.log($user);
            if (!$user.set) {
              $loginSignupStore();
            } else {
              previewData = betData;
              checkLeft = true;
              change(true, 'left');
              showModal = true;
            }
          }}
          class="bet-button left {betData.meta.bettingClosed ? 'closed' : ''}">Bet On Left</button
        >
      {/if}
      <div id="timer">
        <p6>
          {#if $betMeta != null}
            {test}
          {/if}
        </p6>
      </div>

      {#if betData.meta.bettingClosed}
        <button class="bet-button right closed">Betting Closed</button>
      {:else if betData.meta.choice == 0}
        <button class="bet-button right closed">Bet On Right</button>
      {:else}
        <button
          on:click={() => {
            previewData = betData;
            checkRight = true;
            change(true, 'right');
            showModal = true;
          }}
          class="bet-button right {betData.meta.bettingClosed ? 'closed' : ''}}"
        >
          Bet On Right</button
        >
      {/if}
    </div>
    <div id="events-container">
      <div class="events-log left">
        {#if betData.left.topBet != null}
          {#key betData.left.topBet.name}
            <div
              class="wrapper"
              use:tooltip={'Largest bet on name1'}
              in:slide={{ x: -70, opacity: 0, delay: 600 }}
              id="top-comment"
            >
              <p4>Largest bet:</p4>

              <div class="event-gems">
                <p3>{betData.left.topBet.name}</p3>
                <p3>{betData.left.topBet.gemsBet}</p3>
              </div>
              <div class="wrapper-space" />
            </div>
          {/key}
        {/if}

        {#if betData.left.pinnedBet != null}
          {#key betData.left.pinnedBet.name}
            <div
              class="wrapper"
              use:tooltip={'A big bet!'}
              in:fly={{ x: -30, opacity: 0, delay: 300 }}
              id="pinned-bet"
            >
              <p4>Featured bet:</p4>

              <div class="event-gems">
                <p3>{betData.left.pinnedBet.name}</p3>
                <p3>{betData.left.pinnedBet.gemsBet}</p3>
              </div>

              <div
                style="background-color: blue; width : {betData.left.pinnedPercentage * 100}%"
                class="wrapper-space"
              />
            </div>
          {/key}
        {/if}
        {#if betData.left.latestBet != null}
          {#key betData.left.latestBet.name}
            <div
              class="wrapper"
              use:tooltip={'most recent bet'}
              in:fly={{ x: -30, opacity: 0, delay: 0 }}
              id="top-comment"
            >
              <p4>Most Recent Bet:</p4>
              <div class="event-gems">
                <p3>{betData.left.latestBet.name}</p3>
                <p3>{betData.left.latestBet.gemsBet}</p3>
              </div>
              <div class="wrapper-space" />
            </div>
          {/key}
        {/if}
      </div>
      {#if betData.meta.currentBet != 0}
        <div id="your-bet">
          <div class="middle-data {choiceToSide()}">
            <div class="flex flex-col">
              <p4>{betData.meta.currentBet}</p4>
              <p3>Current Bet</p3>
            </div>

            <div class="flex flex-col">
              <p4>{(betData.meta.currentBet * betData[choiceToSide()].returnRate).toFixed(3)}</p4>
              <p3>Current Return</p3>
            </div>
          </div>
        </div>
      {/if}
      <div class="events-log right">
        {#if betData.right.topBet != null}
          {#key commentMeta.right.topBet}
            <div
              use:tooltip={'Largest bet on name1'}
              in:fly={{ x: 70, opacity: 0, delay: 600 }}
              id="top-comment"
              class="wrapper"
            >
              <p4>Largest Bet:</p4>
              <div class="event-gems">
                <p3>{betData.right.topBet.name}</p3>
                <p3>{betData.right.topBet.gemsBet}</p3>
              </div>
              <div class="wrapper-space" />
            </div>
          {/key}
        {/if}
        {#if betData.right.pinnedBet != null}
          {#key betData.right.pinnedBet.name}
            <div
              use:tooltip={'A big bet!'}
              in:fly={{ x: 30, opacity: 0, delay: 300 }}
              id="pinned-bet"
              class="wrapper"
            >
              <p4>Featured bet:</p4>

              <div class="event-gems">
                <p3>{betData.right.pinnedBet.name}</p3>
                <p3>{betData.right.pinnedBet.gemsBet}</p3>
              </div>
              <div style="width : {betData.right.pinnedPercentage * 100}%" class="wrapper-space" />
            </div>
          {/key}
        {/if}
        {#if betData.right.latestBet != null}
          {#key betData.right.latestBet.name}
            <div
              use:tooltip={'most recent bet'}
              in:fly={{ x: 30, opacity: 0, delay: 300 }}
              id="top-comment"
              class="wrapper"
            >
              <p4>Most Recent Bet:</p4>

              <div class="event-gems">
                <p3>{betData.right.latestBet.name}</p3>
                <p3>{betData.right.latestBet.gemsBet}</p3>
              </div>

              <div class="wrapper-space" />
            </div>
          {/key}
        {/if}
      </div>
    </div>
  </div>
</div>

<style>
  @keyframes winner {
    0% {
      --p: 0%;
    }
    25% {
      --p: 100%;
    }
    75% {
      --p: 50%;
    }
    100% {
      --p: 0%;
    }
  }
  .event-gems * {
    font-family: monospace;
    font-size: 2.5vh;
    height: 100%;
  }
  .event-gems {
    height: 50%;
    display: flex;
    flex-direction: row;

    justify-content: space-between;
    margin-left: 0.5vw;

    margin-right: 0.5vw;
    gap: 1vw;
    text-overflow: ellipsis;
    overflow-x: scroll;
  }
  .event-log.right {
    margin-left: auto;
  }
  .wrapper-space {
    background-color: red;
    height: 3%;
    width: 0%;
    transition: width 200ms;
  }
  .name-holder {
    display: flex;
    height: 50%;
    width: 100%;
    margin-bottom: 1vh;
    line-height: 3vh;
    font-family: monospace;
    font-weight: bold;
  }
  .name-holder.right {
    text-align: right;
  }
  .wrapper p4 {
    margin: auto;
    font-size: 2.8vh;
  }

  .wrapper {
    display: flex;
    justify-content: center;
  }
  .events-log div.wrapper {
    border: 0.1vw solid black;
    flex-direction: column;
    width: 100%;
    height: 8.5vh;
    display: flex;
    justify-content: center;
  }
  .events-log {
    margin-left: 0vw;
    height: 100%;
    width: 27%;
    display: flex;
    flex-direction: column;
    gap: 0.8vw;
  }
  .closed {
    background: grey !important;
  }
  #events-container {
    margin: 5vh;
    min-height: 30vh;
    border: 0.2vh solid red;
    display: flex;
    justify-content: space-between;
  }
  #test-container {
    overflow: hide;
    width: 97vw;
    min-height: 120vh;
  }
  #container {
    width: 100%;
    min-height: 60vh;
    display: flex;
    justify-content: center;
    flex-direction: column;
  }
  #your-bet {
    margin-top: auto;
    margin-bottom: auto;
  }
  #upper {
    display: flex;
    height: 30vh;
    width: 100%;
  }
  .img {
    display: flex;
    height: 20vh !important;
  }
  .img.right {
    justify-content: right;
  }
  img {
    all: inherit;
  }
  .image-holder {
    display: flex;
    flex-direction: column;
    justify-content: end;
    width: 25vh;
  }
  .image-holder.left {
    text-align: right;
    align-content: left;
  }
  .image-holder.right {
    text-align: left;
    justify-content: right;
  }
  .image-holder.right img {
    align-self: self-end;
  }
  #consent-box {
    display: flex;
    flex-direction: column;
    gap: 10px;
  }
  p6 {
    font-size: 3vw;
    font-family: monospace;
  }
  #vs {
    margin-top: 10%;
    margin-left: auto;
    margin-right: auto;
    font-size: 4vw;
  }
  .bet {
    margin-top: auto;
    letter-spacing: 1vw;
    display: flex;
    flex-direction: column;
    width: 19vw;
  }

  .bet.left {
    margin-left: 4vw;
    text-align: right;
  }
  .bet-left-float {
  }
  .bet-left-amount {
    color: blue;
    border-bottom: 0.5vh solid blue;
  }
  .bet-right-amount {
    border-bottom: 0.5vh solid red;
  }
  .bet.right {
    margin-right: 4vw;
  }
  :global(img) {
    position: relative;
  }
  #name {
    align-self: flex-end;
    font-size: 1.8vw;
  }
  #middle {
    margin-top: 3vw;

    display: flex;
    vertical-align: middle;
    width: 100%;
    justify-content: space-between;
  }
  .middle-data {
    display: flex;
    gap: 4vw;

    text-align: center;
    align-items: center;
    justify-content: center;
  }
  .middle-data p4 {
    text-align: center;
    font-size: 2.2vw;
    font-family: monospace;
  }
  .middle-data.right {
  }

  .middle-data.left {
  }

  .middle-data.right p4 {
    border-bottom: 0.6vh solid red;
  }
  .middle-data.left p4 {
    border-bottom: 0.6vh solid blue;
  }
  .middle-data.preview {
    margin-top: 50px;
  }
  .middle-data p3 {
    font-size: 1.1vw;
  }
  #lower {
    margin-top: 3vw;
    width: 100%;
    display: flex;
    justify-content: space-between;
  }
  .bet-button {
    all: initial;
    width: 14vw;
    height: 7vh;
    font-size: 2vw;
    text-align: center;
    border: 0.2vh solid black;
  }

  .bet-button.closed:hover {
    cursor: not-allowed;
  }
  .bet-button:hover {
    cursor: grab;
  }

  @property --p {
    syntax: '<percentage>';
    inherits: false;
    initial-value: 10%;
  }

  @property --c {
    syntax: '<color>';
    inherits: false;
    initial-value: #000000;
  }
  .bet-button.left {
    --p: 100%;
    background: linear-gradient(to left, #00ffbb, var(--p), #00ddff);
    margin-left: 5vw;
    background-position: left center;
    transition:
      --p 400ms,
      ease;
  }
  .bet-button:hover {
    --p: 0% !important;
  }
  .bet-button.right {
    --p: 90%;
    background: linear-gradient(to right, #e04f2f, var(--p), #ff2f3f);
    margin-right: 5vw;
    transition:
      --p 200ms,
      ease;
  }
  #timer {
    height: 5vh;
    font-weight: 2vw;
  }
  #timer p6 {
    font-family: monospace;
    font-size: 2vw;
  }
  #left-bump {
    width: fit-content;
    margin-left: auto;
    background-image: linear-gradient(to right, blue, red);
    color: transparent;
    background-clip: text;
  }

  #right-bump {
    background-image: linear-gradient(to right, red, blue);
    color: transparent;
    background-clip: text;
  }
  .winner {
    color: transparent;
    background-clip: text;
    animation-name: winner;
    animation-duration: 1s;
    animation-timing-function: linear;
    animation-iteration-count: infinite;
    transition: --p, 200ms;
  }
  .winner.left {
    background-image: linear-gradient(cyan, var(--p), blue);
  }
  .winner.right {
    background-image: linear-gradient(red, var(--p), darkred);
  }
  .modal-container {
    display: flex;
    width: 60vw;
    min-height: 70vh;
    overflow: hidden;
    margin: 10px;
    align-content: center;
    justify-content: center;
  }
  .bet-selection {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 40px;
    height: 40px;
    overflow: hidden;
    font-size: 10%;
  }

  #total-box {
    margin-left: auto;
    display: flex;
    justify-content: space-between;
    align-items: center;
    min-width: 100px;
    max-width: 250px;
    font-family: monospace;
    font-size: 15px;
  }
  #total-box p5 {
    font-size: 10px;
  }
  #submit {
    margin-top: 20px;
    width: 100%;
  }
  #tooltip {
    position: absolute;
    padding: 0.5vw;
    display: flexbox;
    text-align: center;
    background: black;
    color: white;
    opacity: 0;
    z-index: 999;
  }
  .checkbox {
    display: flex;
    width: 60vh;
    height: 60vh;
    align-self: center;
    text-align: center;
    justify-content: center;
  }
  .circle {
    border: 4.5px solid #00bb00;
    border-radius: 50%;
  }

  .checkbox {
    stroke-dasharray: 300;
    stroke-dashoffset: 300;
    animation: draw 3s ease forwards;
  }
  #title {
    width: 100%;
    display: flex;
    text-align: center;
    justify-content: center;
    font-size: 2.2vh;
  }
  #title * {
    margin: 0px;
  }
</style>
