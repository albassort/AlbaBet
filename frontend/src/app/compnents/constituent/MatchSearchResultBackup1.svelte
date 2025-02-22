<script>
  import { getApiPath } from '@app/lib/consts';
  import { onMount } from 'svelte';
  export let id;
  import { betMeta, betLocalStore } from '@app/lib/store';
  let leftAmount = 0;
  let rightAmount = 0;
  onMount((x) => {
    if (!(id in $betLocalStore)) {
      return;
    } else {
      leftAmount = $betLocalStore[id].gems[0] ?? 0;

      rightAmount = $betLocalStore[id].gems[1] ?? 0;
    }
  });
</script>

<div id="container">
  <p3 id="title"></p3>
  {#if $betMeta != null && $betLocalStore != null}
    <div id="content">
      <div id="left">
        <div class="img-holder">
          <p6 class="left name">
            {$betMeta[id].options[0]}
          </p6>
          <div class="left img">
            <img alt="left img" src={getApiPath() + $betMeta[id].optionsImages[1]} />
          </div>
        </div>
        <p5 class="left amount">
          {leftAmount}
        </p5>
      </div>
      <div id="right">
        <p5 class="right amount">{rightAmount}</p5>
        <div>
          <p6 class="right name">
            {$betMeta[id].options[1]}
          </p6>
          <div class="right img">
            <img alt="right img" src={getApiPath() + $betMeta[id].optionsImages[1]} />
          </div>
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  #content {
    width: 100%;
    display: flex;
    flex-direction: row;
    gap: 30px;
    justify-content: space-between;
  }
  #container {
    padding: 10px;
    border: 1px solid black;
  }
  #left,
  #right {
    display: flex;
    flex-direction: row;
    width: 100%;
  }
  #right {
    justify-content: right;
    text-align: right;
  }
  .img,
  img {
    width: 50px;
  }
  .img.right {
    margin-left: auto;
    display: flex;
    flex-direction: column;
    justify-content: right;
  }
  .img {
    width: fit-content;
  }
  .name {
    font-size: 70%;
  }
  .amount {
    box-sizing: border-box;
    width: 100%;
    margin-top: auto;
  }
  .amount.left {
    border-bottom: 2px solid blue;
  }

  .gems {
    box-sizing: border-box;
  }
  .amount.right {
    border-bottom: 2px solid red;
  }
</style>
