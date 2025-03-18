<script>
  import { user } from '@app/lib/store';
  import Copyable from './constituent/Copyable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  import Deposit from './Deposit.svelte';
  import ModalTest from './constituent/ModalTest.svelte';
  import { onMount } from 'svelte';
  function formatTime(time) {
    var date = new Date(time * 1000);
    return date.toLocaleString();
  }
  export let popup;
  let showDepositModal;
  let ordered = [];
  onMount((x) => {
    let bets = structuredClone($user.userInfo.depositEvents);
    console.log(bets);
    ordered = bets.toSorted((a, b) => b.timeStarted - a.timeStarted);
  });
</script>

<div id="head">
  <button on:click={() => (showDepositModal = true)}>Make New Deposit</button>
  <ModalTest bind:showModal={showDepositModal}>
    <Deposit {popup} />
  </ModalTest>

  <div class="mid-break" />
  <table>
    <thead>
      <tr id="index-head">
        <th>Gems</th>
        <th>Time Placed</th>
        <th>Coin</th>
        <th>Is Complete</th>
        <th>Time Complete</th>
        <th>Deposit Amount</th>
        <th>Receiving Address</th>
      </tr>
    </thead>
    <tbody>
      {#if $user.userInfo.depositEvents != undefined}
        {#each ordered as row}
          <tr class="expired{row.expired}">
            <td class="gems-deposit">
              {row.resultGems}
            </td>
            <td>
              {formatTime(row.timeStarted)}
            </td>
            <td>
              {row.coinType}
            </td>
            <td>
              {row.finished}
            </td>
            <td>{formatTime(row.timeEnded || '')}</td>
            <td>
              <Copyable maxLength={16} text={row.depositAmount} />
            </td>
            <td>
              <Copyable maxLength={16} text={row.receivingAddress} />
            </td>
          </tr>
        {/each}
      {/if}
    </tbody>
  </table>
</div>

<style>
  button {
    width: 85%;
    margin-left: auto;
    margin-right: auto;

    font-size: 1.5vw;
  }
  #head {
    margin-top: 1vw;
    display: flex;
    flex-direction: column;
    align-content: center;
    justify-content: center;
    font-size: 1.2vw;
  }
  tr {
    text-align: left;
  }
  .expiredtrue {
    background-color: lightcoral;
  }
</style>
