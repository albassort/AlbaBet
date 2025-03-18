<script>
  import { callAPIGet, callAPIPost } from '@app/lib/consts';
  import { onMount } from 'svelte';
  let pending = null;
  let choices = [];
  let showChoices = [];
  let confirmed = [];
  import { sleep } from '@app/lib/consts';
  async function judgeDeposit(rowid, accepted) {
    pending = await callAPIGet('getdonematches');
  }
  onMount(async () => {
    pending = await callAPIGet('getdonematches');
    choices.length = pending.body.length;
    showChoices.length = pending.body.length;
    confirmed.length = pending.body.length;
    console.log(pending.body);
  });
  function showPost(text, i) {
    if (text == 'refund') {
      showChoices[i] = true;
      return;
    }
    console.log(text, i);
    console.log(pending.body[i]);
    let show = pending.body[i][1].some((x) => x == text);
    showChoices[i] = show;
  }
  function getChoiceIndex(text, i) {
    let choices = pending.body[i][1];
    let choiceIndex = -1;
    let index = 1;
    choices.forEach((x) => {
      if (choiceIndex != -1) {
        return;
      }
      if (x == text) {
        choiceIndex = structuredClone(index);
      }
      index++;
    });
    if (choiceIndex == -1) {
      showChoices[i] = false;
      confirmed[i] = false;
    }
    return choiceIndex;
  }
</script>

<div id="container">
  {#if pending && pending.length != 0}
    <table>
      <thead>
        <th> Rowid </th>
        <th> options </th>
        <th> result url </th>
      </thead>
      {#each pending.body as p, i}
        <tr>
          <td>{p[0]}</td>
          <td>{p[1]}</td>
          <td><a href={p[2]}>{p[2]}</a></td>
        </tr>
        <div style="display :flex; gap: 10%">
          <input
            on:change={() => showPost(choices[i], i)}
            bind:value={choices[i]}
            onpaste="return false;"
          />
          {#if showChoices[i] == true}
            <button
              on:click={async () => {
                await sleep(2000);
                confirmed[i] = true;
              }}>confirm</button
            >
          {/if}
          {#if confirmed[i] == true}
            <button
              on:click={async () => {
                let text = choices[i];
                let choice = getChoiceIndex(text, i);
                console.log([p[0], choice]);
                console.log(
                  await callAPIPost('endmatch', {
                    rowId: p[0],
                    choiceIndex: choice,
                  }),
                );

                pending = await callAPIGet('getdonematches');
                choices = [];
                showChoices = [];
                confirmed = [];
                choices.length = pending.body.length;
                showChoices.length = pending.body.length;
                confirmed.length = pending.body.length;
              }}>Submit</button
            >
          {/if}
        </div>
      {/each}
      <tbody></tbody>
    </table>
  {:else}{/if}
  <h3>None :)!</h3>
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
