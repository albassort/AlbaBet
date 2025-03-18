<script>
  import { callAPIGet, callAPIPost } from '@app/lib/consts';
  import { onMount } from 'svelte';
  let pending = null;
  async function judgeDeposit(rowid, accepted) {
    await callAPIPost('judgeid', {
      rowId: rowid,
      accepted: accepted,
    });
    pending = await callAPIGet('idpending');
  }
  onMount(async () => {
    pending = await callAPIGet('idpending');
    console.log(pending);
  });
</script>

<div id="container">
  {#if !pending && pending.length != 0}
    {#each pending.pending as p}
      <p3>{new Date(p.Time * 1000)}</p3>
      <div class="submission">
        <div class="images">
          <img src={p.FirstPhoto} alt="front" />
          <img src={p.SecondPhoto} alt="back" />
        </div>
        <div class="buttons">
          <button on:click={() => judgeDeposit(p.rowid, true)}>Accept</button>
          <button on:click={() => judgeDeposit(p.rowid, false)}>Deny</button>
        </div>
      </div>
      <table>
        <thead>
          <th>userRowId</th>
          <th>DisplayName</th>
          <th>Username</th>
          <th>Email</th>
          <th>Time Created</th>
        </thead>
        <tbody>
          <tr>
            <td>
              {pending.users[p.userRowId].userRowId}
            </td>
            <td>
              {pending.users[p.userRowId].displayName}
            </td>
            <td>
              {pending.users[p.userRowId].username}
            </td>
            <td>
              {pending.users[p.userRowId].email}
            </td>
            <td>
              {new Date(pending.users[p.userRowId].accountCreationTime * 1000)}
            </td>
          </tr>
        </tbody>
      </table>
      <table>
        <thead>
          <th>IpAddress</th>
          <th>RequestHeader</th>
          <th>Time</th>
        </thead>
        <tbody>
          {#each pending.loginEvents[p.userRowId] as e}
            <tr>
              <td> {e.IpAddress} </td>
              <td style="overflow-wrap: break-word; min-width: 100px; max-width: 300px">
                {JSON.stringify(e.RequestHeader)}
              </td>
              <td> {new Date(e.loginTime * 1000)} </td>
            </tr>
          {/each}
        </tbody>
      </table>
    {/each}
  {:else}{/if}
  <h3>None :)</h3>
</div>

<style>
  #container {
    color: var(--TextColor);
    margin: 10%;
  }
  .images {
    display: flex;
    justify-content: space-between;
  }
  .buttons {
    margin-top: 5%;
    display: flex;
    gap: 30px;
    justify-content: center;
  }
  .images * {
    width: 300px;
    height: 300px;
  }
  .submission {
    display: flex;
    flex-direction: column;
    justify-content: center;
  }
  td {
    border: 1px solid var(--TextColor);
  }
</style>
