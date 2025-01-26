<script>
  import { onMount } from 'svelte';
  import { fade, fly } from 'svelte/transition';
  let show = true;
  let scrollY = 0;
  function doScroll(scrollY) {
    if (scrollY != 0) {
      show = true;
    }
  }
  $: doScroll(scrollY);
</script>

<svelte:window bind:scrollY />
<div in:fade class="partners">
  <div class="heading">
    <h1>Partnerships</h1>
  </div>
  <div class="pitch">
    <div class="subheading">
      <h2>Our Model</h2>
      {#if show}
        <div in:fly={{ delay: 200, opacity: 0, x: -40 }} id="pitch-1">
          <p3>
            Tea House Bets provides sponsorship to gaming influencers in spaces which we provide
            betting for. These sponsorship works to foster a symbiotic relationship that allows
            influencers to gain additional income from their community without paywalls or
            subscriptions.
          </p3>
        </div>
      {/if}
    </div>
    <div class="subheading">
      <h2>Generation 0</h2>
      {#if show}
        <div in:fly={{ delay: 200, opacity: 0, x: -40 }} id="pitch-1">
          <p3>
            As part of our current phase of operations, we are looking for 'generation 0'
            influencers. As part of this role, we will be giving exclusive privlidges, to help us in
            building our community
          </p3>
        </div>
      {/if}
    </div>
    {#if show}
      <div in:fly={{ delay: 1700 }} id="pitch-2">
        <div id="pitch-2-1">
          <p2>Get a portion of the commission generated from your community</p2>
        </div>
        <div id="pitch-2-2">
          <p2>Get bonuses for commission goals</p2>
        </div>

        <div id="pitch-2-3">
          <p2>Get a Twitch/Youtube link next to your name when you bet publicly</p2>
        </div>
      </div>
    {/if}
  </div>
</div>

<style>
  .partners {
    width: 98vw;
    min-height: 80vh;
    border: 1px solid black;
    overflow: hide;
  }
  .heading {
    margin-top: 30px;
    width: 100%;
    display: flex;
    justify-content: center;
    height: 80px;
    border: 1px solid black;
  }
  .heading h1 {
    margin-top: auto;
    margin-bottom: auto;
  }
  .subheading {
    margin-left: 3vw;
  }
  .pitch {
    margin-top: 20px;
  }
  .pitch p3 {
    font-size: 18px;
  }
  #pitch-1 {
    width: 40%;
    line-height: 45px;
    margin-left: 2vw;
    margin-bottom: 3vw;
  }
  #pitch-2 {
    width: 70%;
    height: 400px;
    display: flex;
    margin-right: auto;
    margin-left: auto;

    /* border: 1px solid black; */
    justify-content: space-between;
  }
  h2 {
    font-size: 25px;
  }
  #pitch-2 p2 {
    margin-top: auto;
    margin-bottom: auto;
    margin-left: 10%;
    margin-right: 10%;
    line-height: 5vh;
    opacity: 1;
    font-weight: bold;
  }
  #pitch-2 div {
    display: flex;
    border-radius: 0 0 10em 10em;
    box-sizing: border-box;
    justify-content: center;
    color: white;
    font-size: 1.5vw;
    text-align: center;
    height: 40vh;
    width: 20vw;
    border: 0.5px solid black;
  }
  #pitch-2-1 {
    opacity: 0.7;
    background: linear-gradient(to left, #e56440, 20%, red);
  }
  #pitch-2-2 {
    opacity: 0.7;
    background: linear-gradient(11deg, #00ffff, 20%, blue);
  }

  #pitch-2-3 {
    --p: 30%;
    opacity: 0.8;
    background: linear-gradient(40deg, #f0f400, var(--p), green);
    transition: --p 200ms;
  }
  #pitch-2-3:hover {
    --p: 50%;
  }
</style>
