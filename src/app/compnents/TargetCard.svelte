<script>
  import { CirclePlusSolid } from 'flowbite-svelte-icons';
  import { Input, Label, Helper, Button, Checkbox, A } from 'flowbite-svelte';
  import BTC from '@assets/btc.png';
  export let object;
  function truncateText(str) {
    let ending = str.slice(str.length - 6, str.length);
    let start = str.slice(0, 6);
    return `${start}...${ending}`;
  }
</script>

<div id="container">
  {#if object.type == 'BTC'}
    <img alt={object.type} id="logo" src={BTC} />
    <div id="info">
      <small>Name : {object.name}</small>
      <small class="address">address: {truncateText(object.typeSpecificParams.address)}</small>
    </div>
  {:else if object.type == 'add'}
    <svg
      class="w-6 h-6 text-gray-800 dark:text-white"
      aria-hidden="true"
      xmlns="http://www.w3.org/2000/svg"
      id="logo"
      fill="none"
      viewBox="0 0 24 24"
    >
      <path
        stroke="currentColor"
        stroke-linecap="round"
        stroke-linejoin="round"
        stroke-width="2"
        d="M12 7.757v8.486M7.757 12h8.486M21 12a9 9 0 1 1-18 0 9 9 0 0 1 18 0Z"
      />
    </svg>
    <div id="info">
      <div id="align"><small>Create new target </small></div>
    </div>
  {/if}
</div>

<style>
  #container {
    display: flex;
    justify-content: space-between; /* or space-evenly */
    gap: 10px; /* Adjust the gap between items */
    height: 5vw;
    overflow: scroll;
  }
  #container {
    display: flex;
    justify-content: space-between; /* or space-evenly */
    gap: 10px; /* Adjust the gap between items */
    height: 5vw;
    width: 100%;
    overflow: scroll;
  }
  #logo {
    height: 25px;
    margin-left: 0.1rem;
  }
  #info {
    height: 5vw;
    width: 100%;
    float: right;
    overflow: hidden;
    display: flex;
    flex-direction: column;
    text-overflow: ellipsis; /* Show ellipsis when text overflows */
  }
  .address {
    overflow: hidden; /* Hide the overflowed content */
    text-overflow: ellipsis; /* Show ellipsis when text overflows */
  }
  @media (min-width: 1000px) and (max-width: 1920px) {
    #info * {
      font-size: 15px;
    }
    @media (min-width: 0px) and (max-width: 1000px) {
      #info * {
        font-size: 20vw;
      }
    }
    /* Styles for screens wider than 768px */
  }
</style>
