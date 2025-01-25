<script>
  import NumberFlow from '@number-flow/svelte';
  import { Button } from 'flowbite-svelte';
  import Slide from 'flowbite-svelte/Slide.svelte';
  import QrCode from 'svelte-qrcode';
  import Typewriter from 'svelte-typewriter';
  import { fade, fly, scale, slide } from 'svelte/transition';
  import { sleep, getApiPath } from '@app/lib/consts';
  import { onMount } from 'svelte';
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
  };
  let betLeft = 10;
  let betRight = 2501;

  async function increaseNumber(key, target) {
    let i;
    for (i = 1; i < target + 1; i += 5) {
      betData[key] += 5;
      await sleep(1);
    }
  }
  let delay = 500;
  let q = [];
  onMount(async () => {
    let es = new EventSource(getApiPath() + '/events');
    es.onmessage = async (x) => {
      let jsonData = await JSON.parse(x.data); // Logs the message data
      console.log(q);
      q.push(jsonData);
    };
  });
  async function doTHing() {
    while (true) {
      if (q.length != 0) {
        let jsonData = q[0];
        console.log(jsonData);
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
        console.log(timeDif);
        if (timeDif > makeupTime) {
          timeDif = makeupTime;
        }

        let remainder = makeupTime - timeDif;
        console.log(remainder);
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
  let showText = false;
</script>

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
      <div class="bet left">
        {#if showText}
          <p6
            id="left-bump"
            in:fly={{ delay: 20, x: 0, y: -50, duration: delay, opacity: 0.2 }}
            out:fly>+{betData.betLeftChange}</p6
          >
        {/if}
        <p6 class="bet-left-amount">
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
        <p4>100</p4>
        <p4>1:1.25</p4>
        <p4>2.0K</p4>
      </div>
      <div class="middle-data right">
        <p4>1.0K</p4>
        <p4>1:4</p4>
        <p4>100</p4>
      </div>
    </div>
    <div id="lower">
      <button class="bet-button left">Bet On Left</button>
      <div id="timer">
        <p6>{test}</p6>
      </div>
      <button class="bet-button right"> Bet On Right</button>
    </div>
  </div>
</div>

<style>
  #test-container {
    overflow: hide;
    width: 90vw;
    height: 140vh;
  }
  #container {
    width: 100%;
    height: 60vh;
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
    --c: #00ffbb;
    background: linear-gradient(to right, var(--c), var(--p), #00ddff);
    margin-left: 5vw;
    background-position: left center;
    transition:
      --p 400ms,
      ease;
  }
  .bet-button.left:hover {
    --p: 0%;
  }
  .bet-button.left:active {
    --c: #ffffff;
  }
  .bet-button.right {
    background: linear-gradient(to left, #bb0022, 80%, red);
    margin-right: 5vw;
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
    background-image: linear-gradient(red, blue);
    color: transparent;
    background-clip: text;
  }
</style>
