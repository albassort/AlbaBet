<script>
  import { getApiPath, formatImageUrl } from '@app/lib/consts';
  import { onMount } from 'svelte';
  export let id;
  import { betMeta, betLocalStore } from '@app/lib/store';
  import Timer from './Timer.svelte';
  let leftAmount = 0;
  let rightAmount = 0;
  onMount((x) => {
    if (!$betLocalStore || !id || !(id in $betLocalStore)) {
      return;
    } else {
      leftAmount = $betLocalStore[id].gems[0] ?? 0;
      rightAmount = $betLocalStore[id].gems[1] ?? 0;
    }
  });
</script>

<div id="container">
  <h6 style="" id="title">
    {$betMeta[id].title}

    <br />
    <Timer endString="Betting Closed" endTime={$betMeta[id].timeEnded}></Timer>
  </h6>
  {#if $betMeta != null && $betLocalStore != null}
    <div id="content">
      <div id="names">
        <div class="name-holder">
          <p6 class="name left">
            {$betMeta[id].options[0]}
          </p6>
        </div>

        <div class="name-holder">
          <p6 class="name right">
            {$betMeta[id].options[1]}
          </p6>
        </div>
      </div>
      <div id="amounts">
        <div class="left amount">
          <img
            alt="left img"
            class="left img"
            src={formatImageUrl($betMeta[id].optionsImages[0])}
          />
          <p6 class="left gems">
            {leftAmount}
          </p6>
        </div>

        <div class="right amount">
          <p6 class="right gems">
            {rightAmount}
          </p6>

          <img
            class="right img"
            alt="right img"
            src={formatImageUrl($betMeta[id].optionsImages[1])}
          />
        </div>
      </div>
    </div>
  {/if}
</div>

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
    border: 1px solid black;
  }
  img {
    margin-top: auto;
    width: 50px;
    aspect-ratio: 1/1;
  }
  #amounts {
    display: flex;
    padding-bottom: 10px;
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
    margin-top: -auto;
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
</style>
