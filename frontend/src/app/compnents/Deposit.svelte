<script lang="js">
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputText from './constituent/InputText.svelte';
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import Copyable from './constituent/Copyable.svelte';
  import { callAPI, callAPIPost } from '@app/lib/consts';
  import QrCode from 'svelte-qrcode';
  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  let amount = 0;
  ('Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHBpcmVzQnkiOjE3Mzc1Nzc4OTQsInRpbWVJc3N1ZWQiOjE3MzY5NzMwOTQsInVzZXJOYW1lIjoiQWxiYXNzb3J0IiwiZGlzcGxheU5hbWUiOiJMT0xFQUxCQSIsImR1cmF0aW9uIjo2MDQ4MDB9.uUj8yy6imCMGG8uj-hei15Lgqa2fkXD-B5gS0I5KApc');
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
  export let popup;
  let currentRequest = null;
  async function makeDepositRequest() {
    let response = await callAPIPost(
      'deposit',
      {
        depositMethod: 'BTC',
        amount: amount,
      },
      popup,
    );
    currentRequest = response;
  }
</script>

<div id="container">
  <b>Create New Deposit Request:</b>
  <label>Deposit Method</label>
  <select> <option>BTC</option></select>
  <InputNumber bind:value={amount} min={200} max={4000000} placeholder="Gem Amount" />
  <small>This is equal to {amount * 567} SAT</small>
  <div id="qr-container">
    {#if currentRequest != null}
      <div id="qr">
        <QrCode value={currentRequest.body.address} />
      </div>
      <Copyable text={currentRequest.body.address} />
      <small
        >^ Deposit {currentRequest.body.amountBTC} BTC to the wallet above in order to recieve {amount}
        gems!</small
      >
    {/if}
  </div>
  <button on:click={makeDepositRequest}>Create Withdrawal Request</button>
  <div class="mid-break" />
</div>

<style>
  #container {
    height: 75vh;
    width: 40vw;
    gap: 10px;
    display: block;
    flex-direction: column;
    padding-top: 5%;
    justify-items: center;
    text-align: center;
    padding-bottom: 2px;
    overflow: scroll;
  }
  #qr {
    display: flex;
    min-height: 40px;
    height: 30vh;
    width: 130px;
    justify-content: center;
    margin-left: auto;
    margin-right: auto;
  }
  #qr-container {
    justify-content: center;
    align-items: center;
    flex-direction: column;
    height: 40vh;
  }
  button {
    all: ini;
  }
</style>
