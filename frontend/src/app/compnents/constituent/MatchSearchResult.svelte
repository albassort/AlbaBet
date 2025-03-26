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
    <div id="title-container">
      <h6 style="margin:0px;" id="title">
        {$betCache[id].title}
      </h6>
      <h6 id="timer" style="margin:0px">
        <Timer endString="Betting Closed" endTime={$betCache[id].timeEnded}></Timer>
      </h6>
    </div>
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
            <div class="gems-holder">
              <p6 class="left gems">
                {#if id in $betCache}
                  {$betCache[id].gems[0]}

                  <icon>diamond</icon>
                {/if}
              </p6>
            </div>
          </div>

          <div class="right amount">
            <div class="gems-holder">
              <p6 class="right gems">
                {#if id in $betCache}
                  {$betCache[id].gems[1]}
                  <icon>diamond</icon>
                {/if}
              </p6>
            </div>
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
    color: var(--TextColor);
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

  .name.right {
    text-align: right;
    margin-left: 20px;
  }
  .name {
    font-size: 110%;
    letter-spacing: 30%;
    max-width: 50%;
    overflow: hidden;
    margin-bottom: auto;
    margin-top: auto;
    text-overflow: ellipsis;
    font-family: monospace;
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
    margin-right: 20px;
  }
  .name.right {
    margin-right: auto;
  }
  #title {
    margin: 0px;
    padding: 0px;
    text-align: center;
    overflow-x: hidden;
    white-space: nowrap;
    padding-bottom: 10px;
  }
  .img.left {
    padding-left: 5%;
  }

  .img.right {
    margin-left: auto;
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
  #amounts,
  .amount {
    justify-content: space-between;
    display: flex;
    width: 100%;
    gap: 20px;
  }
  .amount.right {
    text-align: left;
  }
  .amount.left {
    text-align: right;
  }
  .right.gems {
    text-align: left;
    border-bottom: 2px solid red;
  }
  .left.gems {
    text-align: right;
    border-bottom: 2px solid blue;
  }
  .gems {
    width: 100%;
    margin-top: auto;
  }
  .gems-holder {
    width: 100%;
    height: 100%;
    display: flex;
  }
  .name {
    margin-top: 10px;
    margin-bottom: auto;
  }
  .name.right {
    text-align: left;
  }
  .name.left {
    text-align: right;
  }
  #title-container {
    display: flex;
    flex-direction: column;
    justify-content: center;
    text-align: center;
    height: fit-content;
    overflow: hidden;
    margin: 0px;
  }
  icon {
    vertical-align: middle;
    font-size: 1em;
    line-height: 1;
  }
  * {
    overflow-x: hidden;
    overflow-y: hidden;
    overflow: hidden;
  }
  #timer {
    height: 5ch;
  }
</style>
