<script>
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputText from './constituant/InputText.svelte';
  import InputNumber from './constituant/InputNumber.svelte';
  import CheckBox from './constituant/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituant/InputTextCriteria.svelte';
  import Copyable from './constituant/Copyable.svelte';
  import QrCode from 'svelte-qrcode';

  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  let showDepositFourm = true;
  let amount = 0;
  let token =
    'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJleHBpcmVzQnkiOjE3Mzc1Nzc4OTQsInRpbWVJc3N1ZWQiOjE3MzY5NzMwOTQsInVzZXJOYW1lIjoiQWxiYXNzb3J0IiwiZGlzcGxheU5hbWUiOiJMT0xFQUxCQSIsImR1cmF0aW9uIjo2MDQ4MDB9.uUj8yy6imCMGG8uj-hei15Lgqa2fkXD-B5gS0I5KApc';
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
  async function makeDepositRequest() {
    let requestBody = JSON.stringify({
      depositMethod: 'BTC',
      amount: amount,
    });
    console.log(requestBody);
    let request = await fetch('http://localhost:7070/deposit', {
      method: 'POST',
      headers: {
        Authorization: token,
        'Content-Type': 'application/json',
      },
      body: requestBody,
    });
    let json = await request.json();
    console.log(json);

    currentRequest = json;
  }
</script>

<div id="container">
  <div in:fly id="depositFourm">
    <b>Create New Deposit Request:</b>
    <label>Deposit Method</label>
    <select> <option>BTC</option></select>
    <InputNumber bind:value={amount} min={200} max={4000000} placeholder="Gem Amount" />
    <small>This is equal to {amount * 567} SAT</small>
    <button on:click={makeDepositRequest}>Create Withdrawal Request</button>
    <div class="mid-break" />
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

  <div hidden id="table-container">
    <table hidden>
      <thead>
        <tr>
          <th>Time of withdrawal Creation</th>
          <div class="spacer" />
          <th>Method</th>
          <div class="spacer" />
          <th>Is Complete</th>
          <div class="spacer" />
          <th>View Info</th>
        </tr>
      </thead>
      <tbody>
        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>
        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>

        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>
        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>
        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>
        <tr>
          <td>1-1-2025 10:32:42</td>
          <div class="spacer" />

          <td>BTC Deposit</td>
          <div class="spacer" />

          <td>False</td>
          <div class="spacer" />

          <td>
            <button>Click me!</button>
          </td>
        </tr>
      </tbody>
    </table>
  </div>
  hif
</div>

<style>
  #container {
    width: 90%;
    display: flex;
    flex-direction: column;
    padding-top: 5%;
    justify-items: center;
    text-align: center;
    padding-bottom: 2px;
  }
  #create-deposit {
    width: 80px;
  }
  th {
    text-align: left;
    border-bottom: 0.5px solid lightgray;
  }
  .spacer {
    width: 30px;
  }
  #big-space {
    display: flex;
    justify-content: center;
    width: 100%;
    min-height: 300px;
  }
  table {
    bottom: 0;
    padding-top: 10%;
    padding-bottom: 4%;
    width: 100%;
  }
  #table-container {
    display: flexbox;
    flex-direction: column;
    display: block;
    min-height: 100%;
  }
  #depositFourm {
    display: flex;
    flex-direction: column;
    text-align: lcentereft;
    justify-content: center;
    padding-left: 20px;
    margin-top: 5vh;
    min-height: 30rem;
    overflow: scroll;
    width: 50%;
    border: 1px solid black;
  }
  copyable {
    font-size: 20px;
  }
  tr {
    text-align: left;
  }
  svg {
    height: 50px;
    width: 50px;
  }
  #qr {
    width: 50px;
  }
  button:active {
    background-color: black;
  }
</style>
