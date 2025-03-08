<script>
  import BTCButton from '@assets/BTCButton.png';
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import { user } from '@app/lib/store';

  let gemInput;
  let numOfGems = 10000;
  let group = false;
  let individual = false;
  let confirmed = false;
  import { fly, scale, fade } from 'svelte/transition';
  import { onMount } from 'svelte';
  import { changePage } from '@app/lib/consts';
  import { Select } from 'flowbite-svelte';
  import InputText from './constituent/InputText.svelte';
  import InputBase from './constituent/InputBase.svelte';

  let addObject = {
    type: 'add',
  };
  let text = '';

  function show() {
    console.log('test');
  }

  let lastSelected = [group, individual];
  function manageChecked(groupChange, individualChange) {
    if (groupChange == true && individualChange == true) {
      if (lastSelected[0] == false) {
        individual = false;
      } else if (lastSelected[1] == false) {
        group = false;
      }
    }
    lastSelected = [group, individual];
  }

  let criteriaName = {
    valid: false,
    options: [
      {
        text: 'Name must be between 3 and 36 characters!',
        result: false,
        func: (text) => {
          return text.length >= 2 && 36 > text.length;
        },
      },
    ],
  };

  let criteriaAddress = {
    valid: false,
    options: [
      {
        text: 'Address must be between 25 and 35 characters',
        result: false,
        func: (text) => {
          return text.length >= 25 && 36 > text.length;
        },
      },
      {
        text: 'Address must start with "BC1", "1" or "3" ',
        result: false,
        func: (text) => {
          if (text.length >= 3) {
            let slice = text.slice(0, 3);
            if (slice[0] == '1' || slice[0] == '3' || slice == 'BC1' || slice == 'bc1') {
              return true;
            }
          }
          return false;
        },
      },
    ],
  };

  let configOptions = {
    withdrawalTargetInt: null,
    withdrawalTargetObj: {},
    submissionObject: {},
  };

  let convert = {
    BTC: 'crypto',
  };
  function topSelector(val) {
    let targets = $user.userInfo.withdrawaltargets;
    let obj = {};
    if (val in targets) {
      obj = targets[val];
    } else {
      console.log('HJAHHAHAH');
      obj.type = 'new';
    }
    console.log(obj);
    group = false;
    individual = false;
    console.log('MY TIME');
    if (obj.type != 'new') {
      configOptions.submissionObject = obj;
      let withdrawalClass = convert[obj.withdrawalType];
      console.log(withdrawalClass);
      configOptions.submissionObject.withdrawalClass = withdrawalClass;
      configOptions.withdrawalTargetObj = obj;
      console.log(configOptions.submissionObject.withdrawalClass);
      addressValid = true;
      nameValid = true;
    } else {
      console.log('OMG I HATE THIS');
      console.log(obj);
      configOptions.submissionObject = {};
      configOptions.withdrawalTargetObj = obj;
      addressValid = false;
      nameValid = false;
    }
  }
  function bottomSelector(val) {
    if (val !== undefined) {
      configOptions.submissionObject.withdrawalClass = convert[val];
    }
    console.log(`SELECTED ${val}`);
  }
  function doThing(val) {
    console.log(val);
  }

  let showWithdrawal = false;

  let nameValid = true;
  let addressValid = true;

  function setWithdrawMode(on, mode) {
    if (on) {
      if (mode == 'single') {
        group = false;
        withdrawMode = 'single';
      } else if (mode == 'group') {
        individual = false;
        withdrawMode = 'group';
      }
    } else {
      if (!group && !individual) {
        withdrawMode = 'none';
      }
    }
  }
  function forceNewAddress(newAddresses) {
    let length = Object.keys($user.userInfo.withdrawaltargets).length;
    console.log('!');
    if (length == 0) {
      newAddress = true;
    }
  }
  let newAddress = false;
  $: setWithdrawMode(group, 'group');
  $: setWithdrawMode(individual, 'single');
  $: forceNewAddress(newAddress);
  let withdrawMode = 'none';
  let withdrawalTargets = [];
  user.subscribe((x) => {
    console.log('!!!!!!');
    if (x) {
      let length = Object.keys(x.userInfo.withdrawaltargets).length;
      withdrawalTargets = x.userInfo.withdrawaltargets;
      if (length == 0) {
        console.log('2!!!!!!!!!2');
        newAddress = true;
      }
    }
  });
</script>

<div in:fly id="container">
  <h4 style="margin: 0px">Withdraw Gems</h4>

  <p6 style="margin: 0px">Convert gems to cryptocurrency</p6>
  <div class="mid-break" />
  <div id="payment-button">
    <button id="BTC-Button">
      <img alt="BTCBUTTON" src={BTCButton} />
    </button>
  </div>

  <div class="mid-break"></div>
  <div id="withdrawal-options-input">
    <div class="inner">
      <InputNumber placeholder="Withdrawal Gems"></InputNumber>
    </div>
    <div class="inner">
      {#if !newAddress}
        <select>
          {#if $user.userInfo}
            {#each Object.entries($user.userInfo.withdrawaltargets) as [key, obj], i}
              {key}
            {/each}
          {/if}
        </select>
      {:else}
        <div class style="display:flex; height: 100%; gap: 20px;">
          <div style="width: 100%">
            <InputBase type="text" placeholder="Address" />
          </div>
          <div style="width: 30%">
            <InputBase type="text" placeholder="Name" />
          </div>
        </div>
      {/if}
    </div>

    <div style="width: 50%">
      <CheckBox checkBoxLabel="New Address" bind:checked={newAddress}></CheckBox>
    </div>
  </div>

  <div in:fly id="withdrawal-options">
    <CheckBox bind:checked={group} checkBoxLabel="Group Withdrawal" />
    <CheckBox bind:checked={individual} checkBoxLabel="Individual Withdrawal" />
  </div>
  {#if withdrawMode == 'group'}
    <div in:fly>
      <small
        >By using group withdrawal, your withdrawal will happen at the next group withdrawal
        interval
      </small>
      <br />
      <p6>Pros: Lower Fees</p6>
      <br />
      <p6>Cons: Slower, Less Anonymus</p6>
      <br />
    </div>
  {:else if withdrawMode == 'single'}
    <div in:fly>
      <small>By using single withdrawal, your gems are withdrawaled immediately</small>
      <br />
      <p6>Pros: Faster, More Anonymus</p6>
      <br />
      <p6>Cons: Higher Fees</p6>
      <small>Estimated Fees: 2000 SAT</small>
    </div>
  {/if}
  <br />

  <div class="mid-break" />
  <div style="height: 50px; margin-bottom: 30px;" in:fly out:fly>
    <CheckBox bind:checked={confirmed} checkBoxLabel="Confirm!" />
    <small>By clicking confirm you confirm that this transaction may not be refundable</small>
  </div>

  <button>Submit</button>
</div>

<style>
  #payment-button {
    display: grid;
    align-content: center;
    height: 50px;
    grid-template-columns: 1fr 1fr 1fr 1fr;
    margin-bottom: 1vw;
  }
  #BTC-Button:hover {
    background-color: #f09010;
  }
  #payment-button *:hover {
    cursor: grab;
  }

  h1 {
    margin-top: 0px;
  }

  #BTC-Button {
    all: initial;
    background-color: #f7931a;
    height: 50px;
    display: flex;
    justify-content: center;
  }
  #container {
    padding: 20px;
    overflow-y: scroll;
    overflow-x: hidden;

    max-height: 90vh;
    min-height: 55vh;
    width: 75vw;
    color: var(--TextColor);
    background-color: var(--BackTone0);
    display: flex;
    flex-direction: column;
    gap: 10px;
    padding-bottom: 50px;
  }

  button {
    width: 100%;
  }
  #withdrawal-options-input {
    display: flex;
    gap: 50px;
  }

  #withdrawal-options-input * {
    width: 100%;
    height: 50px;
  }

  #withdrawal-options {
    display: flex;
    gap: 10px;
    height: 60px;
    margin-top: 20px;
  }
  .col {
    padding: 0px;
    width: 100%;
    height: 100%;
    margin: 0px;
  }
  .col legend {
    padding: 0px;
    margin: 0px;
    font-size: 15px;
  }
  fieldset {
    border: 10px;
  }
  :global(.input-wrapper) {
    background-color: var(--BackTone1);

    border: 1px solid var(--HighlightTone2);
  }
</style>
