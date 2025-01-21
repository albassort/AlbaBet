<script>
  import Router from './compnents/Router.svelte';
  import { user, scroll, cacheData, page } from './lib/store';
  import { callAPI, callAPIGet } from './lib/consts';
  import logo from '@assets/logo.png';
  import { backOut } from 'svelte/easing';
  import { derived, get, writable, readable, readonly } from 'svelte/store';
  import { fly } from 'svelte/transition';
  import { onMount } from 'svelte';
  import WithdrawalTargets from './compnents/WithdrawalTargets.svelte';
  import SignUp from './compnents/SignUp.svelte';
  import TOS from './compnents/TOS.svelte';
  import Deposit from './compnents/Deposit.svelte';

  import Login from './compnents/Login.svelte';
  import Testing from './compnents/Testing.svelte';

  let mainHeight = 84;
  let currentUrl = window.location.href;
  function sleep(ms) {
    return new Promise((resolve) => setTimeout(resolve, ms));
  }

  let showErrorPopup = false;
  let hasError = false;
  let message = 'placeholder message';
  async function popup(success, inputMessage) {
    message = inputMessage;
    hasError = !success;
    showErrorPopup = true;
    await sleep(2499);
    showErrorPopup = false;
  }

  function hide_window(scroll) {
    if (scroll) {
      document.querySelector('body').className = '';
    } else {
      document.querySelector('body').className = 'hide-overflow';
    }
  }

  $: $scroll.set, hide_window($scroll.set);
  //  function disableScroll() {}
  console.log($user);
  let disableScroll = true;
  $: hide_window(disableScroll);
  onMount(async () => {
    page.set(window.location.pathname);
    console.log('set');
    let cache = localStorage.getItem('cache');
    console.log(cache);
    if (cache !== 'undefined' && cache != 'null') {
      let cached = JSON.parse(cache);
      if (cached.set == false) {
        return;
      }
      cacheData.set(cached);
      user.set({ set: true, userInfo: cached.userInfo });
      let userInfo = await callAPIGet('userinfo', popup, cached.token);
    } else {
      cacheData.set({ set: false });
      console.log('SETTING!!!');
    }
  });
  cacheData.subscribe((x) => {
    if (x !== undefined && x !== null) {
      localStorage.setItem('cache', JSON.stringify(x));
    }
  });
  let routes = {
    '/login/': Login,
    '/TOS': TOS,
  };
</script>

<main id="main">
  <div>
    <div class={showErrorPopup ? 'show' : ''} id="exception-popup">
      {#if showErrorPopup}
        <div
          class={hasError ? 'error' : 'no-error'}
          in:fly={{ y: -10, delay: 20 }}
          out:fly={{ y: -10, delay: 20 }}
        >
          {message}
        </div>
      {/if}
    </div>
    <div id="top-padder"></div>
    <nav>
      <div id="logo">
        <img alt="logo" src={logo} />
      </div>
      <div id="header">
        <a>Deposit</a>
        <a>Withdrawal</a>
        <a>Bet</a>
      </div>
      <div id="user-info">
        {#if $user.set}
          <div id="gems">
            <a>60000 Gems </a>
          </div>
          <div>
            <a on:click={() => console.log('!!')}>{$user.userInfo.displayName}</a>
          </div>
        {:else}
          <div id="login">
            <a
              on:click={() => {
                user.set({ set: true });
                console.log($user);
              }}>Login!</a
            >
          </div>
        {/if}
      </div>
    </nav>
    <main style={disableScroll ? 'overflow-y : hidden !important' : ''} id="true-body">
      <Router {routes} />
    </main>
    <div class="border"></div>
    <footer>
      <div id="footer-left">
        <h2>Site</h2>
        <a>About</a>
        <a>Home</a>
      </div>
      <div id="footer-right">
        <h2>Contact</h2>
        <a>Support</a>
        <a>Contact Us!</a>
      </div>
    </footer>
    <div id="bottom-padder"></div>
    <div id="love">
      <small>Made with love, 2024-2025 ❤️ </small>
    </div>
  </div>
</main>

<style>
  :global(.hide-overflow) {
    overflow: hidden;
  }
  #main {
    min-height: 100vh;
    overflow: hidden;
  }
  a:hover {
    color: red;
  }

  #top-padder {
    height: 0.7rem;
  }
  #bottom-padder {
    height: 0.7rem;
  }
  #exception-popup {
    text-align: center;
    justify-content: center;
    align-items: center;
    width: 100%;
    transition: height 100ms;
    position: fixed;
    layer: 999;
    height: 0rem;
    top: 0;
    left: 0;
  }
  #exception-popup.show {
    height: 5vh;
    opacity: 1;
  }
  #header {
    z-index: 1;
    display: flex;
    height: 15px;
    gap: 2%;
    text-align: center;
    justify-content: center;
    align-items: center;
    grid-column: 5 / 17;
  }
  #logo {
    display: flex;
    text-align: center;
    align-items: center;
    justify-content: center;
    height: 15px;
    height: 15px;
    grid-column: 1 / 4;
  }
  #logo img {
    width: 10rem;
    height: 10rem;
  }
  a {
    font-size: 1.6vw;
  }

  footer {
    height: 20vh;
    margin-top: 10vh;

    margin-left: 15vw;
    margin-right: 15vw;
  }
  #footer-right,
  #footer-left {
    width: 15vw;
    display: flex;
    flex-direction: column;
  }
  #footer-right {
    text-align: right;

    float: right;
  }
  #footer-left {
    text-align: left;
    float: left;
  }
  footer h2 {
    font-weight: bold;
  }
  #true-body {
    margin-top: 5vh;
    margin-left: 2.5vw;
    margin-right: 2.5vw;
    min-height: 85vh;
    border: solid black 1px;
    display: flex;
    justify-content: center;
  }
  #true-body::after {
    background-color: black;
    height: 10vh;
  }
  .border {
    background-color: black;
    height: 1vh;
  }
  small {
    font-weight: bold;

    font-size: 1vw;
  }
  #love {
    margin-top: 2rem;
    float: center;
    text-align: center;
  }
  .no-error {
    background-color: lightgreen;
  }
  .error {
    background-color: lightcoral;
  }
  nav {
    display: grid;
    grid-template-columns: repeat(20, 1fr);
  }
  #user-info {
    height: 15px;
    display: flex;

    text-align: center;
    justify-content: center;
    align-items: center;
    grid-column: 17 / 21;
    gap: 10px;
  }
  #gems {
    text-align: left;
  }
  #login {
    text-align: right;
    width: 100%;
    margin-right: 10px;
  }
</style>
