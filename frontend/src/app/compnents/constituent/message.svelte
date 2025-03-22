<script>
  import { callAPIPost, formatTime } from '@app/lib/consts';
  export let message;
  import Markdown from '@magidoc/plugin-svelte-marked';
  import { onMount } from 'svelte';
  export let inquires;
  let showInquiry = false;
  let showReply = false;
  export let showGoBack = false;
  let body = '';
  let submitted;
  export let showChain = () => {};
  export let goBack = () => {};
  function submit() {
    callAPIPost('submitmessage', {
      parentId: message.rowid,
      body: body,
    });
  }
  onMount(() => {
    console.log(message);
  });
</script>

<div class="message-container">
  {#if showGoBack}
    <button style="width: 20%; margin-bottom: 3vh;" on:click={goBack}>Show All Messages</button>
  {/if}
  <div class="header">
    <h3 style="margin : 0px; margin-bottom: 22px;">
      Subject: {message.header}
    </h3>
    <div class="meta">
      <p3>
        Time: {formatTime(message.time)}
      </p3>
      <p3>From: {message.author}</p3>
      <p3>Can Reply: {message.canreply}</p3>
      {#if message.relatedinquiry}
        <button
          style="padding: 0px; padding-left : 10px; padding-right: 10px; "
          on:click={() => {
            showInquiry = !showInquiry;
          }}>Show Inquiry</button
        >
      {/if}
    </div>
  </div>
  <div class="inquiry">
    {#if message.relatedinquiry && showInquiry}
      <p3>{formatTime(inquires[message.relatedinquiry].time)}</p3>

      <p3>{inquires[message.relatedinquiry].subject}</p3>
      <p3>{inquires[message.relatedinquiry].body}</p3>
      <p3> {inquires[message.relatedinquiry].category}</p3>
    {/if}
  </div>
  <div class="body">
    <h4 style="margin: 0px">Body:</h4>
    <Markdown source={message.body}></Markdown>
  </div>
  {#if showReply}
    <div class="reply">
      <textarea style="width: 40%" bind:value={body} />
      <button style="width: 20%" on:click={submit}>submit reply</button>
    </div>
  {/if}
  <div class="bottom">
    {#if message.canreply}
      <button
        on:click={() => {
          showReply = !showReply;
        }}>Reply</button
      >
      <button
        on:click={() => {
          showChain(message.rowid);
        }}>View Chain</button
      >
    {/if}
  </div>
</div>

<style>
  .message-container {
    min-height: 100px;
    width: 100%;
    background-color: var(--BackTone1);
    display: flex;
    margin-left: 40px;
    padding-right: 40px;
    padding-left: 22px;
    flex-direction: column;
    word-break: break-word;
  }
  .header {
    background-color: var(--HighlightTone0);
    border: 1px solid var(--HighlightTone1);
  }
  .body {
    margin-top: 10px;
    margin-bottom: 20px;
  }
  .meta {
    display: flex;
    gap: 5%;
    margin-bottom: 10px;
  }
  .bottom {
    border-top: 1px solid var(--HighlightTone2);
    padding-top: 10px;
    width: 100%;
    display: flex;
    gap: 5%;
    justify-content: center;
  }
  .inquiry {
    display: flex;
    flex-direction: column;
  }
  .inquiry * {
    background-color: 1px solid var(--HighlightTone2);
  }
  .reply {
    width: 100%;
    display: flex;
    justify-content: center;
    flex-direction: column;
    align-items: center;
  }
</style>
