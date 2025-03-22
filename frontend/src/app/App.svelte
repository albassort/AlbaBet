<script lang="js">
  import SubmitForum from './compnents/constituent/SubmitForum.svelte';
  import CurrentPositions from './compnents/CurrentPositions.svelte';
  import { events, stream } from 'fetch-event-stream';
  import { BarsOutline, UserSolid, ArrowLeftOutline } from 'flowbite-svelte-icons';
  import Router from './compnents/Router.svelte';
  import {
    user,
    loginSignupStore,
    scroll,
    cacheData,
    page,
    popupStore,
    tooltip,
  } from './lib/store';
  import A from './compnents/constituent/A.svelte';
  import {
    callAPI,
    callAPIGet,
    callAPIPost,
    getApiPath,
    logOut,
    newEventStreamsFetch,
    openEventSource,
    sleep,
    style,
    formatTime,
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
  import Partners from './compnents/Partners.svelte';
  import Login from './compnents/Login.svelte';
  import { Li } from 'flowbite-svelte';
  import BetMain from './compnents/BetMain.svelte';
  import UserProfile from './compnents/UserProfile.svelte';
  import ModalTest from './compnents/constituent/ModalTest.svelte';
  import LoginOrSignup from './compnents/LoginOrSignup.svelte';
  import MatchSearch from './compnents/MatchSearch.svelte';
  import Faq from './compnents/FAQ.svelte';
  import WithdrawalModal from './compnents/WithdrawalModal.svelte';
  import NeedHelp from './compnents/NeedHelp.svelte';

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
  popupStore.set(popup);
  function hide_window(scroll) {
    if (scroll) {
      document.querySelector('body').className = '';
    } else {
      document.querySelector('body').className = 'hide-overflow';
    }
  }

  $: $scroll.set, hide_window($scroll.set);
  //  function disableScroll() {}
  let disableScroll = true;
  let userEvents;
  async function eventTest() {}
  $: hide_window(disableScroll);
  onMount(async () => {
    console.log($user);
    Object.entries(style).forEach((x) => {
      document.documentElement.style.setProperty(`--${x[0]}`, x[1]);
    });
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
    '/match': BetMain,
    '/Partnerships': Partners,
    '/UserInfo': UserProfile,
    '/SignUp': SignUp,
    '/LoginOrSignup': LoginOrSignup,
    '/MatchSearch': MatchSearch,
    '/Testing': CurrentPositions,
    '/FAQ': Faq,
    '/Help': NeedHelp,
  };
  window.addEventListener('popstate', (e) => {
    page.set(window.location.pathname);
  });
  let showLogin = false;
  let showSignUp = false;
  let showLoginOrSignup = false;
  function showLOS() {
    showLoginOrSignup = true;
  }

  loginSignupStore.set(showLOS);
  let showDeposit = false;
  let showWithdarawl = false;
  let showNotifications = false;
</script>

<ModalTest bind:showModal={showLogin}>
  <Login />
</ModalTest>
<ModalTest bind:showModal={showSignUp}>
  <SignUp />
</ModalTest>
<ModalTest bind:showModal={showLoginOrSignup}>
  <LoginOrSignup />
</ModalTest>
<ModalTest bind:showModal={showDeposit}>
  <Deposit />
</ModalTest>
<ModalTest showModal={showWithdarawl}>
  <WithdrawalModal bind:showModal={showWithdarawl} />
</ModalTest>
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
      <div id="logo"></div>
      <div id="header">
        <a>Bet</a>
      </div>
      <div id="user-info">
        <div>
          <button
            style="background:transparent; font-size: 1.4vw;"
            on:click={() => {
              showNotifications = !showNotifications;
            }}
            on:focusout={async () => {
              await sleep(300);
              if ($user.userInfo.unreadMessages.length != 0) {
                callAPIPost(
                  'setread',
                  $user.userInfo.unreadMessages.map((x) => x.messageId),
                );
              }
              showNotifications = false;
            }}
          >
            <icon> notifications </icon>
            <p6 id="notification">{$user.userInfo.unreadMessages.length}</p6>
          </button>
          {#if showNotifications}
            <div in:fly out:fly id="notification-dropdown">
              {#each $user.userInfo.unreadMessages as e}
                <A refresh={true} href="/UserInfo/?view=Messages&id={e.messageId}">
                  <button in:fly id="notification-drop">
                    <small>New Notification:</small>
                    <br />
                    {e.header.slice(0, 25)}
                    <br />
                    <p6 style="font-size: 75%;">
                      {formatTime(e.time)}
                    </p6>
                  </button>
                </A>
              {/each}
            </div>
          {/if}
        </div>
        {#if $user && $user.set != false}
          <div id="gems">
            <p4
              >{$user.userInfo.gems.toFixed(3)}
              <icon>diamond</icon>
            </p4>
          </div>
          <div>
            {#if $user.userInfo.displayName !== undefined}
              <div id="display-name" on:click={() => (showUserMenu = !showUserMenu)}>
                <div id="username">
                  {$user.userInfo.displayName}
                </div>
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

                    <p6>
                      <A href="/UserInfo/">
                        <p6>User Profile</p6>
                      </A>
                    </p6>
                  </button>
                </li>
                <li>
                  <button
                    on:click={() => {
                      showDeposit = true;
                    }}
                  >
                    <div id="icon">
                      <icon style="color: var(--GreenTone1)">diamond</icon>
                    </div>
                    <p6>Buy Gems</p6>
                  </button>
                </li>

                <li>
                  <button
                    on:click={() => {
                      showWithdarawl = true;
                    }}
                  >
                    <div id="icon">
                      <icon style="color:red;">diamond</icon>
                    </div>
                    <p6>Sell Gems</p6>
                  </button>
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
          <div>
            <button on:click={() => (showLogin = true)} id="login"> Login </button>
            <button on:click={() => (showSignUp = true)} id="signup"> Sign Up</button>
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
    <div id="love">
      <small>Made with love, 2024-2025 ❤️ </small>
    </div>
  </div>
</main>

<div
  id="tooltip"
  style="opacity : {$tooltip.show ? '0.85' : '0'}; top : {$tooltip.y}px; left : {$tooltip.x}px  "
>
  <p5>{$tooltip.label}</p5>
</div>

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
    grid-column: 7 / 15;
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
    padding-top: 10vh;
    padding-left: 15vw;
    padding-right: 15vw;

    background-color: var(--BackTone1);
    color: var(--TextColor);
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

    background: var(--BackTone0);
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
    padding-top: 2rem;
    float: center;
    text-align: center;
    background-color: var(--BackTone1);
    color: var(--TextColor);
  }
  .no-error {
    background-color: lightseagreen;
  }
  .error {
    background-color: lightcoral;
  }
  nav {
    height: 3vw;
    display: grid;
    justify-content: center;
    align-items: center;
    grid-template-columns: repeat(20, 1fr);
    background-color: var(--BackTone1);
    color: var(--TextColor);
  }
  #user-info {
    height: fit-content;
    white-space: nowrap;
    font-size: 1.2vw;
    display: flex;
    text-align: center;
    justify-content: center;
    align-items: center;
    grid-column: 15 / 21;
    gap: 10px;
  }
  #gems {
    display: block;
    overflow: hide;
    text-overflow: ellipsis;
    text-align: center;
    justify-content: center;
    align-items: center;
    height: 100%;
    width: 40%;

    font-family: monospace;
  }
  #gems * {
    height: 70%;
    margin-bottom: auto;
    margin-top: auto;
  }
  #login {
    text-align: center;
    width: 50%;
    margin-right: 10px;
  }
  #signup {
    background: var(--HighlightTone2);
    border: 0.5 solid HighlightTone0;
    width: 50%;
  }
  #signup:hover {
    background: var(--BackTone3);
  }
  #icon {
    width: 20px;
    display: flex;
    vertical-align: center;
    align-items: center;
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
    height: 80px;
  }
  :global(#dropdown li button, #dropdown li div) {
    all: initial;
    display: flex;
    flex-direction: row;
    padding-left: 5px;
    width: 100%;
    background-color: var(--BackTone2);
    color: var(--TextColor);
  }
  :global(#dropdown li button:active) {
    background-color: var(--BackTone2);
  }
  :global(#dropdown li p6) {
    margin-top: auto;
    margin-bottom: auto;
    font-size: 15px;
    margin-left: 7px;
  }
  #username {
    display: block;
    max-width: 500px;
    max-height: 100px;
    overflow: scroll;
  }
  #display-name {
    display: flex;
    text-overflow: ellipsis;
    white-space: nowrap;
    vertical-align: center;
    text-overflow: ellipsis;
    text-align: center;
    justify-content: space-between;
    align-items: center;
  }
  #bar-outline {
    margin-left: 4px;
    display: flex;
    height: 1.9vw;
    vertical-align: center;
  }
  a {
    font-size: 20px;
  }
  #tooltip {
    position: absolute;
    padding: 0.5vw;
    display: flexbox;
    text-align: center;
    background: black;
    color: white;
    opacity: 0;
    z-index: 999;
  }
  #notification {
    padding: 0px;
    margin: 0px;
    background-color: red;
    border-radius: 25%;
    margin-right: 20px;
    position: absolute;
  }
  #notification-dropdown {
    position: absolute;
    display: flex;
    flex-direction: column;
  }
  #notification-drop {
    background-color: var(--BackTone1);
  }
  #notification-dropdown * {
    padding: 10px;
  }
</style>
