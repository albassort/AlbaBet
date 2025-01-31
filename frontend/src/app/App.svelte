<script lang="js">
  import { events, stream } from 'fetch-event-stream';
  import { BarsOutline, UserSolid, ArrowLeftOutline } from 'flowbite-svelte-icons';
  import Router from './compnents/Router.svelte';
  import { user, scroll, cacheData, page } from './lib/store';
  import A from './compnents/constituent/A.svelte';
  import {
    callAPI,
    callAPIGet,
    getApiPath,
    logOut,
    newEventStreamsFetch,
    openEventSource,
    sleep,
    style,
  } from './lib/consts';
  import logo from '@assets/logo.png';
  import { backOut } from 'svelte/easing';
  import { derived, get, writable, readable, readonly } from 'svelte/store';
  import { fly, scale } from 'svelte/transition';
  import { onMount } from 'svelte';
  import ManageGems from './compnents/ManageGems.svelte';
  import SignUp from './compnents/SignUp.svelte';
  import TOS from './compnents/TOS.svelte';
  import Deposit from './compnents/Deposit.svelte';
  import WithdrawalModal from './compnents/WithdrawalModal.svelte';
  import Partners from './compnents/Partners.svelte';
  import Login from './compnents/Login.svelte';
  import Testing from './compnents/Testing.svelte';
  import { Li } from 'flowbite-svelte';

  let mainHeight = 84;
  let currentUrl = window.location.href;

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
  let userEvents;
  async function eventTest() {}
  $: hide_window(disableScroll);
  onMount(async () => {
    console.log(document.cookie);
    Object.entries(style).forEach((x) => {
      document.documentElement.style.setProperty(`--${x[0]}`, x[1]);
    });
    console.log('set');
    let cache = localStorage.getItem('cache');
    if (cache !== 'undefined' && cache != 'null') {
      let cached = JSON.parse(cache);
      cacheData.set(cached);
      console.log(cached);
      user.set({ set: true, userInfo: cached.userInfo });
      void callAPIGet('userinfo', popup, cached.token).then((userInfo) => {
        if (userInfo) {
          cached.userInfo = userInfo.body;
          cacheData.set(cached);
          user.set({ set: true, userInfo: userInfo.body });

          void newEventStreamsFetch(
            '/userevents',
            {
              method: 'GET',
              headers: {},
            },
            (obj) => {
              console.log(obj.old);
            },
          );
          if (cached.set == false) {
            return;
          }
        }
      });
    } else {
      cacheData.set({ set: false });
      console.log('SETTING!!!');
    }
  });

  let showUserMenu = false;
  let freeClick = false;
  function showMenu() {
    freeClick = false;
    showUserMenu = true;
  }
  document.addEventListener('click', () => {
    console.log(showUserMenu);
    if (showUserMenu && freeClick == false) {
      freeClick = true;
    } else if (showUserMenu && freeClick) {
      freeClick = false;
      showUserMenu = false;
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
    '/ManageGems/': ManageGems,
    '/': Testing,
    '/Partnerships': Partners,
  };
  window.addEventListener('popstate', (e) => {
    page.set(window.location.pathname);
  });
</script>

<main id="main">
  <div>
    <div class={showErrorPopup ? 'show' : ''} id="exception-popup">
      {#if showErrorPopup}
        <div
          id="popup-text"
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
        <a>Bet</a>
      </div>
      <div id="user-info">
        {#if $user.set}
          <div id="gems">
            <a>60000 Gems </a>
          </div>
          <div>
            {#if $user.userInfo.displayName !== undefined}
              <div id="display-name" on:click={() => (showUserMenu = !showUserMenu)}>
                {$user.userInfo.displayName}
                <div id="bar-outline">
                  <BarsOutline />
                </div>
              </div>
            {/if}
            {#if showUserMenu}
              <ul in:fly id="dropdown">
                <li>
                  <button>
                    <div id="icon">
                      <UserSolid />
                    </div>
                    <p6>User Info</p6>
                  </button>
                </li>
                <li>
                  <A href="/ManageGems/">
                    <p6>Manage Gems</p6>
                  </A>
                </li>
                <li>
                  <button on:click={logOut}>
                    <div id="icon">
                      <ArrowLeftOutline />
                    </div>
                    <p6>Log Out</p6>
                  </button>
                </li>
              </ul>
            {/if}
          </div>
        {:else}
          <div id="login">
            <A href="/login/">Login!</A>
          </div>
        {/if}
      </div>
    </nav>
    <main style={disableScroll ? 'overflow-y : hidden !important' : ''} id="true-body">
      <Router {routes} {popup} />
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
  }
  #bottom-padder {
    height: 0.7rem;
  }
  #popup-text {
    height: 3vh;
  }
  #exception-popup {
    text-align: center;
    justify-content: center;
    align-items: center;
    width: 100%;
    transition: height 100ms;
    position: fixed;
    z-index: 999;
    height: fit-content;
    top: 0;
    left: 0;
  }
  #exception-popup.show {
    height: 20vh;
    opacity: 1;
  }
  #header {
    display: flex;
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
    height: 6vh;
    display: grid;
    justify-content: center;
    align-items: center;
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

  #icon {
    width: 20px;
    display: flex;
    justify-items: center;
    vertical-align: center;
  }

  #dropdown {
    z-index: 999;
    display: grid;
    flex-direction: column;
    position: absolute;
    margin-top: 8px;
    padding-left: 0px;
    border: 1px solid black;
    min-height: 50px;
    width: 150px;
  }
  #dropdown li {
    display: flex;
    list-style-type: none;
    width: 100%;
    height: 40px;
  }
  :global(#dropdown li button, #dropdown li div) {
    all: initial;
    display: flex;
    flex-direction: row;
    padding-left: 5px;
    width: 100%;
    background-color: #eeeeee;
  }
  :global(#dropdown li button:active) {
    background-color: #cccccc;
  }
  :global(#dropdown li p6) {
    margin-top: auto;
    margin-bottom: auto;
    font-size: 10px;
    margin-left: 7px;
  }
  #display-name {
    display: flex;
    vertical-align: center;

    text-align: center;
    justify-content: center;
    align-items: center;
  }

  #bar-outline {
    margin-left: 4px;
    display: flex;
    width: 35px;
    vertical-align: center;
  }
  #user-info {
    font-size: 20px;
  }
  a {
    font-size: 20px;
  }
</style>
