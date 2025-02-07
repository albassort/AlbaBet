<script>
  import Deposit from './Deposit.svelte';
  import WithdrawalModel from './WithdrawalModal.svelte';
  import CheckBox from './constituent/CheckBox.svelte';
  import Copyable from './constituent/Copyable.svelte';
  import {
    MinusOutline,
    PlusOutline,
    ArrowLeftOutline,
    ArrowRightOutline,
  } from 'flowbite-svelte-icons';
  import CoolButton from './constituent/CoolButton.svelte';
  import BTC from '@assets/btc.png';
  import ModalTest from './constituent/ModalTest.svelte';

  import { user } from '@app/lib/store';
  import { fly, fade, scale } from 'svelte/transition';
  import WithdrawalModal from './WithdrawalModal.svelte';
  import { onMount } from 'svelte';
  import { changePage } from '@app/lib/consts';
  export let popup;
  let showWithdrawalModal = false;
  let showDepositModal = true;
  let showDeposit = true;
  function formatTime(time) {
    var date = new Date(time * 1000);
    return date.toLocaleString();
  }
  onMount((x) => {
    if (!$user.set) {
    }
  });
  export let preBet = true;
  export let preBetObj = {
    betId: 0,
    choiceName: 'Name1',
    totalPreBet: 270,
    totalDeposit: 220,
  };
</script>

<div id="big-container">
  <ModalTest bind:showModal={showWithdrawalModal}>
    <WithdrawalModal {popup} />
  </ModalTest>

  <ModalTest bind:showModal={showDepositModal}>
    <Deposit {popup} />
  </ModalTest>

  <div style="display: flex; gap: 10px;">
    <CoolButton
      func={() => {
        showDepositModal = true;
      }}
      color1="#00CD00"
      color2="#00BC00"
      text="Make new deposit"
    >
      <PlusOutline />
    </CoolButton>
    <CoolButton
      color1="tomato"
      color2="#ef6347"
      func={() => {
        console.log(showWithdrawalModal);
        showWithdrawalModal = true;
      }}
      text="Make New Withdrawal"
    >
      <MinusOutline />
    </CoolButton>
  </div>
  <CheckBox checkBoxLabel="Show Withdrawal Requests" bind:checked={showDeposit} />
  <div id="table-holder">
    {#if showDeposit}
      <table id="deposit-table">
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
            {/each}
          {/if}
        </tbody>
      </table>
    {:else}
      <table id="withdrawal-table">
        <thead>
          <tr id="index-head">
            <th>Gems</th>
            <th>Time Placed</th>
            <th>Target</th>
            <th>Is Complete</th>
            <th>Time Complete</th>
            <th>TxId</th>
          </tr>
        </thead><tbody>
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
      </table>
    {/if}
  </div>
</div>

<style>
  td {
    max-width: 120px;
    overflow-x: scroll;
    border-right: 0.5px solid black;
  }
  tr:nth-child(even) {
    background-color: #efefef;
  }
  .gems-withdrawal {
    color: #ff0000;
  }
  .gems-deposit {
    color: #00be00;
    border-left: 0.5px solid black;
  }
  #table-holder {
    display: flex;
    width: 100%;
    justify-content: center;
    align-items: center;
  }
  table {
    width: 95%;
    justify-self: center;
  }
  #withdrawal-table tr {
    white-space: nowrap;
    overflow: hidden;
    width: 100%;
    align-items: center;
    justify-content: space-between;
    display: grid;
    grid-template-columns: repeat(6, 1fr);
    text-align: left;
  }
  th {
    text-align: left;
    border-bottom: 1px solid black;
  }
  #big-container {
    margin: 10px;
    width: 85vw;
    padding: 10;
    display: flex;
    flex-direction: column;
  }
</style>
