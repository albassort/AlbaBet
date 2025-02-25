<script>
  import { getApiPath, formatImageUrl } from '@app/lib/consts';
  import { onMount } from 'svelte';
  export let id;
  import { betMeta, betLocalStore } from '@app/lib/store';
  let leftAmount = 0;
  let rightAmount = 0;
  onMount((x) => {
    if (!id || !(id in $betLocalStore)) {
      return;
    } else {
      console.log(id);
      console.log($betLocalStore);
      console.log(id in $betLocalStore);
      leftAmount = $betLocalStore[id].gems[0] ?? 0;

      rightAmount = $betLocalStore[id].gems[1] ?? 0;
    }
  });
</script>

<div id="container">
  <p3 id="title"></p3>
  {#if $betMeta != null && $betLocalStore != null}
    <div id="content">
      <div id="names">
        <p6 class="name left">
          {$betMeta[id].options[0]}
        </p6>
        <p6 class="name right">
          {$betMeta[id].options[1]}
        </p6>
      </div>
      <div id="amounts">
        <div class="left amount">
          <img alt="left img" src={formatImageUrl($betMeta[id].optionsImages[0])} />
          <p6 class="left gems">
            {leftAmount}
          </p6>
        </div>

        <div class="right amount">
          <p6 class="right gems">
            {rightAmount}
          </p6>

          <img alt="right img" src={formatImageUrl($betMeta[id].optionsImages[1])} />
        </div>
      </div>
    </div>
  {/if}
</div>

<style>
  #container {
    overflow: scroll;
    padding: 05px;
    display: flex;
    width: 100%;
    height: 100%;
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
    width: 33%;
    height: 33%;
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
    border-bottom: 1px solid blue;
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

    border-bottom: 1px solid red;
  }
  .name.right {
    text-align: right;
  }
  .name {
    font-size: 110%;
    letter-spacing: 30%;
  }
  #names {
    max-width: 100%;
    overflow: hidden;
    padding-bottom: 10px;
    display: flex;
    justify-content: space-between;
    text-overflow: ellipsis;
    margin-bottom: auto;
  }
  .name.left {
    margin-left: 5%;
  }
  .name.right {
    margin-right: 5%;
  }
</style>
