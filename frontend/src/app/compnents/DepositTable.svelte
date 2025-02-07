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
  onMount((x) => console.log($user));
</script>

<div id="head">
  <button on:click={() => (showDepositModal = true)}>Make New Deposit</button>
  <ModalTest bind:showModal={showDepositModal}>
    <Deposit {popup} />
  </ModalTest>

  <div class="mid-break" />
  <TableContainer>
    <thead>
      <tr id="index-head">
        <th>Gems</th>
        <th>Time Placed</th>
        <th>Coin</th>
        <th>Deposit Amount</th>
        <th>Is Complete</th>
        <th>Time Complete</th>
        <th>Recieving Address</th>
      </tr>
    </thead>
    <tbody>
      {#if $user.userInfo.depositEvents != undefined}
        {#each $user.userInfo.depositEvents.filter((x) => !x.expired) as row}
          <tr>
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
              {row.depositAmount}
            </td>
            <td>
              {row.finished}
            </td>
            <td>{row.timeCompleted ? row.timeCompleted : ''}</td>
            <td>
              <Copyable text={row.receivingAddress} />
            </td>
          </tr>

          <tr>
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
              {row.depositAmount}
            </td>
            <td>
              {row.finished}
            </td>
            <td>{row.timeCompleted ? row.timeCompleted : ''}</td>
            <td>
              <Copyable text={row.receivingAddress} />
            </td>
          </tr>
        {/each}
      {/if}
    </tbody>
  </TableContainer>
</div>

<style>
  button {
    width: 85%;
    margin-left: auto;
    margin-right: auto;

    font-size: 1.4vw;
  }
  #head {
    margin-top: 1vw;
    display: flex;
    flex-direction: column;
    align-content: center;
    justify-content: center;
    font-size: 1.2vw;
  }
</style>
