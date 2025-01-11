<script>
  import InputText from './constituant/InputText.svelte';
  import InputNumber from './constituant/InputNumber.svelte';
  import CheckBox from './constituant/CheckBox.svelte';
  import BTC from '@assets/btc.png';

  import InputTextCriteria from './constituant/InputTextCriteria.svelte';

  import { fly, fade, scale } from 'svelte/transition';

  import { Label } from 'flowbite-svelte';
  let addObject = {
    type: 'add',
  };
  let text = '';

  function show() {
    console.log('test');
  }
  let numOfGems = 2000;
  let gemInput = 0;

  let group = false;
  let individual = false;
  let confirmed = false;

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

  let withdrawalTargets = [
    {
      name: 'My Wallet',
      type: 'BTC',
      withdrwaltype: 'crypto',
    },

    { name: 'Create New Wallet', withdrwaltype: 'new', type: 'new' },
  ];

  let configOptions = {
    withdrawalTargetInt: null,
    withdrawalTargetObj: {},
    submissionObject: {},
  };

  function topSelector(val) {
    let obj = withdrawalTargets[val];
    group = false;
    individual = false;
    if (obj.type != 'new') {
      configOptions.withdrawalTargetObj = obj;
      configOptions.submissionObject = obj;
      addressValid = true;
      nameValid = true;
    } else {
      configOptions.submissionObject = {};
      configOptions.withdrawalTargetObj = obj;
      addressValid = false;
      nameValid = false;
    }
  }
  function bottomSelector(val) {
    console.log(`SELECTED ${val}`);
    let convert = {
      BTC: 'crypto',
    };
    configOptions.submissionObject.withdrwaltype = convert[val];
  }
  function doThing(val) {
    console.log(val);
  }

  let showWithdrawal = false;

  let nameValid = true;
  let addressValid = true;
  export let popup;
  $: manageChecked(group, individual);
  $: bottomSelector(configOptions.submissionObject.type);
  $: doThing(configOptions.withdrawalTargetObj);
</script>

<div id="container">
  <b>Withdrawal Gems</b>
  <h3>You have {numOfGems} Gems</h3>
  <div class="mid-break"></div>
  <InputNumber placeholder="Gems" min="200" max={numOfGems} bind:value={gemInput} />
  {#if gemInput >= 200}
    <div in:fly out:fade>
      <small>this is equal to {gemInput * 140} SAT</small>
      <br />
      <select
        bind:value={configOptions.withdrawalTargetInt}
        on:change={() => topSelector(configOptions.withdrawalTargetInt)}
      >
        {#each withdrawalTargets as obj, i}
          <option value={i}>{obj.name}</option>
        {/each}
      </select>
    </div>
    {#if configOptions.withdrawalTargetObj.type == 'new'}
      <div class="mid-break"></div>
      <div id="bold-spacer">
        <b>Create new withdrawal target</b>
      </div>
      <select bind:value={configOptions.submissionObject.type}>
        <option selected>BTC</option>selec
      </select>
      <div in:fly id="withdrawal-options">
        <InputTextCriteria
          bind:isValid={nameValid}
          criteria={criteriaName}
          placeholder="Withdrawal Name"
        />
        <div in:fly id="input-left">
          <InputTextCriteria
            bind:isValid={addressValid}
            criteria={criteriaAddress}
            placeholder="BTC Address"
          />
        </div>
      </div>
      <div class="mid-break"></div>
    {/if}
    {#if configOptions.submissionObject.withdrwaltype == 'crypto' && nameValid && addressValid}
      <div in:fly id="withdrawal-options">
        <CheckBox bind:checked={group} checkBoxLabel="Group Withdrawal" />
        <CheckBox bind:checked={individual} checkBoxLabel="Individual Withdrawal" />
      </div>
      <div id="info">
        {#if group}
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
            <div class="mid-break" />

            <small>Estimated Fees: 150 SAT</small>
          </div>
        {:else if individual}
          <div in:fly>
            <small>By using single withdrawal, your gems are withdrawaled immediately</small>
            <br />
            <p6>Pros: Faster, More Anonymus</p6>
            <br />
            <p6>Cons: Higher Fees</p6>
            <div class="mid-break" />
            <small>Estimated Fees: 2000 SAT</small>
          </div>
        {/if}
      </div>
      <div>
        {#if individual ^ group}
          <div in:fly out:fly>
            <CheckBox bind:checked={confirmed} checkBoxLabel="Confirm!" />
            <small
              >By clicking confirm you confirm that this transaction may not be refundable</small
            >
          </div>
          {#if confirmed}
            <button
              on:click={() => popup(true, 'Your withdrawal request was made successfully!')}
              in:scale={{ speed: 1000 }}>Submit!</button
            >
          {/if}
        {/if}
      </div>
    {/if}
  {/if}
</div>

<style>
  #container {
    width: 35vw;
    margin-bottom: 2%;
  }

  select,
  button {
    border-radius: 8px;
  }
  #info {
    margin-top: 1.2vh;
    line-height: 19px;
  }
  p6 {
    font-size: 1vw;
  }
  #withdrawal-options {
    display: flex;
    gap: 2vw;
    width: 100%;
  }
  button {
    height: 3vw;
    width: 100%;
    border: 1px solid black;
    justify-content: center;
    vertical-align: center;
    font-size: 1.4vw;
    background-color: white;
    color: black;
    transition: color, background-color, 350ms;
  }
  button:hover {
    background-color: black;
    color: white;
  }
  #input-left {
    width: 100%;
    text-align: left;
    float: right;
  }
  #bold-spacer {
    margin-bottom: 0.5rem;
  }
</style>
