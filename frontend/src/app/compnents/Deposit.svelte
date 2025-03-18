<script lang="js">
  import BTCButton from '@assets/BTCButton.png';

  import ModalTest from './constituent/ModalTest.svelte';
  import InputText from './constituent/InputText.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import Copyable from './constituent/Copyable.svelte';
  import { callAPI, callAPIPost, sleep } from '@app/lib/consts';
  import QrCode from 'svelte-qrcode';
  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  import qrcodeSvg from '@qrcode/svg';
  let amount = 200;
  import A from './constituent/A.svelte';
  /*
  let svg = '';
  function svgToString(svg) {
    let gzipData = atob(svg);
    let uint8Array = new Uint8Array(gzipData.length);
    for (let i = 0; i < gzipData.length; i++) {
      uint8Array[i] = gzipData.charCodeAt(i);
    }
    const decompressed = fzstd.decompress(uint8Array);
    const decoder = new TextDecoder('utf-8'); // You can specify other encodings like 'utf-16', etc.
    return decoder.decode(decompressed);
  }
*/
  let currentRequest = null;
  let svg = '';
  let showHelp = false;
  async function makeDepositRequest() {
    let response = await callAPIPost('deposit', {
      depositMethod: 'BTC',
      amount: amount,
      preBet: preBetObj,
    });
    console.log(response);
    svg = qrcodeSvg(response.body.address);
    console.log(svg);
    currentRequest = response;
    await sleep(1000);
    let outterinner = document.querySelectorAll('#qr path');
    console.log(outterinner);
    outterinner[0].classList.add('glowOuter');
    outterinner[1].classList.add('glowInner');
    await sleep(500);
    outterinner[0].classList.remove('glowOuter');
    outterinner[1].classList.remove('glowInner');
  }

  let btcstr = '--';
  function btcStrinify(amount) {
    console.log(amount);
    if (amount === undefined || amount == 0) {
      btcstr = '--';
    } else {
      btcstr = String(amount * 571) + ' BTC/SAT';
    }
  }
  $: btcStrinify(amount);
  /*export let preBetObj = {
    betId: 0,
    choiceName: 'Name1',
    totalPreBet: 270,
    totalDeposit: 220,
  };*/
  export let preBetObj = null;
  let width = 3;
  function setWidth(input) {
    width = String(input).length;
    if (width == 0) {
      width = 1;
    }
  }
  let preBet = false;
  $: amount, setWidth(amount);

  onMount(() => {
    if (preBetObj) {
      amount = preBetObj.totalDeposit;
      preBet = true;
    }
  });
</script>

<div id="container">
  <div id="top">
    <div id="top-box">
      <h4>Purchase Gems</h4>
      <p4>Amount To Purchase: {amount} gems</p4>
      <div class="total-box">
        <p5>Total: </p5>
        <p5 id="coin-total">{btcstr}</p5>
      </div>
    </div>

    {#if preBetObj}
      <div class="pre-bet-purchase">
        <h3 style="margin : 0">Prebet Purchase For {preBetObj.choiceName}</h3>
        <p3
          >Prebet is a type of deposit, where, as soon as funds are received, they are automatically
          bet on your desired target
        </p3>
        <br />
        <p3>
          If the bet closes before the deposit is complete, the gems will be added to your balance
        </p3>
        <br />
        <p3> All values below are pre-commission </p3>
        <br style="margin: 10px" />
        <div class="total-box prebet">
          <p5>Total Gems Bet: </p5>
          <p5 id="coin-total">{preBetObj.totalPreBet}</p5>
        </div>
        <div class="total-box prebet">
          <p5>Total Purchasing Now: </p5>
          <p5 id="coin-total">{preBetObj.totalDeposit}</p5>
        </div>
      </div>
    {:else}
      <div class="mid-break" />
    {/if}
    <div id="payment-button">
      <button id="BTC-Button">
        <img alt="BTCBUTTON" src={BTCButton} />
      </button>
    </div>
    <div class="mid-break" />
    <div id="lower">
      <h2 style="margin: 0px">Purchase amount:</h2>
      <div id="gem-input">
        <icon>diamond</icon>
        <input
          readonly={preBet}
          style="width: {width}ch"
          bind:value={amount}
          type="number"
          min="200"
          step="1"
        />
      </div>

      <div in:scale id="qr">
        {#if svg !== undefined}
          {@html svg}
        {/if}
      </div>
      <div id="submit">
        {#if currentRequest != null}
          <div id="copy">
            <Copyable text={currentRequest.body.address} />
          </div>
          <p3
            >Your purchase of {amount} <icon>diamond</icon> will be issued to your account after
            <Copyable text={currentRequest.body.amountBTC}></Copyable> BTC has been deposited. Do note,
            to send slightly over the amount to compensate for transaction fees!</p3
          >
          <br />
        {/if}

        <button style="width: 50%" on:click={makeDepositRequest}>Create Deposit</button>
      </div>

      <div class="mid-break" />

      <button style="width: 10%" on:click={() => (showHelp = !showHelp)}>Need help?</button>
      {#if showHelp}
        <div id="help">
          <A refresh={true} href="/FAQ?highlight=7">
            <button style=" width: 100%"> How to buy and sell bitcoin</button>
          </A>
          <button>A different issue</button>
        </div>
      {/if}
    </div>
  </div>
</div>

<style>
  * {
    color: var(--TextColor);
  }
  #lower {
    display: flex;
    flex-direction: column;
    align-items: center;
    text-align: center;
    width: 100%;
    background-color: var(--BackTone1) !important;
  }
  #top-box {
    background-color: var(--BackTone0);
  }
  #BTC-Button {
    all: initial;
    background-color: #f7931a;
    height: 50px;
    display: flex;
    justify-content: center;
  }
  #BTC-Button:hover {
    background-color: #f09010;
  }

  #payment-button *:hover {
    cursor: grab;
  }
  #payment-button {
    display: grid;
    align-content: center;
    height: 50px;
    grid-template-columns: 1fr 1fr 1fr 1fr;
  }
  .total-box {
    margin-left: auto;
    display: flex;
    display: flex;
    justify-content: space-between;
    align-items: center;
    max-width: 400px;
    min-width: 235px;
    font-family: monospace;
    margin-right: 5px;
    font-size: 15px;
  }
  #copy {
    width: fit-content;
  }
  #coin-total {
  }
  #top {
    display: flex;
    text-align: left;
    flex-direction: column;
  }
  #top h4 {
    margin-top: 0px;
    font-size: 25px;
    margin-bottom: 10px;
  }
  #container {
    padding: 10px;
    padding-top: 20px;
    max-height: 90vh;
    width: 75vw;
    gap: 10px;
    display: block;
    flex-direction: column;
    justify-items: center;
    text-align: center;
    padding-bottom: 2px;
    overflow: scroll;
    background-color: var(--BackTone0);
    padding-bottom: 20px;
    border: 3px solid var(--BorderToneDark);
  }
  #qr {
    display: flex;
    min-height: 100px;
    max-height: 300px;
    margin-bottom: 25px;
    width: 250px;
    justify-content: center;
    margin-left: auto;
    margin-right: auto;
  }
  button {
    all: ini;
  }
  #submit {
    display: flex;
    flex-direction: column;
    text-align: center;
    justify-content: center;
    align-content: center;
    gap: 0.5vw;
    font-size: 20px;
    width: 100%;
  }
  #submit * {
    margin-left: auto;
    margin-right: auto;
    width: 50%;
  }
  :global(path) {
    transition: fill, 800ms;
  }
  :global(#qr path.glowOuter) {
    fill: #f7931a;
  }

  :global(#qr path.glowInner) {
    stroke: #ffffff;
  }
  .pre-bet-purchase {
    display: block;
    min-height: 10vh;
    background: repeating-linear-gradient(
      50deg,
      var(--HighlightTone0),
      var(--HighlightTone0) 1px,
      transparent 10px,
      transparent 90px
    );
    border: 1px solid var(--SpacerTone);
    margin-top: 1vh;
    padding-top: 1vh;
    margin-bottom: 2vh;
  }
  .total-box.prebet {
    margin-left: 0px;
  }
  :global(#qr svg) {
    stroke-dasharray: 600;
    stroke-dashoffset: 600;
  }
  :global(#qr svg) {
    animation: draw 1000ms ease-in;
    animation-fill-mode: forwards;
  }
  #gem-input {
    height: 50px;
    display: flex;
    justify-content: center;
    align-items: center;
    color: var(--TextColor);
    font-size: 50px;
    margin-top: 2vw;
    margin-bottom: 2vw;
    white-space: nowrap;
  }
  #gem-input input::-webkit-outer-spin-button,
  input::-webkit-inner-spin-button {
    -webkit-appearance: none;
    margin: 0;
  }

  #gem-input input {
    display: inline-block;
    all: initial;
    color: var(--TextColor);
    font-size: 50px;
    width: fit-content;
    justify-content: center;
    width: fit-content;
    display: flex;
    justify-content: centewr;
    font-family: monospace;
    width: 1ch;
    -moz-appearance: textfield;
  }
  #help {
    display: flex;
    width: 100%;
    align-self: center;
    justify-content: center;
    gap: 5%;
  }
  :global(#help a, #help button) {
    width: 30%;
  }
  /* Firefox */
  input[type='number'] {
  }
</style>
