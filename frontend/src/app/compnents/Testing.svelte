<script>
  import NumberFlow from '@number-flow/svelte';
  import Slide from 'flowbite-svelte/Slide.svelte';
  import QrCode from 'svelte-qrcode';
  import Typewriter, { concurrent } from 'svelte-typewriter';
  import ModalTest from './constituent/ModalTest.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import Deposit from './Deposit.svelte';

  import { fade, fly, scale, slide } from 'svelte/transition';
  import { sleep, getApiPath, newEventStreamsFetch } from '@app/lib/consts';
  import { cacheData } from '@app/lib/store';
  import { onMount } from 'svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  let dataLeft = '23498ewroihjdfoilgjdriloghsefq';
  let timeRemaining = 360000 * 1000;
  let hourDiv = 60 * 60 * 1000;
  let test = '';
  let msTimer;
  function pad(num, size) {
    num = num.toString();
    while (num.length < size) num = '0' + num;
    return num;
  }
  setInterval(() => {
    let hours = Math.floor(timeRemaining / hourDiv);
    let minutesSeconds = timeRemaining - hours * hourDiv;
    let minutes = Math.floor(minutesSeconds / (60 * 1000));
    let secondsWithMili = (minutesSeconds - minutes * (60 * 1000)) / 1000;
    let seconds = Math.floor(secondsWithMili);
    let mili = Math.floor((secondsWithMili % 1) * 1000);
    let miliString = String(mili);
    test = `${pad(hours, 2)}:${pad(minutes, 2)}:${pad(seconds, 2)}.${pad(miliString, 3)}`;
    timeRemaining -= 100;
  }, 1);
  let betData = {
    betLeft: 10,
    betRight: 2501,
    betLeftChange: 0,
    betRightChange: 0,
    betMeta: {
      left: { totalBetters: 100, returnRate: '1:1.25', maxBet: 2000 },
      right: { totalBetters: 100, returnRate: '1:1.25', maxBet: 2000 },
    },
  };
  function calculateBetMeta(left, right, metaData) {
    let sum = left + right;

    let leftData = (sum / left).toFixed(3);
    let rightData = (sum / right).toFixed(3);

    metaData.betMeta.left.returnRate = leftData;
    metaData.betMeta.right.returnRate = rightData;

    return { left: leftData, right: rightData };
  }
  async function increaseNumber(key, target) {
    let i;
    for (i = 1; i < target + 1; i += 5) {
      betData[key] += 5;
      await sleep(1);
    }
  }
  let delay = 500;
  let q = [];
  let unsubscribe = () => {};
  onMount(() => {
    unsubscribe = cacheData.subscribe((x) => {
      if (x === undefined) {
        return;
      }
      void newEventStreamsFetch(
        '/events',
        {
          method: 'GET',
          headers: { Authorization: 'HEHE LOOOLLS' },
        },
        (obj) => {
          q.push(obj);
          console.log(obj.old);
        },
      );
      unsubscribe();
    });
  });
  async function doTHing() {
    while (true) {
      if (q.length != 0) {
        let jsonData = q[0];
        // console.log(jsonData);
        betData.betLeft = jsonData.old;
        let difference = Math.abs(betData.betLeft - jsonData.new);
        betData.betLeftChange = difference * 1;
        await sleep(200);
        showText = true;
        const start = performance.now();
        await increaseNumber('betLeft', difference * 1);
        const end = performance.now(); // Get the end time
        let timeDif = end - start;
        let makeupTime = 600;
        // console.log(timeDif);
        if (timeDif > makeupTime) {
          timeDif = makeupTime;
        }

        let remainder = makeupTime - timeDif;
        // console.log(remainder);
        await sleep(remainder);
        showText = false;
        if (q.length == 1) {
          q = [];
        } else {
          q.shift();
        }
      }
      await sleep(100);
    }
  }
  doTHing();
  //import { renderQR } from '@app/lib/generated/qr';
  // let x = renderQR('meow');
  let showModal = false;
  let showText = false;
  let betValue = 0;
  let betMode = 'none';
  let checkLeft = false;
  let checkRight = false;
  let agreed = false;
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
    console.log(on, option);
    if (!checkLeft && !checkRight) {
      betMode = 'none';
    }
  }
  let previewData = structuredClone(betData);

  function mutatePreviewData(gems, concurrentData, betMode) {
    console.log('Preview Data Mutation');
    if (gems == 0 || betMode == 'none') {
      previewData = structuredClone(concurrentData);
      return;
    }
    let gemsNumber = Number(gems);
    let result;
    if (betMode == 'left') {
      result = calculateBetMeta(
        concurrentData.betLeft + gemsNumber,
        concurrentData.betRight,
        previewData,
      );
    } else if (betMode == 'right') {
      result = calculateBetMeta(
        concurrentData.betLeft,
        concurrentData.betRight + gemsNumber,
        previewData,
      );
    }
    previewData.betMeta.left.returnRate = result.left;
    previewData.betMeta.right.returnRate = result.right;
  }
  function hideDepositModal(modal) {
    if (modal) {
      depositModal = false;
    }
  }
  $: change(checkLeft, 'left');
  $: change(checkRight, 'right');
  $: calculateBetMeta(betData.betLeft, betData.betRight, betData);
  $: mutatePreviewData(betValue, betData, betMode, previewData);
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
        console.log('mouseleft', mouseLeft);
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
      console.log(event);
      tooltipy = event.clientY - 50;
      tooltipx = event.clientX - 20;
    });
  }

  let commentMeta = {
    left: {
      largestBetUser: '12345678912345678912345',
    },
    right: {
      largestBetUser: '!!1234!',
    },
  };
  onMount(async () => {
    while (0) {
      await sleep(2000);
      commentMeta.left.largestBetUser = 'CumSex68';
      await sleep(2000);
      commentMeta.left.largestBetUser = 'Drabon';
    }
  });
</script>

<div
  id="tooltip"
  style="opacity : {showTooltip ? '0.85' : '0'}; top : {tooltipy}px; left : {tooltipx}px  "
>
  <p5>{toolTipText}</p5>
</div>
<ModalTest bind:showModal>
  <div class="modal-container">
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
      <p5>Commission (3%): </p5>
      <p5 id="coin-total">{Math.floor(betValue * 0.03)}</p5>
    </div>
    <div id="total-box">
      <p3>Total on position: </p3>
      <p3 id="coin-total">{Math.ceil(betValue * 0.97)}</p3>
    </div>
    <div style="margin-top: 30px;">
      <InputNumber bind:value={betValue} min="1" max="100000" placeholder="Gems To Bet" />
    </div>
    {#if betMode != 'none'}
      <div class="middle-data preview {betMode}">
        <p4 id="coin-total">
          {Math.ceil(betValue * 0.97)} -> {Math.ceil(
            betValue * previewData.betMeta[betMode].returnRate,
          )}</p4
        >
        <p4>1:{previewData.betMeta[betMode].returnRate}</p4>
      </div>
    {/if}
    <div class="mid-break" style="margin : 30px;" />
    <small>
      "By clicking you confirm that your choice is __non changeable__. You can increase your
      position, never decrease it. You cannot bet to multiple sides, either."
    </small>
    <CheckBox bind:checked={agreed} checkBoxLabel="I understand" />
    {#if betValue > 2 && betMode != 'none' && agreed}
      <button
        on:click={() => {
          depositModal = true;
        }}
        in:fly
        id="submit">Submit</button
      >
      <ModalTest bind:showModal={depositModal}>
        <Deposit />
      </ModalTest>
    {/if}
  </div>
</ModalTest>

<div id="test-container">
  <div id="container">
    <div id="upper">
      <div class="image-holder left">
        <p5 id="name"> Name 1 </p5>
        <div class="img">
          <img
            alt="mario"
            src="https://images-wixmp-ed30a86b8c4ca887773594c2.wixmp.com/f/69d79c77-7a14-4d6e-a6e4-6aadb16f4fdb/dfs5dy6-0aff6a82-3add-4dc4-93e0-58fcc2ebb281.jpg/v1/fill/w_891,h_896,q_75,strp/mario_pfp_by_nintendgod29_dfs5dy6-fullview.jpg?token=eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ1cm46YXBwOjdlMGQxODg5ODIyNjQzNzNhNWYwZDQxNWVhMGQyNmUwIiwiaXNzIjoidXJuOmFwcDo3ZTBkMTg4OTgyMjY0MzczYTVmMGQ0MTVlYTBkMjZlMCIsIm9iaiI6W1t7ImhlaWdodCI6Ijw9ODk2IiwicGF0aCI6IlwvZlwvNjlkNzljNzctN2ExNC00ZDZlLWE2ZTQtNmFhZGIxNmY0ZmRiXC9kZnM1ZHk2LTBhZmY2YTgyLTNhZGQtNGRjNC05M2UwLTU4ZmNjMmViYjI4MS5qcGciLCJ3aWR0aCI6Ijw9ODkxIn1dXSwiYXVkIjpbInVybjpzZXJ2aWNlOmltYWdlLm9wZXJhdGlvbnMiXX0.FNc72AR0JjQmKfgxchdoz9A_XMgc-ZyciXI_rXStAbQ"
          />
        </div>
      </div>
      <div use:tooltip={'The amount on the position for Name2'} class="bet left">
        {#if showText}
          <p6
            id="left-bump"
            in:fly={{ delay: 20, x: 0, y: -50, duration: delay, opacity: 0.2 }}
            out:fly>+{betData.betLeftChange}</p6
          >
        {/if}
        <p6 data-tooltip="Test" class="bet-left-amount">
          {betData.betLeft}
        </p6>
      </div>
      <p4 id="vs">V.S</p4>
      <div class="bet right">
        <p6 class="bet-right-amount">{betData.betRight}</p6>
      </div>
      <div class="image-holder right">
        <p5 id="name"> Name 2 </p5>
        <div class="img">
          <img
            alt="mario"
            src="https://images-wixmp-ed30a86b8c4ca887773594c2.wixmp.com/f/69d79c77-7a14-4d6e-a6e4-6aadb16f4fdb/dfs5dy6-0aff6a82-3add-4dc4-93e0-58fcc2ebb281.jpg/v1/fill/w_891,h_896,q_75,strp/mario_pfp_by_nintendgod29_dfs5dy6-fullview.jpg?token=eyJ0eXAiOiJKV1QiLCJhbGciOiJIUzI1NiJ9.eyJzdWIiOiJ1cm46YXBwOjdlMGQxODg5ODIyNjQzNzNhNWYwZDQxNWVhMGQyNmUwIiwiaXNzIjoidXJuOmFwcDo3ZTBkMTg4OTgyMjY0MzczYTVmMGQ0MTVlYTBkMjZlMCIsIm9iaiI6W1t7ImhlaWdodCI6Ijw9ODk2IiwicGF0aCI6IlwvZlwvNjlkNzljNzctN2ExNC00ZDZlLWE2ZTQtNmFhZGIxNmY0ZmRiXC9kZnM1ZHk2LTBhZmY2YTgyLTNhZGQtNGRjNC05M2UwLTU4ZmNjMmViYjI4MS5qcGciLCJ3aWR0aCI6Ijw9ODkxIn1dXSwiYXVkIjpbInVybjpzZXJ2aWNlOmltYWdlLm9wZXJhdGlvbnMiXX0.FNc72AR0JjQmKfgxchdoz9A_XMgc-ZyciXI_rXStAbQ"
          />
        </div>
      </div>
    </div>
    <div id="middle">
      <div class="middle-data left">
        <p4 use:tooltip={'Users betting for Name1'}>{betData.betMeta.left.totalBetters}</p4>

        <p4 use:tooltip={'Return ratio'}>1:{betData.betMeta.left.returnRate}</p4>
        <p4 use:tooltip={'Largest bet on Name1'}>{betData.betMeta.left.maxBet}</p4>
      </div>
      <div class="middle-data right">
        <p4>{betData.betMeta.right.totalBetters}</p4>
        <p4>1:{betData.betMeta.right.returnRate}</p4>
        <p4>{betData.betMeta.right.maxBet}</p4>
      </div>
    </div>
    <div id="lower">
      <button
        on:click={() => {
          previewData = betData;
          checkLeft = true;
          change(true, 'left');
          showModal = true;
        }}
        class="bet-button left">Bet On Left</button
      >
      <div id="timer">
        <p6>{test}</p6>
      </div>
      <button
        on:click={() => {
          previewData = betData;
          checkRight = true;
          change(true, 'right');
          showModal = true;
        }}
        class="bet-button right"
      >
        Bet On Right</button
      >
    </div>
    <div id="events-container">
      <div class="events-log left">
        {#key commentMeta.left.largestBetUser}
          <div
            class="wrapper"
            use:tooltip={'Largest bet on name1'}
            in:fly={{ x: -30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Largest bet:</p4>

            <div class="event-gems">
              <p3>{commentMeta.left.largestBetUser}</p3>
              <p3>6000000000000000000 gems</p3>
            </div>
          </div>
        {/key}
        {#key commentMeta.left.largestBetUser}
          <div
            class="wrapper"
            use:tooltip={'A big bet!'}
            in:fly={{ x: -30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Featured bet:</p4>

            <div class="event-gems">
              <p3>{commentMeta.left.largestBetUser}</p3>
              <p3>6000 gems</p3>
            </div>
          </div>
        {/key}
        {#key commentMeta.left.largestBetUser}
          <div
            class="wrapper"
            use:tooltip={'most recent bet'}
            in:fly={{ x: -30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Most Recent Bet:</p4>
            <div class="event-gems">
              <p3>{commentMeta.left.largestBetUser}</p3>
              <p3>6000 gems</p3>
            </div>
          </div>
        {/key}
      </div>

      <div class="events-log right">
        {#key commentMeta.right.largestBetUser}
          <div
            use:tooltip={'Largest bet on name1'}
            in:fly={{ x: 30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Largest Bet:</p4>
            <p1>{commentMeta.right.largestBetUser}</p1>
          </div>
        {/key}
        {#key commentMeta.right.largestBetUser}
          <div
            use:tooltip={'A big bet!'}
            in:fly={{ x: 30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Featured bet:</p4>
            <p1>{commentMeta.right.largestBetUser}</p1>
          </div>
        {/key}
        {#key commentMeta.right.largestBetUser}
          <div
            use:tooltip={'most recent bet'}
            in:fly={{ x: 30, opacity: 0, delay: 300 }}
            id="top-comment"
          >
            <p4>Most Recent Bet:</p4>
            <p1>{commentMeta.left.largestBetUser}</p1>
          </div>
        {/key}
      </div>
    </div>
  </div>
</div>

<style>
  @keyframes test {
    0% {
      width: 0%;
    }
    100% {
      width: 100%;
    }
  }
  .event-gems * {
    margin-bottom: auto;
    margin-top: auto;
    font-family: monospace;
    font-size: 1.3vw;
  }
  .event-gems {
    display: flex;
    flex-direction: row;
    justify-content: space-between;
    margin: 1vw;
    gap: 1vw;
    text-overflow: ellipsis;
    overflow-x: scroll;
  }
  .event-log.right {
    margin-left: auto;
  }

  .wrapper p4 {
    margin: auto;
    font-size: 0.9vw;
  }

  .wrapper {
    display: flex;
    justify-content: center;
  }
  .events-log div.wrapper {
    border: 0.1vw solid black;
    flex-direction: column;
    width: 100%;
    height: 4.5vw;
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
  #upper {
    display: flex;
    height: 30vh;
    width: 100%;
  }
  .img {
    display: flex;
    height: 20vh !important;
  }
  .image-holder {
    display: flex;
    flex-direction: column;
    justify-content: end;
    height: 100%;
  }
  .image-holder.left {
    text-align: right;
  }
  .image-holder.right {
    /* margin-left: auto; */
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
    width: 15vw;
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
    font-size: 2vw;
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
    border-bottom: 2px solid red;
  }
  .middle-data.left p4 {
    border-bottom: 2px solid blue;
  }
  .middle-data.preview {
    margin-top: 50px;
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
    background-image: linear-gradient(to right, red, blue);
    color: transparent;
    background-clip: text;
  }
  .modal-container {
    width: 40vw;
    height: 70vh;
    overflow-y: scroll;
    margin: 10px;
  }
  .bet-selection {
    display: grid;
    grid-template-columns: 1fr 1fr;
    gap: 20px;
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
</style>
