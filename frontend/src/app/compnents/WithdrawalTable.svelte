<script>
  import { user } from '@app/lib/store';
  import ModalTest from './constituent/ModalTest.svelte';
  import WithdrawalModal from './WithdrawalModal.svelte';
  import Copyable from './constituent/Copyable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  import { onMount } from 'svelte';
  let showModal = false;
  export let popup;
  onMount((x) => console.log($user));
</script>

<div id="head">
  <button on:click={() => (showModal = true)}>Make New Withdrawal</button>
  <ModalTest bind:showModal>
    <WithdrawalModal {popup} />
  </ModalTest>

  <div style="width : 100%" class="mid-break" />
  <TableContainer rowLength={6}>
    <thead>
      <tr id="index-head">
        <th>Gems</th>
        <th>Time Placed</th>
        <th>Target</th>
        <th>Is Complete</th>
        <th>Time Complete</th>
        <th>TxId</th>
      </tr>
    </thead>
    <tbody>
      {#if $user.userInfo.withdrawalEvents != undefined}
        {#each $user.userInfo.withdrawalEvents as row}
          <tr
            ><td class="gems-withdrawal">{row.totalGems}</td>
            <td>{row.time}</td>
            <td>{row.withdrawalTargetName}</td>
            <td>{row.isComplete}</td>
            <td>{row.timeCompleted ? row.timeCompleted : ''}</td>
            <td>
              <Copyable
                maxLength={10}
                text="a62825500411294b96a6fe41fe72d8335e9445326b36a55ef8b691089ce26901"
              />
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
</style>
