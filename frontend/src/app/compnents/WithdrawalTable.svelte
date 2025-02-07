<script>
  import { user } from '@app/lib/store';
  import Copyable from './constituent/Copyable.svelte';
  import TableContainer from './constituent/TableContainer.svelte';
  import { onMount } from 'svelte';
  onMount((x) => console.log($user));
</script>

<TableContainer>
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

<style>
</style>
