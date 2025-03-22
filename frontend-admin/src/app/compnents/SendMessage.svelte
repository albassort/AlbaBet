<script>
  import { callAPIPost } from '@app/lib/consts';
  import InputBase from './constituent/InputBase.svelte';

  let source = '';
  import Markdown from '@magidoc/plugin-svelte-marked';
  let header = '';
  let userId = '';
  let inquiry = '-1';
  let canReply = false;
  function submit() {
    let obj = {
      user: Number(userId),
      header: header,
      body: source,
      inquiry: Number(inquiry),
      canReply: canReply,
    };
    console.log(obj);
    callAPIPost('sendmessage', obj);
  }
</script>

<div id="container">
  <div style="width:50%">
    <InputBase bind:value={userId} placeholder="UserId"></InputBase>
    <InputBase bind:value={header} placeholder="header"></InputBase>
    <InputBase bind:value={inquiry} placeholder="inquiry"></InputBase>
    <textarea bind:value={source}></textarea>
    <button on:click={submit}>Submit</button>
    <label for="canReply">Can Reply</label>
    <input
      on:change={() => {
        console.log(canReply);
      }}
      type="checkbox"
      id="canReply"
      bind:checked={canReply}
    />
  </div>
  <div style="width: 50%; color: var(--TextColor)">
    <Markdown {source}></Markdown>
  </div>
</div>

<style>
  #container {
    display: flex;
    width: 80vw;
  }
  textarea {
    background-color: var(--BackTone1);
    color: var(--TextColor);
    width: 90%;
    height: 100%;
  }
</style>
