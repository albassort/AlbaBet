<script>
  import { callAPIGet } from '@app/lib/consts';
  import { onMount } from 'svelte';
  import Message from './message.svelte';

  let inbox = [];
  let chain = [];
  let inquires = {};
  let showReplyChain = false;
  let showGoBack = false;

  let result = [];
  let page = 0;
  onMount(async () => {
    let location = new URL(window.location);
    let id = location.searchParams.get('id') || -1;
    let chain = location.searchParams.get('chain') || false;
    let pageUrl = location.searchParams.get('page') || -1;
    page = pageUrl;
    if (pageUrl != -1) {
      result = await callAPIGet(`getinbox?page=${pageUrl}`);
    } else {
      result = await callAPIGet(`getinbox?id=${id}`);
    }
    inbox = result.body.messages;
    inquires = result.body.inquires;
    console.log(result);
    showGoBack = id != -1;
    if (chain) {
      showChain(id);
    }
  });

  async function getPage() {
    result = await callAPIGet(`getinbox?page=${page}`);
    inbox = result.body.messages;
    inquires = result.body.inquires;
    let location = new URL(window.location);
    if (page != 0) {
      location.searchParams.set('page', page);
      history.pushState('', null, location.toString());
    } else {
      location.searchParams.delete('page');
      history.pushState('', null, location.toString());
    }
  }
  let showChain = async (id) => {
    showReplyChain = true;
    showGoBack = true;
    let result = await callAPIGet(`getinbox?chain=true&id=${id}`);
    console.log(result);
    let location = new URL(window.location);
    location.searchParams.set('chain', 'true');
    location.searchParams.set('id', id);
    history.pushState('', null, location.toString());
    console.log(result);
    chain = result.body.messages;
    console.log('!!');
  };

  let goBack = async (id) => {
    showGoBack = false;
    showReplyChain = false;
    let result = await callAPIGet(`getinbox`);
    let location = new URL(window.location);
    location.searchParams.delete('id');
    location.searchParams.delete('chain');
    history.pushState('', null, location.toString());
    inbox = result.body.messages;
    inquires = result.body.inquires;
  };
</script>

<div id="container">
  <h1>Messages</h1>
  {#if !showReplyChain}
    {#each inbox as message, i}
      <Message bind:showGoBack bind:goBack bind:showChain {inquires} {message}></Message>
    {/each}
  {:else}
    {#each chain as message, i}
      <Message bind:showGoBack bind:goBack bind:showChain {inquires} {message}></Message>
    {/each}
  {/if}

  {#if !showGoBack}
    <div id="pagnification">
      {#if page != 0}
        <button
          on:click={() => {
            page -= 1;
            document.body.scrollTop = document.documentElement.scrollTop = 0;
            getPage();
          }}>Previous Page</button
        >
      {/if}
      {#if result.body}
        {#if result.body.pageLength == result.body.messages.length && result.body.totalMessages != result.body.pageLength}
          <button
            on:click={() => {
              page += 1;
              document.body.scrollTop = document.documentElement.scrollTop = 0;
              getPage();
            }}>Next Page</button
          >
        {/if}
      {/if}
    </div>
  {/if}
</div>

<style>
  #container {
    width: 70vw;
    min-height: 90vh;
    display: flex;
    flex-direction: column;
    gap: 40px;
    margin-bottom: 10vw;
  }
  #pagnification {
    display: flex;
    gap: 5%;
    justify-content: center;
    align-items: center;

    margin-left: 40px;
  }
</style>
