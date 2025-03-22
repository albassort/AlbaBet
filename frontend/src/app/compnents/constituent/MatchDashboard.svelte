<script>
  import { getApiPath, formatImageUrl } from '@app/lib/consts';
  import { onMount } from 'svelte';
  export let id;
  import { betCache, addToBetCache } from '@app/lib/store';
  import Timer from './Timer.svelte';
  import { fly, slide } from 'svelte/transition';
  let leftAmount = 0;
  let rightAmount = 0;
  onMount((x) => {
    console.log($betCache);
    console.log(id in $betCache);
    if (!$betCache || !id || !(id in $betCache)) {
      return;
    } else {
      console.log(leftAmount);
      leftAmount = $betCache[id].gems[0] ?? 0;
      rightAmount = $betCache[id].gems[1] ?? 0;
    }
  });

  let color = 'blue';
  export let originalAmount;
  export let returning;
</script>

{#if id in $betCache}
  <div id="container">
    <div id="title-container">
      <h6 style="" id="title">
        {$betCache[id].title}
        <div class="timer">00:00:00:00</div>
      </h6>
    </div>
    <div id="inner">
      <div id="teams">
        <div class="team left">
          <h5 class="name left">
            {$betCache[id].options[0]}
          </h5>
          <div class="img">
            <img
              loading="lazy"
              alt="left img"
              class="left img"
              src={formatImageUrl($betCache[id].optionsImages[0])}
            />
          </div>
          <div class="mid-break"></div>

          <div class="gems">
            <h3>{$betCache[id].gems[0]}<icon>diamond</icon></h3>
            <h4 style="border-bottom: 2px solid {color};"></h4>
          </div>
          <div class="mid-break"></div>
          {#key originalAmount}
            <div in:fly={{ delay: 300, x: -100 }} class="gems">
              <h3>{originalAmount}<icon>diamond</icon></h3>
              <h4 style="border-bottom: 2px solid blue;">Original Amount</h4>
            </div>
          {/key}
        </div>
        <div class="team right">
          <h5 class="name right">
            {$betCache[id].options[1]}
          </h5>

          <div class="img">
            <img
              loading="lazy"
              class="right img"
              alt="right img"
              src={formatImageUrl($betCache[id].optionsImages[1])}
            />
          </div>

          <div class="mid-break"></div>
          <div class="gems">
            <h3>
              {$betCache[id].gems[1]}<icon>diamond</icon>
            </h3>
            <h4 style="border-bottom: 2px solid red;"></h4>
          </div>
          <div class="mid-break"></div>

          {#key originalAmount}
            <div in:fly={{ delay: 300, x: 100 }} class="gems">
              <h3>{returning}<icon>diamond</icon></h3>
              <h4 style="border-bottom: 2px solid {color};">Winning Amount</h4>
            </div>
          {/key}
        </div>
      </div>
      <div id="return"></div>
    </div>
  </div>
{/if}

<style>
  #container {
    color: var(--TextColor);
    background-color: var(--HighlightTone0);
    border: 0.5px solid var(--HighlightTone2);
    padding: 10px;
  }
  #teams {
    justify-content: center;
    gap: 5%;
    display: grid;
    grid-template-areas: 'l m r';
    width: 100%;
  }
  .team {
    display: flex;
    flex-direction: column;
    text-align: center;
    align-content: center;
    justify-content: center;
    margin-top: 20px;
  }
  img {
    height: 50px;
    width: 50px;
    margin-left: auto;
    margin-right: auto;
  }
  .team * {
  }
  #title {
    margin: 0px;
  }
  .name {
    white-space: nowrap;
  }
  h5 {
    margin: 0px;
  }
  #dash {
    margin-top: auto;
    margin-bottom: auto;
    width: 2px;
    height: 40%;
    transform: rotate(200deg);
    background-color: white;
    grid-area: m;
  }
  .team.left {
    grid-area: l;
  }
  .team.right {
    grid-area: r;
  }
  .timer {
    font-family: monospace;
    width: 100%;
    text-align: center;
  }
  img {
    overflow: hidden;
  }
  .name {
    margin-bottom: 10px;
  }
  .name.right {
    border-bottom: 2px solid red;
  }
  .name.left {
    border-bottom: 2px solid blue;
  }
  #return {
    margin-top: 10px;
    display: flex;
    width: 100%;
    justify-content: center;
    gap: 30px;
  }
  .gems * {
    margin: 0px;
    white-space: nowrap;
  }
  .gims {
  }
  #title-container {
    height: 30px;
  }
  .img {
    height: 50px;
    width: 50px;
    margin-left: auto;
    margin-right: auto;
  }
</style>
