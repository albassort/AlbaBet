<script lang="js">
  import BTCButton from '@assets/BTCButton.png';
  import { onMount } from 'svelte';
  import InputBase from './constituent/InputBase.svelte';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import A from './constituent/A.svelte';
  import { callAPIPost } from '@app/lib/consts';
  import { user } from '@app/lib/store';
  let amount = 200;
  export let showModal;
  let width = 3;
  let preBet = false;
  function setWidth(input) {
    width = String(input).length;
    if (width == 0) {
      width = 1;
    }
  }
  let criteriaAddress = {
    valid: false,
    options: [
      {
        text: 'Address must be between 25 and 35 characters',
        result: false,
        func: (text) => {
          return text.length >= 25 && 50 > text.length;
        },
      },
      {
        text: 'Address must start with "BC1", "1" or "3" ',
        result: false,
        func: (text) => {
          if (text.length >= 3) {
            let slice = text.slice(0, 3).toLowerCase();
            if (slice[0] == '1' || slice[0] == '3' || slice == 'bc1' || slice == 'bcr') {
              return true;
            }
          }
          return false;
        },
      },
    ],
  };

  let showHelp = false;
  $: amount, setWidth(amount);
  let address = '';
  let entries = [];
  onMount(() => {
    entries = Object.entries($user.userInfo.withdrawaltargets);
    if (entries.length != 0) {
      namedChoice = entries[0][1].cryptoAddress;
      address = entries[0][1].cryptoAddress;
    }
    user.subscribe((user) => {
      entries = Object.entries(user.userInfo.withdrawaltargets);
      if (entries.length != 0) {
        namedChoice = entries[0][1].cryptoAddress;
        address = entries[0][1].cryptoAddress;
      }
    });
  });

  let individual = false;
  let group = true;

  function doThing(bool, side) {
    console.log([bool, side]);
    if (side == 'group' && bool) {
      individual = false;
    }
    if (side == 'individual' && bool) {
      group = false;
    }
  }
  let error = '';
  async function doDeposit() {
    error = '';
    if (namedChoice == '') {
      console.log(address);
      let response = await callAPIPost('createwithdrawaltarget', {
        name: newName,
        withdrawalMethod: 'BTC',
        address: address,
      });
      if (typeof response == 'string') {
        error = 'UGUGUGUG';
        return;
      }
    }

    let strategy = '';
    if (individual) {
      strategy = 'Single';
    }
    if (group) {
      strategy = 'Group';
    }
    let name = '';
    entries.forEach((x) => {
      if (name != '') {
        return;
      }
      if (x[1].cryptoAddress == address) {
        name = x[0];
      }
    });
    let response = await callAPIPost('withdrawal', {
      name: name,
      amount: Number(amount),
      strategy: strategy,
    });
    console.log(response);
    if (typeof response == 'string') {
      error = '!!!!!!';
      return;
    } else {
      success = true;
    }
  }
  $: individual, doThing(individual, 'individual');
  $: group, doThing(group, 'group');
  let namedChoice = '';
  let success = false;
  let newName = '';
</script>

<div id="container">
  <div id="top">
    <div id="top-box">
      <h4>Sell Gems</h4>
      <p4>Amount To Sell: {amount}<icon>diamond</icon></p4>
    </div>
    <div class="mid-break"></div>

    <div id="payment-button">
      <button id="BTC-Button">
        <img alt="BTCBUTTON" src={BTCButton} />
      </button>
    </div>
    <div class="mid-break" />
    <form id="lower">
      {#if error.length != 0}
        <div id="error">
          <h1 style="margin : 0px">{error}</h1>
        </div>
      {/if}
      {#if success}
        <div id="success">
          <h1 style="margin : 0px">Successful!</h1>
        </div>
      {/if}
      <h2 style="margin: 0px">Sell amount:</h2>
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

      <div id="data-input">
        <div style="width: 40%">
          <InputTextCriteria
            bind:text={address}
            criteria={criteriaAddress}
            placeholder="address"
            disabled={namedChoice != ''}
            required={true}
          />
        </div>
        <select
          bind:value={namedChoice}
          on:change={(value) => {
            address = namedChoice;
          }}
        >
          {#each entries as [key, val], i}
            <option selected value={val.cryptoAddress}>{key}</option>
          {/each}
          <option value="">Add New Address</option>
        </select>
      </div>
      {#if namedChoice == ''}
        <div style="width:20%;">
          <InputBase
            bind:value={newName}
            placeholder="Address Name"
            disabled={namedChoice != ''}
            required={true}
          />
        </div>
      {/if}
      <div id="options">
        <div style="width: 100%">
          <div style="height: 70px">
            <CheckBox bind:checked={individual} checkBoxLabel="Individual Withdrawal" />
          </div>
          <ul>
            <li>
              <p1>+ Lower Fees </p1>
            </li>
            <li>
              <p1>+ Faster</p1>
            </li>
            <li>
              <p1>- More anonymous </p1>
            </li>
          </ul>
        </div>
        <div style="width: 100%">
          <div style="height: 70px">
            <CheckBox bind:checked={group} checkBoxLabel="Group Withdrawal" />
          </div>
          <ul>
            <li>
              <p1>+ Lower Fee </p1>
            </li>
            <li>
              <p1>- Slower</p1>
            </li>
            <li>
              <p1>+ More anonymous </p1>
            </li>
          </ul>
        </div>
      </div>
      <div id="submit">
        <button
          on:click={(e) => {
            e.preventDefault();
            doDeposit();
          }}
          type="submit"
          style="width: i%"
        >
          Sell Gems!
        </button>
        <button type="button" style="width: 10%" on:click={() => (showHelp = !showHelp)}
          >Need help?</button
        >
      </div>

      {#if showHelp}
        <div id="help">
          <A
            callBack={() => {
              showModal = false;
            }}
            href="/FAQ?highlight=4"
          >
            <button style="width : 100%">Confused about withdrawal targets?</button>
          </A>
          <button>2</button>
        </div>
      {/if}
    </form>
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
    gap: 1vh;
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

  :global(#help a, #help button) {
    width: 30%;
  }
  /* Firefox */
  #data-input {
    display: flex;
    gap: 15px;
    width: 100%;
    justify-content: center;
  }
  #options {
    margin-bottom: 2vw;
    width: 50%;
    display: flex;
    gap: 40px;
    min-height: 100px;
  }
  li {
    width: fit-content;
  }
  #help {
    display: flex;
    width: 100%;
    align-self: center;
    justify-content: center;
    gap: 5%;
    margin-left: 30px;
    margin-right: 30px;
  }
  #error {
    background-color: red;
    padding: 20px;
    color: white;
  }
  #success {
    background-color: green;
    padding: 20px;
    color: white;
  }
</style>
