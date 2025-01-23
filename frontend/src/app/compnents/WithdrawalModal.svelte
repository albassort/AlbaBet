<script>
  import InputNumber from './constituent/InputNumber.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import InputTextCriteria from './constituent/InputTextCriteria.svelte';
  import { user } from '@app/lib/store';

  let gemInput = 0;
  let numOfGems = 10000;
  let group = false;
  let individual = false;
  let confirmed = false;
  import { fly, scale, fade } from 'svelte/transition';
  import { onMount } from 'svelte';
  import { changePage } from '@app/lib/consts';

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
  onMount(() => {
    console.log($user);
  });
</script>

<div in:fly id="container">
  <InputNumber placeholder="Gems" min="200" max={numOfGems} bind:value={gemInput} />
  {#if gemInput >= 200}
    <div in:fly out:fade>
      <small>this is equal to {gemInput * 140} SAT</small>
      <br />
      <select
        bind:value={configOptions.withdrawalTargetInt}
        on:change={() => topSelector(configOptions.withdrawalTargetInt)}
      >
        {#each Object.values($user.userInfo.withdrawaltargets) as obj, i}
          <option value={obj.name}>{obj.name}</option>
        {/each}
        <option value="-1">Create new wallet</option>
      </select>
    </div>

    {#if configOptions.withdrawalTargetObj.type == 'new'}
      <div class="mid-break"></div>
      <div id="bold-spacer">
        <b>Create new withdrawal target</b>
      </div>
      <select bind:value={configOptions.submissionObject.type}>
        <option selected>BTC</option>
      </select>
      <div in:fly id="withdrawal-options">
        <div in:fly>
          <InputTextCriteria
            bind:isValid={nameValid}
            criteria={criteriaName}
            placeholder="Withdrawal Name"
          />
        </div>
        <div in:fly>
          <InputTextCriteria
            bind:isValid={addressValid}
            criteria={criteriaAddress}
            placeholder="BTC Address"
          />
        </div>
      </div>
      <div class="mid-break"></div>
    {/if}
    {#if configOptions.submissionObject.withdrawalClass == 'crypto' && nameValid && addressValid}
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
    margin-left: 10px;
    margin-right: 10px;
    margin-top: 20px;
    overflow-y: scroll;
    width: 50vw;
    height: 40vw;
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
  #withdrawal-options * {
    width: 50%;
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

  #bold-spacer {
    margin-bottom: 0.5rem;
  }
  #withdrawal-button {
    all: initial;
    width: 120px;
  }
</style>
