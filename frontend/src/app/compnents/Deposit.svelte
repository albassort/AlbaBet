<script>
  //TODO: STYLE SHEET WORKS UP TO 220%. MAKE 300% COMPLIANT

  import InputText from './constituant/InputText.svelte';
  import InputNumber from './constituant/InputNumber.svelte';
  import CheckBox from './constituant/CheckBox.svelte';
  import BTC from '@assets/btc.png';
  import InputTextCriteria from './constituant/InputTextCriteria.svelte';
  import Copyable from './constituant/Copyable.svelte';

  import { onMount } from 'svelte';
  import { fly, fade, scale } from 'svelte/transition';
  let showDepositFourm = true;
  let amount = 0;
</script>

<div id="container">
  <button on:click={() => (showDepositFourm = !showDepositFourm)} id="create-deposit"
    >Crete new deposit</button
  >
  <div id="big-space">
    {#if showDepositFourm}
      <div in:fly id="depositFourm">
        <b>Create New Deposit Request:</b>
        <label>Deposit Method</label>
        <select> <option>BTC</option></select>
        <InputNumber bind:value={amount} min={200} max={4000000} placeholder="Gem Amount" />
        <small>This is equal to {amount * 160} SAT</small>
        <button>Create Withdrawal Request</button>
        <div class="mid-break" />

        <Copyable text="bc1qw508d6qejxtdg4y5r3zarvary0c5xw7kv8f3t4" <Copyable />
        <small
          >^ Deposit {amount * 160} SAT to the wallet above in order to recieve {amount} gems!</small
        >
      </div>
    {/if}
  </div>
  <div id="table-container">
    <table>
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
    height: 100%;
  }
  #depositFourm {
    display: flex;
    flex-direction: column;
    text-align: left;
    justify-content: left;
    padding-left: 20px;
    margin-top: 5vh;
    height: 100%;
    width: 50%;
    border: 1px solid black;
  }
  copyable {
    font-size: 20px;
  }
  tr {
    text-align: left;
  }
</style>
