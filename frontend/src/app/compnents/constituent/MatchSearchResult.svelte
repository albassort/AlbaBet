<script>
  import { getApiPath, formatImageUrl } from '@app/lib/consts';
  import { onMount } from 'svelte';
  export let id;
  import { betCache, addToBetCache } from '@app/lib/store';
  import Timer from './Timer.svelte';
  let leftAmount = 0;
  let rightAmount = 0;
  onMount((x) => {
    console.log(id in $betCache);
    if (!$betCache || !id || !(id in $betCache)) {
      return;
    } else {
      console.log(leftAmount);
      leftAmount = $betCache[id].gems[0] ?? 0;
      rightAmount = $betCache[id].gems[1] ?? 0;
    }
  });
</script>

{#if id in $betCache}
  <div id="container">
    <h6 style="" id="title">
      {$betCache[id].title}
      <div class="timer">
        <h6 style="margin:0px">
          <Timer endString="Betting Closed" endTime={$betCache[id].timeEnded}></Timer>
        </h6>
      </div>
    </h6>
    {#if $betCache != null && $betCache != null}
      <div id="content">
        <div id="names">
          <div class="name-holder">
            <p6 class="name left">
              {$betCache[id].options[0]}
            </p6>
          </div>

          <div class="name-holder">
            <p6 class="name right">
              {$betCache[id].options[1]}
            </p6>
          </div>
        </div>

        <div id="amounts">
          <div class="left amount">
            <img
              alt="left img"
              class="left img"
              src={formatImageUrl($betCache[id].optionsImages[0])}
            />
            <p6 class="left gems">
              {#if id in $betCache}
                {$betCache[id].gems[0]}
              {/if}
            </p6>
          </div>

          <div class="right amount">
            <p6 class="right gems">
              {#if id in $betCache}
                {$betCache[id].gems[1]}
              {/if}
            </p6>

            <img
              class="right img"
              alt="right img"
              src={formatImageUrl($betCache[id].optionsImages[1])}
            />
          </div>
        </div>
      </div>
    {/if}
  </div>
{/if}

<style>
  #container {
    user-select: none;
    background-color: var(--HighlightTone0);
    border: 0.5px solid var(--HighlightTone2);
    overflow: hidden;
    padding: 05px;
    display: flex;
    width: 100%;
    height: 100%;
    flex-direction: column;
  }
  #content {
    width: 100%;
    display: flex;
    flex-direction: column;
    height: 100%;
  }
  img {
    margin-top: auto;
    width: 50px;
    aspect-ratio: 1/1;
  }
  #amounts {
    display: flex;
    box-sizing: border-box;
    justify-content: space-between;
  }
  .gems {
    margin-top: auto;
    width: 100%;
    box-sizing: border-box;
    font-size: 150%;
    letter-spacing: 20%;
  }

  .left.gems {
    text-align: right;
    border-bottom: 2px solid blue;
  }
  .amount {
    margin-top: auto;
    height: fit-content;
    display: flex;
    width: 49%;
    gap: 1%;
    margin-top: auto;
  }
  .amount.right {
    justify-content: right;
  }
  .gems.right {
    text-align: right;
    text-align: left;

    border-bottom: 2px solid red;
  }
  .name.right {
    margin-left: auto;
    text-align: right;
  }
  .name {
    font-size: 110%;
    letter-spacing: 30%;
    overflow: hidden;
    height: 100%;
    margin-bottom: auto;
    margin-top: auto;
    width: 100%;
  }
  .name-holder {
    display: flex;
  }
  #names {
    max-width: 100%;

    overflow: hidden;
    padding-bottom: 10px;
    display: grid;
    grid-template-columns: 1fr 1fr;
    height: 100%;
    grid-template-rows: 1fr;
    justify-content: space-between;
    text-overflow: ellipsis;
    overflow: scroll;
  }
  .name.left {
    margin-left: auto;
    margin-left: 5%;
    margin-right: 5%;
  }
  .name.right {
    margin-left: 5%;
    margin-right: 5%;
  }
  #title {
    margin: 0px;
    text-align: center;

    overflow-x: hidden;
    white-space: nowrap;
    padding-bottom: 10px;
  }
  .img.left {
    padding-left: 5%;
  }

  .img.right {
    padding-right: 5%;
  }
  .timer {
    font-family: monospace;
    width: 100%;
    text-align: center;
  }
  .timer h6 {
    font-family: monospace;
    font-weight: bold;
    font-size: 9px;
  }
</style>
