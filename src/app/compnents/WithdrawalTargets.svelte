<script>
  import BTC from '@assets/btc.png';

  import TargetCard from './TargetCard.svelte';
  let addObject = {
    type: 'add',
  };
  let testObject = [
    addObject,
    {
      name: 'Hello-1',
      type: 'BTC',
      dateCreated: '11-25-2024 13:12:24',
      typeSpecificParams: {
        address: '1LMcKyPmwebfygoeZP8E9jAMS2BcgH3Yip-',
      },
    },
    {
      name: 'Hello-1',
      type: 'BTC',
      dateCreated: '11-25-2024 13:12:24',
      typeSpecificParams: {
        address: '1LMcKyPmwebfygoeZP8E9jAMS2BcgH3Yip-',
      },
    },
  ];

  let selected = -1;

  function changeSelected(i) {
    selected = i;
  }
</script>

<div id="body">
  <div id="sidebar">
    {#each testObject as t, i}
      <button on:click={() => changeSelected(i)} id="wrapper2">
        <div class="card-wrapper">
          <TargetCard object={t} />
        </div>
        {#if selected == i}
          <div id="blue"></div>
        {/if}
      </button>
    {/each}
  </div>
  <div id="display">
    {#if selected == 0}
      <div id="btc-input">
        <form on:submit={() => console.log('1')}>
          <div class="select-holder input-label">
            <label for="method-select">Type of withdrawal target:</label>
            <select name="method-select">
              <option>BTC</option>
              <option>XMR</option>
              <option>Debit Card</option>
            </select>
          </div>

          <div id="name-input" class="input-label">
            <label for="name">Withdrawl Target Name:</label>
            <input type="text" id="name" placeholder="Main Output" required />
          </div>
          <div id="address-input" class="input-label">
            <label for="address">BTC Address:</label>
            <input type="text" id="address" placeholder="bc1...." required />
          </div>
        </form>
      </div>
      <button>submit</button>
    {/if}
  </div>
</div>

<style>
  #body {
    min-height: 85vh;
    display: flex;
  }
  #sidebar {
    min-height: 85vh;

    border-right: 1px solid black;
    width: 30%;
    overflow-x: scroll;
    overflow-y: hidden;
  }
  .card-wrapper {
    max-height: 2.5rem;
    width: 97%;
    display: flex;
  }
  #display {
    margin-left: 0.7vw;
    height: 100%;
    border-left: 1px solid black;
    min-height: 85vh;
    float: right;
    width: 100%;
    text-align: center;
    vertical-align: middle;
  }
  #display::before {
    background-color: red;
  }
  #sidebar::after {
    background-color: red;
  }
  #blue {
    background-color: blue;
    width: 3%;
  }
  #wrapper2 {
    width: 100%;
    display: flex;
    transition: background-color 50ms;
  }
  #wrapper2:hover {
    background-color: darkgray;
  }
  p6 {
    font-size: 2vw;
  }

  .input-label {
    gap: 0px;
    display: flex;
    flex-direction: column;
  }

  #address-input,
  #name-input {
    width: 30%;
  }
  #address-input {
    text-align: right;
    float: right;
  }

  #name-input {
    text-align: left;
    float: left;
  }
  #btc-input {
    height: 10rem;
    margin-right: 10%;
    margin-left: 10%;
  }
  label {
    font-size: 1.5vw;
  }
  input {
    margin: 0;
    padding: 0;
    font-size: 1.7vw;
  }
  select {
    all: initial;
    width: 30%;
    height: 3vw;
    box-sizing: border-box; /* Include padding in the element's width */
    font-size: 2vw;
    text-align: center; /* Centers the text inside */
    float: center;
    border: 0.5px solid black;
  }
  .select-holder {
    width: 100%;
    display: flexbox;
    justify-items: center;
    align-items: center;
    text-align: center;
  }
  button {
    border: 1px solid black;
  }
</style>
