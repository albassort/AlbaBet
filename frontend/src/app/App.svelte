<script>
  import logo from '@assets/logo.png';
  import { backOut } from 'svelte/easing';
  import { derived, get, writable, readable, readonly } from 'svelte/store';
  import { fly } from 'svelte/transition';
  import WithdrawalTargets from './compnents/WithdrawalTargets.svelte';
  import SignUp from './compnents/SignUp.svelte';
  import TOS from './compnents/TOS.svelte';
  import Deposit from './compnents/Deposit.svelte';

  import Testing from './compnents/Testing.svelte';

  let mainHeight = 85;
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
    await sleep(2500);
    showErrorPopup = false;
  }
</script>

<main id="main">
  {@html string}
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

  <header-header id="header">
    <div id="logo">
      <img alt="logo" src={logo} />
    </div>
    <a>Deposit</a>
    <a>Withdrawal</a>
    <a>Bet</a>
  </header-header>

  <main id="true-body">
    <Deposit {popup} />
  </main>
  <div class="border"></div>
  <footer>
    <div id="footer-left">
      <h2>Site</h2>
      <a>About</a>
      <a>Home</a>
      <a></a>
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
</main>

<style>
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
    height: 2rem;
    top: 0;
    left: 0;
  }
  #exception-popup.show {
    height: 5vh;
    opacity: 1;
  }
  #header {
    display: flex;
    height: 0.5rem;
    gap: 2%;
    text-align: center;
    justify-content: center;
    align-items: center;
    margin-top: 1.5rem;
  }
  #logo {
    width: 5rem;
    height: 5rem;
  }
  #logo img {
    width: 5rem;
    height: 5rem;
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
    background-color: black;
  }
</style>
